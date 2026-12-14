"""Connector for Claude and ChatGPT (ADR-098): OAuth for the person's own subscription.

Claude or ChatGPT register themselves (dynamic client registration) and send the person
to /authorize. Instead of a password form, the waiting page shows a short code; the
person types it into the Schlagkartei app, where they are already signed in, and
confirms there. That works for staff without a password too, and the confirmation
happens where the person sees whom they let in.

Only SHA-256 hashes of codes and tokens are stored. Access tokens last an hour, refresh
tokens 30 days and rotate on every use. Revoking a connection deletes its tokens.
"""

import hashlib
import secrets
import uuid
from collections.abc import Callable
from dataclasses import dataclass
from datetime import UTC, datetime, timedelta

from mcp.server.auth.provider import (
    AccessToken,
    AuthorizationCode,
    AuthorizationParams,
    AuthorizeError,
    RefreshToken,
    RegistrationError,
    TokenError,
    construct_redirect_uri,
)
from mcp.shared.auth import OAuthClientInformationFull, OAuthToken
from sqlalchemy import delete, func, select
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker

from app.assistant.service import load_config, may_use
from app.farm import Modules, load_modules
from app.models import (
    AssistantConfig,
    McpAuthRequest,
    McpClient,
    McpGrant,
    McpToken,
    User,
)

# Raise when the notice text changes; the farm manager confirms again.
CONSENT_VERSION = "1"
SCOPE = "schlagkartei"
REQUEST_TTL = timedelta(minutes=10)
CODE_TTL = timedelta(minutes=5)
ACCESS_TTL = timedelta(hours=1)
REFRESH_TTL = timedelta(days=30)
# Last use is written at most this often, not on every request.
TOUCH_EVERY = timedelta(minutes=5)
# Registrations are open to anyone who reaches the server; unused ones are cleared.
MAX_CLIENTS = 200
# Without 0/O and 1/I/L, so the code can be read off a screen.
CODE_ALPHABET = "ABCDEFGHJKMNPQRSTUVWXYZ23456789"
CODE_LENGTH = 8


def digest(secret: str) -> str:
    return hashlib.sha256(secret.encode()).hexdigest()


def new_user_code() -> str:
    return "".join(secrets.choice(CODE_ALPHABET) for _ in range(CODE_LENGTH))


def normalize_code(text: str) -> str:
    return "".join(ch for ch in text.upper() if ch.isalnum())


def format_code(code: str) -> str:
    return f"{code[:4]}-{code[4:]}"


def consented(config: AssistantConfig | None) -> bool:
    return config is not None and config.mcp_consent_version == CONSENT_VERSION


def switched_on(modules: Modules, config: AssistantConfig | None) -> bool:
    return modules.assistant and config is not None and config.mcp_enabled and consented(config)


async def connector_reason(session: AsyncSession, user: User) -> str | None:
    """None if this person may use the connector now, otherwise why not."""
    modules, _ = await load_modules(session)
    if not modules.assistant:
        return "module_off"
    config = await load_config(session)
    if config is None or not switched_on(modules, config):
        return "connector_off"
    if not user.active or user.deleted_at is not None or not may_use(config, user):
        return "not_allowed"
    return None


async def is_on(session: AsyncSession) -> bool:
    modules, _ = await load_modules(session)
    return switched_on(modules, await load_config(session))


def _now() -> datetime:
    return datetime.now(UTC)


async def _clear_expired(session: AsyncSession) -> None:
    now = _now()
    await session.execute(delete(McpAuthRequest).where(McpAuthRequest.expires_at < now))
    await session.execute(delete(McpToken).where(McpToken.expires_at < now))


# --- waiting page and confirmation in the app --------------------------------------


@dataclass
class Waiting:
    """What the waiting page shows, or where it sends the browser."""

    state: str  # missing | pending | redirect
    code: str | None = None
    client_name: str | None = None
    redirect: str | None = None


def client_name(info: dict[str, object]) -> str:
    return str(info.get("client_name") or "Unbekannte Anwendung")[:200]


def redirect_host(params: dict[str, object]) -> str:
    from urllib.parse import urlsplit

    return urlsplit(str(params.get("redirect_uri") or "")).hostname or ""


async def pending_by_code(session: AsyncSession, code: str) -> McpAuthRequest | None:
    return await session.scalar(
        select(McpAuthRequest).where(
            McpAuthRequest.user_code == normalize_code(code),
            McpAuthRequest.approved.is_(None),
            McpAuthRequest.expires_at > _now(),
        )
    )


async def decide(session: AsyncSession, request: McpAuthRequest, user: User, allow: bool) -> None:
    request.decided_by = user.id
    request.approved = allow
    await session.commit()


