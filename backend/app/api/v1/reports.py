"""Key figures and costs for `admin` (docs/SPEC.md §9, ADR-034); online only."""

import uuid
from datetime import date
from decimal import Decimal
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
    # Part of the cost estimated for work only ticked off (ADR-080).
    estimated_cost: float
    hours_without_rate: float


class MachineOut(BaseModel):
    machine_id: uuid.UUID
    plot_id: uuid.UUID | None
    work_type_id: uuid.UUID
    time_s: int
    cost: float
    estimated_cost: float
    hours_without_rate: float


class MachineYearOut(BaseModel):
    """Planned against actual use of a machine in the period (ADR-077)."""

    machine_id: uuid.UUID
    recorded_hours: float
    added_hours: float
    added_cost: float
    added_hours_without_rate: float
    meter_hours: float | None
    planned_hours: float | None
    rate: float | None
    rate_entered: bool
    fixed_cost: float | None
    running_per_h: float | None
    charged: float
    actual_cost: float | None


def _money(v: Decimal | None) -> float | None:
    return None if v is None else float(round(v, 2))


class MaterialOut(BaseModel):
    plot_id: uuid.UUID
    product_id: uuid.UUID
    quantity: float
    cost: float
    quantity_without_price: float
    # kg of fertiliser left out because the density is missing (ADR-110).
    kg_not_converted: float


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
    machine_years: list[MachineYearOut]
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
    season: Annotated[int | None, Query(ge=2000, le=2100)] = None,
    include_transit: bool = True,
) -> ReportOut:
    """A period from/to (days in Europe/Berlin, inclusive) or a season."""
    if season is not None:
        first_day, last_day = season_bounds(season)
    if first_day is None or last_day is None or last_day < first_day:
        raise ApiError(status.HTTP_422_UNPROCESSABLE_ENTITY, "invalid_period")
    # Day boundaries are converted with time zones; the first and last
    # representable days would overflow (and no farm records work there).
    if first_day.year < 1900 or last_day.year > 2200:
        raise ApiError(status.HTTP_422_UNPROCESSABLE_ENTITY, "invalid_period")
    r = await build_report(
        session, first_day, last_day, include_transit=include_transit, estimate_ticked=True
    )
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
                estimated_cost=float(round(x.estimated_cost, 2)),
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
                estimated_cost=float(round(x.estimated_cost, 2)),
                hours_without_rate=float(round(x.hours_without_rate, 2)),
            )
            for x in r.machines
        ],
        machine_years=[
            MachineYearOut(
                machine_id=y.machine_id,
                recorded_hours=round(y.recorded_s / 3600, 2),
                added_hours=float(y.added_hours),
                added_cost=float(round(y.added_cost, 2)),
                added_hours_without_rate=float(y.added_hours_without_rate),
                meter_hours=None if y.meter_hours is None else float(y.meter_hours),
                planned_hours=None if y.planned_hours is None else float(round(y.planned_hours, 1)),
                rate=_money(y.rate),
                rate_entered=y.rate_entered,
                fixed_cost=_money(y.fixed_cost),
                running_per_h=_money(y.running_per_h),
                charged=float(round(y.charged, 2)),
                actual_cost=_money(y.actual_cost),
            )
            for y in r.machine_years
        ],
        material=[
            MaterialOut(
                plot_id=x.plot_id,
                product_id=x.product_id,
                quantity=float(round(x.quantity, 3)),
                cost=float(round(x.cost, 2)),
                quantity_without_price=float(round(x.quantity_without_price, 3)),
                kg_not_converted=float(round(x.kg_not_converted, 1)),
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
