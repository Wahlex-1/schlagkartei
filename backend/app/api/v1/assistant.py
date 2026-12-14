"""KI-Assistent (ADR-095): settings for `admin`, status and chat for everyone allowed.

Online only: the app shows the assistant when it can reach the server; every form
works without it (rule 1).
"""

import uuid
from datetime import UTC, datetime
from typing import Annotated, Any, Literal

from fastapi import APIRouter, Depends, Request, status
from pydantic import BaseModel, Field
from sqlalchemy import func, select

from app.assistant import connector
from app.assistant.people import People
from app.assistant.providers import MODELS, ProviderError, ProviderFactory, Turn
from app.assistant.secrets import decrypt_key, encrypt_key, key_hint
from app.assistant.service import (
    CONSENT_VERSION,
    availability,
    chat,
    consented,
    load_config,
    month_start,
    new_config,
)
from app.auth.deps import AdminDep, PrincipalDep, SessionDep, SettingsDep
from app.errors import ApiError
from app.farm import load_modules
from app.models import AssistantProvider, AssistantUsage, McpClient, McpGrant, User, UserRole


async def _module_on(session: SessionDep) -> None:
    modules, _ = await load_modules(session)
    if not modules.assistant:
        raise ApiError(status.HTTP_404_NOT_FOUND, "module_off")


admin_router = APIRouter(
    prefix="/admin/assistant", tags=["assistant"], dependencies=[Depends(_module_on)]
)
router = APIRouter(prefix="/assistant", tags=["assistant"])


def _factory(request: Request) -> ProviderFactory:
    factory: ProviderFactory = request.app.state.assistant_factory
    return factory


FactoryDep = Annotated[ProviderFactory, Depends(_factory)]


def _provider_error(exc: ProviderError) -> ApiError:
    # 502: the request was fine, the provider was not.
    return ApiError(status.HTTP_502_BAD_GATEWAY, exc.code)


# --- settings (admin) ------------------------------------------------------------


class AssistantSettingsOut(BaseModel):
    configured: bool
    provider: AssistantProvider
    model: str
    models: dict[str, list[str]]
    has_key: bool
    key_hint: str | None
    # The stored key was encrypted under another JWT_SECRET: enter it again.
    key_unreadable: bool
    allow_staff: bool
    allow_seasonal: bool
    monthly_limit: int
    consent_version: str
    consented: bool
    consented_at: datetime | None
    used_this_month: int
    input_tokens_this_month: int
    output_tokens_this_month: int
    # Connector for Claude and ChatGPT (ADR-098); null url = not reachable over HTTPS.
    mcp_enabled: bool
    mcp_consent_version: str
    mcp_consented: bool
    mcp_url: str | None


class AssistantSettingsUpdate(BaseModel):
    provider: AssistantProvider
    model: str = Field(min_length=1, max_length=100)
    # Null keeps the stored key, "" removes it.
    api_key: str | None = Field(default=None, max_length=500)
    allow_staff: bool
    allow_seasonal: bool
    monthly_limit: int = Field(ge=1, le=100_000)
    # The notice on the data transfer for this provider, in this version.
    accepted_notice: str | None = None
    # Null keeps the switch of the connector as it is.
    mcp_enabled: bool | None = None
    accepted_mcp_notice: str | None = None


def _mcp_url(request: Request) -> str | None:
    if request.app.state.connector is None:
        return None
    return f"{request.app.state.connector.base_url}/mcp"


async def _settings_out(session: Any, settings: Any, mcp_url: str | None) -> AssistantSettingsOut:
    config = await load_config(session) or new_config()
    since = month_start()
    used, tokens_in, tokens_out = (
        await session.execute(
            select(
                func.count(),
                func.coalesce(func.sum(AssistantUsage.input_tokens), 0),
                func.coalesce(func.sum(AssistantUsage.output_tokens), 0),
            ).where(AssistantUsage.at >= since)
        )
    ).one()
    has_key = config.api_key_encrypted is not None
    return AssistantSettingsOut(
        configured=await load_config(session) is not None,
        provider=config.provider,
        model=config.model,
        models={p.value: m for p, m in MODELS.items()},
        has_key=has_key,
        key_hint=config.api_key_hint,
        key_unreadable=has_key
        and decrypt_key(config.api_key_encrypted or "", settings.jwt_secret) is None,
        allow_staff=config.allow_staff,
        allow_seasonal=config.allow_seasonal,
        monthly_limit=config.monthly_limit,
        consent_version=CONSENT_VERSION,
        consented=consented(config),
        consented_at=config.consented_at if consented(config) else None,
        used_this_month=int(used),
        input_tokens_this_month=int(tokens_in),
        output_tokens_this_month=int(tokens_out),
        mcp_enabled=config.mcp_enabled,
        mcp_consent_version=connector.CONSENT_VERSION,
        mcp_consented=connector.consented(config),
        mcp_url=mcp_url,
    )


@admin_router.get("")
async def get_settings(
    _: AdminDep, request: Request, session: SessionDep, settings: SettingsDep
) -> AssistantSettingsOut:
    return await _settings_out(session, settings, _mcp_url(request))


