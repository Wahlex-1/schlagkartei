"""Spray plans for `admin` (docs/SPEC.md §3 Phase 1, §8, ADR-026).

Edited online like master data (CLAUDE.md rule 4); devices receive plans and items
by pull and compute the tank mix themselves.
"""

import uuid
from datetime import UTC, date, datetime
from decimal import Decimal
from typing import Annotated

from fastapi import APIRouter, status
from pydantic import BaseModel, Field, field_validator
from sqlalchemy import func, select

from app.auth.deps import AdminDep, SessionDep
from app.errors import ApiError
from app.models import Plot, Product, SprayPlan, SprayPlanItem, SprayPlanStatus
from app.tasks.service import sync_plan_task

router = APIRouter(prefix="/admin", tags=["spray-plans"])

Positive = Annotated[Decimal, Field(gt=0, max_digits=7, decimal_places=1)]


class SprayPlanItemIn(BaseModel):
    product_id: uuid.UUID
    dose_per_ha: Annotated[Decimal, Field(gt=0, max_digits=10, decimal_places=4)]


class SprayPlanIn(BaseModel):
    planned_date: date
    plot_ids: list[uuid.UUID] = Field(min_length=1)
    treated_share_pct: Annotated[Decimal, Field(gt=0, le=100, decimal_places=2)] = Decimal(100)
    water_l_per_ha: Positive
    tank_volume_l: Positive
    notes: str | None = Field(default=None, max_length=5000)
    items: list[SprayPlanItemIn] = Field(min_length=1)

    @field_validator("plot_ids")
    @classmethod
    def _unique_plots(cls, v: list[uuid.UUID]) -> list[uuid.UUID]:
        if len(set(v)) != len(v):
            raise ValueError("plots must be unique")
        return v

    @field_validator("items")
    @classmethod
    def _unique_products(cls, v: list[SprayPlanItemIn]) -> list[SprayPlanItemIn]:
        if len({i.product_id for i in v}) != len(v):
            raise ValueError("products must be unique")
        return v


class SprayPlanUpdate(SprayPlanIn):
    version: int


class SprayPlanPatch(BaseModel):
    version: int
    status: SprayPlanStatus | None = None
    active: bool | None = None


class SprayPlanItemOut(BaseModel):
    id: uuid.UUID
    product_id: uuid.UUID
    dose_per_ha: float
    position: int


class SprayPlanOut(BaseModel):
    id: uuid.UUID
    planned_date: date
    plot_ids: list[uuid.UUID]
    treated_share_pct: float
    water_l_per_ha: float
    tank_volume_l: float
    notes: str | None
    status: SprayPlanStatus
    items: list[SprayPlanItemOut]
    active: bool
    version: int
    updated_at: datetime


async def _active_items(session: SessionDep, plan_id: uuid.UUID) -> list[SprayPlanItem]:
    return list(
        await session.scalars(
            select(SprayPlanItem)
            .where(SprayPlanItem.plan_id == plan_id, SprayPlanItem.active)
            .order_by(SprayPlanItem.position)
        )
    )


def _out(plan: SprayPlan, items: list[SprayPlanItem]) -> SprayPlanOut:
    return SprayPlanOut.model_validate(
        {
            **{f: getattr(plan, f) for f in SprayPlanOut.model_fields if f != "items"},
            "items": [SprayPlanItemOut.model_validate(i, from_attributes=True) for i in items],
        }
    )


async def _load_out(session: SessionDep, plan: SprayPlan) -> SprayPlanOut:
    await session.refresh(plan)
    return _out(plan, await _active_items(session, plan.id))


async def _check_refs(session: SessionDep, body: SprayPlanIn) -> None:
    plots = await session.scalar(
        select(func.count()).where(Plot.id.in_(body.plot_ids), Plot.active)
    )
    if plots != len(body.plot_ids):
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "plot_not_found")
    product_ids = [i.product_id for i in body.items]
    products = await session.scalar(
        select(func.count()).where(Product.id.in_(product_ids), Product.active)
    )
    if products != len(product_ids):
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "product_not_found")


