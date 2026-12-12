"""Reconciliation with Weingut.db (ADR-045)."""

import sqlite3
import uuid
from collections.abc import AsyncIterator
from pathlib import Path
from typing import Any

import pytest
from httpx import AsyncClient
from sqlalchemy import delete, select
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker

from app.farm import Modules, store_modules
from app.importers.weingut import import_weingut
from app.models import (
    FarmSetting,
    Plot,
    PlotParcel,
    WeingutHint,
    WeingutKind,
    WeingutLink,
    WeingutOp,
    WeingutUpload,
)
from app.weingut.compare import Direction, compare
from app.weingut.service import auto_links
from tests.conftest import DISTRICT, AdminLogin
from tests.test_weingut_import import SCHEMA


@pytest.fixture(autouse=True)
async def weingut_module_on(sessionmaker: async_sessionmaker[AsyncSession]) -> AsyncIterator[None]:
    """The weingut module is off on a new installation (ADR-093)."""
    async with sessionmaker() as session:
        await store_modules(session, Modules(weingut=True))
        await session.commit()
    yield
    async with sessionmaker() as session:
        await session.execute(delete(FarmSetting).where(FarmSetting.key == "modules"))
        await session.commit()


URL = "/api/v1/admin/weingut"


def test_compare_tells_which_side_changed() -> None:
    base = {"a": 1, "b": 1, "c": 1, "d": 1}
    changes, agreed = compare(
        {"a": 1, "b": 2, "c": 1, "d": 3, "e": 5},
        {"a": 1, "b": 1, "c": 2, "d": 4, "e": 6},
        base,
    )
    assert [(c.field, c.direction) for c in changes] == [
        ("b", Direction.to_app),
        ("c", Direction.to_weingut),
        ("d", Direction.conflict),
        ("e", Direction.differs),
    ]
    assert agreed == base


def test_compare_agrees_and_forgets_fields_gone_everywhere() -> None:
    changes, agreed = compare({"a": 2}, {"a": 2}, {"a": 1, "gone": 1})
    assert changes == []
    assert agreed == {"a": 2}


def test_units_on_shares_of_one_parcel_link_by_variety() -> None:
    """Several units with one name on shares of one parcel, as "viele Sorten"."""
    parcel = {"parcel:5386/1230": {"share_m2": 1000.0}}

    def unit(name: str, variety: str, year: int) -> tuple[str, dict[str, Any]]:
        return name, {"name": name, "variety": variety, "planting_year": year, **parcel}

    weingut = {
        30: unit("viele Sorten", "Ortega", 1992),
        31: unit("viele Sorten", "Huxelrebe", 1999),
        33: unit("viele Sorten", "Dornfelder", 1992),
        34: unit("viele Sorten", "Dornfelder", 2010),
    }
    ids = [uuid.uuid4() for _ in range(4)]
    app = {
        ids[0]: unit("viele Sorten Orthega", "Ortega", 1992),
        ids[1]: unit("viele Sorten", "Huxelrebe", 1999),
        ids[2]: unit("viele Sorten", "Dornfelder", 2010),
        ids[3]: unit("viele Sorten", "Dornfelder", 1992),
    }
    pairs = set(auto_links(WeingutKind.plot, weingut, app))
    assert pairs == {(30, ids[0]), (31, ids[1]), (33, ids[3]), (34, ids[2])}

    # Without anything to tell them apart, nothing is linked.
    twins = {ids[0]: unit("x", "Ortega", 1992), ids[1]: unit("x", "Ortega", 1992)}
    assert auto_links(WeingutKind.plot, {40: unit("x", "Ortega", 1992)}, twins) == []


class Weingut:
    """A small Weingut.db with names unique to the test, as the database is shared."""

    def __init__(self, path: Path) -> None:
        self.path = path
        self.tag = uuid.uuid4().hex[:6]
        con = sqlite3.connect(path)
        con.executescript(SCHEMA)
        con.execute(
            "CREATE TABLE maschinen (id INTEGER PRIMARY KEY, name TEXT, kosten INTEGER, "
            "kauf_datum TEXT, lebensdauer INTEGER, lebensstunden INTEGER)"
        )
        con.executemany(
            "INSERT INTO rebsorte VALUES (?, ?, ?)",
            [(1, self.name("Riesling"), 0), (2, self.name("Dornfelder"), 1)],
        )
        con.executemany(
            "INSERT INTO einheit VALUES (?, ?, ?, ?, ?, ?)",
            [
                (1, self.name("Am Berg"), 1, "5BB", "2013", 0),
                (2, self.name("Geteilt"), 2, "SO4", "2020", 0),
            ],
        )
        s = DISTRICT
        con.executemany(
            'INSERT INTO "stück" VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
            [
                (1, 1, s, "Testdorf", "Steingebiss", 810307, "100", 8100, 8100, 1, 1),
                (2, 1, s, "Testdorf", "Steingebiss", 810307, "101/0", 8100, 8100, 0, 0),
                (3, 2, s, "Testdorf", "Kirchberg", 810400, "103/1", 8100, 3000, 1, 0),
                (4, 2, s, "Testdorf", "Kirchberg", 810400, "103/2", 8100, 2000, 1, 0),
            ],
        )
        con.execute("INSERT INTO einheit_layout VALUES (1, 1, 16200, 190, 85, 37, 1.2, 0)")
        con.execute(
            "INSERT INTO maschinen VALUES (1, ?, 50000, '2015-03-01', 15, NULL)",
            (self.name("Schlepper"),),
        )
        con.commit()
        con.close()

    def name(self, text: str) -> str:
        return f"{text} {self.tag}"

    def sql(self, statement: str, *args: Any) -> None:
        con = sqlite3.connect(self.path)
        con.execute(statement, args)
        con.commit()
        con.close()


