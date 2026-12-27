"""Rules for spray applications (docs/SPEC.md §8, ADR-028)."""

import uuid
from typing import Any

from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.auth.deps import Principal
from app.models import (
    Machine,
    Plot,
    Product,
    ProductKind,
    SprayApplication,
    SprayApplicationItem,
    SprayApplicationPlot,
    SprayPlan,
    SprayPlanStatus,
    Task,
    User,
    UserRole,
)
from app.tasks.service import sync_record_task

APPLICATOR_ROLES = (UserRole.admin, UserRole.staff)


def _plot_key(p: Any) -> tuple[uuid.UUID, Any, str]:
    return (p.plot_id, p.treated_area_m2, p.crop_eppo_code)


def _item_key(i: Any) -> tuple[uuid.UUID, Any, Any]:
    return (i.product_id, i.dose_per_ha, i.total_quantity)


async def _count(session: AsyncSession, model: Any, ids: list[uuid.UUID]) -> int:
    return int(await session.scalar(select(func.count()).where(model.id.in_(ids))) or 0)


async def is_reversed(session: AsyncSession, application_id: uuid.UUID) -> bool:
    found = await session.scalar(
        select(func.count()).where(
            SprayApplication.corrects_id == application_id, SprayApplication.is_reversal
        )
    )
    return bool(found)


async def check_application(
    session: AsyncSession, principal: Principal, payload: Any
) -> str | None:
    """Rules that need the database; returns a rejection reason or None."""
    if principal.user.role != UserRole.admin and payload.applicator_user_id != principal.user.id:
        return "applicator_forbidden"
    applicator = await session.get(User, payload.applicator_user_id)
    if applicator is None or applicator.role not in APPLICATOR_ROLES:
        return "applicator_unknown"
    if payload.plan_id is not None and await session.get(SprayPlan, payload.plan_id) is None:
        return "plan_unknown"
    if payload.task_id is not None and await session.get(Task, payload.task_id) is None:
        return "task_unknown"
    machine_ids = list({m for m in (payload.machine_id, payload.implement_id) if m is not None})
    if await _count(session, Machine, machine_ids) != len(machine_ids):
        return "machine_unknown"
    plot_ids = [p.plot_id for p in payload.plots]
    if await _count(session, Plot, plot_ids) != len(plot_ids):
        return "plot_unknown"
    product_ids = [i.product_id for i in payload.items]
    products = list(await session.scalars(select(Product).where(Product.id.in_(product_ids))))
    if len(products) != len(product_ids):
        return "product_unknown"
    # Name and registration number are mandatory record fields (§8, rule 8).
    if any(p.kind == ProductKind.ppp and not p.registration_number for p in products):
        return "registration_number_missing"
    child_ids = [c.id for c in (*payload.plots, *payload.items)]
    taken = await _count(session, SprayApplicationPlot, child_ids) + await _count(
        session, SprayApplicationItem, child_ids
    )
    if taken:
        return "invalid_id"
    if payload.is_reversal:
        original = await session.get(SprayApplication, payload.corrects_id)
        if (
            original is None
            or original.is_reversal
            or original.plan_id != payload.plan_id
            # Apps from before ADR-112 do not know the task; the original does.
            or payload.task_id not in (None, original.task_id)
            or sorted(map(_plot_key, original.plots)) != sorted(map(_plot_key, payload.plots))
            or sorted(map(_item_key, original.items)) != sorted(map(_item_key, payload.items))
        ):
            return "reversal_mismatch"
        if await is_reversed(session, original.id):
            return "already_reversed"
    return None


async def store_application(
    session: AsyncSession, principal: Principal, row_id: uuid.UUID, payload: Any
) -> None:
    fields = payload.model_dump(exclude={"plots", "items"})
    session.add(
        SprayApplication(
            id=row_id, created_by=principal.user.id, device_id=principal.device.id, **fields
        )
    )
    await session.flush()
    for p in payload.plots:
        session.add(SprayApplicationPlot(application_id=row_id, **p.model_dump()))
    products = {
        p.id: p
        for p in await session.scalars(
            select(Product).where(Product.id.in_([i.product_id for i in payload.items]))
        )
    }
    for i in payload.items:
        # Existence is checked in check_application.
        product = products[i.product_id]
        session.add(
            SprayApplicationItem(
                application_id=row_id,
                product_name=product.name,
                registration_number=product.registration_number,
                **i.model_dump(),
            )
        )
    await session.flush()
    if payload.plan_id is not None:
        await update_plan_status(session, payload.plan_id)
    task_id = payload.task_id
    if payload.is_reversal:
        original = await session.get(SprayApplication, payload.corrects_id)
        task_id = original.task_id if original is not None else None
    if task_id is not None:
        await sync_record_task(session, principal, task_id, payload.started_at)


async def update_plan_status(session: AsyncSession, plan_id: uuid.UUID) -> None:
    """A plan is done once every plot has a valid application (ADR-028)."""
    plan = await session.get(SprayPlan, plan_id)
    if plan is None:
        return
    reversed_ids = select(SprayApplication.corrects_id).where(SprayApplication.is_reversal)
    covered = set(
        await session.scalars(
            select(SprayApplicationPlot.plot_id)
            .join(SprayApplication, SprayApplication.id == SprayApplicationPlot.application_id)
            .where(
                SprayApplication.plan_id == plan_id,
                SprayApplication.is_reversal.is_(False),
                SprayApplication.id.not_in(reversed_ids),
            )
        )
    )
    complete = set(plan.plot_ids) <= covered
    if complete and plan.status != SprayPlanStatus.done:
        plan.status = SprayPlanStatus.done
    elif not complete and plan.status == SprayPlanStatus.done:
        plan.status = SprayPlanStatus.released
    await session.flush()