@admin_router.put("")
async def put_settings(
    body: AssistantSettingsUpdate,
    principal: AdminDep,
    request: Request,
    session: SessionDep,
    settings: SettingsDep,
) -> AssistantSettingsOut:
    config = await load_config(session)
    if config is None:
        config = new_config()
        session.add(config)
    config.provider = body.provider
    config.model = body.model.strip()
    config.allow_staff = body.allow_staff
    config.allow_seasonal = body.allow_seasonal
    config.monthly_limit = body.monthly_limit
    if body.accepted_notice is not None:
        if body.accepted_notice != CONSENT_VERSION:
            raise ApiError(status.HTTP_409_CONFLICT, "notice_outdated")
        config.consent_version = CONSENT_VERSION
        config.consent_provider = body.provider
        config.consented_at = datetime.now(UTC)
        config.consented_by = principal.user.id
    if body.api_key is not None:
        key = body.api_key.strip()
        config.api_key_encrypted = encrypt_key(key, settings.jwt_secret) if key else None
        config.api_key_hint = key_hint(key) if key else None
    # A key is only kept once the farm manager has confirmed where the data go.
    if config.api_key_encrypted is not None and not consented(config):
        raise ApiError(status.HTTP_409_CONFLICT, "notice_required")
    if body.accepted_mcp_notice is not None:
        if body.accepted_mcp_notice != connector.CONSENT_VERSION:
            raise ApiError(status.HTTP_409_CONFLICT, "mcp_notice_outdated")
        config.mcp_consent_version = connector.CONSENT_VERSION
        config.mcp_consented_at = datetime.now(UTC)
        config.mcp_consented_by = principal.user.id
    if body.mcp_enabled is not None:
        config.mcp_enabled = body.mcp_enabled
    if config.mcp_enabled and not connector.consented(config):
        raise ApiError(status.HTTP_409_CONFLICT, "mcp_notice_required")
    await session.commit()
    return await _settings_out(session, settings, _mcp_url(request))


class CheckOut(BaseModel):
    ok: bool
    code: str | None = None


@admin_router.post("/test")
async def check_connection(
    _: AdminDep, session: SessionDep, settings: SettingsDep, factory: FactoryDep
) -> CheckOut:
    """A tiny request without farm data; not counted against the limit."""
    config = await load_config(session)
    key = (
        decrypt_key(config.api_key_encrypted, settings.jwt_secret)
        if config and config.api_key_encrypted
        else None
    )
    if config is None or key is None:
        return CheckOut(ok=False, code="not_configured")
    provider = factory(config.provider, key, config.model)

    async def no_tools(_name: str, _args: dict[str, Any]) -> Any:
        return {"error": "keine Werkzeuge im Test"}

    try:
        await provider.run(
            system="Antworte nur mit OK.",
            turns=[Turn("user", "Test")],
            tools=[],
            call_tool=no_tools,
            max_calls=1,
        )
    except ProviderError as exc:
        return CheckOut(ok=False, code=exc.code)
    return CheckOut(ok=True)


# --- status and chat ---------------------------------------------------------------


class StatusOut(BaseModel):
    available: bool
    reason: str | None
    remaining: int | None
    # This person may connect Claude or ChatGPT (ADR-098), at this address.
    connector: bool = False
    connector_url: str | None = None


@router.get("/status")
async def get_status(
    principal: PrincipalDep, request: Request, session: SessionDep, settings: SettingsDep
) -> StatusOut:
    modules, _ = await load_modules(session)
    state, _, _ = await availability(session, modules, principal.user, settings.jwt_secret)
    url = _mcp_url(request)
    allowed = url is not None and await connector.connector_reason(session, principal.user) is None
    return StatusOut(
        available=state.available,
        reason=state.reason,
        remaining=state.remaining,
        connector=allowed,
        connector_url=url if allowed else None,
    )


class ChatTurn(BaseModel):
    role: Literal["user", "assistant"]
    text: str = Field(min_length=1, max_length=8000)


class ChatIn(BaseModel):
    # The chat so far, oldest first, ending with the new question; the server keeps none.
    turns: list[ChatTurn] = Field(min_length=1, max_length=40)
    # Where the person is in the app, e.g. {"page": "plot", "plot_id": "…"}.
    context: dict[str, str] = Field(default_factory=dict, max_length=6)


class ProposalOut(BaseModel):
    kind: str
    data: dict[str, Any]


class ChatOut(BaseModel):
    text: str
    proposals: list[ProposalOut]
    remaining: int


