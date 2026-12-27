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

from sqlalchemy import ColumnElement, select
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from app.models import (
    CostDefaults,
    CostRate,
    CostSubject,
    FertiliserRecord,
    Machine,
    MachineEvent,
    MachineEventKind,
    MachineHoursAdded,
    Plot,
    Product,
    ProductPrice,
    SprayApplication,
    StockMovement,
    StockMovementKind,
    User,
    UserRole,
    Variety,
    WorkRecord,
    WorkSession,
    WorkSource,
    WorkType,
)
from app.reports.machine_rate import MachineCosts, machine_costs
from app.stock.service import record_kg, stock_quantity

BERLIN = ZoneInfo("Europe/Berlin")


def season_of(day: date) -> int:
    """The farm year everywhere: November to October, named after the year of its
    October, i.e. of its harvest (ADR-034, ADR-105)."""
    return day.year + 1 if day.month >= 11 else day.year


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
        # Costs of a machine by the defaults used: the same for thousands of records.
        self._machine_costs: dict[tuple[uuid.UUID, uuid.UUID], MachineCosts | None] = {}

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
        if m is None or d is None:
            return None
        key = (machine_id, d.id)
        if key not in self._machine_costs:
            self._machine_costs[key] = machine_costs(m, d)
        return self._machine_costs[key]

    def machine(self, machine_id: uuid.UUID, day: date) -> Decimal | None:
        """Entered rate, else the rate from fixed and running costs."""
        rate = self.entered_machine(machine_id, day)
        if rate is not None:
            return rate
        costs = self.machine_costs(machine_id, day)
        return None if costs is None else costs.rate


class AveragePrices:
    """Moving average price per product over the stock movements (§9), with the fixed
    prices for products bought without one (ADR-110)."""

    def __init__(
        self, movements: list[StockMovement], fixed: list[ProductPrice] | None = None
    ) -> None:
        self._fixed: dict[uuid.UUID, list[tuple[date, Decimal]]] = defaultdict(list)
        for p in sorted(fixed or [], key=lambda p: p.valid_from):
            self._fixed[p.product_id].append((p.valid_from, p.price))
        self._history: dict[uuid.UUID, list[tuple[datetime, Decimal | None]]] = defaultdict(list)
        # A reversed purchase never happened: neither it nor its reversal counts, not even
        # for the time between the two (ADR-110).
        purchases = [m for m in movements if m.kind == StockMovementKind.purchase]
        reversed_ids = {m.corrects_id for m in purchases if m.is_reversal}
        void = {m.id for m in purchases if m.is_reversal or m.id in reversed_ids}
        state: dict[uuid.UUID, tuple[Decimal, Decimal | None]] = {}
        for m in sorted(movements, key=lambda m: (m.ts, m.created_at)):
            if m.id in void:
                continue
            stock, avg = state.get(m.product_id, (Decimal(0), None))
            if m.kind == StockMovementKind.purchase and m.unit_price is not None:
                # Bought after more was used than was in stock: nothing is held then, and
                # the price paid counts as it is (ADR-110).
                held = max(stock, Decimal(0))
                if avg is None:
                    # What is held without a known price takes on the price paid (ADR-110).
                    avg = m.unit_price
                else:
                    avg = (held * avg + m.quantity * m.unit_price) / (held + m.quantity)
            stock += m.quantity
            state[m.product_id] = (stock, avg)
            self._history[m.product_id].append((m.ts, avg))

    def at(self, product_id: uuid.UUID, ts: datetime) -> Decimal | None:
        """Purchases up to that day, else the fixed price valid on it, else the first
        purchase after it."""
        price = None
        for when, avg in self._history.get(product_id, ()):
            if when > ts:
                break
            price = avg
        if price is not None:
            return price
        first = next(((when, avg) for when, avg in self._history.get(product_id, ()) if avg), None)
        day = _berlin_day(ts)
        if first is None or _berlin_day(first[0]) > day:
            valid = [p for start, p in self._fixed.get(product_id, ()) if start <= day]
            if valid:
                return valid[-1]
        # Bought only later: the first known price is the best estimate.
        return None if first is None else first[1]


