"""Key figures and costs for a period (docs/SPEC.md §9, ADR-034).

Everything is derived from the movement data on request, nothing is stored.
Reversed entries and their reversals are left out. Figures are summed per plot
and work type, never per person: the evaluation serves the cost accounting, not
the control of individual workers (§12).
"""

import uuid
from collections import defaultdict
from dataclasses import dataclass, field
from datetime import date, datetime, time, timedelta
from decimal import Decimal
from typing import Any
from zoneinfo import ZoneInfo

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from app.models import (
    CostRate,
    CostSubject,
    Machine,
    Plot,
    Product,
    SprayApplication,
    StockMovement,
    StockMovementKind,
    User,
    UserRole,
    Variety,
    WorkSession,
    WorkSource,
    WorkType,
)

BERLIN = ZoneInfo("Europe/Berlin")


def season_bounds(season: int) -> tuple[date, date]:
    """The season is named after its vintage: November of the year before to October."""
    return date(season - 1, 11, 1), date(season, 10, 31)


def _berlin_start(day: date) -> datetime:
    return datetime.combine(day, time(), tzinfo=BERLIN)


def _berlin_day(ts: datetime) -> date:
    return ts.astimezone(BERLIN).date()


class Rates:
    """Hourly rates valid on a day: a person's own before their role's (§9)."""

    def __init__(self, rows: list[CostRate], machines: dict[uuid.UUID, Machine]) -> None:
        self._rates: dict[tuple[CostSubject, Any], list[tuple[date, Decimal]]] = defaultdict(list)
        for r in rows:
            subject = {
                CostSubject.role: r.role,
                CostSubject.user: r.user_id,
                CostSubject.machine: r.machine_id,
                CostSubject.helper: None,
            }[r.subject_type]
            self._rates[(r.subject_type, subject)].append((r.valid_from, r.rate_per_hour))
        for v in self._rates.values():
            v.sort()
        self._machines = machines

    def _on(self, key: tuple[CostSubject, Any], day: date) -> Decimal | None:
        valid = [rate for start, rate in self._rates.get(key, ()) if start <= day]
        return valid[-1] if valid else None

    def person(self, user_id: uuid.UUID, role: UserRole | None, day: date) -> Decimal | None:
        own = self._on((CostSubject.user, user_id), day)
        return own if own is not None or role is None else self._on((CostSubject.role, role), day)

    def helper(self, day: date) -> Decimal | None:
        return self._on((CostSubject.helper, None), day)

    def machine(self, machine_id: uuid.UUID, day: date) -> Decimal | None:
        """Entered rate, else depreciation: price / service life / hours per year."""
        rate = self._on((CostSubject.machine, machine_id), day)
        if rate is not None:
            return rate
        m = self._machines.get(machine_id)
        if m is None or not (m.purchase_price and m.service_life_years and m.annual_hours):
            return None
        return m.purchase_price / m.service_life_years / m.annual_hours


class AveragePrices:
    """Moving average price per product over the stock movements (§9)."""

    def __init__(self, movements: list[StockMovement]) -> None:
        self._history: dict[uuid.UUID, list[tuple[datetime, Decimal | None]]] = defaultdict(list)
        state: dict[uuid.UUID, tuple[Decimal, Decimal | None]] = {}
        for m in sorted(movements, key=lambda m: (m.ts, m.created_at)):
            stock, avg = state.get(m.product_id, (Decimal(0), None))
            if m.kind == StockMovementKind.purchase and m.unit_price is not None:
                value = (stock * avg if avg is not None and stock > 0 else Decimal(0)) + (
                    m.quantity * m.unit_price
                )
                stock += m.quantity
                avg = value / stock if stock > 0 else m.unit_price
            else:
                stock += m.quantity
            state[m.product_id] = (stock, avg)
            self._history[m.product_id].append((m.ts, avg))

    def at(self, product_id: uuid.UUID, ts: datetime) -> Decimal | None:
        price = None
        for when, avg in self._history.get(product_id, ()):
            if when > ts:
                break
            price = avg
        if price is None:
            # Bought only later: the first known price is the best estimate.
            price = next((avg for _, avg in self._history.get(product_id, ()) if avg), None)
        return price


