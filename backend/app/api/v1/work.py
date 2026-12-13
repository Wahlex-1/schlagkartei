"""Work types and machines for `admin` (docs/SPEC.md §4, ADR-030).

Master data, edited online only (CLAUDE.md rule 4); every device receives them by pull.
"""

import uuid
from datetime import date, datetime
from decimal import Decimal
from typing import Annotated, Any

from fastapi import APIRouter, status
from pydantic import AfterValidator, BaseModel, Field
from sqlalchemy import select

from app.auth.deps import AdminDep, SessionDep
from app.errors import ApiError
from app.models import Machine, MachineKind, WorkBranch, WorkCategory, WorkGroup, WorkType

router = APIRouter(prefix="/admin", tags=["work"])


def _names(value: dict[str, str]) -> dict[str, str]:
    """German is the reference language and always present (rule 5)."""
    cleaned = {lang: name.strip() for lang, name in value.items() if name.strip()}
    if not cleaned.get("de"):
        raise ValueError("German name required")
    if any(len(lang) != 2 or len(name) > 100 for lang, name in cleaned.items()):
        raise ValueError("invalid name")
    return cleaned


Names = Annotated[dict[str, str], AfterValidator(_names)]


class WorkTypeCreate(BaseModel):
    name_l10n: Names
    category: WorkCategory
    counts_area: bool = True
    # Null: own group "Eigene" and both branches (ADR-097).
    work_group: WorkGroup | None = None
    branch: WorkBranch | None = None


class WorkTypeUpdate(BaseModel):
    version: int
    name_l10n: Names | None = None
    category: WorkCategory | None = None
    counts_area: bool | None = None
    active: bool | None = None
    # Sent as null, these go back to "own group" and "both branches".
    work_group: WorkGroup | None = None
    branch: WorkBranch | None = None


class WorkTypeOut(BaseModel):
    id: uuid.UUID
    key: str | None
    name_l10n: dict[str, str]
    category: WorkCategory
    counts_area: bool
    work_group: WorkGroup | None
    branch: WorkBranch | None
    active: bool
    version: int
    updated_at: datetime


class MachineFields(BaseModel):
    kind: MachineKind | None = None
    hour_meter_start: Decimal | None = Field(default=None, ge=0, max_digits=8, decimal_places=1)
    purchase_date: date | None = None
    purchase_price: Decimal | None = Field(default=None, ge=0, max_digits=12, decimal_places=2)
    service_life_years: int | None = Field(default=None, ge=1, le=100)
    annual_hours: int | None = Field(default=None, ge=1, le=8760)
    # Machine rate (ADR-077); empty means the farm's defaults.
    residual_value: Decimal | None = Field(default=None, ge=0, max_digits=12, decimal_places=2)
    fuel_l_per_h: Decimal | None = Field(default=None, ge=0, max_digits=5, decimal_places=2)
    repair_per_h: Decimal | None = Field(default=None, ge=0, max_digits=7, decimal_places=2)
    housing_per_year: Decimal | None = Field(default=None, ge=0, max_digits=9, decimal_places=2)
    insurance_per_year: Decimal | None = Field(default=None, ge=0, max_digits=9, decimal_places=2)
    notes: str | None = Field(default=None, max_length=2000)


class MachineCreate(MachineFields):
    name: str = Field(min_length=1, max_length=100)


class MachineUpdate(MachineFields):
    version: int
    name: str | None = Field(default=None, min_length=1, max_length=100)
    active: bool | None = None


class MachineOut(BaseModel):
    id: uuid.UUID
    name: str
    kind: MachineKind | None
    hour_meter_start: Decimal | None
    purchase_date: date | None
    purchase_price: Decimal | None
    service_life_years: int | None
    annual_hours: int | None
    residual_value: Decimal | None
    fuel_l_per_h: Decimal | None
    repair_per_h: Decimal | None
    housing_per_year: Decimal | None
    insurance_per_year: Decimal | None
    notes: str | None
    active: bool
    version: int
    updated_at: datetime


async def _get(session: SessionDep, model: Any, row_id: uuid.UUID, version: int) -> Any:
    row = await session.get(model, row_id)
    if row is None:
        raise ApiError(status.HTTP_404_NOT_FOUND, "not_found")
    if row.version != version:
        raise ApiError(status.HTTP_409_CONFLICT, "version_conflict")
    return row


@router.get("/work-types")
async def list_work_types(_: AdminDep, session: SessionDep) -> list[WorkTypeOut]:
    """All work types, also deactivated ones, so they can be switched on again."""
    rows = await session.scalars(select(WorkType).order_by(WorkType.created_at))
    return [WorkTypeOut.model_validate(r, from_attributes=True) for r in rows]


@router.post("/work-types", status_code=status.HTTP_201_CREATED)
async def create_work_type(body: WorkTypeCreate, _: AdminDep, session: SessionDep) -> WorkTypeOut:
    row = WorkType(**body.model_dump())
    session.add(row)
    await session.commit()
    await session.refresh(row)
    return WorkTypeOut.model_validate(row, from_attributes=True)


@router.patch("/work-types/{row_id}")
async def update_work_type(
    row_id: uuid.UUID, body: WorkTypeUpdate, _: AdminDep, session: SessionDep
) -> WorkTypeOut:
    row = await _get(session, WorkType, row_id, body.version)
    nullable = {"work_group", "branch"} & body.model_fields_set
    changes = body.model_dump(exclude={"version", *nullable}, exclude_none=True)
    changes |= body.model_dump(include=nullable)
    for name, value in changes.items():
        setattr(row, name, value)
    await session.commit()
    await session.refresh(row)
    return WorkTypeOut.model_validate(row, from_attributes=True)


@router.get("/machines")
async def list_machines(_: AdminDep, session: SessionDep) -> list[MachineOut]:
    rows = await session.scalars(select(Machine).order_by(Machine.name))
    return [MachineOut.model_validate(r, from_attributes=True) for r in rows]


@router.post("/machines", status_code=status.HTTP_201_CREATED)
async def create_machine(body: MachineCreate, _: AdminDep, session: SessionDep) -> MachineOut:
    row = Machine(**body.model_dump())
    row.name = row.name.strip()
    session.add(row)
    await session.commit()
    await session.refresh(row)
    return MachineOut.model_validate(row, from_attributes=True)


@router.patch("/machines/{row_id}")
async def update_machine(
    row_id: uuid.UUID, body: MachineUpdate, _: AdminDep, session: SessionDep
) -> MachineOut:
    """Fields left out stay; optional fields are cleared with an explicit null."""
    row = await _get(session, Machine, row_id, body.version)
    for name in body.model_fields_set - {"version"}:
        value = getattr(body, name)
        if name in {"name", "active"} and value is None:
            continue
        setattr(row, name, value.strip() if name == "name" else value)
    await session.commit()
    await session.refresh(row)
    return MachineOut.model_validate(row, from_attributes=True)
