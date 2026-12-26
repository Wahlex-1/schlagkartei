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
from app.models import (
    CostDefaults,
    CostRate,
    CostSubject,
    Machine,
    MachineHoursAdded,
    Product,
    ProductPrice,
    User,
    UserRole,
)
from app.reports.machine_rate import machine_costs
from app.reports.service import Rates, berlin_today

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


# --- defaults for the machine rate (ADR-077) ------------------------------------


class CostDefaultsFields(BaseModel):
    diesel_price: Decimal = Field(ge=0, max_digits=6, decimal_places=3)
    oil_share_pct: Decimal = Field(ge=0, le=100, max_digits=5, decimal_places=2)
    oil_price: Decimal = Field(ge=0, max_digits=6, decimal_places=2)
    interest_pct: Decimal = Field(ge=0, le=100, max_digits=5, decimal_places=2)
    housing_pct: Decimal = Field(ge=0, le=100, max_digits=5, decimal_places=2)
    insurance_pct: Decimal = Field(ge=0, le=100, max_digits=5, decimal_places=2)
    tractor_fuel_l_per_h: Decimal = Field(ge=0, max_digits=5, decimal_places=2)
    tractor_repair_per_h: Decimal = Field(ge=0, max_digits=7, decimal_places=2)


class CostDefaultsCreate(CostDefaultsFields):
    valid_from: date


class CostDefaultsUpdate(CostDefaultsFields):
    version: int


class CostDefaultsOut(CostDefaultsFields):
    id: uuid.UUID
    valid_from: date
    version: int


@router.get("/cost-defaults")
async def list_cost_defaults(_: AdminDep, session: SessionDep) -> list[CostDefaultsOut]:
    """All sets, oldest first; the last one valid today is the current one."""
    rows = await session.scalars(
        select(CostDefaults).where(CostDefaults.active).order_by(CostDefaults.valid_from)
    )
    return [CostDefaultsOut.model_validate(r, from_attributes=True) for r in rows]


@router.post("/cost-defaults", status_code=status.HTTP_201_CREATED)
async def create_cost_defaults(
    body: CostDefaultsCreate, _: AdminDep, session: SessionDep
) -> CostDefaultsOut:
    clash = await session.scalar(
        select(CostDefaults.id).where(
            CostDefaults.active, CostDefaults.valid_from == body.valid_from
        )
    )
    if clash is not None:
        raise ApiError(status.HTTP_409_CONFLICT, "rate_exists")
    row = CostDefaults(id=uuid7(), **body.model_dump())
    session.add(row)
    await session.commit()
    await session.refresh(row)
    return CostDefaultsOut.model_validate(row, from_attributes=True)


@router.patch("/cost-defaults/{row_id}")
async def update_cost_defaults(
    row_id: uuid.UUID, body: CostDefaultsUpdate, _: AdminDep, session: SessionDep
) -> CostDefaultsOut:
    row = await session.get(CostDefaults, row_id)
    if row is None:
        raise ApiError(status.HTTP_404_NOT_FOUND, "not_found")
    if row.version != body.version:
        raise ApiError(status.HTTP_409_CONFLICT, "version_conflict")
    for name, value in body.model_dump(exclude={"version"}).items():
        setattr(row, name, value)
    await session.commit()
    await session.refresh(row)
    return CostDefaultsOut.model_validate(row, from_attributes=True)


class MachineRateOut(BaseModel):
    """How a machine's rate comes about today, for the machine page (ADR-077)."""

    machine_id: uuid.UUID
    # A rate entered by hand goes first; then there is no split.
    entered_rate: Decimal | None
    depreciation: Decimal | None = None
    interest: Decimal | None = None
    housing: Decimal | None = None
    insurance: Decimal | None = None
    fixed_per_year: Decimal | None = None
    annual_hours: int | None = None
    repair_per_h: Decimal | None = None
    fuel_l_per_h: Decimal | None = None
    fuel_per_h: Decimal | None = None
    running_per_h: Decimal | None = None
    rate: Decimal | None = None


def _round(v: Decimal) -> Decimal:
    return round(v, 2)


@router.get("/machine-rates")
async def list_machine_rates(_: AdminDep, session: SessionDep) -> list[MachineRateOut]:
    today = berlin_today()
    machines = {m.id: m for m in await session.scalars(select(Machine))}
    rates = Rates(
        list(await session.scalars(select(CostRate).where(CostRate.active))),
        machines,
        list(await session.scalars(select(CostDefaults).where(CostDefaults.active))),
    )
    defaults = rates.defaults(today)
    result = []
    for m in machines.values():
        out = MachineRateOut(machine_id=m.id, entered_rate=rates.entered_machine(m.id, today))
        costs = None if defaults is None else machine_costs(m, defaults)
        if costs is not None:
            out = out.model_copy(
                update={
                    "depreciation": _round(costs.depreciation),
                    "interest": _round(costs.interest),
                    "housing": _round(costs.housing),
                    "insurance": _round(costs.insurance),
                    "fixed_per_year": _round(costs.fixed_per_year),
                    "annual_hours": costs.annual_hours,
                    "repair_per_h": _round(costs.repair_per_h),
                    "fuel_l_per_h": costs.fuel_l_per_h,
                    "fuel_per_h": _round(costs.fuel_per_h),
                    "running_per_h": _round(costs.running_per_h),
                    "rate": _round(costs.rate),
                }
            )
        result.append(out)
    return result


