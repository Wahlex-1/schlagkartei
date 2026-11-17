"""One-off takeover of plots from the farm's former SQLite database `Weingut.db` (ADR-022).

Mapping: `rebsorte` -> varieties, `einheit` -> plots (vineyards), `stück` -> plot parcels,
`einheit_layout` -> row count and vine spacing. The SQLite file is opened read-only.

Parcel numbers in the old database are not always the official ones: "5400/0" means
5400, and "1230/1".."1230/5" are shares of parcel 1230 rather than parcels of their own.
A parcel is therefore matched by number and official area: first the number as written,
then any parcel with the same numerator, and the area decides.
"""

import re
import sqlite3
from dataclasses import dataclass, field
from datetime import date
from decimal import Decimal
from pathlib import Path

from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models import CadastralParcel, Plot, PlotKind, Variety, VarietyColor
from app.plots import service
from app.plots.naming import refresh_field_labels
from app.plots.service import ParcelInput, normalise_parcel_number

# Areas in the old database are rounded; 2 % covers that without mixing up neighbours.
AREA_TOLERANCE = 0.02
_ROOTSTOCK = re.compile(r"^(\d+|SO)\s*([A-Z]+|\d+)$")


@dataclass
class WeingutReport:
    varieties_created: int = 0
    plots_created: int = 0
    parcels_matched: int = 0
    # (plot, number in Weingut.db, official number)
    renumbered: list[tuple[str, str, str]] = field(default_factory=list)
    # (plot, number) without an official parcel; taken over with the share only
    unmatched: list[tuple[str, str]] = field(default_factory=list)
    needs_review: list[str] = field(default_factory=list)
    skipped: list[str] = field(default_factory=list)


def normalise_rootstock(value: str) -> str:
    """'5BB' -> '5 BB', 'SO4' -> 'SO 4'; combinations like '5 C/5BB' stay as written."""
    value = " ".join(value.split())
    match = _ROOTSTOCK.match(value)
    return f"{match[1]} {match[2]}" if match else value


def _connect(path: Path) -> sqlite3.Connection:
    con = sqlite3.connect(f"file:{path}?mode=ro", uri=True)
    con.row_factory = sqlite3.Row
    return con


def _close_enough(a: float, b: float) -> bool:
    return abs(a - b) <= AREA_TOLERANCE * max(a, b)


async def _match_parcel(
    session: AsyncSession, district: str, number: str, area: float
) -> CadastralParcel | None:
    label = normalise_parcel_number(number)
    numerator = label.split("/")[0]
    candidates = list(
        await session.scalars(
            select(CadastralParcel).where(
                CadastralParcel.district_number == district,
                (CadastralParcel.label == label) | (CadastralParcel.numerator == int(numerator))
                if numerator.isdigit()
                else CadastralParcel.label == label,
            )
        )
    )
    exact = [c for c in candidates if c.label == label]
    if exact and _close_enough(float(exact[0].area_m2_official), area):
        return exact[0]
    by_area = sorted(
        (c for c in candidates if _close_enough(float(c.area_m2_official), area)),
        key=lambda c: abs(float(c.area_m2_official) - area),
    )
    if len(by_area) == 1:
        return by_area[0]
    if len(by_area) > 1:
        best, second = (abs(float(c.area_m2_official) - area) for c in by_area[:2])
        if best < second:
            return by_area[0]
    return exact[0] if exact else None


async def import_weingut(
    session: AsyncSession, path: Path, *, require_empty: bool = True
) -> WeingutReport:
    """Create varieties and plots from `path`; the caller commits or rolls back.

    Runs only while there are no plots, so it cannot create everything twice.
    """
    if require_empty and await session.scalar(select(func.count()).select_from(Plot)):
        raise ValueError("plots already exist; the takeover only runs on an empty plot list")
    report = WeingutReport()
    con = _connect(path)
    try:
        varieties = await _import_varieties(session, con, report)
        layouts = {r["einheit_id"]: r for r in con.execute("SELECT * FROM einheit_layout")}
        parcels: dict[int, list[sqlite3.Row]] = {}
        for row in con.execute('SELECT * FROM "stück" ORDER BY id'):
            parcels.setdefault(row["einheit_id"], []).append(row)

        for unit in con.execute("SELECT * FROM einheit ORDER BY id"):
            name = " ".join(unit["beschreibung"].split())
            if unit["id"] not in parcels:
                report.skipped.append(name)
                continue
            await _import_unit(
                session, unit, name, parcels[unit["id"]], layouts.get(unit["id"]), varieties, report
            )
        await refresh_field_labels(session)
    finally:
        con.close()
    return report