@router.post("/chat")
async def post_chat(
    body: ChatIn,
    principal: PrincipalDep,
    session: SessionDep,
    settings: SettingsDep,
    factory: FactoryDep,
) -> ChatOut:
    if body.turns[-1].role != "user":
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "last_turn_not_user")
    modules, _ = await load_modules(session)
    state, config, key = await availability(session, modules, principal.user, settings.jwt_secret)
    if not state.available or config is None or key is None:
        code = state.reason or "not_configured"
        http = status.HTTP_404_NOT_FOUND if code == "module_off" else status.HTTP_403_FORBIDDEN
        if code == "limit_reached":
            http = status.HTTP_429_TOO_MANY_REQUESTS
        raise ApiError(http, code)
    context = {k[:40]: v[:200] for k, v in body.context.items()}
    try:
        answer = await chat(
            session,
            user=principal.user,
            modules=modules,
            config=config,
            api_key=key,
            factory=factory,
            turns=[Turn(t.role, t.text) for t in body.turns],
            page=context,
            remaining=state.remaining or 0,
        )
    except ProviderError as exc:
        raise _provider_error(exc) from exc
    return ChatOut(
        text=answer.text,
        proposals=[ProposalOut(kind=p.kind, data=p.data) for p in answer.proposals],
        remaining=answer.remaining,
    )


# --- connector: people, confirming a connection, connections (ADR-098) --------------


async def _may_see_refs(session: Any, user: User, jwt_secret: str) -> bool:
    modules, _ = await load_modules(session)
    state, _, _ = await availability(session, modules, user, jwt_secret)
    usable = state.available or state.reason == "limit_reached"
    return usable or await connector.connector_reason(session, user) is None


class PersonRefOut(BaseModel):
    ref: str
    name: str
    active: bool


@router.get("/people")
async def get_people(
    principal: PrincipalDep, session: SessionDep, settings: SettingsDep
) -> list[PersonRefOut]:
    """Who is behind "Person N" in answers from Claude or ChatGPT."""
    if not await _may_see_refs(session, principal.user, settings.jwt_secret):
        raise ApiError(status.HTTP_403_FORBIDDEN, "not_allowed")
    users = list(await session.scalars(select(User)))
    people = People(users, principal.user.id)
    return [
        PersonRefOut(
            ref=people.ref_of[u.id],
            name=u.display_name,
            active=u.active and u.deleted_at is None,
        )
        for u in people.users.values()
    ]


class CodeIn(BaseModel):
    code: str = Field(min_length=4, max_length=20)


class PendingOut(BaseModel):
    client_name: str
    # Where the answer goes, e.g. claude.ai; shown so nobody confirms a stranger.
    redirect_host: str


async def _pending(request: Request, session: Any, user: User, code: str) -> Any:
    reason = await connector.connector_reason(session, user)
    if reason is not None:
        raise ApiError(status.HTTP_403_FORBIDDEN, reason)
    limiter = request.app.state.auth_rate_limiter
    if not limiter.allow(f"mcp-code:{user.id}"):
        raise ApiError(status.HTTP_429_TOO_MANY_REQUESTS, "too_many_attempts")
    pending = await connector.pending_by_code(session, code)
    if pending is None:
        raise ApiError(status.HTTP_404_NOT_FOUND, "code_unknown")
    return pending


@router.post("/connect/check")
async def check_code(
    body: CodeIn, principal: PrincipalDep, request: Request, session: SessionDep
) -> PendingOut:
    pending = await _pending(request, session, principal.user, body.code)
    client = await session.get(McpClient, pending.client_id)
    return PendingOut(
        client_name=connector.client_name(client.info if client else {}),
        redirect_host=connector.redirect_host(pending.params),
    )


class DecisionIn(CodeIn):
    allow: bool


@router.post("/connect/decide", status_code=status.HTTP_204_NO_CONTENT)
async def decide_code(
    body: DecisionIn, principal: PrincipalDep, request: Request, session: SessionDep
) -> None:
    pending = await _pending(request, session, principal.user, body.code)
    await connector.decide(session, pending, principal.user, body.allow)


class ConnectionOut(BaseModel):
    id: uuid.UUID
    client_name: str
    user_id: uuid.UUID
    user_name: str
    created_at: datetime
    last_used_at: datetime | None


@router.get("/connections")
async def get_connections(
    principal: PrincipalDep, session: SessionDep, everyone: bool = False
) -> list[ConnectionOut]:
    """Own connections; the farm manager may list everyone's."""
    query = (
        select(McpGrant, User)
        .join(User, User.id == McpGrant.user_id)
        .where(McpGrant.revoked_at.is_(None))
        .order_by(McpGrant.created_at.desc())
    )
    if not (everyone and principal.user.role == UserRole.admin):
        query = query.where(McpGrant.user_id == principal.user.id)
    rows = (await session.execute(query)).all()
    return [
        ConnectionOut(
            id=grant.id,
            client_name=grant.client_name,
            user_id=user.id,
            user_name=user.display_name,
            created_at=grant.created_at,
            last_used_at=grant.last_used_at,
        )
        for grant, user in rows
    ]


@router.delete("/connections/{grant_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_connection(
    grant_id: uuid.UUID, principal: PrincipalDep, session: SessionDep
) -> None:
    grant = await session.get(McpGrant, grant_id)
    own = grant is not None and grant.user_id == principal.user.id
    if grant is None or not (own or principal.user.role == UserRole.admin):
        raise ApiError(status.HTTP_404_NOT_FOUND, "not_found")
    await connector.revoke(session, grant)