@pytest.fixture
async def weingut(sessionmaker: async_sessionmaker[AsyncSession], tmp_path: Path) -> Weingut:
    """Plots taken over from a fresh Weingut.db, and no links yet."""
    db = Weingut(tmp_path / "Weingut.db")
    async with sessionmaker() as session:
        for table in (WeingutOp, WeingutHint, WeingutLink, WeingutUpload):
            await session.execute(delete(table))
        await import_weingut(session, db.path, require_empty=False)
        await session.commit()
    return db


async def upload(client: AsyncClient, admin: AdminLogin, db: Weingut) -> dict[str, Any]:
    response = await client.put(
        f"{URL}/upload", content=db.path.read_bytes(), headers=admin.headers
    )
    assert response.status_code == 200, response.text
    return dict(response.json())


async def hints(client: AsyncClient, admin: AdminLogin, db: Weingut) -> list[dict[str, Any]]:
    """Open hints about rows of this test."""
    response = await client.get(f"{URL}/hints", headers=admin.headers)
    assert response.status_code == 200
    return [h for h in response.json() if h["label"].endswith(db.tag)]


async def plot(sessionmaker: async_sessionmaker[AsyncSession], name: str) -> Plot:
    async with sessionmaker() as session:
        found = await session.scalar(select(Plot).where(Plot.name == name, Plot.valid_to.is_(None)))
        assert found is not None
        return found


pytestmark = pytest.mark.usefixtures("cadastre")


async def test_first_upload_links_the_takeover_without_hints(
    client: AsyncClient, admin: AdminLogin, weingut: Weingut
) -> None:
    summary = await upload(client, admin, weingut)
    # Two varieties, two plots; the machine was not taken over yet.
    assert summary["linked"] == 4
    assert [(h["direction"], h["kind"]) for h in await hints(client, admin, weingut)] == [
        ("new_in_weingut", "machine")
    ]


