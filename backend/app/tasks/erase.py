"""Erasing a provisional task with everything booked for it (ADR-126).

Work, applications and fertiliser records stay append-only (rule 2): each valid one is
reversed, so stock, costs and reports are as if it had never been. The task is emptied
and marked as erased; the devices then drop it together with those rows, and the lists
for the browser leave them out. Whatever a device sends later for the task is kept and
shown like any other work: nobody's hours get lost.
"""

import logging
import uuid
from datetime import UTC, datetime
from typing import Any

from fastapi import status
from sqlalchemy import ColumnElement, and_, delete, not_, or_, select, text
from sqlalchemy.ext.asyncio import AsyncSession

from app.auth.deps import Principal
from app.errors import ApiError
from app.ids import uuid7
from app.models import (
    FertiliserRecord,
    LiveTrack,
    SprayApplication,
    StockMovement,
    Task,
    WorkSession,
)
from app.models.base import SERVER_SEQ_LOCK_KEY
from app.sync.registry import (
    FertiliserRecordPayload,
    MovementPayload,
    SprayApplicationPayload,
    StockMovementPayload,
    WorkSessionPayload,
)
from app.sync.service import PushChange, PushStatus, apply_change

logger = logging.getLogger(__name__)


def may_be_erased(task: Task, now: datetime) -> bool:
    return (
        task.erased_at is None
        and task.provisional_until is not None
        and now < task.provisional_until
    )


def not_erased(model: Any) -> ColumnElement[bool]:
    """Leaves out what was reversed together with an erased task."""
    reversed_ids = select(model.corrects_id).where(model.is_reversal)
    erased = select(Task.id).where(Task.erased_at.is_not(None))
    return or_(
        model.task_id.is_(None),
        not_(and_(model.task_id.in_(erased), or_(model.is_reversal, model.id.in_(reversed_ids)))),
    )


def movement_not_erased() -> ColumnElement[bool]:
    """The same for the consumption those rows booked."""
    kept_applications = select(SprayApplication.id).where(not_erased(SprayApplication))
    kept_records = select(FertiliserRecord.id).where(not_erased(FertiliserRecord))
    return and_(
        or_(
            StockMovement.spray_application_id.is_(None),
            StockMovement.spray_application_id.in_(kept_applications),
        ),
        or_(
            StockMovement.fertiliser_record_id.is_(None),
            StockMovement.fertiliser_record_id.in_(kept_records),
        ),
    )


async def _valid(session: AsyncSession, model: Any, condition: ColumnElement[bool]) -> list[Any]:
    reversed_ids = select(model.corrects_id).where(model.is_reversal)
    return list(
        await session.scalars(
            select(model)
            .where(condition, model.is_reversal.is_(False), model.id.not_in(reversed_ids))
            .order_by(model.id)
        )
    )


async def _reverse(
    session: AsyncSession,
    principal: Principal,
    table: str,
    payload_type: type[MovementPayload],
    original: Any,
    **changes: Any,
) -> uuid.UUID:
    payload = payload_type.model_validate(original).model_dump(mode="json")
    for children in ("plots", "items", "records"):
        for child in payload.get(children, ()):
            child["id"] = str(uuid7())
    row_id = uuid7()
    payload |= {"corrects_id": str(original.id), "is_reversal": True, **changes}
    result = await apply_change(session, principal, PushChange(table, row_id, payload))
    if result.status != PushStatus.accepted:
        await session.rollback()
        raise ApiError(status.HTTP_409_CONFLICT, result.reason or "rejected")
    return row_id


async def erase_task(session: AsyncSession, principal: Principal, task_id: uuid.UUID) -> None:
    """Commits, or raises with nothing changed. A repeated request does nothing."""
    # As in a push: nothing may be booked for the task meanwhile (ADR-016).
    await session.execute(text("SELECT pg_advisory_xact_lock(:key)"), {"key": SERVER_SEQ_LOCK_KEY})
    session.info["server_seq_locked"] = True
    task = await session.get(Task, task_id, populate_existing=True)
    if task is None:
        raise ApiError(status.HTTP_404_NOT_FOUND, "task_not_found")
    if task.erased_at is not None:
        return
    now = datetime.now(UTC)
    if not may_be_erased(task, now):
        raise ApiError(status.HTTP_409_CONFLICT, "task_fixed")

    for application in await _valid(session, SprayApplication, SprayApplication.task_id == task_id):
        booked = await _valid(
            session, StockMovement, StockMovement.spray_application_id == application.id
        )
        reversal = await _reverse(
            session, principal, "spray_applications", SprayApplicationPayload, application
        )
        for m in booked:
            await _reverse(
                session,
                principal,
                "stock_movements",
                StockMovementPayload,
                m,
                quantity=str(-m.quantity),
                ts=now.isoformat(),
                spray_application_id=str(reversal),
            )
    # Their stock is put back by the server itself (ADR-110).
    for record in await _valid(session, FertiliserRecord, FertiliserRecord.task_id == task_id):
        await _reverse(session, principal, "fertiliser_records", FertiliserRecordPayload, record)
    for work in await _valid(session, WorkSession, WorkSession.task_id == task_id):
        await _reverse(session, principal, "work_sessions", WorkSessionPayload, work)
    await session.execute(delete(LiveTrack).where(LiveTrack.task_id == task_id))

    # Last, so its number is the highest: a device knows all the rows by then.
    task.title = None
    task.notes = None
    task.materials = []
    task.treatment = None
    task.assigned_user_ids = []
    task.active = False
    task.erased_at = now
    await session.commit()
    logger.info("task erased id=%s by=%s", task_id, principal.user.id)
