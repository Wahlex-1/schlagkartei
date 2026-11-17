"""The parts of `Weingut.db` that the app also has, as comparable values (ADR-045).

Read-only. Names, rootstocks and parcel numbers are written as the takeover wrote
them (ADR-022), so unchanged data compares equal.
"""

import sqlite3
from dataclasses import dataclass, field
from datetime import datetime
from pathlib import Path
from typing import Any

from app.importers.weingut import normalise_rootstock
from app.plots.service import normalise_parcel_number
from app.weingut.compare import Values

SQLITE_MAGIC = b"SQLite format 3\x00"
PARCEL_PREFIX = "parcel:"


def clean(text: object) -> str | None:
    value = " ".join(str(text).split()) if text is not None else ""
    return value or None


def number(value: object, digits: int = 2) -> float | None:
    """Decimals as plain numbers, so 1.2 and Decimal('1.20') compare equal."""
    if value is None or value == "":
        return None
    return round(float(str(value)), digits)


def _date(value: object) -> str | None:
    text = clean(value)
    return datetime.fromisoformat(text).date().isoformat() if text else None


def _year(value: object) -> int | None:
    text = clean(value)
    return int(text) if text and text.isdigit() else None


@dataclass
class ParcelRow:
    """One row of `stück`; several rows may be shares of one official parcel."""

    id: int
    unit_id: int
    district_number: str
    district: str | None
    number: str
    parcel_area_m2: float
    share_m2: float
    site_name: str | None
    site_number: str | None
    owned: bool
    cooperative_delivery: bool


@dataclass
class Snapshot:
    varieties: dict[int, Values] = field(default_factory=dict)
    machines: dict[int, Values] = field(default_factory=dict)
    # Fields of the unit without its parcels.
    units: dict[int, Values] = field(default_factory=dict)
    parcels: list[ParcelRow] = field(default_factory=list)


def is_sqlite(head: bytes) -> bool:
    return head.startswith(SQLITE_MAGIC)


def read_snapshot(path: Path) -> Snapshot:
    con = sqlite3.connect(f"file:{path}?mode=ro", uri=True)
    con.row_factory = sqlite3.Row
    try:
        if con.execute("PRAGMA quick_check").fetchone()[0] != "ok":
            raise ValueError("damaged")
        return _read(con)
    finally:
        con.close()


def _read(con: sqlite3.Connection) -> Snapshot:
    snap = Snapshot()
    names: dict[int, str | None] = {}
    for row in con.execute('SELECT id, name, "färbe" AS color FROM rebsorte'):
        name = clean(row["name"])
        names[row["id"]] = name
        if name:
            snap.varieties[row["id"]] = {
                "name": name,
                "color": "red" if row["color"] == 1 else "white",
            }
    for row in con.execute("SELECT * FROM maschinen"):
        snap.machines[row["id"]] = {
            "name": clean(row["name"]),
            "purchase_date": _date(row["kauf_datum"]),
            "purchase_price": number(row["kosten"]),
            "service_life_years": row["lebensdauer"],
        }
    layouts = {r["einheit_id"]: r for r in con.execute("SELECT * FROM einheit_layout")}
    for row in con.execute("SELECT * FROM einheit"):
        layout = layouts.get(row["id"])
        snap.units[row["id"]] = {
            "name": clean(row["beschreibung"]),
            # Gewanne; older copies of Weingut.db have no such column.
            "field_name": clean(row["gewann"]) if "gewann" in row.keys() else None,  # noqa: SIM118
            "variety": names.get(row["rebsorte_id"]),
            "rootstock": normalise_rootstock(row["unterlage"] or "") or None,
            "planting_year": _year(row["pflanzjahr_id"]),
            "row_count": (layout["zeilen"] or None) if layout else None,
            "vine_spacing_m": number(layout["pflanzabstand"] or None) if layout else None,
        }
    for row in con.execute('SELECT * FROM "stück" ORDER BY id'):
        snap.parcels.append(
            ParcelRow(
                id=row["id"],
                unit_id=row["einheit_id"],
                district_number=str(row["gemarkung_nr"]),
                district=clean(row["gemarkung"]),
                number=normalise_parcel_number(str(row["flurstück_nr"])),
                parcel_area_m2=float(row["flurstücksgröse"]),
                share_m2=float(row["flächengröße"]),
                site_name=clean(row["lagenname"]),
                site_number=clean(row["lage_nr"]),
                owned=row["eigentümer"] == 1,
                cooperative_delivery=row["zgm"] == 1,
            )
        )
    return snap


def parcel_field(district_number: str, label: str) -> str:
    return f"{PARCEL_PREFIX}{district_number}/{label}"


def parcel_value(
    share_m2: float, site_name: Any, site_number: Any, owned: Any, cooperative: Any
) -> Values:
    return {
        "share_m2": number(share_m2, 0),
        "site_name": clean(site_name),
        "site_number": clean(site_number),
        "owned": owned,
        "cooperative_delivery": cooperative,
    }