@dataclass
class LabourLine:
    plot_id: uuid.UUID | None
    work_type_id: uuid.UUID
    field_time_s: int = 0
    transit_time_s: int = 0
    # Counted once per entry, not per person of the crew.
    worked_area_m2: Decimal = Decimal(0)
    cost: Decimal = Decimal(0)
    hours_without_rate: Decimal = Decimal(0)


@dataclass
class MachineLine:
    machine_id: uuid.UUID
    plot_id: uuid.UUID | None
    work_type_id: uuid.UUID
    time_s: int = 0
    cost: Decimal = Decimal(0)
    hours_without_rate: Decimal = Decimal(0)


@dataclass
class MaterialLine:
    plot_id: uuid.UUID
    product_id: uuid.UUID
    quantity: Decimal = Decimal(0)
    cost: Decimal = Decimal(0)
    quantity_without_price: Decimal = Decimal(0)


@dataclass
class Report:
    first_day: date
    last_day: date
    include_transit: bool
    labour: list[LabourLine] = field(default_factory=list)
    machines: list[MachineLine] = field(default_factory=list)
    material: list[MaterialLine] = field(default_factory=list)
    plots: list[Plot] = field(default_factory=list)
    varieties: dict[uuid.UUID, str] = field(default_factory=dict)
    work_types: dict[uuid.UUID, dict[str, str]] = field(default_factory=dict)
    machine_names: dict[uuid.UUID, str] = field(default_factory=dict)
    products: dict[uuid.UUID, Product] = field(default_factory=dict)


HOUR = Decimal(3600)


