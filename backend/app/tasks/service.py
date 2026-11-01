"""Rules for tasks and task events (docs/SPEC.md §2, §4, ADR-032)."""

import uuid
from typing import Any

from sqlalchemy import ColumnElement, Uuid, any_, func, literal, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.auth.deps import Principal
from app.models import (
    SprayPlan,
    SprayPlanStatus,
    Task,
    TaskEvent,
    TaskEventKind,
    User,
    UserRole,
    WorkType,
)

PLANT_PROTECTION = "plant_protection"
# Only admin closes or cancels a task; everything else may come from the field.
ADMIN_KINDS = frozenset({TaskEventKind.done, TaskEventKind.cancelled})


def may_work_on(user: User, task: Task) -> bool:
    """Admin and staff on every task, seasonal workers on tasks assigned to them."""
    return user.role != UserRole.seasonal or user.id in task.assigned_user_ids


def _assigned_to(principal: Principal) -> ColumnElement[bool]:
    return literal(principal.user.id, Uuid) == any_(Task.assigned_user_ids)


def assigned_tasks(principal: Principal) -> ColumnElement[bool] | None:
    """Tasks a seasonal worker sees in the web client (§2)."""
    if principal.user.role != UserRole.seasonal:
        return None
    return _assigned_to(principal)


# Tasks and their events go to every device: a filter on the assignment would
# leave an old copy on the device of someone taken off a task, and someone added
# later would never get the older events, because rows below the device's cursor
# are not pulled again. Neither holds costs or names; the app shows seasonal
# workers only their own tasks (ADR-032).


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


async def sync_plan_task(session: AsyncSession, plan: SprayPlan) -> None:
    """A released spray plan has a task "plant protection" for its plots (ADR-032).

    Unchanged fields are left alone, so the task only gets a new version when
    something changes.
    """
    task = await session.scalar(select(Task).where(Task.spray_plan_id == plan.id))
    wanted = plan.active and plan.status in (SprayPlanStatus.released, SprayPlanStatus.done)
    if task is None:
        if not wanted:
            return
        work_type = await session.scalar(select(WorkType).where(WorkType.key == PLANT_PROTECTION))
        if work_type is None:
            return
        session.add(
            Task(
                work_type_id=work_type.id,
                plot_ids=list(plan.plot_ids),
                due_date=plan.planned_date,
                spray_plan_id=plan.id,
                assigned_user_ids=[],
            )
        )
        await session.flush()
        return
    if task.active != wanted:
        task.active = wanted
    if wanted:
        if sorted(task.plot_ids) != sorted(plan.plot_ids):
            task.plot_ids = list(plan.plot_ids)
        if task.due_date != plan.planned_date:
            task.due_date = plan.planned_date
    await session.flush()
