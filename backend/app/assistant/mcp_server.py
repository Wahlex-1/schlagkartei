"""MCP endpoint for Claude and ChatGPT (ADR-098).

The same tools as the KI-Assistent (app.assistant.tools), with the rights of the person
who connected and only the modules that are on. Names never leave the server: people
are "Person N", and the app lists who is who. Suggestions are not saved; the result
carries a link that opens the normal form in the web app, filled in.

Mounted on the api itself: /mcp, the OAuth endpoints (/authorize, /token, /register,
/revoke) and their metadata under /.well-known. Stateless with JSON answers, so nothing
is kept between requests and nothing breaks when the api restarts.
"""

import asyncio
import base64
import json
import logging
import uuid
from datetime import datetime
from typing import Any

import mcp_types as types
from fastapi import FastAPI, Request
from fastapi.responses import JSONResponse
from mcp.server.auth.middleware.auth_context import AuthContextMiddleware
from mcp.server.auth.middleware.bearer_auth import (
    AuthenticatedUser,
    BearerAuthBackend,
    RequireAuthMiddleware,
)
from mcp.server.auth.provider import ProviderTokenVerifier
from mcp.server.auth.routes import (
    build_resource_metadata_url,
    create_auth_routes,
    create_protected_resource_routes,
    validate_issuer_url,
)
from mcp.server.auth.settings import ClientRegistrationOptions, RevocationOptions
from mcp.server.context import ServerRequestContext
from mcp.server.lowlevel.server import Server
from mcp.server.streamable_http_manager import (
    StreamableHTTPASGIApp,
    StreamableHTTPSessionManager,
)
from mcp.server.transport_security import TransportSecuritySettings
from pydantic import AnyHttpUrl
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
from starlette.middleware.authentication import AuthenticationMiddleware
from starlette.routing import Route
from starlette.types import ASGIApp, Receive, Scope, Send

from app.assistant.connector import SCOPE, OAuthStore, connector_reason
from app.assistant.people import People
from app.assistant.tools import BERLIN, Tool, ToolContext, call_tool, tools_for
from app.auth.rate_limit import RateLimiter, client_ip
from app.farm import load_farm_type, load_modules
from app.models import McpGrant, User

log = logging.getLogger(__name__)

# Tool calls per connection and minute; protects the home server, not a cost limit.
CALLS_PER_MINUTE = 60

INSTRUCTIONS = (
    "Schlagkartei eines Familienbetriebs (Weinbau und/oder Ackerbau). Rufe zuerst "
    "about_farm auf: Datum, wer fragt, und die Regeln. Personen heißen hier 'Person N'; "
    "verwende genau diese Kürzel, Namen gibt es nicht. Nichts wird gespeichert: "
    "propose_-Werkzeuge liefern einen Link, über den die Person den Eintrag im Formular "
    "prüft und selbst speichert. Zu Pflanzenschutz und Düngung keine Empfehlungen zu "
    "Mitteln, Aufwandmengen oder Auflagen."
)

ROLE = {"admin": "Betriebsleitung", "staff": "fester Mitarbeiter", "seasonal": "Saisonkraft"}

FORM = {"work_entry": "Arbeitseintrag", "task": "Aufgabe", "alert": "Hinweis"}


def draft_link(base_url: str, kind: str, data: dict[str, Any]) -> str:
    """Opens the form of the web app, filled in; the data stay in the link only."""
    raw = json.dumps({"kind": kind, "data": data}, ensure_ascii=False, separators=(",", ":"))
    encoded = base64.urlsafe_b64encode(raw.encode()).decode().rstrip("=")
    return f"{base_url.rstrip('/')}/#/assistant/draft?d={encoded}"


