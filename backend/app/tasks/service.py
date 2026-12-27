"""Rules for tasks and task events (docs/SPEC.md §2, §4, ADR-032)."""

import uuid
from datetime import UTC, datetime
from typing import Any

from sqlalchemy import ColumnElement, Uuid, and_, any_, func, literal, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.auth.deps import Principal
from app.models import (
    FertiliserRecord,
    SprayApplication,
    SprayApplicationPlot,
    Task,
    TaskEvent,
    TaskEventKind,
    User,
    UserRole,
)

# Only admin closes or cancels a task; everything else may come from the field.
ADMIN_KINDS = frozenset({TaskEventKind.done, TaskEventKind.cancelled})
DONE_KINDS = frozenset({TaskEventKind.done, TaskEventKind.plot_done})


def may_work_on(user: User, task: Task) -> bool:
    """Admin and staff on every task, seasonal workers on tasks assigned to them."""
    return user.role != UserRole.seasonal or user.id in task.assigned_user_ids


def _assigned_to(principal: Principal) -> ColumnElement[bool]:
    return literal(principal.user.id, Uuid) == any_(Task.assigned_user_ids)


def assigned_tasks(principal: Principal) -> ColumnElement[bool] | None:
    """Tasks a person sees in the web client (§2): drafts are for `admin` alone
    (ADR-124), seasonal workers see those assigned to them."""
    if principal.user.role == UserRole.admin:
        return None
    if principal.user.role != UserRole.seasonal:
        return Task.released.is_(True)
    return and_(Task.released.is_(True), _assigned_to(principal))


# Tasks and their events go to every device: a filter on the assignment would
# leave an old copy on the device of someone taken off a task, and someone added
# later would never get the older events, because rows below the device's cursor
# are not pulled again. Neither holds costs or names; the app shows seasonal
# workers only their own tasks (ADR-032). Drafts go along for the same reason: one
# taken back to a draft has to disappear, so the app gets it and hides it (ADR-124).


async def is_reversed(session: AsyncSession, event_id: uuid.UUID) -> bool:
    found = await session.scalar(
        select(func.count()).where(TaskEvent.corrects_id == event_id, TaskEvent.is_reversal)
    )
    return bool(found)


async def check_event(session: AsyncSession, principal: Principal, payload: Any) -> str | None:
    """Rules that need the database; returns a rejection reason or None."""
    me = principal.user
    task = await session.get(Task, payload.task_id)
    if task is None:
        return "task_unknown"
    if task.needs_record and payload.kind in DONE_KINDS:
        # Its application or fertiliser records decide, see sync_record_task (ADR-112).
        return "record_decides"
    if payload.is_reversal:
        original = await session.get(TaskEvent, payload.corrects_id)
        if (
            original is None
            or original.is_reversal
            or (original.task_id, original.kind, original.plot_id)
            != (payload.task_id, payload.kind, payload.plot_id)
        ):
            return "reversal_mismatch"
        if me.role != UserRole.admin and original.created_by != me.id:
            return "reversal_forbidden"
        if await is_reversed(session, original.id):
            return "already_reversed"
        return None
    if payload.kind in ADMIN_KINDS:
        if me.role != UserRole.admin:
            return "forbidden"
    elif not may_work_on(me, task):
        return "task_forbidden"
    if payload.kind == TaskEventKind.plot_done and payload.plot_id not in task.plot_ids:
        return "plot_not_in_task"
    return None


async def _recorded_plots(session: AsyncSession, task_id: uuid.UUID) -> set[uuid.UUID]:
    """Plots with a valid application or fertiliser record of the task."""
    sprayed = (
        select(SprayApplicationPlot.plot_id)
        .join(SprayApplication, SprayApplication.id == SprayApplicationPlot.application_id)
        .where(
            SprayApplication.task_id == task_id,
            SprayApplication.is_reversal.is_(False),
            SprayApplication.id.not_in(
                select(SprayApplication.corrects_id).where(SprayApplication.is_reversal)
            ),
        )
    )
    fertilised = select(FertiliserRecord.plot_id).where(
        FertiliserRecord.task_id == task_id,
        FertiliserRecord.is_reversal.is_(False),
        FertiliserRecord.id.not_in(
            select(FertiliserRecord.corrects_id).where(FertiliserRecord.is_reversal)
        ),
    )
    return {*await session.scalars(sprayed), *await session.scalars(fertilised)}


async def sync_record_task(
    session: AsyncSession, principal: Principal, task_id: uuid.UUID, ts: datetime
) -> None:
    """Keeps the ticks of a task that needs records in step with them (ADR-112): a plot
    is ticked while a valid application or fertiliser record covers it, [ts] being the
    time of that record, and the tick is taken back with the last of them.

    Ticks rather than a rule on the devices, because not everyone sees the records:
    seasonal workers, staff in the browser, and apps from before this change.
    """
    task = await session.get(Task, task_id)
    if task is None or not task.needs_record:
        return
    reversed_ids = select(TaskEvent.corrects_id).where(TaskEvent.is_reversal)
    ticks = list(
        await session.scalars(
            select(TaskEvent).where(
                TaskEvent.task_id == task_id,
                TaskEvent.kind == TaskEventKind.plot_done,
                TaskEvent.is_reversal.is_(False),
                TaskEvent.id.not_in(reversed_ids),
            )
        )
    )
    recorded = await _recorded_plots(session, task_id)
    author = {"created_by": principal.user.id, "device_id": principal.device.id}
    for tick in ticks:
        if tick.plot_id not in recorded:
            session.add(
                TaskEvent(
                    task_id=task_id,
                    kind=TaskEventKind.plot_done,
                    plot_id=tick.plot_id,
                    ts=datetime.now(UTC),
                    is_reversal=True,
                    corrects_id=tick.id,
                    **author,
                )
            )
    for plot_id in sorted(recorded & set(task.plot_ids) - {t.plot_id for t in ticks}):
        session.add(
            TaskEvent(
                task_id=task_id, kind=TaskEventKind.plot_done, plot_id=plot_id, ts=ts, **author
            )
        )
    await session.flush()
