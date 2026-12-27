"""Spray plans of the time before tasks carried their products (ADR-026, ADR-124):
read only, for older apps."""

import uuid
from datetime import date, datetime
from typing import Any

from fastapi import APIRouter, status
from pydantic import BaseModel
from sqlalchemy import select

from app.auth.deps import AdminDep, SessionDep
from app.errors import ApiError
from app.models import SprayPlan, SprayPlanItem, SprayPlanStatus

router = APIRouter(prefix="/admin", tags=["spray-plans"])


class SprayPlanItemOut(BaseModel):
    id: uuid.UUID
    product_id: uuid.UUID
    dose_per_ha: float
    use_ids: list[str]
    position: int


class SprayPlanOut(BaseModel):
    id: uuid.UUID
    planned_date: date
    plot_ids: list[uuid.UUID]
    treated_share_pct: float
    water_l_per_ha: float
    tank_volume_l: float
    plot_crops: list[dict[str, Any]]
    bbch_stage: str | None
    notes: str | None
    status: SprayPlanStatus
    items: list[SprayPlanItemOut]
    active: bool
    version: int
    updated_at: datetime


def _out(plan: SprayPlan, items: list[SprayPlanItem]) -> SprayPlanOut:
    return SprayPlanOut.model_validate(
        {
            **{f: getattr(plan, f) for f in SprayPlanOut.model_fields if f != "items"},
            "items": [SprayPlanItemOut.model_validate(i, from_attributes=True) for i in items],
        }
    )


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


@router.post("/spray-plans")
@router.put("/spray-plans/{plan_id}")
@router.patch("/spray-plans/{plan_id}")
async def write_spray_plan(_: AdminDep) -> None:
    """Whatever an app from before ADR-124 sends: products belong to the task now."""
    raise ApiError(status.HTTP_410_GONE, "plans_replaced")
