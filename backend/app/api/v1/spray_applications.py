"""Spray applications for the web client (docs/SPEC.md §8, ADR-013, ADR-028).

Applications arrive via sync push, also from the web; devices read their local copy.
"""

import uuid
from datetime import datetime

from fastapi import APIRouter
from pydantic import BaseModel
from sqlalchemy import select

from app.auth.deps import AdminDep, SessionDep
from app.models import SprayApplication, User
from app.spray.service import APPLICATOR_ROLES

router = APIRouter(prefix="/admin", tags=["spray-applications"])


class ApplicationPlotOut(BaseModel):
    id: uuid.UUID
    plot_id: uuid.UUID
    treated_area_m2: float
    crop_eppo_code: str


class ApplicationItemOut(BaseModel):
    id: uuid.UUID
    product_id: uuid.UUID
    dose_per_ha: float
    total_quantity: float
    product_name: str
    registration_number: str | None


class SprayApplicationOut(BaseModel):
    id: uuid.UUID
    plan_id: uuid.UUID | None
    applicator_user_id: uuid.UUID
    started_at: datetime
    ended_at: datetime | None
    bbch_stage: str
    water_l_per_ha: float | None
    target: str | None
    weather_note: str | None
    notes: str | None
    is_reversal: bool
    corrects_id: uuid.UUID | None
    created_by: uuid.UUID
    created_at: datetime
    plots: list[ApplicationPlotOut]
    items: list[ApplicationItemOut]


@router.get("/spray-applications")
async def list_spray_applications(
    _: AdminDep, session: SessionDep, since: datetime | None = None
) -> list[SprayApplicationOut]:
    query = select(SprayApplication).order_by(SprayApplication.started_at.desc())
    if since is not None:
        query = query.where(SprayApplication.started_at >= since)
    return [
        SprayApplicationOut.model_validate(a, from_attributes=True)
        for a in await session.scalars(query)
    ]


class UserNameOut(BaseModel):
    id: uuid.UUID
    display_name: str


@router.get("/applicators")
async def list_applicators(_: AdminDep, session: SessionDep) -> list[UserNameOut]:
    """People who may be entered as applicator (admin and staff)."""
    users = await session.scalars(
        select(User).where(User.role.in_(APPLICATOR_ROLES)).order_by(User.display_name)
    )
    return [UserNameOut.model_validate(u, from_attributes=True) for u in users]
