"""Recorded work for the web client (docs/SPEC.md §2, ADR-013, ADR-031).

Entries arrive via sync push, also from the web; devices read their local copy.
"""

import uuid
from datetime import datetime

from fastapi import APIRouter, Response
from pydantic import BaseModel
from sqlalchemy import select

from app.auth.deps import AdminDep, PrincipalDep, SessionDep
from app.json_sql import as_text, children, json_list, model_object, or_empty
from app.models import TrackChunk, User, WorkRecord, WorkSession, WorkSource
from app.tasks.erase import not_erased
from app.work.service import sessions_visible, users_visible

router = APIRouter(tags=["work-sessions"])


class WorkRecordOut(BaseModel):
    id: uuid.UUID
    user_id: uuid.UUID
    plot_id: uuid.UUID | None
    started_at: datetime
    ended_at: datetime
    field_time_s: int
    transit_time_s: int
    worked_area_m2: float | None
    worked_rows: int | None
    worked_share_pct: float | None


class WorkSessionOut(BaseModel):
    id: uuid.UUID
    crew_user_ids: list[uuid.UUID]
    helpers: int
    work_type_id: uuid.UUID
    machine_id: uuid.UUID | None
    implement_id: uuid.UUID | None
    task_id: uuid.UUID | None
    started_at: datetime
    ended_at: datetime
    source: WorkSource
    note: str | None
    is_reversal: bool
    corrects_id: uuid.UUID | None
    created_by: uuid.UUID
    created_at: datetime
    records: list[WorkRecordOut]


@router.get("/work-sessions", response_model=list[WorkSessionOut])
async def list_work_sessions(
    principal: PrincipalDep, session: SessionDep, since: datetime | None = None
) -> Response:
    """Entries the signed-in person may see, newest first (§2)."""
    records = children(WorkRecordOut, WorkRecord, WorkRecord.session_id)
    query = (
        select(as_text(model_object(WorkSessionOut, WorkSession, records=or_empty(records.c.rows))))
        .outerjoin(records, records.c.parent_id == WorkSession.id)
        .where(not_erased(WorkSession))
        .order_by(WorkSession.started_at.desc(), WorkSession.id)
    )
    condition = sessions_visible(principal)
    if condition is not None:
        query = query.where(condition)
    if since is not None:
        query = query.where(WorkSession.started_at >= since)
    return await json_list(session, query)


class PersonOut(BaseModel):
    id: uuid.UUID
    display_name: str
    role: str
    active: bool


@router.get("/work-sessions/people")
async def list_people(principal: PrincipalDep, session: SessionDep) -> list[PersonOut]:
    """People the signed-in person may enter as crew, with their names for display."""
    query = select(User).order_by(User.display_name)
    condition = users_visible(principal)
    if condition is not None:
        query = query.where(condition)
    return [PersonOut.model_validate(u, from_attributes=True) for u in await session.scalars(query)]


class TrackPointOut(BaseModel):
    ts: datetime
    lat: float
    lon: float
    accuracy_m: float
    speed_mps: float | None = None


@router.get("/admin/work-sessions/{session_id}/track")
async def get_track(session_id: uuid.UUID, _: AdminDep, session: SessionDep) -> list[TrackPointOut]:
    """Raw points of a GPS entry while they are kept (§12); admin only.

    A changed entry, or one booked to a task afterwards (ADR-106), is a new
    entry in place of the recorded one; its track stays with the original.
    """
    current: uuid.UUID | None = session_id
    for _step in range(50):
        if current is None:
            break
        chunks = list(
            await session.scalars(
                select(TrackChunk)
                .where(TrackChunk.session_id == current)
                .order_by(TrackChunk.started_at)
            )
        )
        if chunks:
            return [TrackPointOut.model_validate(p) for c in chunks for p in c.points]
        row = await session.get(WorkSession, current)
        current = None if row is None or row.is_reversal else row.corrects_id
    return []