async def waiting(session: AsyncSession, secret: str) -> Waiting:
    """The waiting page polls this; once decided it sends the browser back to the client."""
    request = await session.scalar(
        select(McpAuthRequest).where(McpAuthRequest.secret_hash == digest(secret))
    )
    if request is None or request.expires_at <= _now():
        return Waiting("missing")
    client = await session.get(McpClient, request.client_id)
    name = client_name(client.info if client else {})
    params = AuthorizationParams.model_validate(request.params)
    if request.approved is None:
        return Waiting("pending", code=format_code(request.user_code), client_name=name)
    user = await session.get(User, request.decided_by) if request.decided_by else None
    await session.delete(request)
    if not request.approved or user is None or await connector_reason(session, user):
        await session.commit()
        url = construct_redirect_uri(
            str(params.redirect_uri), error="access_denied", state=params.state
        )
        return Waiting("redirect", redirect=url)
    grant = McpGrant(
        client_id=request.client_id, user_id=user.id, client_name=name, created_at=_now()
    )
    session.add(grant)
    await session.flush()
    code = secrets.token_urlsafe(32)
    session.add(
        McpToken(
            token_hash=digest(code),
            kind="code",
            grant_id=grant.id,
            expires_at=_now() + CODE_TTL,
            data={
                "scopes": params.scopes or [SCOPE],
                "code_challenge": params.code_challenge,
                "redirect_uri": str(params.redirect_uri),
                "redirect_uri_provided_explicitly": params.redirect_uri_provided_explicitly,
                "resource": params.resource,
            },
        )
    )
    await session.commit()
    return Waiting(
        "redirect",
        redirect=construct_redirect_uri(str(params.redirect_uri), code=code, state=params.state),
    )


async def revoke(session: AsyncSession, grant: McpGrant) -> None:
    grant.revoked_at = grant.revoked_at or _now()
    await session.execute(delete(McpToken).where(McpToken.grant_id == grant.id))
    await session.commit()


# --- OAuth provider for the MCP SDK -------------------------------------------------