@dataclass
class LabourLine:
    plot_id: uuid.UUID | None
    work_type_id: uuid.UUID
    field_time_s: int = 0
    transit_time_s: int = 0
    # Counted once per entry, not per person of the crew.
    worked_area_m2: Decimal = Decimal(0)
    cost: Decimal = Decimal(0)
    # Part of [cost] for work only ticked off, estimated from the task (ADR-080).
    estimated_cost: Decimal = Decimal(0)
    hours_without_rate: Decimal = Decimal(0)


@dataclass
class MachineLine:
    machine_id: uuid.UUID
    plot_id: uuid.UUID | None
    work_type_id: uuid.UUID
    time_s: int = 0
    cost: Decimal = Decimal(0)
    estimated_cost: Decimal = Decimal(0)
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
    # Fertiliser given in kg that cannot be told in the product's unit, because the
    # density is missing: in neither the quantity nor the cost (ADR-110).
    kg_not_converted: Decimal = Decimal(0)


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
TICK = timedelta(microseconds=1)


@dataclass
class _TaskPace:
    """Time per area of the work with times in one task."""

    area_m2: Decimal = Decimal(0)
    # Hours of everyone, helpers included (AKh).
    crew_s: Decimal = Decimal(0)
    machine_s: dict[uuid.UUID, Decimal] = field(default_factory=lambda: defaultdict(Decimal))


# What the report reads of an entry and its records. Columns instead of objects: a
# season has thousands of rows, and loading them took longer than the sums (ADR-123).
_SESSION_COLUMNS = (
    WorkSession.id,
    WorkSession.crew_user_ids,
    WorkSession.helpers,
    WorkSession.work_type_id,
    WorkSession.machine_id,
    WorkSession.implement_id,
    WorkSession.task_id,
)
_RECORD_COLUMNS = (
    WorkRecord.session_id,
    WorkRecord.user_id,
    WorkRecord.plot_id,
    WorkRecord.started_at,
    WorkRecord.field_time_s,
    WorkRecord.transit_time_s,
    WorkRecord.worked_area_m2,
)


@dataclass(slots=True)
class _Work:
    """A work session as the report needs it."""

    crew_user_ids: list[uuid.UUID]
    helpers: int
    work_type_id: uuid.UUID
    machine_id: uuid.UUID | None
    implement_id: uuid.UUID | None
    task_id: uuid.UUID | None
    # Rows of _RECORD_COLUMNS, by id.
    records: list[Any]


async def _load_work(session: AsyncSession, *conditions: ColumnElement[bool]) -> list[_Work]:
    """Entries that count (neither reversed nor a reversal), oldest first."""
    reversed_sessions = select(WorkSession.corrects_id).where(WorkSession.is_reversal)
    valid = (
        WorkSession.is_reversal.is_(False),
        WorkSession.id.not_in(reversed_sessions),
        *conditions,
    )
    records: dict[uuid.UUID, list[Any]] = defaultdict(list)
    for r in await session.execute(
        select(*_RECORD_COLUMNS)
        .join(WorkSession, WorkSession.id == WorkRecord.session_id)
        .where(*valid)
        .order_by(WorkRecord.id)
    ):
        records[r.session_id].append(r)
    rows = await session.execute(
        select(*_SESSION_COLUMNS).where(*valid).order_by(WorkSession.started_at)
    )
    return [
        _Work(
            crew_user_ids=s.crew_user_ids,
            helpers=s.helpers,
            work_type_id=s.work_type_id,
            machine_id=s.machine_id,
            implement_id=s.implement_id,
            task_id=s.task_id,
            records=records.get(s.id, []),
        )
        for s in rows
    ]


