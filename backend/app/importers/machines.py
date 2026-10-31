"""One-off takeover of machines from `Weingut.db` (table `maschinen`, ADR-030).

The kind is not in the old database and stays empty until the farm manager sets it.
Running it again adds nothing: a machine with the same name and purchase date is kept.
"""

import sqlite3
from dataclasses import dataclass, field
from datetime import date, datetime
from decimal import Decimal
from pathlib import Path

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models import Machine


@dataclass
class MachineReport:
    created: list[str] = field(default_factory=list)
    skipped: list[str] = field(default_factory=list)


def _date(value: str | None) -> date | None:
    return datetime.fromisoformat(value).date() if value else None


def read_machines(source: Path) -> list[sqlite3.Row]:
    """Rows of `maschinen`; the file is opened read-only."""
    if not source.is_file():
        raise ValueError(f"{source} nicht gefunden")
    con = sqlite3.connect(f"file:{source}?mode=ro", uri=True)
    con.row_factory = sqlite3.Row
    try:
        return con.execute(
            "SELECT name, kosten, kauf_datum, lebensdauer FROM maschinen ORDER BY id"
        ).fetchall()
    finally:
        con.close()


async def import_machines(session: AsyncSession, source: Path) -> MachineReport:
    rows = read_machines(source)
    existing = {(m.name, m.purchase_date) for m in await session.scalars(select(Machine))}
    report = MachineReport()
    for row in rows:
        name = " ".join(str(row["name"]).split())
        bought = _date(row["kauf_datum"])
        if (name, bought) in existing:
            report.skipped.append(name)
            continue
        session.add(
            Machine(
                name=name,
                purchase_date=bought,
                purchase_price=None if row["kosten"] is None else Decimal(str(row["kosten"])),
                service_life_years=row["lebensdauer"],
            )
        )
        existing.add((name, bought))
        report.created.append(name)
    await session.flush()
    return report
