"""Evaluation of a harvest year: needs against records, deadlines and limits (ADR-091).

Nothing here is stored: the result is computed from the needs, records, areas and
the rules in force now, so a changed rule or a corrected record applies at once.
Mirrors the sheets "N-... NbG" and "Auswertung" of the N-Düngeplaner RLP.
"""

import uuid
from collections import defaultdict
from dataclasses import dataclass, field
from datetime import date
from typing import Any

from sqlalchemy import Uuid, cast, select
from sqlalchemy.dialects.postgresql import ARRAY
from sqlalchemy.ext.asyncio import AsyncSession

from app.fertilising import rules as r
from app.fertilising import zones
from app.fertilising.need import InvalidInputs, NeedKind, NeedResult, compute
from app.models import FertiliserNeed, FertiliserRecord, Plot, Product, User
from app.plots.naming import plot_label

TOLERANCE = 0.5  # kg/ha, rounding of the sheet


@dataclass
class Nutrients:
    """kg per ha, or kg in total when summed over areas."""

    n_total: float = 0.0
    n_available: float = 0.0
    n_mineral: float = 0.0
    n_organic: float = 0.0
    p2o5: float = 0.0
    k2o: float = 0.0

    def add(self, other: "Nutrients", factor: float = 1.0) -> None:
        self.n_total += other.n_total * factor
        self.n_available += other.n_available * factor
        self.n_mineral += other.n_mineral * factor
        self.n_organic += other.n_organic * factor
        self.p2o5 += other.p2o5 * factor
        self.k2o += other.k2o * factor

    def scaled(self, factor: float) -> "Nutrients":
        out = Nutrients()
        out.add(self, factor)
        return out

    def rounded(self) -> dict[str, float]:
        return {k: round(v, 1) for k, v in vars(self).items()}


def per_ha(record: Any) -> Nutrients:
    """Nutrients one record brings per ha (amount in kg/ha, content in kg/dt)."""
    return dose(
        record.amount_kg_per_ha,
        record.n_per_dt,
        record.n_effect_pct,
        record.p2o5_per_dt,
        record.k2o_per_dt,
    )


def product_dose(amount: Any, product: Any) -> Nutrients:
    """Nutrients per ha of a planned amount of a fertiliser; missing content counts 0."""
    effect = product.n_effect_pct if product.n_effect_pct is not None else 100
    return dose(
        amount,
        product.n_per_dt or 0,
        effect,
        product.p2o5_per_dt or 0,
        product.k2o_per_dt or 0,
    )


def dose(amount: Any, n_per_dt: Any, n_effect_pct: Any, p2o5: Any, k2o: Any) -> Nutrients:
    dt = float(amount) / 100
    n_total = dt * float(n_per_dt)
    effect = float(n_effect_pct)
    mineral = effect >= 100
    return Nutrients(
        n_total=n_total,
        n_available=n_total * effect / 100,
        n_mineral=n_total if mineral else 0.0,
        n_organic=0.0 if mineral else n_total,
        p2o5=dt * float(p2o5),
        k2o=dt * float(k2o),
    )


@dataclass
class Warning:
    code: str
    params: dict[str, Any] = field(default_factory=dict)

    def out(self) -> dict[str, Any]:
        return {"code": self.code, "params": self.params}


def plot_area(plot: Plot) -> float:
    return float(plot.area_m2_official or plot.area_m2_calc)


def need_result(need: FertiliserNeed, rules: r.Rules) -> NeedResult | None:
    try:
        return compute(NeedKind(need.kind), need.inputs, rules.vine_n_cap)
    except InvalidInputs:
        return None


def limits(need: FertiliserNeed, result: NeedResult | None) -> tuple[float | None, float | None]:
    n = float(need.n_limit_override) if need.n_limit_override is not None else None
    p = float(need.p2o5_override) if need.p2o5_override is not None else None
    if result is not None:
        n = result.n_limit if n is None else n
        p = result.p2o5 if p is None else p
    return n, p