async def _about(ctx: ToolContext, _args: dict[str, Any]) -> Any:
    farm_type, _ = await load_farm_type(ctx.session)
    kinds = []
    if farm_type is None or farm_type.vineyard:
        kinds.append("Weinbau")
    if farm_type is None or farm_type.arable:
        kinds.append("Ackerbau")
    today = datetime.now(BERLIN)
    return {
        "betrieb": " und ".join(kinds),
        "heute": today.strftime("%Y-%m-%d"),
        "wochentag": today.strftime("%A"),
        "zeitzone": "Europe/Berlin",
        "es_fragt": ctx.people.ref(ctx.user.id),
        "rolle": ROLE[ctx.role.value],
        "regeln": [
            "Kurz und sachlich antworten, in der Sprache der Frage; Flächen in ha, Zeiten in h.",
            "Zahlen nur aus den Werkzeugen; nichts erfinden. Fehlt etwas, das sagen.",
            "Personen nur als 'Person N'; wer das ist, sieht die Person in der App.",
            "Nie selbst speichern: propose_-Werkzeuge geben einen Link; den Link der Person "
            "zeigen, sie prüft und speichert im Formular.",
            "Zu Pflanzenschutz und Düngung keine Empfehlungen zu Mitteln, Aufwandmengen oder "
            "Auflagen: dafür gelten Zulassung, Gebrauchsanleitung und Beratung.",
            "Kosten, Pacht und Personaldaten stehen nicht zur Verfügung.",
        ],
    }


ABOUT = Tool(
    "about_farm",
    "Heutiges Datum, Betriebsart, wer fragt (als Kürzel) und die Regeln. Zuerst aufrufen.",
    {"type": "object", "properties": {}, "additionalProperties": False},
    _about,
)


def _mcp_tool(tool: Tool) -> types.Tool:
    return types.Tool(
        name=tool.name,
        description=tool.description,
        input_schema=tool.schema,
        # Even the propose_ tools only read; saving happens in the app.
        annotations=types.ToolAnnotations(
            read_only_hint=True, destructive_hint=False, open_world_hint=False
        ),
    )


def _text(payload: Any, error: bool = False) -> types.CallToolResult:
    text = json.dumps(payload, ensure_ascii=False, default=str)
    return types.CallToolResult(content=[types.TextContent(type="text", text=text)], is_error=error)


