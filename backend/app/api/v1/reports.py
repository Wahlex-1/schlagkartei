"""Key figures and costs for `admin` (docs/SPEC.md §9, ADR-034); online only."""

import uuid
from datetime import date
from typing import Annotated

from fastapi import APIRouter, Query, status
from pydantic import BaseModel

from app.auth.deps import AdminDep, SessionDep
from app.errors import ApiError
from app.plots.naming import plot_label
from app.reports.service import build_report, season_bounds

router = APIRouter(prefix="/admin", tags=["reports"])


class LabourOut(BaseModel):
    plot_id: uuid.UUID | None
    work_type_id: uuid.UUID
    field_time_s: int
    transit_time_s: int
    worked_area_m2: float
    cost: float
    hours_without_rate: float


class MachineOut(BaseModel):
    machine_id: uuid.UUID
    plot_id: uuid.UUID | None
    work_type_id: uuid.UUID
    time_s: int
    cost: float
    hours_without_rate: float


class MaterialOut(BaseModel):
    plot_id: uuid.UUID
    product_id: uuid.UUID
    quantity: float
    cost: float
    quantity_without_price: float


class PlotOut(BaseModel):
    id: uuid.UUID
    name: str
    variety_id: uuid.UUID | None
    area_m2: float


class ProductOut(BaseModel):
    name: str
    unit: str


class ReportOut(BaseModel):
    first_day: date
    last_day: date
    include_transit: bool
    labour: list[LabourOut]
    machines: list[MachineOut]
    material: list[MaterialOut]
    plots: list[PlotOut]
    varieties: dict[uuid.UUID, str]
    work_types: dict[uuid.UUID, dict[str, str]]
    machine_names: dict[uuid.UUID, str]
    products: dict[uuid.UUID, ProductOut]


@router.get("/reports")
async def get_report(
    principal: AdminDep,
    session: SessionDep,
    first_day: Annotated[date | None, Query(alias="from")] = None,
    last_day: Annotated[date | None, Query(alias="to")] = None,
    season: int | None = None,
    include_transit: bool = True,
) -> ReportOut:
    """A period from/to (days in Europe/Berlin, inclusive) or a season."""
    if season is not None:
        first_day, last_day = season_bounds(season)
    if first_day is None or last_day is None or last_day < first_day:
        raise ApiError(status.HTTP_422_UNPROCESSABLE_ENTITY, "invalid_period")
    r = await build_report(session, first_day, last_day, include_transit=include_transit)
    return ReportOut(
        first_day=r.first_day,
        last_day=r.last_day,
        include_transit=r.include_transit,
        labour=[
            LabourOut(
                plot_id=x.plot_id,
                work_type_id=x.work_type_id,
                field_time_s=x.field_time_s,
                transit_time_s=x.transit_time_s,
                worked_area_m2=float(round(x.worked_area_m2, 1)),
                cost=float(round(x.cost, 2)),
                hours_without_rate=float(round(x.hours_without_rate, 2)),
            )
            for x in r.labour
        ],
        machines=[
            MachineOut(
                machine_id=x.machine_id,
                plot_id=x.plot_id,
                work_type_id=x.work_type_id,
                time_s=x.time_s,
                cost=float(round(x.cost, 2)),
                hours_without_rate=float(round(x.hours_without_rate, 2)),
            )
            for x in r.machines
        ],
        material=[
            MaterialOut(
                plot_id=x.plot_id,
                product_id=x.product_id,
                quantity=float(round(x.quantity, 3)),
                cost=float(round(x.cost, 2)),
                quantity_without_price=float(round(x.quantity_without_price, 3)),
            )
            for x in r.material
        ],
        plots=[
            PlotOut(
                id=p.id,
                name=plot_label(p, principal.user),
                variety_id=p.variety_id,
                area_m2=float(p.area_m2_official or p.area_m2_calc),
            )
            for p in r.plots
        ],
        varieties=r.varieties,
        work_types=r.work_types,
        machine_names=r.machine_names,
        products={k: ProductOut(name=p.name, unit=p.unit.value) for k, p in r.products.items()},
    )