# --- machine hours added by hand (ADR-077) ---------------------------------------


class MachineHoursCreate(BaseModel):
    machine_id: uuid.UUID
    day: date
    hours: Decimal = Field(gt=0, max_digits=8, decimal_places=1)
    note: str | None = Field(default=None, max_length=500)


class MachineHoursUpdate(BaseModel):
    version: int
    active: bool


class MachineHoursOut(BaseModel):
    id: uuid.UUID
    machine_id: uuid.UUID
    day: date
    hours: Decimal
    note: str | None
    version: int


@router.get("/machine-hours")
async def list_machine_hours(
    _: AdminDep, session: SessionDep, machine_id: uuid.UUID | None = None
) -> list[MachineHoursOut]:
    query = select(MachineHoursAdded).where(MachineHoursAdded.active)
    if machine_id is not None:
        query = query.where(MachineHoursAdded.machine_id == machine_id)
    rows = await session.scalars(query.order_by(MachineHoursAdded.day))
    return [MachineHoursOut.model_validate(r, from_attributes=True) for r in rows]


@router.post("/machine-hours", status_code=status.HTTP_201_CREATED)
async def add_machine_hours(
    body: MachineHoursCreate, _: AdminDep, session: SessionDep
) -> MachineHoursOut:
    if await session.get(Machine, body.machine_id) is None:
        raise ApiError(status.HTTP_422_UNPROCESSABLE_ENTITY, "machine_unknown")
    note = (body.note or "").strip() or None
    row = MachineHoursAdded(id=uuid7(), **(body.model_dump() | {"note": note}))
    session.add(row)
    await session.commit()
    await session.refresh(row)
    return MachineHoursOut.model_validate(row, from_attributes=True)


@router.patch("/machine-hours/{row_id}")
async def update_machine_hours(
    row_id: uuid.UUID, body: MachineHoursUpdate, _: AdminDep, session: SessionDep
) -> MachineHoursOut:
    """Only removing (active false) or bringing back."""
    row = await session.get(MachineHoursAdded, row_id)
    if row is None:
        raise ApiError(status.HTTP_404_NOT_FOUND, "not_found")
    if row.version != body.version:
        raise ApiError(status.HTTP_409_CONFLICT, "version_conflict")
    row.active = body.active
    await session.commit()
    await session.refresh(row)
    return MachineHoursOut.model_validate(row, from_attributes=True)


# --- fixed prices of products (ADR-110) -------------------------------------------


class ProductPriceCreate(BaseModel):
    product_id: uuid.UUID
    price: Decimal = Field(ge=0, max_digits=10, decimal_places=4)
    valid_from: date


class ProductPriceUpdate(BaseModel):
    version: int
    price: Decimal | None = Field(default=None, ge=0, max_digits=10, decimal_places=4)
    valid_from: date | None = None
    active: bool | None = None


class ProductPriceOut(BaseModel):
    id: uuid.UUID
    product_id: uuid.UUID
    price: float
    valid_from: date
    version: int


def _price_out(row: ProductPrice) -> ProductPriceOut:
    return ProductPriceOut.model_validate(row, from_attributes=True)


async def _check_price_unique(session: SessionDep, row: ProductPrice) -> None:
    """One active price per product and day."""
    clash = await session.scalar(
        select(ProductPrice.id).where(
            ProductPrice.active,
            ProductPrice.id != row.id,
            ProductPrice.product_id == row.product_id,
            ProductPrice.valid_from == row.valid_from,
        )
    )
    if clash is not None:
        raise ApiError(status.HTTP_409_CONFLICT, "price_exists")


@router.get("/product-prices")
async def list_product_prices(
    _: AdminDep, session: SessionDep, product_id: uuid.UUID | None = None
) -> list[ProductPriceOut]:
    """Newest first."""
    query = select(ProductPrice).where(ProductPrice.active)
    if product_id is not None:
        query = query.where(ProductPrice.product_id == product_id)
    return [
        _price_out(r) for r in await session.scalars(query.order_by(ProductPrice.valid_from.desc()))
    ]


@router.post("/product-prices", status_code=status.HTTP_201_CREATED)
async def create_product_price(
    body: ProductPriceCreate, _: AdminDep, session: SessionDep
) -> ProductPriceOut:
    if await session.get(Product, body.product_id) is None:
        raise ApiError(status.HTTP_422_UNPROCESSABLE_ENTITY, "product_unknown")
    row = ProductPrice(id=uuid7(), **body.model_dump())
    await _check_price_unique(session, row)
    session.add(row)
    await session.commit()
    await session.refresh(row)
    return _price_out(row)


@router.patch("/product-prices/{row_id}")
async def update_product_price(
    row_id: uuid.UUID, body: ProductPriceUpdate, _: AdminDep, session: SessionDep
) -> ProductPriceOut:
    row = await session.get(ProductPrice, row_id)
    if row is None:
        raise ApiError(status.HTTP_404_NOT_FOUND, "not_found")
    if row.version != body.version:
        raise ApiError(status.HTTP_409_CONFLICT, "version_conflict")
    for name, value in body.model_dump(exclude={"version"}, exclude_none=True).items():
        setattr(row, name, value)
    if row.active:
        await _check_price_unique(session, row)
    await session.commit()
    await session.refresh(row)
    return _price_out(row)