class Connector:
    def __init__(self, app: FastAPI, base_url: str) -> None:
        self.app = app
        self.base_url = base_url.rstrip("/")
        self.limiter = RateLimiter(CALLS_PER_MINUTE)
        self.ready = asyncio.Event()
        self.stop = asyncio.Event()
        self.store = OAuthStore(lambda: app.state.sessionmaker, self.base_url)
        self.server: Server[Any] = Server(
            "schlagkartei",
            title="Schlagkartei",
            version="1",
            instructions=INSTRUCTIONS,
            on_list_tools=self.list_tools,
            on_call_tool=self.call_tool,
        )
        self.manager = StreamableHTTPSessionManager(
            app=self.server,
            stateless=True,
            json_response=True,
            # Behind the tunnel or caddy, with a bearer token on every request: the
            # localhost-only host check of the SDK does not apply.
            security_settings=TransportSecuritySettings(enable_dns_rebinding_protection=False),
        )

    async def serve(self) -> None:
        """Runs the session manager in one task of its own: anyio wants its task group
        entered and left in the same task, which the api lifespan does not promise."""
        async with self.manager.run():
            self.ready.set()
            await self.stop.wait()

    async def _context(self, ctx: ServerRequestContext[Any], session: AsyncSession) -> Any:
        """ToolContext for the person behind the token, or the reason why not."""
        request = ctx.request
        user_info = getattr(request, "user", None)
        if not isinstance(user_info, AuthenticatedUser) or user_info.access_token.subject is None:
            return "not_allowed", None
        grant = await session.get(McpGrant, uuid.UUID(user_info.access_token.subject))
        user = await session.get(User, grant.user_id) if grant else None
        if grant is None or user is None:
            return "not_allowed", None
        reason = await connector_reason(session, user)
        if reason is not None:
            return reason, grant
        modules, _ = await load_modules(session)
        people = People(list(await session.scalars(select(User))), user.id, reveal_names=False)
        return ToolContext(session, user, modules, people, user.language or "de"), grant

    def _tools(self, ctx: ToolContext) -> list[Tool]:
        return [ABOUT, *tools_for(ctx)]

    async def list_tools(
        self, ctx: ServerRequestContext[Any], _: types.PaginatedRequestParams | None
    ) -> types.ListToolsResult:
        async with self.app.state.sessionmaker() as session:
            tool_ctx, _grant = await self._context(ctx, session)
            if isinstance(tool_ctx, str):
                return types.ListToolsResult(tools=[])
            return types.ListToolsResult(tools=[_mcp_tool(t) for t in self._tools(tool_ctx)])

    async def call_tool(
        self, ctx: ServerRequestContext[Any], params: types.CallToolRequestParams
    ) -> types.CallToolResult:
        async with self.app.state.sessionmaker() as session:
            tool_ctx, grant = await self._context(ctx, session)
            if isinstance(tool_ctx, str):
                message = {
                    "module_off": "Der KI-Assistent ist in der Schlagkartei ausgeschaltet.",
                    "connector_off": "Die KI-Verbindung ist in der Schlagkartei ausgeschaltet.",
                }.get(tool_ctx, "Diese Person darf die KI-Verbindung nicht nutzen.")
                return _text({"error": message}, error=True)
            if not self.limiter.allow(str(grant.id)):
                return _text({"error": "Zu viele Anfragen; bitte eine Minute warten."}, True)
            result = await call_tool(
                tool_ctx, self._tools(tool_ctx), params.name, dict(params.arguments or {})
            )
            if tool_ctx.proposals:
                proposal = tool_ctx.proposals[-1]
                result = {
                    "link": draft_link(self.base_url, proposal.kind, proposal.data),
                    "hinweis": f"Nicht gespeichert. Zeige der Person den Link: er öffnet den "
                    f"{FORM.get(proposal.kind, 'Eintrag')} ausgefüllt in der Schlagkartei; "
                    "sie prüft und speichert dort selbst.",
                    "vorschlag": proposal.data,
                }
            # The tools only read; nothing to commit.
            await session.rollback()
            error = isinstance(result, dict) and "error" in result
            return _text(result, error=error)

    def routes(self) -> list[Route]:
        issuer = AnyHttpUrl(self.base_url)
        resource = AnyHttpUrl(f"{self.base_url}/mcp")
        verifier = ProviderTokenVerifier(self.store)
        endpoint = AuthenticationMiddleware(
            AuthContextMiddleware(
                RequireAuthMiddleware(
                    StreamableHTTPASGIApp(self.manager), [], build_resource_metadata_url(resource)
                )
            ),
            backend=BearerAuthBackend(verifier),
        )
        auth = create_auth_routes(
            provider=self.store,
            issuer_url=issuer,
            service_documentation_url=AnyHttpUrl(
                "https://open-schlagkartei.de/module#ki-assistent"
            ),
            client_registration_options=ClientRegistrationOptions(
                enabled=True, valid_scopes=[SCOPE], default_scopes=[SCOPE]
            ),
            revocation_options=RevocationOptions(enabled=True),
        )
        limited = [
            Route(r.path, endpoint=_Limited(r.app, r.path), methods=r.methods)
            if r.path in ("/authorize", "/token", "/register", "/revoke")
            else r
            for r in auth
        ]
        return [
            Route("/mcp", endpoint=endpoint, methods=["GET", "POST", "DELETE"]),
            *limited,
            *create_protected_resource_routes(
                resource_url=resource, authorization_servers=[issuer], scopes_supported=[SCOPE]
            ),
        ]


class _Limited:
    """The rate limit of /auth/* for the OAuth endpoints, which anyone can reach."""

    def __init__(self, app: ASGIApp, path: str) -> None:
        self.app = app
        self.path = path

    async def __call__(self, scope: Scope, receive: Receive, send: Send) -> None:
        if scope["type"] == "http" and scope["method"] != "OPTIONS":
            request = Request(scope)
            limiter: RateLimiter = request.app.state.auth_rate_limiter
            if not limiter.allow(f"{client_ip(request)}:{self.path}"):
                response = JSONResponse(
                    {"error": "temporarily_unavailable", "error_description": "rate limited"},
                    status_code=429,
                )
                await response(scope, receive, send)
                return
        await self.app(scope, receive, send)


def mount(app: FastAPI, base_url: str) -> Connector | None:
    """Adds the connector to the api; None where the address is not HTTPS (local runs)."""
    try:
        validate_issuer_url(AnyHttpUrl(base_url.rstrip("/")))
    except ValueError as exc:
        log.warning("KI-Verbindung (MCP) aus: PUBLIC_BASE_URL %s (%s)", base_url, exc)
        return None
    connector = Connector(app, base_url)
    # In front of everything else, above all the web build mounted under /.
    app.router.routes[0:0] = connector.routes()
    return connector
