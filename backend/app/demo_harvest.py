"""Harvest of the demo farm (ADR-131): made-up loads of the last two harvests."""

from datetime import date, timedelta
from decimal import ROUND_HALF_UP, Decimal
from typing import Any

from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models import HarvestLoad, HarvestMark, HarvestSplit, Plot, PlotCrop, User
from app.reports.service import season_of

# plot -> kg/ha and °Oe of the last harvest and of the one before, day in September
VINEYARDS = {
    "Fünfzehn Morgen Riesling": ((9_800, 86), (8_900, 83), 24),
    "Krummer Weg Riesling": ((10_400, 84), (9_300, 82), 24),
    "Krebsgewanne Spätburgunder": ((8_200, 94), (7_900, 91), 18),
    "Krummer Weg Dornfelder": ((13_600, 73), (12_800, 71), 11),
    "Böchinger Pfad Silvaner": ((11_300, 81), (10_100, 80), 16),
    "Kirchhohl Cabernet Blanc": ((6_100, 88), (2_400, 86), 9),
}
# Picked on one day into the same trailer: shared out by area.
TOGETHER = ("Fünfzehn Morgen Riesling", "Krummer Weg Riesling")
# Picked in two passes, by rows.
BY_ROWS, ROWS = "Böchinger Pfad Silvaner", 24
WINERY = "Musterkellerei"

# crop -> dt/ha, month and day, buyer, measured values
ARABLE: dict[str, tuple[int, int, int, str | None, dict[str, str]]] = {
    "TRZAW": (82, 7, 22, "Musterlagerhaus", {"moisture_pct": "13.8", "protein_pct": "12.6"}),
    "HORVW": (74, 6, 29, "Musterlagerhaus", {"moisture_pct": "13.2", "protein_pct": "11.4"}),
    "BRSNW": (39, 7, 14, "Musterlagerhaus", {"moisture_pct": "8.1"}),
    "ZEAMX": (440, 9, 4, None, {"moisture_pct": "66.0"}),
    "BEAVA": (690, 10, 12, "Musterzuckerfabrik", {"sugar_pct": "17.9"}),
    "SOLTU": (410, 9, 8, None, {}),
}
TRAILER_KG = {"vineyard": 3_500, "arable": 14_000}


def _whole(value: Decimal) -> Decimal:
    return value.quantize(Decimal(1), ROUND_HALF_UP)


def _part(plot: Plot, kg: Decimal, rows: int | None = None) -> dict[str, Any]:
    share = Decimal(1) if rows is None else Decimal(rows) / ROWS
    return {
        "plot_id": str(plot.id),
        "share": f"{share:.6f}",
        "rows": None if rows is None else f"{rows}.0",
        "rows_total": None if rows is None else ROWS,
        "area_m2": f"{plot.area_m2_calc * share:.1f}",
        "kg": f"{kg:.1f}",
    }


def _loads(total: Decimal, trailer: int) -> list[Decimal]:
    """Trailers of about the same weight that add up to the total."""
    count = max(1, int((total + trailer - 1) // trailer))
    loads = [_whole(total / count * (100 + (3 if i % 2 else -3)) / 100) for i in range(count)]
    return [*loads[:-1], total - sum(loads[:-1])]


async def present(session: AsyncSession) -> bool:
    return bool(await session.scalar(select(func.count()).select_from(HarvestLoad)))


async def add(session: AsyncSession, today: date, staff: User) -> str:
    """Two harvests of the vineyards, one of the arable plots; the caller commits."""
    plots = {p.name: p for p in await session.scalars(select(Plot).where(Plot.active))}
    last = season_of(today) - 1
    count = 0

    def load(day: date, net: Decimal, parts: list[dict[str, Any]], **values: Any) -> None:
        nonlocal count
        count += 1
        session.add(HarvestLoad(
            harvested_on=day, season=day.year, net_kg=net, parts=parts,
            split=HarvestSplit.area if len(parts) > 1 else HarvestSplit.manual,
            created_by=staff.id, **values,
        ))  # fmt: skip

    def finished(plot: Plot, season: int) -> None:
        session.add(HarvestMark(plot_id=plot.id, season=season, finished=True, created_by=staff.id))

    for season, which in ((last - 1, 1), (last, 0)):
        for name, entry in VINEYARDS.items():
            plot = plots.get(name)
            if plot is None:
                continue
            per_ha, oechsle = entry[1] if which else entry[0]
            day = date(season, 9, entry[2])
            total = _whole(plot.area_m2_calc * per_ha / 10_000)
            values: dict[str, Any] = {"oechsle": Decimal(oechsle), "buyer": WINERY}
            if name in TOGETHER and all(n in plots for n in TOGETHER):
                if name == TOGETHER[0]:
                    _together(load, [plots[n] for n in TOGETHER], per_ha, day, values)
            elif name == BY_ROWS:
                first = _whole(total * 14 / ROWS)
                load(day, first, [_part(plot, first, 14)], **values)
                rest = total - first
                load(day + timedelta(days=3), rest, [_part(plot, rest, ROWS - 14)], **values)
            else:
                for net in _loads(total, TRAILER_KG["vineyard"]):
                    load(day, net, [_part(plot, net)], **values)
            finished(plot, season)

    by_id = {p.id: p for p in plots.values()}
    crops = await session.scalars(
        select(PlotCrop).where(PlotCrop.season == last, PlotCrop.active).order_by(PlotCrop.id)
    )
    for crop in crops:
        plot = by_id.get(crop.plot_id)
        grown = ARABLE.get(crop.crop_eppo_code)
        if plot is None or grown is None:
            continue
        dt, month, dom, buyer, measured = grown
        total = _whole(plot.area_m2_calc * dt / 100)
        for net in _loads(total, TRAILER_KG["arable"]):
            load(date(last, month, dom), net, [_part(plot, net)], buyer=buyer,
                 **{k: Decimal(v) for k, v in measured.items()})  # fmt: skip
        finished(plot, last)
    await session.flush()
    return f"{count} Fuhren"


def _together(load: Any, plots: list[Plot], per_ha: int, day: date, values: dict[str, Any]) -> None:
    area = sum((p.area_m2_calc for p in plots), Decimal(0))
    for net in _loads(_whole(area * per_ha / 10_000), TRAILER_KG["vineyard"]):
        first = _whole(net * plots[0].area_m2_calc / area)
        load(day, net, [_part(plots[0], first), _part(plots[1], net - first)], **values)
