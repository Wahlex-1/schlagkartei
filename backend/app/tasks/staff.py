"""Tasks created on the devices of `staff` (ADR-126).

They come by push, so they can be created offline and stand before the work and records
that belong to them. For a week `admin` may erase them, see app/tasks/erase.py.
"""

import uuid
from datetime import UTC, datetime, timedelta
from typing import Any

from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.auth.deps import Principal
from app.errors import ApiError
from app.models import Plot, Task, User, UserRole, WorkType
from app.tasks.materials import check_materials, check_treatment, crops_of

PROVISIONAL_FOR = timedelta(days=7)


async def _count(session: AsyncSession, model: Any, ids: list[uuid.UUID]) -> int:
    return int(await session.scalar(select(func.count()).where(model.id.in_(ids))) or 0)


async def check_task(session: AsyncSession, _: Principal, payload: Any) -> str | None:
    """Rules that need the database; returns a rejection reason or None."""
    work_type = await session.get(WorkType, payload.work_type_id)
    if work_type is None:
        return "work_type_unknown"
    if await _count(session, Plot, payload.plot_ids) != len(payload.plot_ids):
        return "plot_unknown"
    if await _count(session, User, payload.assigned_user_ids) != len(payload.assigned_user_ids):
        return "crew_unknown"
    try:
        await check_materials(session, work_type, payload.materials)
        check_treatment(work_type, payload.treatment)
    except ApiError as exc:
        return exc.code
    return None


async def store_task(
    session: AsyncSession, principal: Principal, row_id: uuid.UUID, payload: Any
) -> None:
    work_type = await session.get(WorkType, payload.work_type_id)
    assert work_type is not None  # noqa: S101 - checked in check_task
    mine = principal.user.role == UserRole.admin
    session.add(
        Task(
            id=row_id,
            title=payload.title,
            work_type_id=payload.work_type_id,
            plot_ids=payload.plot_ids,
            due_date=payload.due_date,
            priority=payload.priority,
            assigned_user_ids=payload.assigned_user_ids,
            notes=payload.notes,
            materials=await check_materials(session, work_type, payload.materials),
            treatment=crops_of(check_treatment(work_type, payload.treatment), payload.plot_ids),
            created_by=principal.user.id,
            # From its arrival: `admin` cannot see it any earlier.
            provisional_until=None if mine else datetime.now(UTC) + PROVISIONAL_FOR,
        )
    )


def same_task(task: Task, payload: Any) -> bool:
    """A repeated push. What `admin` changed or erased since is no conflict: the device
    only did not hear that the task had arrived."""
    if task.version > 1:
        return True
    fields = (
        "title",
        "work_type_id",
        "plot_ids",
        "due_date",
        "priority",
        "assigned_user_ids",
        "notes",
    )
    if any(getattr(task, f) != getattr(payload, f) for f in fields):
        return False
    materials = [(m["product_id"], m["amount_per_ha"], m["use_ids"]) for m in task.materials]
    return materials == [
        (str(m.product_id), float(m.amount_per_ha), m.use_ids) for m in payload.materials
    ] and (task.treatment is None) == (payload.treatment is None)