def _set_fields(plan: SprayPlan, body: SprayPlanIn) -> None:
    for field in (
        "planned_date",
        "plot_ids",
        "treated_share_pct",
        "water_l_per_ha",
        "tank_volume_l",
        "notes",
    ):
        setattr(plan, field, getattr(body, field))


async def _get_plan(session: SessionDep, plan_id: uuid.UUID, version: int) -> SprayPlan:
    plan = await session.get(SprayPlan, plan_id)
    if plan is None:
        raise ApiError(status.HTTP_404_NOT_FOUND, "spray_plan_not_found")
    if plan.version != version:
        raise ApiError(status.HTTP_409_CONFLICT, "version_conflict")
    return plan


@router.get("/spray-plans")
async def list_spray_plans(_: AdminDep, session: SessionDep) -> list[SprayPlanOut]:
    plans = list(
        await session.scalars(
            select(SprayPlan).where(SprayPlan.active).order_by(SprayPlan.planned_date.desc())
        )
    )
    items: dict[uuid.UUID, list[SprayPlanItem]] = {p.id: [] for p in plans}
    for item in await session.scalars(
        select(SprayPlanItem)
        .where(SprayPlanItem.plan_id.in_(items), SprayPlanItem.active)
        .order_by(SprayPlanItem.position)
    ):
        items[item.plan_id].append(item)
    return [_out(p, items[p.id]) for p in plans]


@router.post("/spray-plans", status_code=status.HTTP_201_CREATED)
async def create_spray_plan(body: SprayPlanIn, _: AdminDep, session: SessionDep) -> SprayPlanOut:
    await _check_refs(session, body)
    plan = SprayPlan()
    _set_fields(plan, body)
    session.add(plan)
    await session.flush()
    for position, item in enumerate(body.items):
        session.add(
            SprayPlanItem(
                plan_id=plan.id,
                product_id=item.product_id,
                dose_per_ha=item.dose_per_ha,
                position=position,
            )
        )
    await sync_plan_task(session, plan)
    await session.commit()
    return await _load_out(session, plan)


@router.put("/spray-plans/{plan_id}")
async def update_spray_plan(
    plan_id: uuid.UUID, body: SprayPlanUpdate, _: AdminDep, session: SessionDep
) -> SprayPlanOut:
    plan = await _get_plan(session, plan_id, body.version)
    await _check_refs(session, body)
    _set_fields(plan, body)
    # Changed items alone must also give the plan a new version.
    plan.updated_at = datetime.now(UTC)

    existing = {
        i.product_id: i
        for i in await session.scalars(
            select(SprayPlanItem)
            .where(SprayPlanItem.plan_id == plan.id)
            .order_by(SprayPlanItem.active, SprayPlanItem.created_at)
        )
    }
    wanted = {i.product_id: (position, i) for position, i in enumerate(body.items)}
    for product_id, old in existing.items():
        if product_id not in wanted and old.active:
            old.active = False
    for product_id, (position, item) in wanted.items():
        row = existing.get(product_id)
        if row is None:
            session.add(
                SprayPlanItem(
                    plan_id=plan.id,
                    product_id=product_id,
                    dose_per_ha=item.dose_per_ha,
                    position=position,
                )
            )
            continue
        # Only touch rows that change, so unchanged items keep their version.
        if not row.active:
            row.active = True
        if row.dose_per_ha != item.dose_per_ha:
            row.dose_per_ha = item.dose_per_ha
        if row.position != position:
            row.position = position
    await sync_plan_task(session, plan)
    await session.commit()
    return await _load_out(session, plan)


@router.patch("/spray-plans/{plan_id}")
async def patch_spray_plan(
    plan_id: uuid.UUID, body: SprayPlanPatch, _: AdminDep, session: SessionDep
) -> SprayPlanOut:
    plan = await _get_plan(session, plan_id, body.version)
    if body.status is not None:
        plan.status = body.status
    if body.active is not None:
        plan.active = body.active
    await sync_plan_task(session, plan)
    await session.commit()
    return await _load_out(session, plan)
