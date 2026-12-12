"""Joining, withdrawing and the quarterly sending (ADR-058)."""

import asyncio
import logging
import secrets
import time
import uuid
from dataclasses import dataclass, field
from datetime import UTC, datetime
from typing import Any

import httpx
from fastapi import status
from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker

from app.config import Settings
from app.errors import ApiError
from app.farm import load_modules
from app.models import ResearchExport, ResearchParticipation, ResearchStatus, User, WorkSession
from app.research.client import InboxClient, InboxError
from app.research.dataset import CONSENT_VERSION, build_dataset
from app.research.schedule import (
    BERLIN,
    Quarter,
    is_due,
    label,
    previous_quarter,
    quarter_of,
    quarters_between,
)

logger = logging.getLogger(__name__)

ROW_ID = 1
DELETE = "delete"
FIRST_RUN_DELAY_S = 300
INTERVAL_S = 3600
INFO_TTL_S = 3600


async def load(session: AsyncSession) -> ResearchParticipation | None:
    return await session.get(ResearchParticipation, ROW_ID)


async def decide(
    session: AsyncSession, user: User, join: bool, now: datetime | None = None
) -> ResearchParticipation:
    now = now or datetime.now(UTC)
    row = await load(session)
    if join:
        if row is not None and row.status == ResearchStatus.joined:
            return row
        if row is not None and row.delete_pending:
            raise ApiError(status.HTTP_409_CONFLICT, "research_delete_pending")
        if row is None:
            row = ResearchParticipation(id=ROW_ID)
            session.add(row)
        row.status = ResearchStatus.joined
        row.participant_id = uuid.uuid4()
        row.secret = secrets.token_urlsafe(32)
        row.pseudonym_key = secrets.token_urlsafe(32)
        row.registered = False
        row.last_attempt_at = None
        row.last_error = None
    elif row is None:
        row = ResearchParticipation(id=ROW_ID, status=ResearchStatus.declined)
        session.add(row)
    elif row.status == ResearchStatus.joined:
        row.status = ResearchStatus.withdrawn
        row.delete_pending = True
        row.last_attempt_at = None
        row.last_error = None
    else:
        return row
    row.decided_at = now
    row.decided_by = user.id
    row.consent_version = CONSENT_VERSION
    await session.commit()
    return row


async def sent_quarters(session: AsyncSession, participant_id: uuid.UUID) -> set[str]:
    return set(
        await session.scalars(
            select(ResearchExport.quarter).where(ResearchExport.participant_id == participant_id)
        )
    )


async def pending_quarters(
    session: AsyncSession, row: ResearchParticipation, participant_id: uuid.UUID, now: datetime
) -> list[Quarter]:
    """Finished quarters since the first recorded work that were not sent yet."""
    first_work = await session.scalar(
        select(func.min(WorkSession.started_at)).where(WorkSession.is_reversal.is_(False))
    )
    starts = [row.decided_at] + ([first_work] if first_work else [])
    # The inbox takes nothing before 2000, e.g. from mistyped old entries.
    first = max(quarter_of(min(starts).astimezone(BERLIN).date()), (2000, 1))
    last = previous_quarter(quarter_of(now.astimezone(BERLIN).date()))
    sent = await sent_quarters(session, participant_id)
    return [q for q in quarters_between(first, last) if label(q) not in sent]


@dataclass
class RunResult:
    sent: list[str] = field(default_factory=list)
    deleted: bool = False
    error: str | None = None


async def run_due(
    session: AsyncSession,
    inbox: InboxClient,
    now: datetime | None = None,
    *,
    force: bool = False,
) -> RunResult:
    """Sends what is due, or asks the inbox to delete after a withdrawal."""
    now = now or datetime.now(UTC)
    result = RunResult()
    row = await load(session)
    if row is None or row.participant_id is None or row.secret is None:
        return result
    participant_id, secret = row.participant_id, row.secret
    # Switched off: nothing new is sent; a pending deletion still goes out (ADR-093).
    modules, _ = await load_modules(session)
    if not modules.research and not row.delete_pending:
        return result

    if row.delete_pending:
        row.last_attempt_at = now
        try:
            await inbox.delete(participant_id, secret)
        except InboxError as e:
            row.last_error = str(e)
            result.error = str(e)
        else:
            session.add(ResearchExport(
                participant_id=participant_id, quarter=DELETE, sent_at=now, rows={}
            ))  # fmt: skip
            row.participant_id = row.secret = row.pseudonym_key = None
            row.delete_pending = row.registered = False
            row.last_error = None
            result.deleted = True
        await session.commit()
        return result

    if row.status != ResearchStatus.joined or row.pseudonym_key is None:
        return result
    pending = await pending_quarters(session, row, participant_id, now)
    key = row.pseudonym_key
    if not pending or not (force or is_due(participant_id, now, row.last_attempt_at)):
        return result

    row.last_attempt_at = now
    try:
        if not row.registered:
            await inbox.register(participant_id, secret)
            row.registered = True
        for quarter in pending:
            dataset = await build_dataset(
                session, participant_id, key, quarter, now=now,
                consent_version=row.consent_version,
            )  # fmt: skip
            await inbox.upload(participant_id, secret, dataset.quarter, dataset.zip())
            session.add(ResearchExport(
                participant_id=participant_id, quarter=dataset.quarter, sent_at=now,
                rows=dataset.rows,
            ))  # fmt: skip
            result.sent.append(dataset.quarter)
        row.last_error = None
    except InboxError as e:
        row.last_error = str(e)
        result.error = str(e)
    await session.commit()
    return result


def inbox_for(settings: Settings, transport: httpx.AsyncBaseTransport | None) -> InboxClient | None:
    return InboxClient(settings.research_url, transport) if settings.research_url else None


_info_cache: dict[str, tuple[float, dict[str, Any]]] = {}


async def researcher_info(inbox: InboxClient) -> dict[str, Any] | None:
    """Who does the research, as the inbox states it; null while unreachable."""
    cached = _info_cache.get(inbox.base_url)
    if cached and time.monotonic() - cached[0] < INFO_TTL_S:
        return cached[1]
    try:
        info = await inbox.info()
    except (InboxError, ValueError):
        return None
    _info_cache[inbox.base_url] = (time.monotonic(), info)
    return info


async def run_loop(
    sessionmaker: async_sessionmaker[AsyncSession],
    inbox: InboxClient,
) -> None:
    await asyncio.sleep(FIRST_RUN_DELAY_S)
    while True:
        try:
            async with sessionmaker() as session:
                result = await run_due(session, inbox)
            if result.sent:
                logger.info("Forschungsdaten gesendet: %s", ", ".join(result.sent))
            if result.deleted:
                logger.info("Forschungsdaten beim Eingang gelöscht")
            if result.error:
                logger.warning("Forschungsdaten nicht gesendet: %s", result.error)
        except Exception:
            logger.exception("Senden der Forschungsdaten fehlgeschlagen")
        await asyncio.sleep(INTERVAL_S)
