"""Track lines of a task for everyone working on it (ADR-087).

While GPS work for a task runs, the device sends its points every few seconds
(`live_tracks`). Everyone who may work on the task sees these lines and the
saved GPS entries of the task on the work map, with the machine and the first
name, as long as the task is open. Closed tasks show no lines; `admin` still
sees each entry's track for the retention period (ADR-035).
"""

import uuid
from dataclasses import dataclass
from datetime import datetime, timedelta
from typing import Any

from sqlalchemy import and_, delete, exists, select
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import aliased

from app.models import (
    LiveTrack,
    Machine,
    MachineKind,
    Task,
    TaskEvent,
    TrackChunk,
    User,
    WorkSession,
    WorkSource,
)
from app.tasks.service import ADMIN_KINDS

# A live line without news for this long shows no position any more.
LIVE_STALE = timedelta(minutes=2)
# Live lines are only a bridge until the saved entry's chunks arrive.
LIVE_KEPT = timedelta(days=7)
# About 28 hours at one point every 5 s.
MAX_LIVE_POINTS = 20_000


async def task_closed(session: AsyncSession, task: Task) -> bool:
    """Done or cancelled by admin and not taken back, or no longer active."""
    if not task.active:
        return True
    reversal = aliased(TaskEvent)
    taken_back = exists().where(reversal.corrects_id == TaskEvent.id, reversal.is_reversal)
    closing = await session.scalar(
        select(TaskEvent.id)
        .where(
            TaskEvent.task_id == task.id,
            TaskEvent.kind.in_(ADMIN_KINDS),
            ~TaskEvent.is_reversal,
            ~taken_back,
        )
        .limit(1)
    )
    return closing is not None


def first_name(display_name: str) -> str:
    return display_name.split()[0] if display_name.strip() else display_name


@dataclass
class Line:
    key: str
    user_id: uuid.UUID
    name: str
    work_type_id: uuid.UUID
    machine_kind: MachineKind | None
    implement_kind: MachineKind | None
    live: bool
    paused: bool
    started_at: datetime
    points: list[dict[str, Any]]


async def _kinds(session: AsyncSession, ids: set[uuid.UUID]) -> dict[uuid.UUID, MachineKind | None]:
    if not ids:
        return {}
    rows = await session.execute(select(Machine.id, Machine.kind).where(Machine.id.in_(ids)))
    return {i: k for i, k in rows.tuples()}


async def task_lines(session: AsyncSession, task_id: uuid.UUID, now: datetime) -> list[Line]:
    """Saved GPS entries of the task and the live lines not yet saved, oldest first."""
    reversal = aliased(WorkSession)
    replacement = aliased(WorkSession)
    # Deleted entries (reversed with nothing in their place) are not shown (ADR-081).
    deleted = and_(
        exists().where(reversal.corrects_id == WorkSession.id, reversal.is_reversal),
        ~exists().where(replacement.corrects_id == WorkSession.id, ~replacement.is_reversal),
    )
    saved = list(
        await session.scalars(
            select(WorkSession)
            .where(
                WorkSession.task_id == task_id,
                WorkSession.source == WorkSource.gps,
                ~WorkSession.is_reversal,
                ~deleted,
            )
            .order_by(WorkSession.started_at)
        )
    )
    chunks: dict[uuid.UUID, list[dict[str, Any]]] = {}
    if saved:
        for c in await session.scalars(
            select(TrackChunk)
            .where(TrackChunk.session_id.in_([s.id for s in saved]))
            .order_by(TrackChunk.started_at)
        ):
            chunks.setdefault(c.session_id, []).extend(c.points)
    live = list(
        await session.scalars(
            select(LiveTrack)
            .where(
                LiveTrack.task_id == task_id,
                ~exists().where(TrackChunk.session_id == LiveTrack.id),
            )
            .order_by(LiveTrack.started_at)
        )
    )
    users = {s.created_by for s in saved if s.id in chunks} | {t.user_id for t in live}
    names = {
        u.id: first_name(u.display_name)
        for u in await session.scalars(select(User).where(User.id.in_(users)))
    }
    kinds = await _kinds(
        session,
        {m for s in saved for m in (s.machine_id, s.implement_id) if m}
        | {m for t in live for m in (t.machine_id, t.implement_id) if m},
    )
    lines = [
        Line(
            key=f"s:{s.id}",
            user_id=s.created_by,
            name=names.get(s.created_by, ""),
            work_type_id=s.work_type_id,
            machine_kind=kinds.get(s.machine_id) if s.machine_id else None,
            implement_kind=kinds.get(s.implement_id) if s.implement_id else None,
            live=False,
            paused=False,
            started_at=s.started_at,
            points=chunks[s.id],
        )
        for s in saved
        if s.id in chunks
    ]
    lines += [
        Line(
            key=f"l:{t.id}",
            user_id=t.user_id,
            name=names.get(t.user_id, ""),
            work_type_id=t.work_type_id,
            machine_kind=kinds.get(t.machine_id) if t.machine_id else None,
            implement_kind=kinds.get(t.implement_id) if t.implement_id else None,
            live=t.ended_at is None and now - t.updated_at < LIVE_STALE,
            paused=t.paused,
            started_at=t.started_at,
            points=t.points,
        )
        for t in live
        if t.points
    ]
    return sorted(lines, key=lambda line: line.started_at)


def new_points(
    stored: list[dict[str, Any]], incoming: list[dict[str, Any]]
) -> list[dict[str, Any]]:
    """Points after the last stored one; the device may send some again."""
    last = datetime.fromisoformat(stored[-1]["ts"]) if stored else None
    return [p for p in incoming if last is None or datetime.fromisoformat(p["ts"]) > last]


async def delete_old_live_tracks(session: AsyncSession, now: datetime) -> int:
    """Live lines whose entry was saved, and the forgotten ones after a week."""
    result = await session.execute(
        delete(LiveTrack).where(
            (LiveTrack.updated_at < now - LIVE_KEPT)
            | (
                exists().where(TrackChunk.session_id == LiveTrack.id)
                & (LiveTrack.updated_at < now - timedelta(hours=1))
            )
        )
    )
    await session.commit()
    return int(result.rowcount or 0)  # type: ignore[attr-defined]