async def build_report(
    session: AsyncSession,
    first_day: date,
    last_day: date,
    *,
    include_transit: bool,
    estimate_ticked: bool = False,
) -> Report:
    """[estimate_ticked] adds costs for work only ticked off (ADR-080); only for the
    farm's own reports, never for research."""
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

    # Ticked off without times: no hours, costs or area (ADR-047).
    booked = WorkSession.source != WorkSource.check
    sessions = await _load_work(
        session, booked, WorkSession.started_at >= start, WorkSession.started_at < end
    )
    plot_area = {
        p.id: p.area_m2_official if p.area_m2_official is not None else p.area_m2_calc
        for p in await session.scalars(select(Plot))
    }
    # Area booked so far per pass over a plot: within a task, else per work type and day.
    booked_area: dict[tuple[Any, ...], Decimal] = defaultdict(Decimal)

    def worked_area(s: _Work, r: Any) -> Decimal | None:
        """The record's area, at most what is left of the plot in this pass: after
        part of a plot, "whole plot" is the rest of it (ADR-055, ADR-079)."""
        if not work_types[s.work_type_id].counts_area or r.worked_area_m2 is None:
            return None
        key = (
            ("task", s.task_id, r.plot_id)
            if s.task_id is not None
            else ("day", s.work_type_id, r.plot_id, _berlin_day(r.started_at))
        )
        limit = plot_area.get(r.plot_id) if r.plot_id is not None else None
        area: Decimal = r.worked_area_m2
        if limit is not None:
            area = max(Decimal(0), min(area, limit - booked_area[key]))
        booked_area[key] += area
        return area

    # A task begun before the period: what was done of it then is not done again.
    task_ids = {s.task_id for s in sessions if s.task_id is not None}
    if task_ids:
        for s in await _load_work(
            session, booked, WorkSession.started_at < start, WorkSession.task_id.in_(task_ids)
        ):
            first = min(s.crew_user_ids)
            for r in s.records:
                if r.user_id == first:
                    worked_area(s, r)
    labour: dict[tuple[uuid.UUID | None, uuid.UUID], LabourLine] = {}
    machine_lines: dict[tuple[uuid.UUID, uuid.UUID | None, uuid.UUID], MachineLine] = {}
    for s in sessions:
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
            # Two crews in one plot, or a plot over several days, each booking the
            # whole plot: one pass counts the plot area at most once (ADR-055).
            if (area := worked_area(s, r)) is not None:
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

    if estimate_ticked:
        await _estimate_ticked(
            session,
            start,
            end,
            include_transit=include_transit,
            work_types=work_types,
            plot_area=plot_area,
            rates=rates,
            roles=roles,
            labour=labour,
            machine_lines=machine_lines,
        )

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
    movements = list(await session.scalars(select(StockMovement)))
    prices = AveragePrices(
        movements,
        list(await session.scalars(select(ProductPrice).where(ProductPrice.active))),
    )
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
    await _fertiliser_material(session, first_day, last_day, movements, prices, material)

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


async def _fertiliser_material(
    session: AsyncSession,
    first_day: date,
    last_day: date,
    movements: list[StockMovement],
    prices: AveragePrices,
    material: dict[tuple[uuid.UUID, uuid.UUID], MaterialLine],
) -> None:
    """Fertiliser records as material (ADR-110): the quantity booked from the stock,
    else the amount in the product's unit."""
    reversed_records = select(FertiliserRecord.corrects_id).where(FertiliserRecord.is_reversal)
    records = list(
        await session.scalars(
            select(FertiliserRecord).where(
                FertiliserRecord.applied_on >= first_day,
                FertiliserRecord.applied_on <= last_day,
                FertiliserRecord.is_reversal.is_(False),
                FertiliserRecord.id.not_in(reversed_records),
            )
        )
    )
    products = {
        p.id: p
        for p in await session.scalars(
            select(Product).where(Product.id.in_({r.product_id for r in records}))
        )
    }
    booked = {
        m.fertiliser_record_id: -m.quantity
        for m in movements
        if m.fertiliser_record_id is not None and not m.is_reversal
    }
    for r in records:
        kg = record_kg(r)
        if kg <= 0:
            continue
        used = material.setdefault((r.plot_id, r.product_id), MaterialLine(r.plot_id, r.product_id))
        quantity = booked.get(r.id)
        if quantity is None:
            quantity = stock_quantity(products[r.product_id], kg)
        if quantity is None:
            used.kg_not_converted += kg
            continue
        used.quantity += quantity
        # Records have a day, no time: what was bought on it counts.
        price = prices.at(r.product_id, _berlin_start(r.applied_on + timedelta(days=1)) - TICK)
        if price is None:
            used.quantity_without_price += quantity
        else:
            used.cost += quantity * price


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


