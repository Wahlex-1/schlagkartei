"""Tasks created as already done (ADR-112).

One request brings the task and what proves it: work for ordinary types, the plant
protection application with its stock bookings, or fertiliser records, both with work
only if the hours are known. Everything is stored in one transaction by the same checks
as a push from a device, or nothing is. Ids come from the client, so a repeated request
changes nothing and one with other content is a conflict (rule 3).
"""

import logging
import uuid
from datetime import UTC, date, datetime, timedelta
from typing import Annotated, Any

from fastapi import status
from pydantic import AfterValidator, BaseModel, Field, ValidationError
from sqlalchemy import select, text
from sqlalchemy.ext.asyncio import AsyncSession

from app.auth.deps import Principal
from app.errors import ApiError
from app.farm import load_modules
from app.ids import is_uuid7
from app.models import (
    FertiliserRecord,
    SprayApplication,
    StockMovementKind,
    SyncConflict,
    Task,
    TaskPriority,
    WorkSession,
    WorkSource,
    WorkType,
)
from app.models.base import SERVER_SEQ_LOCK_KEY
from app.reports.service import BERLIN, berlin_today
from app.sync.registry import (
    FertiliserRecordPayload,
    MovementPayload,
    SprayApplicationPayload,
    StockMovementPayload,
    WorkSessionPayload,
)
from app.sync.service import PushChange, PushStatus, apply_change
from app.tasks.materials import (
    MaterialsIn,
    check_materials,
    check_treatment,
    crops_of,
    same_materials,
)

logger = logging.getLogger(__name__)

APPLICATIONS = "spray_applications"
MOVEMENTS = "stock_movements"
RECORDS = "fertiliser_records"
SESSIONS = "work_sessions"
PAYLOADS: dict[str, type[MovementPayload]] = {
    APPLICATIONS: SprayApplicationPayload,
    MOVEMENTS: StockMovementPayload,
    RECORDS: FertiliserRecordPayload,
    SESSIONS: WorkSessionPayload,
}
# Clocks of phones are not exact.
CLOCK_TOLERANCE = timedelta(minutes=10)


def _unique(value: list[uuid.UUID]) -> list[uuid.UUID]:
    if len(set(value)) != len(value):
        raise ValueError("ids must be unique")
    return value


UniqueIds = Annotated[list[uuid.UUID], AfterValidator(_unique)]


class DoneChange(BaseModel):
    """A row as in a push."""

    table: str = Field(max_length=64)
    id: uuid.UUID
    payload: dict[str, Any]


class DoneTaskIn(MaterialsIn):
    id: uuid.UUID
    title: str | None = Field(default=None, max_length=200)
    work_type_id: uuid.UUID
    plot_ids: UniqueIds = Field(min_length=1, max_length=1000)
    done_on: date
    priority: TaskPriority = TaskPriority.normal
    assigned_user_ids: UniqueIds = Field(default_factory=list, max_length=100)
    notes: str | None = Field(default=None, max_length=5000)
    # In the order they are stored: an application before its stock bookings.
    changes: list[DoneChange] = Field(min_length=1, max_length=5000)


def refused(code: str) -> ApiError:
    return ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, code)


def _parse(body: DoneTaskIn) -> dict[str, list[tuple[uuid.UUID, Any]]]:
    rows: dict[str, list[tuple[uuid.UUID, Any]]] = {name: [] for name in PAYLOADS}
    for change in body.changes:
        model = PAYLOADS.get(change.table)
        if model is None:
            raise refused("unexpected_table")
        try:
            payload = model.model_validate(change.payload)
        except ValidationError as exc:
            fields = ",".join(".".join(map(str, e["loc"])) or "payload" for e in exc.errors())
            raise refused(f"invalid_payload:{fields}") from exc
        if payload.corrects_id is not None:
            raise refused("correction_not_allowed")
        rows[change.table].append((change.id, payload))
    if len({c.id for c in body.changes}) != len(body.changes):
        raise refused("ids_not_unique")
    return rows


def _check_work(body: DoneTaskIn, work: Any, now: datetime) -> None:
    """The whole of every plot of the task, on the day it was done."""
    if work.task_id != body.id or work.work_type_id != body.work_type_id:
        raise refused("task_mismatch")
    if work.source not in (WorkSource.manual, WorkSource.hours, WorkSource.check):
        raise refused("work_source")
    if {r.plot_id for r in work.records} != set(body.plot_ids):
        raise refused("plots_mismatch")
    if any(r.worked_rows is not None or r.worked_share_pct is not None for r in work.records):
        raise refused("plots_not_complete")
    if work.started_at.astimezone(BERLIN).date() != body.done_on:
        raise refused("day_mismatch")
    # Work without clock times stands at noon, also when it is still morning.
    if work.source == WorkSource.manual and work.ended_at > now + CLOCK_TOLERANCE:
        raise refused("in_future")


def _check_application(
    body: DoneTaskIn, row_id: uuid.UUID, application: Any, movements: list[Any], now: datetime
) -> None:
    if application.task_id != body.id or application.plan_id is not None:
        raise refused("task_mismatch")
    if {p.plot_id for p in application.plots} != set(body.plot_ids):
        raise refused("plots_mismatch")
    if application.started_at.astimezone(BERLIN).date() != body.done_on:
        raise refused("day_mismatch")
    if max(application.started_at, application.ended_at or application.started_at) > (
        now + CLOCK_TOLERANCE
    ):
        raise refused("in_future")
    # The consumption of every product, once.
    used = sorted((i.product_id, -i.total_quantity) for i in application.items)
    booked = sorted((m.product_id, m.quantity) for m in movements)
    if used != booked or any(
        m.spray_application_id != row_id or m.kind != StockMovementKind.consumption
        for m in movements
    ):
        raise refused("stock_mismatch")