async def valid_records(
    session: AsyncSession, season: int | None = None, plot_ids: Any = None
) -> list[FertiliserRecord]:
    """Records that count: no reversals and nothing that was reversed."""
    query = select(FertiliserRecord)
    if season is not None:
        query = query.where(FertiliserRecord.season == season)
    if plot_ids is not None:
        query = query.where(FertiliserRecord.plot_id.in_(list(plot_ids)))
    rows = list(await session.scalars(query.order_by(FertiliserRecord.applied_on)))
    reversed_ids = {x.corrects_id for x in rows if x.is_reversal}
    if season is not None or plot_ids is not None:
        # A reversal may sit in another season after a correction moved the record.
        ids = [x.id for x in rows]
        reversed_ids |= set(
            await session.scalars(
                select(FertiliserRecord.corrects_id).where(
                    FertiliserRecord.is_reversal, FertiliserRecord.corrects_id.in_(ids)
                )
            )
        )
    return [x for x in rows if not x.is_reversal and x.id not in reversed_ids]


async def first_recorded(session: AsyncSession, records: list[FertiliserRecord]) -> dict[Any, Any]:
    """When the first version of each record reached the server (corrections keep it)."""
    roots: dict[Any, Any] = {}
    pending = {x.id: x for x in records}
    cache: dict[Any, FertiliserRecord] = dict(pending)
    for record in records:
        current = record
        while current.corrects_id is not None:
            parent = cache.get(current.corrects_id)
            if parent is None:
                parent = await session.get(FertiliserRecord, current.corrects_id)
                if parent is None:
                    break
                cache[parent.id] = parent
            current = parent
        roots[record.id] = current.created_at
    return roots


def closed_period(rules: r.Rules, kind: str, red: bool, solid: bool) -> r.ClosedPeriod:
    if solid:
        return rules.closed_solid
    if kind in (NeedKind.grassland, NeedKind.field_forage):
        return rules.closed_grassland_red if red else rules.closed_grassland
    if kind == NeedKind.vineyard:
        return rules.closed_vineyard
    return rules.closed_arable


@dataclass
class UnitResult:
    need: FertiliserNeed
    result: NeedResult | None
    n_limit: float | None
    p2o5_limit: float | None
    area_m2: float
    red_area_m2: float
    applied: Nutrients
    warnings: list[Warning]

    @property
    def red(self) -> bool:
        return self.area_m2 > 0 and self.red_area_m2 / self.area_m2 >= zones.INSIDE_FROM


@dataclass
class Evaluation:
    season: int
    rules: r.Rules
    units: list[UnitResult]
    records: list[FertiliserRecord]
    plots: dict[uuid.UUID, Plot]
    unit_of: dict[uuid.UUID, FertiliserNeed]
    zone: dict[uuid.UUID, zones.ZoneStatus]
    warnings: list[Warning]
    red: dict[str, Any]
    farm: dict[str, Any]
    by_kind: list[dict[str, Any]]
    record_warnings: dict[uuid.UUID, list[Warning]]
    plot_names: dict[uuid.UUID, str]


