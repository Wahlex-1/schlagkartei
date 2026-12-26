"""Rules for recorded work of a crew (docs/SPEC.md §2, §4, ADR-031)."""

import uuid
from datetime import UTC
from typing import Any

from sqlalchemy import ColumnElement, Uuid, any_, func, literal, or_, select, text
from sqlalchemy.ext.asyncio import AsyncSession

from app.auth.deps import Principal
from app.models import (
    Machine,
    Plot,
    Task,
    TrackChunk,
    User,
    UserRole,
    WorkRecord,
    WorkSession,
    WorkSource,
    WorkType,
)
from app.models.base import SERVER_SEQ_LOCK_KEY
from app.tasks.service import may_work_on


def may_lead_crew(user: User) -> bool:
    """Admin and staff always; seasonal workers only with the permission."""
    return user.role != UserRole.seasonal or user.can_lead_crew


def sessions_visible(principal: Principal) -> ColumnElement[bool] | None:
    """Seasonal workers see entries they recorded or worked in (§2)."""
    if principal.user.role != UserRole.seasonal:
        return None
    me = principal.user.id
    return or_(WorkSession.created_by == me, literal(me, Uuid) == any_(WorkSession.crew_user_ids))


def records_visible(principal: Principal) -> ColumnElement[bool] | None:
    if principal.user.role != UserRole.seasonal:
        return None
    me = principal.user.id
    recorded = select(WorkSession.id).where(WorkSession.created_by == me)
    return or_(WorkRecord.user_id == me, WorkRecord.session_id.in_(recorded))


def users_visible(principal: Principal) -> ColumnElement[bool] | None:
    """Seasonal workers see themselves, crew leaders everyone they may pick."""
    if may_lead_crew(principal.user):
        return None
    return User.id == principal.user.id


async def resend_users(session: AsyncSession) -> None:
    """A new crew leader must pull all users again, although they did not change."""
    await session.execute(text("SELECT pg_advisory_xact_lock(:key)"), {"key": SERVER_SEQ_LOCK_KEY})
    session.info["server_seq_locked"] = True
    await session.execute(text("UPDATE users SET server_seq = nextval('server_seq')"))


def _record_key(r: Any) -> tuple[Any, ...]:
    return (
        r.user_id,
        r.plot_id,
        r.started_at,
        r.ended_at,
        r.worked_area_m2,
        r.worked_rows,
        r.worked_share_pct,
        r.field_time_s,
        r.transit_time_s,
    )


def _session_key(s: Any) -> tuple[Any, ...]:
    return (
        sorted(s.crew_user_ids),
        s.helpers,
        s.work_type_id,
        s.machine_id,
        s.implement_id,
        s.task_id,
        s.started_at,
        s.ended_at,
        s.source,
    )


async def _count(session: AsyncSession, model: Any, ids: set[uuid.UUID]) -> int:
    return int(await session.scalar(select(func.count()).where(model.id.in_(ids))) or 0)


async def is_reversed(session: AsyncSession, session_id: uuid.UUID) -> bool:
    found = await session.scalar(
        select(func.count()).where(WorkSession.corrects_id == session_id, WorkSession.is_reversal)
    )
    return bool(found)


async def check_session(session: AsyncSession, principal: Principal, payload: Any) -> str | None:
    """Rules that need the database; returns a rejection reason or None."""
    me = principal.user
    work_type = await session.get(WorkType, payload.work_type_id)
    if work_type is None:
        return "work_type_unknown"
    if work_type.counts_area and any(r.plot_id is None for r in payload.records):
        return "plot_required"
    machine_ids = {m for m in (payload.machine_id, payload.implement_id) if m is not None}
    if await _count(session, Machine, machine_ids) != len(machine_ids):
        return "machine_unknown"
    plot_ids = {r.plot_id for r in payload.records if r.plot_id is not None}
    if await _count(session, Plot, plot_ids) != len(plot_ids):
        return "plot_unknown"
    task = None if payload.task_id is None else await session.get(Task, payload.task_id)
    if payload.task_id is not None and task is None:
        return "task_unknown"
    crew = set(payload.crew_user_ids)
    users = list(await session.scalars(select(User).where(User.id.in_(crew))))
    if len(users) != len(crew):
        return "crew_unknown"
    if payload.is_reversal:
        original = await session.get(WorkSession, payload.corrects_id)
        if (
            original is None
            or original.is_reversal
            or _session_key(original) != _session_key(payload)
            or sorted(map(_record_key, original.records))
            != sorted(map(_record_key, payload.records))
        ):
            return "reversal_mismatch"
        if me.role != UserRole.admin and original.created_by != me.id:
            return "reversal_forbidden"
        if await is_reversed(session, original.id):
            return "already_reversed"
    else:
        if (crew != {me.id} or payload.helpers) and not may_lead_crew(me):
            return "crew_forbidden"
        if any(not u.active for u in users):
            return "crew_inactive"
        if task is not None and not may_work_on(me, task):
            return "task_forbidden"
    if await _count(session, WorkRecord, {r.id for r in payload.records}):
        return "invalid_id"
    return None


async def store_session(
    session: AsyncSession, principal: Principal, row_id: uuid.UUID, payload: Any
) -> None:
    fields = payload.model_dump(exclude={"records"})
    session.add(
        WorkSession(
            id=row_id, created_by=principal.user.id, device_id=principal.device.id, **fields
        )
    )
    await session.flush()
    for r in payload.records:
        session.add(
            WorkRecord(
                session_id=row_id,
                work_type_id=payload.work_type_id,
                machine_id=payload.machine_id,
                implement_id=payload.implement_id,
                task_id=payload.task_id,
                source=payload.source,
                **r.model_dump(),
            )
        )
    await session.flush()


async def check_track(session: AsyncSession, principal: Principal, payload: Any) -> str | None:
    """Points belong to an own GPS session and lie within it (ADR-035)."""
    work = await session.get(WorkSession, payload.session_id)
    if work is None or work.created_by != principal.user.id:
        return "session_unknown"
    if work.source != WorkSource.gps or work.is_reversal:
        return "session_not_gps"
    if payload.started_at < work.started_at or payload.ended_at > work.ended_at:
        return "outside_session"
    return None


async def store_track(
    session: AsyncSession, principal: Principal, row_id: uuid.UUID, payload: Any
) -> None:
    session.add(
        TrackChunk(
            id=row_id,
            created_by=principal.user.id,
            device_id=principal.device.id,
            session_id=payload.session_id,
            started_at=payload.started_at,
            ended_at=payload.ended_at,
            # Stored in UTC like every time (rule 7); fields the device did not
            # send stay out, so older chunks look the same.
            points=[
                {
                    **p.model_dump(mode="json", exclude_none=True),
                    "speed_mps": p.speed_mps,
                    "ts": p.ts.astimezone(UTC).isoformat(),
                }
                for p in payload.points
            ],
            study=payload.study,
        )
    )
    await session.flush()