def _check_records(body: DoneTaskIn, records: list[Any]) -> None:
    if any(r.task_id != body.id or r.plan_id is not None for r in records):
        raise refused("task_mismatch")
    if {r.plot_id for r in records} != set(body.plot_ids):
        raise refused("plots_mismatch")
    if any(r.applied_on != body.done_on for r in records):
        raise refused("day_mismatch")
    if len({(r.plot_id, r.product_id) for r in records}) != len(records):
        raise refused("fertiliser_twice")


async def _check(session: AsyncSession, body: DoneTaskIn) -> bool:
    """What belongs together; the rows themselves are checked as in a push. Returns
    whether the task needs its record."""
    if not is_uuid7(body.id):
        raise refused("invalid_id")
    now = datetime.now(UTC)
    if body.done_on > berlin_today():
        raise refused("in_future")
    rows = _parse(body)
    applications, movements, records, sessions = (
        rows[APPLICATIONS],
        rows[MOVEMENTS],
        rows[RECORDS],
        rows[SESSIONS],
    )
    work_type = await session.get(WorkType, body.work_type_id)
    if work_type is None:
        raise refused("work_type_not_found")
    if applications and (not work_type.is_plant_protection or len(applications) > 1):
        raise refused("application_unexpected")
    if movements and not applications:
        raise refused("stock_mismatch")
    if records and not work_type.is_fertilising:
        raise refused("record_unexpected")
    modules, _version = await load_modules(session)
    # The record is mandatory (§8, rule 8); without the module it is kept elsewhere.
    if work_type.is_plant_protection and modules.spray and not applications:
        raise refused("application_required")
    if work_type.is_fertilising and modules.fertilising and not records:
        raise refused("record_required")
    needs_record = bool(applications or records)
    if len(sessions) > 1 or (not sessions and not needs_record):
        raise refused("work_required")
    for _id, work in sessions:
        if needs_record and work.source == WorkSource.check:
            raise refused("work_source")  # nothing is known beyond the record
        _check_work(body, work, now)
    for row_id, application in applications:
        _check_application(body, row_id, application, [m for _id, m in movements], now)
    if records:
        _check_records(body, [r for _id, r in records])
    return needs_record


async def _values(
    session: AsyncSession, body: DoneTaskIn, needs_record: bool, task: Task | None
) -> dict[str, Any]:
    work_type = await session.get(WorkType, body.work_type_id)
    assert work_type is not None  # noqa: S101 - checked in _check
    known = [m["product_id"] for m in task.materials] if task is not None else []
    materials = await check_materials(session, work_type, body.materials, known)
    if task is not None and same_materials(task.materials, materials):
        # A repeated request, with the product renamed in between.
        materials = task.materials
    return {
        "title": (body.title or "").strip() or None,
        "work_type_id": body.work_type_id,
        "plot_ids": body.plot_ids,
        "due_date": body.done_on,
        "priority": body.priority,
        "assigned_user_ids": body.assigned_user_ids,
        "notes": (body.notes or "").strip() or None,
        "materials": materials,
        "treatment": crops_of(check_treatment(work_type, body.treatment), body.plot_ids),
        "needs_record": needs_record,
    }


async def _created_with(session: AsyncSession, task: Task) -> set[uuid.UUID]:
    """Rows stored in the transaction of the task: now() is the same for all of them."""
    ids: set[uuid.UUID] = set()
    for model in (WorkSession, SprayApplication, FertiliserRecord):
        ids |= set(
            await session.scalars(
                select(model.id).where(
                    model.task_id == task.id, model.created_at == task.created_at
                )
            )
        )
    return ids


async def _log_conflict(
    session: AsyncSession, body: DoneTaskIn, user_id: uuid.UUID, device_id: uuid.UUID
) -> None:
    logger.warning("done task conflict id=%s user=%s", body.id, user_id)
    session.add(
        SyncConflict(
            table_name="tasks",
            row_id=body.id,
            user_id=user_id,
            device_id=device_id,
            payload=body.model_dump(mode="json"),
        )
    )
    await session.commit()


async def create_done_task(
    session: AsyncSession, principal: Principal, body: DoneTaskIn
) -> tuple[Task, bool]:
    """The task and whether it is new; commits, or raises with nothing stored."""
    # As in a push: serialises the existence checks too (ADR-016).
    await session.execute(text("SELECT pg_advisory_xact_lock(:key)"), {"key": SERVER_SEQ_LOCK_KEY})
    session.info["server_seq_locked"] = True
    # A rollback expires the loaded objects.
    user_id, device_id = principal.user.id, principal.device.id

    needs_record = await _check(session, body)
    task = await session.get(Task, body.id)
    values = await _values(session, body, needs_record, task)
    is_new = task is None
    same = True
    if task is None:
        task = Task(id=body.id, created_by=user_id, **values)
        session.add(task)
        await session.flush()
    else:
        same = all(getattr(task, k) == v for k, v in values.items()) and await _created_with(
            session, task
        ) == {c.id for c in body.changes if c.table != MOVEMENTS}
    expected = PushStatus.accepted if is_new else PushStatus.duplicate
    for change in body.changes if same else ():
        result = await apply_change(
            session, principal, PushChange(change.table, change.id, change.payload)
        )
        if result.status == PushStatus.rejected:
            await session.rollback()
            raise refused(result.reason or "rejected")
        if result.status != expected:
            same = False
            break
    if not same:
        await session.rollback()
        await _log_conflict(session, body, user_id, device_id)
        raise ApiError(status.HTTP_409_CONFLICT, "done_task_differs")
    await session.commit()
    await session.refresh(task)
    return task, is_new