async def _import_varieties(
    session: AsyncSession, con: sqlite3.Connection, report: WeingutReport
) -> dict[int, Variety]:
    existing = {v.name: v for v in await session.scalars(select(Variety))}
    result: dict[int, Variety] = {}
    for row in con.execute('SELECT id, name, "färbe" AS color FROM rebsorte'):
        name = " ".join((row["name"] or "").split())
        if not name:
            continue
        variety = existing.get(name)
        if variety is None:
            color = VarietyColor.red if row["color"] == 1 else VarietyColor.white
            variety = Variety(name=name, color=color)
            session.add(variety)
            existing[name] = variety
            report.varieties_created += 1
        result[row["id"]] = variety
    await session.flush()
    return result


def _field_name(unit: sqlite3.Row) -> str | None:
    """Gewanne; older copies of Weingut.db have no such column."""
    if "gewann" not in unit.keys():  # noqa: SIM118  # `in` on a Row looks at the values
        return None
    return " ".join((unit["gewann"] or "").split()) or None


async def _import_unit(
    session: AsyncSession,
    unit: sqlite3.Row,
    name: str,
    rows: list[sqlite3.Row],
    layout: sqlite3.Row | None,
    varieties: dict[int, Variety],
    report: WeingutReport,
) -> None:
    inputs: dict[str, ParcelInput] = {}
    for row in rows:
        district = str(row["gemarkung_nr"])
        number = str(row["flurstück_nr"])
        match = await _match_parcel(session, district, number, float(row["flurstücksgröse"]))
        if match is None:
            report.unmatched.append((name, number))
        else:
            report.parcels_matched += 1
            if match.label != number:
                report.renumbered.append((name, number, match.label))
        key = match.id if match else f"{district}:{number}"
        if key in inputs:
            # Several shares of one parcel in the same plot, e.g. "2323/1" and "2323/2".
            existing = inputs[key]
            existing.share_m2 = (existing.share_m2 or Decimal(0)) + Decimal(row["flächengröße"])
            continue
        inputs[key] = ParcelInput(
            district_number=district,
            parcel_number=number,
            cadastral_parcel_id=match.id if match else None,
            district=str(row["gemarkung"]),
            share_m2=Decimal(row["flächengröße"]),
            site_name=str(row["lagenname"]) or None,
            site_number=str(row["lage_nr"]) or None,
            owned=row["eigentümer"] == 1,
            cooperative_delivery=row["zgm"] == 1,
        )

    year = int(unit["pflanzjahr_id"]) if str(unit["pflanzjahr_id"]).isdigit() else None
    variety = varieties.get(unit["rebsorte_id"])
    plot = Plot(
        name=name,
        field_name=_field_name(unit),
        kind=PlotKind.vineyard,
        variety_id=variety.id if variety else None,
        rootstock=normalise_rootstock(unit["unterlage"]) or None,
        planting_year=year,
        # The period starts with the planting; without a year it starts with the takeover.
        valid_from=date(year, 1, 1) if year else date.today(),
        row_count=layout["zeilen"] if layout and layout["zeilen"] else None,
        vine_spacing_m=(
            Decimal(str(layout["pflanzabstand"])) if layout and layout["pflanzabstand"] else None
        ),
    )
    parcel_inputs = list(inputs.values())
    if all(i.cadastral_parcel_id is None for i in parcel_inputs):
        report.skipped.append(name)
        return
    # Parcels without an official outline are missing from the geometry.
    plot.geometry_needs_review = any(i.cadastral_parcel_id is None for i in parcel_inputs)
    await service.create_plot(session, plot, parcel_inputs, None)
    report.plots_created += 1
    if plot.geometry_needs_review:
        report.needs_review.append(name)
