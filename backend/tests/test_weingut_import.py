"""Takeover from Weingut.db (ADR-022)."""

import sqlite3
from pathlib import Path

import pytest
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker

from app.importers.weingut import import_weingut, normalise_rootstock
from app.models import Plot, PlotParcel, Variety, VarietyColor
from tests.conftest import DISTRICT

SCHEMA = """
CREATE TABLE rebsorte (id INTEGER PRIMARY KEY, name TEXT, "färbe" INTEGER);
CREATE TABLE einheit (id INTEGER PRIMARY KEY, beschreibung TEXT, rebsorte_id INTEGER,
    unterlage TEXT, pflanzjahr_id TEXT, ersetzt INTEGER DEFAULT 0);
CREATE TABLE "stück" (id INTEGER PRIMARY KEY, einheit_id INTEGER, gemarkung_nr INTEGER,
    gemarkung TEXT, lagenname TEXT, lage_nr INTEGER, "flurstück_nr" TEXT,
    "flurstücksgröse" INTEGER, "flächengröße" INTEGER, "eigentümer" INTEGER, zgm INTEGER);
CREATE TABLE einheit_layout (id INTEGER PRIMARY KEY, einheit_id INTEGER, "große" INTEGER,
    "länge" INTEGER, breite INTEGER, zeilen INTEGER, pflanzabstand REAL, spitze INTEGER);
"""


def write_weingut(path: Path) -> Path:
    con = sqlite3.connect(path)
    con.executescript(SCHEMA)
    con.executemany(
        "INSERT INTO rebsorte VALUES (?, ?, ?)",
        [(1, "Testriesling", 0), (2, "Testdornfelder", 1)],
    )
    con.executemany(
        "INSERT INTO einheit VALUES (?, ?, ?, ?, ?, ?)",
        [
            (1, "Am  Berg", 1, "5BB", "2013", 0),
            (2, "Geteilt", 2, "SO4", "2020", 0),
            (3, "Alt", 1, "5 C", "1990", 1),
        ],
    )
    s = DISTRICT
    con.executemany(
        'INSERT INTO "stück" VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
        [
            # whole parcels, one written with "/0"
            (1, 1, s, "Testdorf", "Steingebiss", 810307, "100", 8100, 8100, 1, 1),
            (2, 1, s, "Testdorf", "Steingebiss", 810307, "101/0", 8100, 8100, 0, 0),
            # two shares of parcel 103 written as "103/1" and "103/2", plus one not in cadastre
            (3, 2, s, "Testdorf", "Kirchberg", 810400, "103/1", 8100, 3000, 1, 0),
            (4, 2, s, "Testdorf", "Kirchberg", 810400, "103/2", 8100, 2000, 1, 0),
            (5, 2, s, "Testdorf", "Kirchberg", 810400, "777", 500, 500, 0, 0),
        ],
    )
    con.execute("INSERT INTO einheit_layout VALUES (1, 1, 16200, 190, 85, 37, 1.2, 0)")
    con.commit()
    con.close()
    return path


def test_rootstock_spelling_is_unified() -> None:
    assert normalise_rootstock("5BB") == "5 BB"
    assert normalise_rootstock("SO4") == "SO 4"
    assert normalise_rootstock("125AA") == "125 AA"
    assert normalise_rootstock("5 C/5BB") == "5 C/5BB"
    assert normalise_rootstock("Binova") == "Binova"


@pytest.mark.usefixtures("cadastre")
async def test_units_become_plots_with_matched_parcels(
    sessionmaker: async_sessionmaker[AsyncSession], tmp_path: Path
) -> None:
    source = write_weingut(tmp_path / "Weingut.db")

    async with sessionmaker() as session:
        report = await import_weingut(session, source, require_empty=False)
        await session.commit()

    assert report.plots_created == 2
    assert report.skipped == ["Alt"]
    assert ("Geteilt", "103/1", "103") in report.renumbered
    assert report.unmatched == [("Geteilt", "777")]
    assert report.needs_review == ["Geteilt"]
    async with sessionmaker() as session:
        plots = {
            p.name: p
            for p in await session.scalars(
                select(Plot).where(Plot.name.in_(["Am Berg", "Geteilt"]))
            )
        }
        berg, geteilt = plots["Am Berg"], plots["Geteilt"]
        assert berg.rootstock == "5 BB"
        assert berg.planting_year == 2013
        assert berg.row_count == 37
        assert float(berg.vine_spacing_m or 0) == 1.2
        assert berg.geometry_needs_review is False
        assert float(berg.area_m2_official or 0) == 16_200
        variety = await session.get(Variety, berg.variety_id)
        assert variety is not None
        assert variety.color == VarietyColor.white

        parcels = list(
            await session.scalars(
                select(PlotParcel)
                .where(PlotParcel.plot_id == geteilt.id)
                .order_by(PlotParcel.parcel_number)
            )
        )
        # Both shares of 103 are merged into one row
        assert [(p.parcel_number, float(p.share_m2)) for p in parcels] == [
            ("103", 5000.0),
            ("777", 500.0),
        ]
        assert parcels[0].site_name == "Kirchberg"
        assert parcels[0].owned is True
        assert parcels[1].cadastral_parcel_id is None


@pytest.mark.usefixtures("cadastre")
async def test_takeover_refuses_when_plots_exist(
    sessionmaker: async_sessionmaker[AsyncSession], tmp_path: Path
) -> None:
    source = write_weingut(tmp_path / "Weingut.db")

    async with sessionmaker() as session:
        await import_weingut(session, source, require_empty=False)
        await session.flush()
        with pytest.raises(ValueError, match="plots already exist"):
            await import_weingut(session, source)
        await session.rollback()
