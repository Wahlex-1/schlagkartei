"""Key figures and costs for a period (docs/SPEC.md §9, ADR-034).

Everything is derived from the movement data on request, nothing is stored.
Reversed entries and their reversals are left out. Figures are summed per plot
and work type, never per person: the evaluation serves the cost accounting, not
the control of individual workers (§12).
"""

import uuid
from collections import defaultdict
from dataclasses import dataclass, field
from datetime import UTC, date, datetime, time, timedelta
from decimal import Decimal
from typing import Any
from zoneinfo import ZoneInfo

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from app.models import (
    CostDefaults,
    CostRate,
    CostSubject,
    Machine,
    MachineEvent,
    MachineEventKind,
    MachineHoursAdded,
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
from app.reports.machine_rate import MachineCosts, machine_costs

BERLIN = ZoneInfo("Europe/Berlin")


def season_bounds(season: int) -> tuple[date, date]:
    """The season is named after its vintage: November of the year before to October."""
    return date(season - 1, 11, 1), date(season, 10, 31)


def _berlin_start(day: date) -> datetime:
    return datetime.combine(day, time(), tzinfo=BERLIN)


def _berlin_day(ts: datetime) -> date:
    return ts.astimezone(BERLIN).date()


def berlin_today() -> date:
    return _berlin_day(datetime.now(UTC))


class Rates:
    """Hourly rates valid on a day: a person's own before their role's (§9)."""

    def __init__(
        self,
        rows: list[CostRate],
        machines: dict[uuid.UUID, Machine],
        defaults: list[CostDefaults] | None = None,
    ) -> None:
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
        self._defaults = sorted(defaults or [], key=lambda d: d.valid_from)

    def _on(self, key: tuple[CostSubject, Any], day: date) -> Decimal | None:
        valid = [rate for start, rate in self._rates.get(key, ()) if start <= day]
        return valid[-1] if valid else None

    def person(self, user_id: uuid.UUID, role: UserRole | None, day: date) -> Decimal | None:
        own = self._on((CostSubject.user, user_id), day)
        return own if own is not None or role is None else self._on((CostSubject.role, role), day)

    def helper(self, day: date) -> Decimal | None:
        return self._on((CostSubject.helper, None), day)

    def entered_machine(self, machine_id: uuid.UUID, day: date) -> Decimal | None:
        """A rate entered by hand, e.g. from KTBL."""
        return self._on((CostSubject.machine, machine_id), day)

    def defaults(self, day: date) -> CostDefaults | None:
        valid = [d for d in self._defaults if d.valid_from <= day]
        return valid[-1] if valid else (self._defaults[0] if self._defaults else None)

    def machine_costs(self, machine_id: uuid.UUID, day: date) -> MachineCosts | None:
        """Fixed and running costs with the defaults valid on the day (ADR-077)."""
        m, d = self._machines.get(machine_id), self.defaults(day)
        return None if m is None or d is None else machine_costs(m, d)

    def machine(self, machine_id: uuid.UUID, day: date) -> Decimal | None:
        """Entered rate, else the rate from fixed and running costs."""
        rate = self.entered_machine(machine_id, day)
        if rate is not None:
            return rate
        costs = self.machine_costs(machine_id, day)
        return None if costs is None else costs.rate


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
class MachineYear:
    """Planned against actual use of a machine in the period (ADR-077)."""

    machine_id: uuid.UUID
    # Hours from the work entries (with transit time if it counts) and added by hand.
    recorded_s: int = 0
    added_hours: Decimal = Decimal(0)
    added_cost: Decimal = Decimal(0)
    added_hours_without_rate: Decimal = Decimal(0)
    # Hours the hour meter moved in the period, if readings allow it.
    meter_hours: Decimal | None = None
    # Planned hours, scaled to the length of the period.
    planned_hours: Decimal | None = None
    rate: Decimal | None = None
    rate_entered: bool = False
    fixed_cost: Decimal | None = None
    running_per_h: Decimal | None = None
    # What the work was charged, and what the machine really cost in the period.
    charged: Decimal = Decimal(0)
    actual_cost: Decimal | None = None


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
    machine_years: list[MachineYear] = field(default_factory=list)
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
    rates = Rates(
        list(await session.scalars(select(CostRate).where(CostRate.active))),
        machines,
        list(await session.scalars(select(CostDefaults).where(CostDefaults.active))),
    )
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
    report.machine_years = await _machine_years(
        session, rates, machines, report.machines, first_day, last_day
    )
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


async def _machine_years(
    session: AsyncSession,
    rates: Rates,
    machines: dict[uuid.UUID, Machine],
    lines: list[MachineLine],
    first_day: date,
    last_day: date,
) -> list[MachineYear]:
    """Per machine: hours recorded and added, planned hours and costs (ADR-077).

    Fixed costs are a share of the year by the length of the period; running costs
    follow the hours. With a rate entered by hand there is no split, so only the
    hours are compared.
    """
    years: dict[uuid.UUID, MachineYear] = {}

    def year(machine_id: uuid.UUID) -> MachineYear:
        return years.setdefault(machine_id, MachineYear(machine_id))

    # Every active machine, so hours can be added to one that did no recorded work.
    for machine in machines.values():
        if machine.active:
            year(machine.id)
    for line in lines:
        y = year(line.machine_id)
        y.recorded_s += line.time_s
        y.charged += line.cost
    added = await session.scalars(
        select(MachineHoursAdded).where(
            MachineHoursAdded.active,
            MachineHoursAdded.day >= first_day,
            MachineHoursAdded.day <= last_day,
        )
    )
    for a in added:
        y = year(a.machine_id)
        y.added_hours += a.hours
        rate = rates.machine(a.machine_id, a.day)
        if rate is None:
            y.added_hours_without_rate += a.hours
        else:
            y.added_cost += a.hours * rate
            y.charged += a.hours * rate

    meters = await _meter_hours(session, set(years), first_day, last_day)
    share = _share_of_year(first_day, last_day)
    for machine_id, y in years.items():
        y.meter_hours = meters.get(machine_id)
        m = machines.get(machine_id)
        if m is not None and m.annual_hours:
            y.planned_hours = m.annual_hours * share
        y.rate = rates.machine(machine_id, last_day)
        y.rate_entered = rates.entered_machine(machine_id, last_day) is not None
        costs = rates.machine_costs(machine_id, last_day)
        if costs is not None and not y.rate_entered:
            hours = Decimal(y.recorded_s) / HOUR + y.added_hours
            y.fixed_cost = costs.fixed_per_year * share
            y.running_per_h = costs.running_per_h
            y.actual_cost = costs.total(hours, share)
    return sorted(years.values(), key=lambda y: machines[y.machine_id].name.lower())


def _share_of_year(first_day: date, last_day: date) -> Decimal:
    """The period as part of the year that starts with it; a season is exactly 1."""
    try:
        next_year = first_day.replace(year=first_day.year + 1)
    except ValueError:  # 29 February
        next_year = first_day.replace(year=first_day.year + 1, day=28) + timedelta(days=1)
    return Decimal((last_day - first_day).days + 1) / Decimal((next_year - first_day).days)


async def _meter_hours(
    session: AsyncSession, machine_ids: set[uuid.UUID], first_day: date, last_day: date
) -> dict[uuid.UUID, Decimal]:
    """How far the hour meter moved: last reading of the period minus the reading
    before it (or the first one in it). Needs two readings."""
    if not machine_ids:
        return {}
    reversed_events = select(MachineEvent.corrects_id).where(MachineEvent.is_reversal)
    readings = await session.scalars(
        select(MachineEvent)
        .where(
            MachineEvent.machine_id.in_(machine_ids),
            MachineEvent.kind == MachineEventKind.hour_meter_reading,
            MachineEvent.is_reversal.is_(False),
            MachineEvent.id.not_in(reversed_events),
            MachineEvent.ts < _berlin_start(last_day + timedelta(days=1)),
        )
        .order_by(MachineEvent.ts)
    )
    start = _berlin_start(first_day)
    before: dict[uuid.UUID, Decimal] = {}
    inside: dict[uuid.UUID, list[Decimal]] = defaultdict(list)
    for e in readings:
        if e.hours is None:
            continue
        if e.ts < start:
            before[e.machine_id] = e.hours
        else:
            inside[e.machine_id].append(e.hours)
    result: dict[uuid.UUID, Decimal] = {}
    for machine_id, values in inside.items():
        base = before.get(machine_id, values[0])
        if len(values) > 1 or machine_id in before:
            result[machine_id] = max(Decimal(0), values[-1] - base)
    return result