async def test_change_in_weingut_is_taken_into_the_app(
    client: AsyncClient,
    admin: AdminLogin,
    weingut: Weingut,
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    await upload(client, admin, weingut)
    weingut.sql("UPDATE einheit SET unterlage = '125AA' WHERE id = 1")
    await upload(client, admin, weingut)

    [hint] = [h for h in await hints(client, admin, weingut) if h["kind"] == "plot"]
    assert (hint["field"], hint["direction"]) == ("rootstock", "to_app")
    assert (hint["weingut_value"], hint["app_value"]) == ("125 AA", "5 BB")
    response = await client.post(
        f"{URL}/hints/{hint['id']}/apply", json={"choice": "weingut"}, headers=admin.headers
    )
    assert response.status_code == 200, response.text
    assert (await plot(sessionmaker, weingut.name("Am Berg"))).rootstock == "125 AA"

    await upload(client, admin, weingut)
    assert [h for h in await hints(client, admin, weingut) if h["kind"] == "plot"] == []


async def test_change_in_app_becomes_an_op_for_the_imac(
    client: AsyncClient,
    admin: AdminLogin,
    weingut: Weingut,
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    await upload(client, admin, weingut)
    berg = await plot(sessionmaker, weingut.name("Am Berg"))
    response = await client.patch(
        f"/api/v1/admin/plots/{berg.id}",
        json={"version": berg.version, "row_count": 40},
        headers=admin.headers,
    )
    assert response.status_code == 200, response.text
    await upload(client, admin, weingut)

    [hint] = [h for h in await hints(client, admin, weingut) if h["kind"] == "plot"]
    assert (hint["field"], hint["direction"], hint["weingut_value"], hint["app_value"]) == (
        "row_count",
        "to_weingut",
        37,
        40,
    )
    await client.post(
        f"{URL}/hints/{hint['id']}/apply", json={"choice": "app"}, headers=admin.headers
    )
    [op] = (await client.get(f"{URL}/ops", headers=admin.headers)).json()
    # What a parcel row in Weingut.db would need, should one be added.
    assert op["details"][f"parcel:{DISTRICT}/100"]["parcel_area_m2"] == 8100
    assert (op["weingut_id"], op["field"], op["value"], op["label"]) == (
        1,
        "row_count",
        40,
        weingut.name("Am Berg"),
    )
    # Until the iMac has written it, the hint does not come back.
    await upload(client, admin, weingut)
    assert [h for h in await hints(client, admin, weingut) if h["kind"] == "plot"] == []

    weingut.sql("UPDATE einheit_layout SET zeilen = 40 WHERE einheit_id = 1")
    response = await client.post(f"{URL}/ops/{op['id']}/finish", json={}, headers=admin.headers)
    assert response.status_code == 204
    await upload(client, admin, weingut)
    assert [h for h in await hints(client, admin, weingut) if h["kind"] == "plot"] == []
    assert (await client.get(f"{URL}/ops", headers=admin.headers)).json() == []


async def test_both_sides_changed_is_a_conflict_and_ignoring_holds(
    client: AsyncClient,
    admin: AdminLogin,
    weingut: Weingut,
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    await upload(client, admin, weingut)
    berg = await plot(sessionmaker, weingut.name("Am Berg"))
    await client.patch(
        f"/api/v1/admin/plots/{berg.id}",
        json={"version": berg.version, "planting_year": 2014},
        headers=admin.headers,
    )
    weingut.sql("UPDATE einheit SET pflanzjahr_id = '2012' WHERE id = 1")
    await upload(client, admin, weingut)
    [hint] = [h for h in await hints(client, admin, weingut) if h["kind"] == "plot"]
    assert (hint["direction"], hint["weingut_value"], hint["app_value"], hint["base_value"]) == (
        "conflict",
        2012,
        2014,
        2013,
    )

    await client.post(f"{URL}/hints/{hint['id']}/ignore", headers=admin.headers)
    await upload(client, admin, weingut)
    assert [h for h in await hints(client, admin, weingut) if h["kind"] == "plot"] == []
    # A new value shows it again.
    weingut.sql("UPDATE einheit SET pflanzjahr_id = '2011' WHERE id = 1")
    await upload(client, admin, weingut)
    [again] = [h for h in await hints(client, admin, weingut) if h["kind"] == "plot"]
    assert again["weingut_value"] == 2011


async def test_parcel_moved_to_another_unit(
    client: AsyncClient,
    admin: AdminLogin,
    weingut: Weingut,
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    await upload(client, admin, weingut)
    weingut.sql('UPDATE "stück" SET einheit_id = 2 WHERE id = 2')
    await upload(client, admin, weingut)

    found = sorted(
        (h["label"], h["field"], h["weingut_value"] is None)
        for h in await hints(client, admin, weingut)
        if h["kind"] == "plot"
    )
    field = f"parcel:{DISTRICT}/101"
    assert found == [
        (weingut.name("Am Berg"), field, True),
        (weingut.name("Geteilt"), field, False),
    ]
    for h in await hints(client, admin, weingut):
        if h["kind"] == "plot":
            response = await client.post(
                f"{URL}/hints/{h['id']}/apply", json={"choice": "weingut"}, headers=admin.headers
            )
            assert response.status_code == 200, response.text

    async with sessionmaker() as session:
        numbers = {
            name: sorted(
                (
                    await session.scalars(
                        select(PlotParcel.parcel_number).where(
                            PlotParcel.plot_id == (await plot(sessionmaker, name)).id,
                            PlotParcel.active,
                        )
                    )
                ).all()
            )
            for name in (weingut.name("Am Berg"), weingut.name("Geteilt"))
        }
    assert numbers == {weingut.name("Am Berg"): ["100"], weingut.name("Geteilt"): ["101", "103"]}
    await upload(client, admin, weingut)
    assert [h for h in await hints(client, admin, weingut) if h["kind"] == "plot"] == []


async def test_new_machine_is_created_and_linked(
    client: AsyncClient, admin: AdminLogin, weingut: Weingut
) -> None:
    await upload(client, admin, weingut)
    [hint] = await hints(client, admin, weingut)
    response = await client.post(
        f"{URL}/hints/{hint['id']}/apply", json={"choice": "weingut"}, headers=admin.headers
    )
    assert response.status_code == 200, response.text
    summary = await upload(client, admin, weingut)
    assert summary["linked"] == 5
    assert await hints(client, admin, weingut) == []


async def test_upload_must_be_a_sqlite_file(client: AsyncClient, admin: AdminLogin) -> None:
    response = await client.put(f"{URL}/upload", content=b"not a database", headers=admin.headers)
    assert response.status_code == 422
    assert response.json()["code"] == "weingut_not_sqlite"