async def evaluate(
    session: AsyncSession, season: int, today: date | None = None, user: User | None = None
) -> Evaluation:
    """The plots carry the names `user` chose to see (ADR-052)."""
    rules, _, _ = await r.load(session, season)
    today = today or date.today()
    needs = list(
        await session.scalars(
            select(FertiliserNeed)
            .where(FertiliserNeed.season == season, FertiliserNeed.active)
            .order_by(FertiliserNeed.name)
        )
    )
    records = await valid_records(session, season)
    plot_ids = {p for n in needs for p in n.plot_ids} | {x.plot_id for x in records}
    current = list(await session.scalars(select(Plot).where(Plot.active, Plot.valid_to.is_(None))))
    plots = {p.id: p for p in current}
    missing = plot_ids - plots.keys()
    if missing:
        for p in await session.scalars(select(Plot).where(Plot.id.in_(missing))):
            plots[p.id] = p
    names = {p.id: plot_label(p, user) if user else p.name for p in plots.values()}
    zone = await zones.load(session, plots.keys())
    unit_of: dict[uuid.UUID, FertiliserNeed] = {}
    warnings: list[Warning] = []
    for need in needs:
        for plot_id in need.plot_ids:
            if plot_id in unit_of:
                warnings.append(
                    Warning(
                        "plot_in_two_units",
                        {"plot": names[plot_id], "units": [unit_of[plot_id].name, need.name]},
                    )
                )
            else:
                unit_of[plot_id] = need

    by_plot: dict[uuid.UUID, list[FertiliserRecord]] = defaultdict(list)
    for record in records:
        by_plot[record.plot_id].append(record)
    first = await first_recorded(session, records)

    units: list[UnitResult] = []
    for need in needs:
        result = need_result(need, rules)
        n_limit, p_limit = limits(need, result)
        area = sum(plot_area(plots[p]) for p in need.plot_ids if p in plots)
        red_area = sum(
            plot_area(plots[p])
            for p in need.plot_ids
            if p in plots and zone.get(p, zones.UNKNOWN).nitrate
        )
        applied = Nutrients()
        unit_warnings: list[Warning] = []
        for plot_id in need.plot_ids:
            for record in by_plot.get(plot_id, []):
                if area > 0:
                    applied.add(per_ha(record), float(record.area_m2) / area)
        if result is None and n_limit is None:
            unit_warnings.append(Warning("inputs_invalid"))
        unit = UnitResult(need, result, n_limit, p_limit, area, red_area, applied, unit_warnings)
        if 0 < red_area < area:
            unit_warnings.append(Warning("unit_partly_red"))
        if n_limit is not None and applied.n_available > n_limit + TOLERANCE:
            unit_warnings.append(
                Warning(
                    "n_limit_exceeded",
                    {"applied": round(applied.n_available, 1), "limit": n_limit},
                )
            )
        # Phosphate removal binds only in the phosphate (yellow) areas.
        yellow = any(zone.get(p, zones.UNKNOWN).phosphate for p in need.plot_ids)
        if yellow and p_limit is not None and applied.p2o5 > p_limit + TOLERANCE:
            unit_warnings.append(
                Warning("p2o5_exceeded", {"applied": round(applied.p2o5, 1), "limit": p_limit})
            )
        first_dose = min(
            (x.applied_on for p in need.plot_ids for x in by_plot.get(p, [])), default=None
        )
        deadline = r.day(season, rules.need_deadline_red) if unit.red else None
        if need.determined_on is None:
            unit_warnings.append(Warning("need_undated"))
        else:
            if deadline is not None and need.determined_on > deadline:
                unit_warnings.append(Warning("need_after_deadline", {"deadline": deadline}))
            if first_dose is not None and need.determined_on > first_dose:
                unit_warnings.append(Warning("need_after_first_dose", {"first": first_dose}))
        if deadline is not None and need.determined_on is None and today > deadline:
            unit_warnings.append(Warning("need_missing_deadline", {"deadline": deadline}))
        if unit.red:
            for plot_id in need.plot_ids:
                organic = sum(per_ha(x).n_organic for x in by_plot.get(plot_id, []))
                if organic > rules.organic_n_max + TOLERANCE and plot_id in plots:
                    unit_warnings.append(
                        Warning(
                            "organic_plot_exceeded",
                            {
                                "plot": names[plot_id],
                                "applied": round(organic, 1),
                                "limit": rules.organic_n_max,
                            },
                        )
                    )
        units.append(unit)

    # Records: late, in a closed period, or on a plot without a need.
    record_warnings: dict[uuid.UUID, list[Warning]] = defaultdict(list)
    for record in records:
        owner = unit_of.get(record.plot_id)
        plot = plots.get(record.plot_id)
        recorded = first[record.id].date()
        if (recorded - record.applied_on).days > rules.record_days:
            record_warnings[record.id].append(
                Warning("recorded_late", {"days": (recorded - record.applied_on).days})
            )
        plot_kind = str(owner.kind) if owner else (str(plot.kind) if plot else "arable")
        in_red = zone.get(record.plot_id, zones.UNKNOWN).nitrate
        solid = await _solid(session, record)
        period = closed_period(rules, plot_kind, in_red, solid)
        if float(record.n_per_dt) > 0 and r.in_period(record.applied_on, period):
            record_warnings[record.id].append(
                Warning("closed_period", {"start": period.start, "end": period.end})
            )
        if owner is None:
            record_warnings[record.id].append(Warning("no_need"))
    plots_without_need = sorted({names[x.plot_id] for x in records if x.plot_id not in unit_of})
    if plots_without_need:
        warnings.append(Warning("records_without_need", {"plots": plots_without_need}))
    unassigned = sorted(names[p.id] for p in current if p.id not in unit_of)
    if unassigned and needs:
        warnings.append(Warning("plots_without_need", {"plots": unassigned}))
    unchecked = [p.name for p in current if p.id not in zone]
    if unchecked:
        warnings.append(Warning("zones_unchecked", {"count": len(unchecked)}))

    red_units = [u for u in units if u.red and u.n_limit is not None]
    red_area = sum(u.area_m2 for u in red_units) / 10_000
    red_limit = sum((u.n_limit or 0) * u.area_m2 / 10_000 for u in red_units)
    red_applied = Nutrients()
    for u in red_units:
        red_applied.add(u.applied, u.area_m2 / 10_000)
    allowed = red_limit * (1 - rules.red_reduction_pct / 100)
    mineral_avg = red_applied.n_mineral / red_area if red_area else 0.0
    total_avg = red_applied.n_total / red_area if red_area else 0.0
    ok_reduction = red_applied.n_available <= allowed + TOLERANCE
    ok_alternative = (
        mineral_avg <= rules.red_alt_mineral_max + TOLERANCE
        and total_avg <= rules.red_alt_total_max + TOLERANCE
    )
    red = {
        "area_ha": round(red_area, 4),
        "limit_kg": round(red_limit, 1),
        "allowed_kg": round(allowed, 1),
        "applied": red_applied.rounded(),
        "mineral_avg": round(mineral_avg, 1),
        "total_avg": round(total_avg, 1),
        "ok_reduction": ok_reduction,
        "ok_alternative": ok_alternative,
        "ok": not red_units or ok_reduction or ok_alternative,
    }
    if red_units and not red["ok"]:
        warnings.append(
            Warning(
                "red_exceeded",
                {
                    "applied": round(red_applied.n_available, 1),
                    "allowed": round(allowed, 1),
                    "mineral_avg": round(mineral_avg, 1),
                    "total_avg": round(total_avg, 1),
                },
            )
        )

    farm_area = sum(u.area_m2 for u in units) / 10_000
    farm_applied = Nutrients()
    for u in units:
        farm_applied.add(u.applied, u.area_m2 / 10_000)
    organic_avg = farm_applied.n_organic / farm_area if farm_area else 0.0
    if organic_avg > rules.organic_n_max + TOLERANCE:
        warnings.append(
            Warning(
                "organic_farm_exceeded",
                {"applied": round(organic_avg, 1), "limit": rules.organic_n_max},
            )
        )
    farm = {
        "area_ha": round(farm_area, 4),
        "applied": farm_applied.rounded(),
        "organic_avg": round(organic_avg, 1),
        "summary_deadline": r.day(season + 1, rules.summary_deadline),
    }

    by_kind = []
    for need_kind in NeedKind:
        group = [u for u in units if str(u.need.kind) == need_kind.value]
        if not group:
            continue
        area = sum(u.area_m2 for u in group) / 10_000
        total = Nutrients()
        for u in group:
            total.add(u.applied, u.area_m2 / 10_000)
        by_kind.append(
            {
                "kind": need_kind.value,
                "area_ha": round(area, 4),
                "n_limit_kg": round(sum((u.n_limit or 0) * u.area_m2 / 10_000 for u in group), 1),
                "p2o5_kg": round(sum((u.p2o5_limit or 0) * u.area_m2 / 10_000 for u in group), 1),
                "applied_kg": total.rounded(),
                "applied_per_ha": total.scaled(1 / area if area else 0).rounded(),
            }
        )

    return Evaluation(
        season,
        rules,
        units,
        records,
        plots,
        unit_of,
        zone,
        warnings,
        red,
        farm,
        by_kind,
        dict(record_warnings),
        names,
    )


async def _solid(session: AsyncSession, record: FertiliserRecord) -> bool:
    product = await session.get(Product, record.product_id)
    return bool(product and product.solid_organic)


async def applied_per_plot(
    session: AsyncSession, season: int, plot_ids: Any
) -> dict[uuid.UUID, Nutrients]:
    """Nutrients per ha already applied on each plot in the harvest year."""
    out: dict[uuid.UUID, Nutrients] = defaultdict(Nutrients)
    for record in await valid_records(session, season, plot_ids):
        out[record.plot_id].add(per_ha(record))
    return out


async def needs_for(
    session: AsyncSession, season: int, plot_ids: Any
) -> dict[uuid.UUID, FertiliserNeed]:
    wanted = set(plot_ids)
    out: dict[uuid.UUID, FertiliserNeed] = {}
    for need in await session.scalars(
        select(FertiliserNeed).where(
            FertiliserNeed.season == season,
            FertiliserNeed.active,
            FertiliserNeed.plot_ids.overlap(cast(list(wanted), ARRAY(Uuid))),
        )
    ):
        for p in need.plot_ids:
            if p in wanted:
                out.setdefault(p, need)
    return out