def _crew_records(s: _Work) -> list[Any]:
    """Plots and times of the entry, from one person of the crew (ADR-031)."""
    first = min(s.crew_user_ids)
    return [r for r in s.records if r.user_id == first]


async def _estimate_ticked(
    session: AsyncSession,
    start: datetime,
    end: datetime,
    *,
    include_transit: bool,
    work_types: dict[uuid.UUID, WorkType],
    plot_area: dict[uuid.UUID, Decimal],
    rates: Rates,
    roles: dict[uuid.UUID, UserRole],
    labour: dict[tuple[uuid.UUID | None, uuid.UUID], LabourLine],
    machine_lines: dict[tuple[uuid.UUID, uuid.UUID | None, uuid.UUID], MachineLine],
) -> None:
    """Costs of work only ticked off in a task: the area at the hours per hectare of
    the task's work with times, on any day (ADR-080). Hours, area and machine
    meters stay without it."""
    ticked = [
        s
        for s in await _load_work(
            session,
            WorkSession.source == WorkSource.check,
            WorkSession.task_id.is_not(None),
            WorkSession.started_at >= start,
            WorkSession.started_at < end,
        )
        if work_types[s.work_type_id].counts_area
    ]
    task_ids = {s.task_id for s in ticked}
    if not task_ids:
        return
    paces: dict[uuid.UUID, _TaskPace] = defaultdict(_TaskPace)
    booked: dict[tuple[uuid.UUID, uuid.UUID], Decimal] = defaultdict(Decimal)
    for s in await _load_work(
        session, WorkSession.source != WorkSource.check, WorkSession.task_id.in_(task_ids)
    ):
        if s.task_id is None:
            continue
        pace = paces[s.task_id]
        for r in _crew_records(s):
            seconds = Decimal(r.field_time_s + (r.transit_time_s if include_transit else 0))
            pace.crew_s += seconds * (len(s.crew_user_ids) + s.helpers)
            for machine_id in (s.machine_id, s.implement_id):
                if machine_id is not None:
                    pace.machine_s[machine_id] += seconds
            if r.plot_id is None or r.worked_area_m2 is None:
                continue
            # A plot counts at most once per task, as in the report (ADR-055).
            area = r.worked_area_m2
            if (limit := plot_area.get(r.plot_id)) is not None:
                area = max(Decimal(0), min(area, limit - booked[(s.task_id, r.plot_id)]))
            booked[(s.task_id, r.plot_id)] += area
            pace.area_m2 += area

    for s in ticked:
        task_pace = paces.get(s.task_id) if s.task_id is not None else None
        if task_pace is None or task_pace.area_m2 <= 0:
            continue  # nothing with times to go by
        people = len(s.crew_user_ids) + s.helpers
        for r in _crew_records(s):
            if r.worked_area_m2 is None:
                continue
            day = _berlin_day(r.started_at)
            share = r.worked_area_m2 / task_pace.area_m2
            each = task_pace.crew_s * share / people / HOUR
            cost = Decimal(0)
            for user_id in s.crew_user_ids:
                if (rate := rates.person(user_id, roles.get(user_id), day)) is not None:
                    cost += each * rate
            if s.helpers and (helper_rate := rates.helper(day)) is not None:
                cost += s.helpers * each * helper_rate
            line = labour.setdefault(
                (r.plot_id, s.work_type_id), LabourLine(r.plot_id, s.work_type_id)
            )
            line.cost += cost
            line.estimated_cost += cost
            for machine_id in (s.machine_id, s.implement_id):
                if machine_id is None or not task_pace.machine_s.get(machine_id):
                    continue
                machine_rate = rates.machine(machine_id, day)
                if machine_rate is None:
                    continue
                m = machine_lines.setdefault(
                    (machine_id, r.plot_id, s.work_type_id),
                    MachineLine(machine_id, r.plot_id, s.work_type_id),
                )
                estimate = task_pace.machine_s[machine_id] * share / HOUR * machine_rate
                m.cost += estimate
                m.estimated_cost += estimate
