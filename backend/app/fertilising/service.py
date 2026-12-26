"""Records, plans and their task (ADR-091)."""

import uuid
from decimal import Decimal
from typing import Any

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.auth.deps import Principal
from app.fertilising.evaluation import valid_records
from app.models import (
    FertiliserPlan,
    FertiliserPlanStatus,
    FertiliserRecord,
    Plot,
    Product,
    ProductKind,
    Task,
    User,
    UserRole,
    WorkType,
)
from app.stock.service import (
    book_fertiliser,
    booked_consumption,
    noon,
    record_kg,
    stock_quantity,
)
from app.tasks.service import sync_record_task

RECORDER_ROLES = (UserRole.admin, UserRole.staff)
FERTILISING = "fertilising"
SAME_FIELDS = (
    "plot_id",
    "product_id",
    "applied_on",
    "season",
    "amount_kg_per_ha",
    "area_m2",
    "plan_id",
)


async def check_record(session: AsyncSession, principal: Principal, payload: Any) -> str | None:
    """Rules that need the database; returns a rejection reason or None."""
    if principal.user.role != UserRole.admin and payload.applicator_user_id != principal.user.id:
        return "applicator_forbidden"
    applicator = await session.get(User, payload.applicator_user_id)
    if applicator is None or applicator.role not in RECORDER_ROLES:
        return "applicator_unknown"
    if await session.get(Plot, payload.plot_id) is None:
        return "plot_unknown"
    product = await session.get(Product, payload.product_id)
    if product is None or product.kind != ProductKind.fertilizer:
        return "product_unknown"
    if payload.plan_id is not None and await session.get(FertiliserPlan, payload.plan_id) is None:
        return "plan_unknown"
    if payload.task_id is not None and await session.get(Task, payload.task_id) is None:
        return "task_unknown"
    if payload.corrects_id is not None:
        original = await session.get(FertiliserRecord, payload.corrects_id)
        if original is None or original.is_reversal:
            return "corrects_unknown"
        if payload.is_reversal:
            if any(getattr(original, f) != getattr(payload, f) for f in SAME_FIELDS):
                return "reversal_mismatch"
            if await is_reversed(session, original.id):
                return "already_reversed"
    return None


async def is_reversed(session: AsyncSession, record_id: uuid.UUID) -> bool:
    found = await session.scalar(
        select(FertiliserRecord.id).where(
            FertiliserRecord.corrects_id == record_id, FertiliserRecord.is_reversal
        )
    )
    return found is not None


def _content(product: Product) -> dict[str, Any]:
    """The copy kept with a record; missing content counts as 0 until filled in."""
    return {
        "product_name": product.name,
        "n_per_dt": product.n_per_dt or Decimal(0),
        "n_effect_pct": product.n_effect_pct if product.n_effect_pct is not None else Decimal(100),
        "p2o5_per_dt": product.p2o5_per_dt or Decimal(0),
        "k2o_per_dt": product.k2o_per_dt or Decimal(0),
    }


async def store_record(
    session: AsyncSession, principal: Principal, row_id: uuid.UUID, payload: Any
) -> None:
    product = await session.get(Product, payload.product_id)
    assert product is not None  # noqa: S101 - checked in check_record
    # A correction of a record from before the bookings (ADR-110) books nothing either.
    replaced = (
        await session.get(FertiliserRecord, payload.corrects_id)
        if payload.corrects_id is not None
        else None
    )
    books_stock = replaced.books_stock if replaced is not None else True
    if payload.is_reversal:
        assert replaced is not None  # noqa: S101
        content = {k: getattr(replaced, k) for k in _content(product)}
    else:
        content = _content(product)
    record = FertiliserRecord(
        id=row_id,
        created_by=principal.user.id,
        device_id=principal.device.id,
        books_stock=books_stock,
        **payload.model_dump(),
        **content,
    )
    session.add(record)
    await session.flush()
    await book_fertiliser(session, record, product)
    if payload.plan_id is not None:
        await update_plan_status(session, payload.plan_id)
    task_id = replaced.task_id if replaced is not None and payload.is_reversal else payload.task_id
    if task_id is not None:
        await sync_record_task(session, principal, task_id, noon(payload.applied_on))


async def update_plan_status(session: AsyncSession, plan_id: uuid.UUID) -> None:
    """A released plan is done once every plot has a record of it, and back otherwise."""
    plan = await session.get(FertiliserPlan, plan_id)
    if plan is None or plan.status == FertiliserPlanStatus.draft:
        return
    done = {
        x.plot_id
        for x in await valid_records(session, plot_ids=plan.plot_ids)
        if x.plan_id == plan.id
    }
    wanted = (
        FertiliserPlanStatus.done if set(plan.plot_ids) <= done else FertiliserPlanStatus.released
    )
    if plan.status != wanted:
        plan.status = wanted
        await session.flush()


async def sync_plan_task(session: AsyncSession, plan: FertiliserPlan) -> None:
    """A released fertiliser plan has a task "fertilising" for its plots."""
    task = await session.scalar(select(Task).where(Task.fertiliser_plan_id == plan.id))
    wanted = plan.active and plan.status in (
        FertiliserPlanStatus.released,
        FertiliserPlanStatus.done,
    )
    if task is None:
        if not wanted:
            return
        work_type = await session.scalar(select(WorkType).where(WorkType.key == FERTILISING))
        if work_type is None:
            return
        session.add(
            Task(
                work_type_id=work_type.id,
                plot_ids=list(plan.plot_ids),
                due_date=plan.planned_date,
                fertiliser_plan_id=plan.id,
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


async def _booking_differs(
    session: AsyncSession, record: FertiliserRecord, product: Product
) -> bool:
    """Whether the stock would be booked differently today, e.g. the density was
    entered after the record."""
    booked = await booked_consumption(session, record.id)
    wanted = stock_quantity(product, record_kg(record)) or Decimal(0)
    return wanted != (-booked.quantity if booked is not None else Decimal(0))


async def apply_content(
    session: AsyncSession, principal: Principal, product: Product, season: int | None
) -> int:
    """Rewrites the records of a fertiliser with its current content and density, as
    reversal plus new row each (rule 2); returns how many records changed. The stock
    follows; records from before the bookings (ADR-110) still book nothing."""
    content = _content(product)
    changed = 0
    query = select(FertiliserRecord).where(FertiliserRecord.product_id == product.id)
    if season is not None:
        query = query.where(FertiliserRecord.season == season)
    ids = {x.id for x in await session.scalars(query)}
    for record in await valid_records(session, season):
        if record.id not in ids:
            continue
        if all(getattr(record, k) == v for k, v in content.items()) and not (
            record.books_stock and await _booking_differs(session, record, product)
        ):
            continue
        fields = {f: getattr(record, f) for f in (*SAME_FIELDS, "task_id", "notes")}
        fields["applicator_user_id"] = record.applicator_user_id
        old = {k: getattr(record, k) for k in content}
        fields |= {"books_stock": record.books_stock, "corrects_id": record.id}
        for row in (
            FertiliserRecord(is_reversal=True, created_by=principal.user.id, **fields, **old),
            FertiliserRecord(created_by=principal.user.id, **fields, **content),
        ):
            session.add(row)
            await session.flush()
            await book_fertiliser(session, row, product)
        changed += 1
    await session.flush()
    return changed
