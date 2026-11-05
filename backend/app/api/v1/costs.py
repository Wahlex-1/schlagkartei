"""Hourly rates for `admin` (docs/SPEC.md §9, ADR-034); never sent to devices."""

import uuid
from datetime import date, datetime
from decimal import Decimal

from fastapi import APIRouter, status
from pydantic import BaseModel, Field, model_validator
from sqlalchemy import select

from app.auth.deps import AdminDep, SessionDep
from app.errors import ApiError
from app.ids import uuid7
from app.models import CostRate, CostSubject, Machine, User, UserRole

router = APIRouter(prefix="/admin", tags=["costs"])


class CostRateCreate(BaseModel):
    subject_type: CostSubject
    role: UserRole | None = None
    user_id: uuid.UUID | None = None
    machine_id: uuid.UUID | None = None
    rate_per_hour: Decimal = Field(ge=0, max_digits=8, decimal_places=2)
    valid_from: date

    @model_validator(mode="after")
    def _one_subject(self) -> "CostRateCreate":
        given = {
            CostSubject.role: self.role is not None,
            CostSubject.user: self.user_id is not None,
            CostSubject.machine: self.machine_id is not None,
        }
        # A helper rate has no subject of its own.
        if any(given[s] != (s == self.subject_type) for s in given):
            raise ValueError("exactly the subject of subject_type")
        return self


class CostRateUpdate(BaseModel):
    version: int
    rate_per_hour: Decimal | None = Field(default=None, ge=0, max_digits=8, decimal_places=2)
    valid_from: date | None = None
    active: bool | None = None


class CostRateOut(BaseModel):
    id: uuid.UUID
    subject_type: CostSubject
    role: UserRole | None
    user_id: uuid.UUID | None
    machine_id: uuid.UUID | None
    rate_per_hour: Decimal
    valid_from: date
    active: bool
    version: int
    updated_at: datetime


def _out(row: CostRate) -> CostRateOut:
    return CostRateOut.model_validate(row, from_attributes=True)


async def _check_unique(session: SessionDep, row: CostRate) -> None:
    """One active rate per subject and day."""
    clash = await session.scalar(
        select(CostRate.id).where(
            CostRate.active,
            CostRate.id != row.id,
            CostRate.subject_type == row.subject_type,
            CostRate.role.is_(None) if row.role is None else CostRate.role == row.role,
            CostRate.user_id.is_(None) if row.user_id is None else CostRate.user_id == row.user_id,
            CostRate.machine_id.is_(None)
            if row.machine_id is None
            else CostRate.machine_id == row.machine_id,
            CostRate.valid_from == row.valid_from,
        )
    )
    if clash is not None:
        raise ApiError(status.HTTP_409_CONFLICT, "rate_exists")


@router.get("/cost-rates")
async def list_cost_rates(_: AdminDep, session: SessionDep) -> list[CostRateOut]:
    rows = await session.scalars(
        select(CostRate).where(CostRate.active).order_by(CostRate.valid_from)
    )
    return [_out(r) for r in rows]


@router.post("/cost-rates", status_code=status.HTTP_201_CREATED)
async def create_cost_rate(body: CostRateCreate, _: AdminDep, session: SessionDep) -> CostRateOut:
    if body.user_id is not None and await session.get(User, body.user_id) is None:
        raise ApiError(status.HTTP_422_UNPROCESSABLE_ENTITY, "user_unknown")
    if body.machine_id is not None and await session.get(Machine, body.machine_id) is None:
        raise ApiError(status.HTTP_422_UNPROCESSABLE_ENTITY, "machine_unknown")
    row = CostRate(id=uuid7(), **body.model_dump())
    await _check_unique(session, row)
    session.add(row)
    await session.commit()
    await session.refresh(row)
    return _out(row)


@router.patch("/cost-rates/{row_id}")
async def update_cost_rate(
    row_id: uuid.UUID, body: CostRateUpdate, _: AdminDep, session: SessionDep
) -> CostRateOut:
    row = await session.get(CostRate, row_id)
    if row is None:
        raise ApiError(status.HTTP_404_NOT_FOUND, "not_found")
    if row.version != body.version:
        raise ApiError(status.HTTP_409_CONFLICT, "version_conflict")
    for name, value in body.model_dump(exclude={"version"}, exclude_none=True).items():
        setattr(row, name, value)
    if row.active:
        await _check_unique(session, row)
    await session.commit()
    await session.refresh(row)
    return _out(row)