class OAuthStore:
    """OAuthAuthorizationServerProvider of the mcp package, backed by the database."""

    def __init__(self, sessions: Callable[[], async_sessionmaker[AsyncSession]], base_url: str):
        self._sessions = sessions
        self._base_url = base_url.rstrip("/")

    async def get_client(self, client_id: str) -> OAuthClientInformationFull | None:
        async with self._sessions()() as session:
            row = await session.get(McpClient, client_id[:64])
            return None if row is None else OAuthClientInformationFull.model_validate(row.info)

    async def register_client(self, client_info: OAuthClientInformationFull) -> None:
        async with self._sessions()() as session:
            if not await is_on(session):
                raise RegistrationError(
                    "invalid_client_metadata", "Die KI-Verbindung ist ausgeschaltet."
                )
            if await self._count_clients(session) >= MAX_CLIENTS:
                await self._clear_unused_clients(session)
                if await self._count_clients(session) >= MAX_CLIENTS:
                    raise RegistrationError("invalid_client_metadata", "Zu viele Anmeldungen.")
            session.add(
                McpClient(
                    client_id=str(client_info.client_id),
                    info=client_info.model_dump(mode="json", exclude_none=True),
                )
            )
            await session.commit()

    @staticmethod
    async def _count_clients(session: AsyncSession) -> int:
        return int(await session.scalar(select(func.count()).select_from(McpClient)) or 0)

    @staticmethod
    async def _clear_unused_clients(session: AsyncSession) -> None:
        used = select(McpGrant.client_id).union(select(McpAuthRequest.client_id))
        await session.execute(
            delete(McpClient).where(
                McpClient.created_at < _now() - timedelta(days=1),
                McpClient.client_id.not_in(used),
            )
        )
        await session.commit()

    async def authorize(
        self, client: OAuthClientInformationFull, params: AuthorizationParams
    ) -> str:
        async with self._sessions()() as session:
            if not await is_on(session):
                raise AuthorizeError("access_denied", "Die KI-Verbindung ist ausgeschaltet.")
            await _clear_expired(session)
            secret = secrets.token_urlsafe(32)
            session.add(
                McpAuthRequest(
                    secret_hash=digest(secret),
                    user_code=await self._free_code(session),
                    client_id=str(client.client_id),
                    params=params.model_dump(mode="json"),
                    created_at=_now(),
                    expires_at=_now() + REQUEST_TTL,
                )
            )
            await session.commit()
        return f"{self._base_url}/connect?r={secret}"

    @staticmethod
    async def _free_code(session: AsyncSession) -> str:
        while True:
            code = new_user_code()
            taken = await session.scalar(
                select(McpAuthRequest.id).where(McpAuthRequest.user_code == code)
            )
            if taken is None:
                return code

    async def _token(
        self, session: AsyncSession, secret: str, kind: str
    ) -> tuple[McpToken, McpGrant] | None:
        row = await session.get(McpToken, digest(secret))
        if row is None or row.kind != kind or row.expires_at <= _now():
            return None
        grant = await session.get(McpGrant, row.grant_id)
        if grant is None or grant.revoked_at is not None:
            return None
        return row, grant

    async def load_authorization_code(
        self, client: OAuthClientInformationFull, authorization_code: str
    ) -> AuthorizationCode | None:
        async with self._sessions()() as session:
            found = await self._token(session, authorization_code, "code")
            if found is None or found[1].client_id != client.client_id:
                return None
            row, grant = found
            return AuthorizationCode(
                code=authorization_code,
                scopes=row.data["scopes"],
                expires_at=row.expires_at.timestamp(),
                client_id=grant.client_id,
                code_challenge=row.data["code_challenge"],
                redirect_uri=row.data["redirect_uri"],
                redirect_uri_provided_explicitly=row.data["redirect_uri_provided_explicitly"],
                resource=row.data.get("resource"),
                subject=str(grant.id),
            )

    async def exchange_authorization_code(
        self, client: OAuthClientInformationFull, authorization_code: AuthorizationCode
    ) -> OAuthToken:
        async with self._sessions()() as session:
            found = await self._token(session, authorization_code.code, "code")
            if found is None:
                raise TokenError("invalid_grant", "Code ungültig oder schon benutzt")
            row, grant = found
            await session.delete(row)  # a code works once
            return await self._issue(
                session, grant, authorization_code.scopes, authorization_code.resource
            )

    async def _issue(
        self, session: AsyncSession, grant: McpGrant, scopes: list[str], resource: str | None
    ) -> OAuthToken:
        access, refresh = secrets.token_urlsafe(32), secrets.token_urlsafe(32)
        data = {"scopes": scopes, "resource": resource}
        session.add_all(
            [
                McpToken(
                    token_hash=digest(access),
                    kind="access",
                    grant_id=grant.id,
                    expires_at=_now() + ACCESS_TTL,
                    data=data,
                ),
                McpToken(
                    token_hash=digest(refresh),
                    kind="refresh",
                    grant_id=grant.id,
                    expires_at=_now() + REFRESH_TTL,
                    data=data,
                ),
            ]
        )
        grant.last_used_at = _now()
        await session.commit()
        return OAuthToken(
            access_token=access,
            token_type="Bearer",  # noqa: S106 - OAuth token type, not a secret
            expires_in=int(ACCESS_TTL.total_seconds()),
            scope=" ".join(scopes),
            refresh_token=refresh,
        )

    async def load_refresh_token(
        self, client: OAuthClientInformationFull, refresh_token: str
    ) -> RefreshToken | None:
        async with self._sessions()() as session:
            found = await self._token(session, refresh_token, "refresh")
            if found is None or found[1].client_id != client.client_id:
                return None
            row, grant = found
            return RefreshToken(
                token=refresh_token,
                client_id=grant.client_id,
                scopes=row.data["scopes"],
                expires_at=int(row.expires_at.timestamp()),
                resource=row.data.get("resource"),
                subject=str(grant.id),
            )

    async def exchange_refresh_token(
        self, client: OAuthClientInformationFull, refresh_token: RefreshToken, scopes: list[str]
    ) -> OAuthToken:
        async with self._sessions()() as session:
            found = await self._token(session, refresh_token.token, "refresh")
            if found is None:
                raise TokenError("invalid_grant", "Refresh-Token ungültig")
            row, grant = found
            await session.delete(row)  # rotate
            granted = [s for s in scopes if s in refresh_token.scopes] or refresh_token.scopes
            return await self._issue(session, grant, granted, refresh_token.resource)

    async def load_access_token(self, token: str) -> AccessToken | None:
        async with self._sessions()() as session:
            found = await self._token(session, token, "access")
            if found is None:
                return None
            row, grant = found
            user = await session.get(User, grant.user_id)
            if user is None or not user.active or user.deleted_at is not None:
                return None
            if grant.last_used_at is None or grant.last_used_at < _now() - TOUCH_EVERY:
                grant.last_used_at = _now()
                await session.commit()
            return AccessToken(
                token=token,
                client_id=grant.client_id,
                scopes=row.data["scopes"],
                expires_at=int(row.expires_at.timestamp()),
                resource=row.data.get("resource"),
                subject=str(grant.id),
            )

    async def revoke_token(self, token: AccessToken | RefreshToken) -> None:
        if token.subject is None:
            return
        async with self._sessions()() as session:
            grant = await session.get(McpGrant, uuid.UUID(token.subject))
            if grant is not None:
                await revoke(session, grant)

    async def exchange_identity_assertion(self, client: object, params: object) -> OAuthToken:
        raise TokenError("unsupported_grant_type", "nicht unterstützt")
