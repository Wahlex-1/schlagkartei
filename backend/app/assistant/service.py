"""Configuration, permission, monthly limit and the chat itself (ADR-095)."""

from dataclasses import dataclass
from datetime import UTC, datetime
from typing import Any

from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.assistant.people import People
from app.assistant.providers import (
    DEFAULT_MODEL,
    ProviderError,
    ProviderFactory,
    RunResult,
    Turn,
)
from app.assistant.secrets import decrypt_key
from app.assistant.tools import BERLIN, Proposal, ToolContext, call_tool, tools_for
from app.farm import Modules, load_farm_type
from app.models import AssistantConfig, AssistantProvider, AssistantUsage, User, UserRole

# Raise when the notice text changes; everyone confirms again.
CONSENT_VERSION = "1"
DEFAULT_LIMIT = 500
# Model calls per question, tool rounds included.
MAX_CALLS = 8
MAX_TURNS = 12
MAX_TEXT = 4000


async def load_config(session: AsyncSession) -> AssistantConfig | None:
    return await session.get(AssistantConfig, 1)


def new_config() -> AssistantConfig:
    return AssistantConfig(
        id=1,
        provider=AssistantProvider.anthropic,
        model=DEFAULT_MODEL[AssistantProvider.anthropic],
        allow_staff=True,
        allow_seasonal=False,
        monthly_limit=DEFAULT_LIMIT,
        mcp_enabled=False,
    )


def consented(config: AssistantConfig) -> bool:
    return config.consent_version == CONSENT_VERSION and config.consent_provider == config.provider


def month_start(now: datetime | None = None) -> datetime:
    local = (now or datetime.now(UTC)).astimezone(BERLIN)
    return local.replace(day=1, hour=0, minute=0, second=0, microsecond=0)


async def used_this_month(session: AsyncSession) -> int:
    count = await session.scalar(
        select(func.count()).select_from(AssistantUsage).where(AssistantUsage.at >= month_start())
    )
    return int(count or 0)


def may_use(config: AssistantConfig, user: User) -> bool:
    if user.role == UserRole.admin:
        return True
    if user.role == UserRole.staff:
        return config.allow_staff
    return config.allow_seasonal


@dataclass
class Availability:
    available: bool
    # module_off | not_configured | not_allowed | limit_reached | key_unreadable
    reason: str | None
    remaining: int | None


async def availability(
    session: AsyncSession, modules: Modules, user: User, jwt_secret: str
) -> tuple[Availability, AssistantConfig | None, str | None]:
    """Whether this person may ask now, and the decrypted key if so."""
    if not modules.assistant:
        return Availability(False, "module_off", None), None, None
    config = await load_config(session)
    if config is None or config.api_key_encrypted is None or not consented(config):
        return Availability(False, "not_configured", None), config, None
    if not may_use(config, user):
        return Availability(False, "not_allowed", None), config, None
    key = decrypt_key(config.api_key_encrypted, jwt_secret)
    if key is None:
        return Availability(False, "key_unreadable", None), config, None
    remaining = max(config.monthly_limit - await used_this_month(session), 0)
    if remaining == 0:
        return Availability(False, "limit_reached", 0), config, None
    return Availability(True, None, remaining), config, key


async def _system_prompt(session: AsyncSession, ctx: ToolContext, page: dict[str, Any]) -> str:
    farm_type, _ = await load_farm_type(session)
    kinds = []
    if farm_type is None or farm_type.vineyard:
        kinds.append("Weinbau")
    if farm_type is None or farm_type.arable:
        kinds.append("Ackerbau")
    today = datetime.now(BERLIN)
    role = {"admin": "Betriebsleitung", "staff": "fester Mitarbeiter", "seasonal": "Saisonkraft"}
    where = ""
    if page:
        where = (
            "\nDie Person schaut gerade auf: "
            + ", ".join(f"{k}={v}" for k, v in sorted(page.items()) if v)
            + ". Beziehe Fragen ohne genauen Bezug darauf."
        )
    return (
        "Du bist der KI-Assistent in der Schlagkartei eines Familienbetriebs "
        f"({' und '.join(kinds)}). Heute ist {today:%A, %d.%m.%Y} ({today:%Y-%m-%d}), "
        "Zeitzone Europe/Berlin.\n"
        f"Es fragt {ctx.people.ref(ctx.user.id)} ({role[ctx.role.value]}).\n"
        "Personen heißen hier 'Person N'; verwende genau diese Kürzel.\n"
        "Regeln:\n"
        "- Antworte kurz, sachlich und in der Sprache der Frage. Flächen in ha, Zeiten in h.\n"
        "- Zahlen nur aus den Werkzeugen; nichts erfinden. Fehlt etwas, sag es.\n"
        "- Du speicherst nie selbst. Für neue Einträge die propose_-Werkzeuge nutzen; die "
        "Person bestätigt den Vorschlag im normalen Formular.\n"
        "- Zu Pflanzenschutz und Düngung keine Empfehlungen zu Mitteln, Aufwandmengen oder "
        "Auflagen geben: dafür gelten Zulassung, Gebrauchsanleitung und Beratung.\n"
        "- Kosten, Pacht und Personaldaten stehen dir nicht zur Verfügung." + where
    )


@dataclass
class ChatAnswer:
    text: str
    proposals: list[Proposal]
    remaining: int


async def chat(
    session: AsyncSession,
    *,
    user: User,
    modules: Modules,
    config: AssistantConfig,
    api_key: str,
    factory: ProviderFactory,
    turns: list[Turn],
    page: dict[str, Any],
    remaining: int,
) -> ChatAnswer:
    users = list(await session.scalars(select(User)))
    people = People(users, user.id)
    ctx = ToolContext(session, user, modules, people, user.language or "de")
    tools = tools_for(ctx)
    hidden = [Turn(t.role, people.hide(t.text[:MAX_TEXT])) for t in turns[-MAX_TURNS:]]
    usage = AssistantUsage(
        at=datetime.now(UTC),
        user_id=user.id,
        provider=config.provider,
        model=config.model,
        input_tokens=0,
        output_tokens=0,
        calls=0,
    )
    provider = factory(config.provider, api_key, config.model)
    result: RunResult | None = None
    try:
        result = await provider.run(
            system=await _system_prompt(session, ctx, page),
            turns=hidden,
            tools=tools,
            call_tool=lambda name, args: call_tool(ctx, tools, name, args),
            max_calls=MAX_CALLS,
        )
    except ProviderError as exc:
        usage.error = exc.code
        raise
    finally:
        if result is not None:
            usage.input_tokens = result.input_tokens
            usage.output_tokens = result.output_tokens
            usage.calls = result.calls
        # The tools only read, so this commit writes nothing but the usage row.
        session.add(usage)
        await session.commit()
    return ChatAnswer(people.reveal(result.text), ctx.proposals, max(remaining - 1, 0))
