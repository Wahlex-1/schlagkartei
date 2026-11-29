"""Voluntary data donation for research, for `admin` in the web app (ADR-058)."""

import csv
import io
import json
import secrets
import uuid
from datetime import UTC, datetime
from typing import Any, Literal

from fastapi import APIRouter, BackgroundTasks, Request, status
from pydantic import BaseModel
from sqlalchemy import select

from app.auth.deps import AdminDep, SessionDep, SettingsDep
from app.errors import ApiError
from app.models import ResearchExport, User
from app.research import service
from app.research.client import InboxClient
from app.research.dataset import CONSENT_VERSION, build_dataset
from app.research.schedule import BERLIN, label, next_send, previous_quarter, quarter_of

router = APIRouter(prefix="/admin/research", tags=["research"])

SAMPLE_ROWS = 5


class ExportOut(BaseModel):
    quarter: str
    sent_at: datetime
    rows: dict[str, Any]


class ResearchOut(BaseModel):
    # False when this server has no research inbox configured.
    available: bool
    # Who does the research, as stated by the inbox; null while unreachable.
    researcher: dict[str, Any] | None
    consent_version: str
    status: Literal["joined", "declined", "withdrawn"] | None
    decided_at: datetime | None
    decided_by: str | None
    participant_id: uuid.UUID | None
    next_send: datetime | None
    last_attempt_at: datetime | None
    last_error: str | None
    delete_pending: bool
    exports: list[ExportOut]


class Decision(BaseModel):
    join: bool
    consent_version: str


def _inbox(request: Request, settings: SettingsDep) -> InboxClient | None:
    return service.inbox_for(settings, request.app.state.research_transport)


async def _out(session: SessionDep, inbox: InboxClient | None) -> ResearchOut:
    row = await service.load(session)
    exports = list(
        await session.scalars(select(ResearchExport).order_by(ResearchExport.sent_at.desc()))
    )
    decided_by = await session.get(User, row.decided_by) if row is not None else None
    joined = row is not None and row.status == "joined" and row.participant_id is not None
    return ResearchOut(
        available=inbox is not None,
        researcher=await service.researcher_info(inbox) if inbox else None,
        consent_version=CONSENT_VERSION,
        status=row.status.value if row else None,
        decided_at=row.decided_at if row else None,
        decided_by=decided_by.display_name if decided_by else None,
        participant_id=row.participant_id if row else None,
        next_send=(
            next_send(row.participant_id, datetime.now(UTC))
            if joined and row is not None and row.participant_id is not None
            else None
        ),
        last_attempt_at=row.last_attempt_at if row else None,
        last_error=row.last_error if row else None,
        delete_pending=row.delete_pending if row else False,
        exports=[ExportOut(quarter=e.quarter, sent_at=e.sent_at, rows=e.rows) for e in exports],
    )


@router.get("")
async def get_research(
    principal: AdminDep, session: SessionDep, settings: SettingsDep, request: Request
) -> ResearchOut:
    return await _out(session, _inbox(request, settings))


async def _delete_now(request: Request, inbox: InboxClient) -> None:
    async with request.app.state.sessionmaker() as session:
        await service.run_due(session, inbox)


@router.put("")
async def put_research(
    body: Decision,
    principal: AdminDep,
    session: SessionDep,
    settings: SettingsDep,
    request: Request,
    background: BackgroundTasks,
) -> ResearchOut:
    inbox = _inbox(request, settings)
    if inbox is None:
        raise ApiError(status.HTTP_409_CONFLICT, "research_unavailable")
    if body.join and body.consent_version != CONSENT_VERSION:
        raise ApiError(status.HTTP_409_CONFLICT, "consent_outdated")
    row = await service.decide(session, principal.user, body.join)
    if row.delete_pending:
        background.add_task(_delete_now, request, inbox)
    return await _out(session, inbox)


class PreviewOut(BaseModel):
    quarter: str
    meta: dict[str, Any]
    rows: dict[str, int]
    samples: dict[str, list[dict[str, str]]]


@router.get("/preview")
async def preview(principal: AdminDep, session: SessionDep) -> PreviewOut:
    """The dataset of the last finished quarter, as it would be sent."""
    row = await service.load(session)
    quarter = previous_quarter(quarter_of(datetime.now(BERLIN).date()))
    if row is not None and row.participant_id is not None and row.pseudonym_key is not None:
        participant_id, key = row.participant_id, row.pseudonym_key
    else:
        participant_id, key = uuid.UUID(int=0), secrets.token_urlsafe(32)
    dataset = await build_dataset(session, participant_id, key, quarter)
    samples = {
        name: list(csv.DictReader(io.StringIO(data.decode())))[:SAMPLE_ROWS]
        for name, data in dataset.files.items()
        if name.endswith(".csv")
    }
    return PreviewOut(
        quarter=label(quarter),
        meta=json.loads(dataset.files["meta.json"]),
        rows=dataset.rows,
        samples=samples,
    )