async def build_report(
    session: AsyncSession, first_day: date, last_day: date, *, include_transit: bool
) -> Report:
    start, end = _berlin_start(first_day), _berlin_start(last_day + timedelta(days=1))
    report = Report(first_day, last_day, include_transit)
    machines = {m.id: m for m in await session.scalars(select(Machine))}
    rates = Rates(list(await session.scalars(select(CostRate).where(CostRate.active))), machines)
    roles = {u.id: u.role for u in await session.scalars(select(User))}
    work_types = {t.id: t for t in await session.scalars(select(WorkType))}

    reversed_sessions = select(WorkSession.corrects_id).where(WorkSession.is_reversal)
    sessions = await session.scalars(
        select(WorkSession)
        .where(
            WorkSession.started_at >= start,
            WorkSession.started_at < end,
            WorkSession.is_reversal.is_(False),
            WorkSession.id.not_in(reversed_sessions),
            # Ticked off without times: no hours, costs or area (ADR-047).
            WorkSession.source != WorkSource.check,
        )
        .options(selectinload(WorkSession.records))
    )
    plot_area = {
        p.id: p.area_m2_official if p.area_m2_official is not None else p.area_m2_calc
        for p in await session.scalars(select(Plot))
    }
    # Area booked so far per pass over a plot: within a task, else per work type and day.
    booked: dict[tuple[Any, ...], Decimal] = defaultdict(Decimal)
    labour: dict[tuple[uuid.UUID | None, uuid.UUID], LabourLine] = {}
    machine_lines: dict[tuple[uuid.UUID, uuid.UUID | None, uuid.UUID], MachineLine] = {}
    for s in sessions:
        counts_area = work_types[s.work_type_id].counts_area
        # Every person of the crew has the same plots and times (ADR-031): area
        # and machine time come from one of them.
        first = min(s.crew_user_ids)
        for r in s.records:
            seconds = r.field_time_s + (r.transit_time_s if include_transit else 0)
            hours = Decimal(seconds) / HOUR
            day = _berlin_day(r.started_at)
            line = labour.setdefault(
                (r.plot_id, s.work_type_id), LabourLine(r.plot_id, s.work_type_id)
            )
            line.field_time_s += r.field_time_s
            line.transit_time_s += r.transit_time_s
            rate = rates.person(r.user_id, roles.get(r.user_id), day)
            if rate is None:
                line.hours_without_rate += hours
            else:
                line.cost += hours * rate
            if r.user_id != first:
                continue
            if s.helpers:
                # Helpers without a name: the same time as the crew, each (ADR-049).
                line.field_time_s += s.helpers * r.field_time_s
                line.transit_time_s += s.helpers * r.transit_time_s
                helper_rate = rates.helper(day)
                if helper_rate is None:
                    line.hours_without_rate += s.helpers * hours
                else:
                    line.cost += s.helpers * hours * helper_rate
            if counts_area and r.worked_area_m2 is not None:
                # Two crews in one plot, or a plot over several days, each booking the
                # whole plot: one pass counts the plot area at most once (ADR-055).
                key = (
                    ("task", s.task_id, r.plot_id)
                    if s.task_id is not None
                    else ("day", s.work_type_id, r.plot_id, day)
                )
                limit = plot_area.get(r.plot_id) if r.plot_id is not None else None
                area = r.worked_area_m2
                if limit is not None:
                    area = max(Decimal(0), min(area, limit - booked[key]))
                booked[key] += area
                line.worked_area_m2 += area
            for machine_id in (s.machine_id, s.implement_id):
                if machine_id is None:
                    continue
                m = machine_lines.setdefault(
                    (machine_id, r.plot_id, s.work_type_id),
                    MachineLine(machine_id, r.plot_id, s.work_type_id),
                )
                m.time_s += seconds
                machine_rate = rates.machine(machine_id, day)
                if machine_rate is None:
                    m.hours_without_rate += hours
                else:
                    m.cost += hours * machine_rate

    reversed_applications = select(SprayApplication.corrects_id).where(SprayApplication.is_reversal)
    applications = list(
        await session.scalars(
            select(SprayApplication)
            .where(
                SprayApplication.started_at >= start,
                SprayApplication.started_at < end,
                SprayApplication.is_reversal.is_(False),
                SprayApplication.id.not_in(reversed_applications),
            )
            .options(selectinload(SprayApplication.plots), selectinload(SprayApplication.items))
        )
    )
    prices = AveragePrices(list(await session.scalars(select(StockMovement))))
    material: dict[tuple[uuid.UUID, uuid.UUID], MaterialLine] = {}
    for a in applications:
        total_area = sum((p.treated_area_m2 for p in a.plots), Decimal(0))
        if total_area <= 0:
            continue
        for item in a.items:
            price = prices.at(item.product_id, a.started_at)
            for p in a.plots:
                # The total quantity of the application, split by treated area.
                quantity = item.total_quantity * p.treated_area_m2 / total_area
                used = material.setdefault(
                    (p.plot_id, item.product_id), MaterialLine(p.plot_id, item.product_id)
                )
                used.quantity += quantity
                if price is None:
                    used.quantity_without_price += quantity
                else:
                    used.cost += quantity * price

    report.labour = list(labour.values())
    report.machines = list(machine_lines.values())
    report.material = list(material.values())
    used_plots = {x.plot_id for x in report.labour} | {x.plot_id for x in report.material}
    report.plots = [
        p
        for p in await session.scalars(select(Plot).order_by(Plot.name))
        if p.id in used_plots or (p.active and p.valid_to is None)
    ]
    report.varieties = {v.id: v.name for v in await session.scalars(select(Variety))}
    report.work_types = {t.id: t.name_l10n for t in work_types.values()}
    report.machine_names = {m.id: m.name for m in machines.values()}
    used_products = {line.product_id for line in report.material}
    report.products = {
        p.id: p for p in await session.scalars(select(Product).where(Product.id.in_(used_products)))
    }
    return report
