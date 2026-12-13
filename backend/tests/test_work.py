"""Work types and machines (docs/SPEC.md §4, ADR-030)."""

import sqlite3
from pathlib import Path

import pytest
from httpx import AsyncClient
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker

from app.importers.machines import import_machines
from tests.conftest import AdminLogin, enrolled_device
from tests.test_sync import pull_all

WORK_TYPES = "/api/v1/admin/work-types"
MACHINES = "/api/v1/admin/machines"


async def test_start_list_reaches_every_role(
    client: AsyncClient, admin: AdminLogin, sessionmaker: async_sessionmaker[AsyncSession]
) -> None:
    seasonal = await enrolled_device(client, admin, sessionmaker)

    rows = [
        c for c in await pull_all(client, seasonal["access_token"]) if c["table"] == "work_types"
    ]

    by_key = {c["data"]["key"]: c["data"] for c in rows}
    assert by_key["pruning"]["name_l10n"] == {
        "de": "Rebschnitt",
        "en": "Pruning",
        "pl": "Cięcie winorośli",
        "ro": "Tăierea viței",
    }
    assert by_key["plant_protection"]["category"] == "spray"
    assert by_key["workshop"]["counts_area"] is False
    assert len([k for k in by_key if k]) == 55  # start list, ADR-059 and ADR-097
    assert by_key["rotary_harrowing"]["work_group"] == "soil"
    assert by_key["rotary_harrowing"]["branch"] is None
    assert by_key["ploughing"]["branch"] == "arable"
    assert by_key["hedging"]["branch"] == "vineyard"


async def test_admin_edits_work_types(client: AsyncClient, admin: AdminLogin) -> None:
    missing_german = {"name_l10n": {"en": "Bird nets"}, "category": "manual"}
    response = await client.post(WORK_TYPES, json=missing_german, headers=admin.headers)
    assert response.status_code == 422

    body = {"name_l10n": {"de": " Vogelnetze ", "en": ""}, "category": "manual"}
    created = (await client.post(WORK_TYPES, json=body, headers=admin.headers)).json()
    assert created["name_l10n"] == {"de": "Vogelnetze"}
    assert created["key"] is None
    assert created["counts_area"] is True
    assert created["work_group"] is None
    assert created["branch"] is None

    url = f"{WORK_TYPES}/{created['id']}"
    stale = await client.patch(url, json={"version": 0, "active": False}, headers=admin.headers)
    assert stale.status_code == 409
    changed = await client.patch(
        url,
        json={"version": created["version"], "active": False, "counts_area": False},
        headers=admin.headers,
    )
    assert changed.json()["active"] is False
    assert changed.json()["counts_area"] is False
    sorted_in = await client.patch(
        url,
        json={
            "version": changed.json()["version"],
            "work_group": "protection",
            "branch": "vineyard",
        },
        headers=admin.headers,
    )
    assert sorted_in.json()["work_group"] == "protection"
    assert sorted_in.json()["branch"] == "vineyard"
    renamed = await client.patch(
        url,
        json={"version": sorted_in.json()["version"], "name_l10n": {"de": "Netze"}},
        headers=admin.headers,
    )
    assert renamed.json()["branch"] == "vineyard"  # untouched when not sent
    both = await client.patch(
        url, json={"version": renamed.json()["version"], "branch": None}, headers=admin.headers
    )
    assert both.json()["branch"] is None
    assert both.json()["work_group"] == "protection"
    listed = (await client.get(WORK_TYPES, headers=admin.headers)).json()
    assert any(t["id"] == created["id"] and not t["active"] for t in listed)


async def test_machines_keep_prices_on_the_server(
    client: AsyncClient, admin: AdminLogin, sessionmaker: async_sessionmaker[AsyncSession]
) -> None:
    body = {"name": "Fendt 211 V", "purchase_price": 98000, "purchase_date": "2024-03-01"}
    machine = (await client.post(MACHINES, json=body, headers=admin.headers)).json()
    assert machine["kind"] is None

    url = f"{MACHINES}/{machine['id']}"
    set_kind = {"version": machine["version"], "kind": "tractor", "hour_meter_start": 120.5}
    machine = (await client.patch(url, json=set_kind, headers=admin.headers)).json()
    assert machine["kind"] == "tractor"
    assert machine["purchase_price"] == "98000.00"
    cleared = await client.patch(
        url, json={"version": machine["version"], "kind": None}, headers=admin.headers
    )
    assert cleared.json()["kind"] is None
    assert cleared.json()["name"] == "Fendt 211 V"

    staff = await enrolled_device(client, admin, sessionmaker)
    pulled = next(
        c for c in await pull_all(client, staff["access_token"]) if c["id"] == machine["id"]
    )
    assert pulled["data"]["hour_meter_start"] == 120.5
    assert "purchase_price" not in pulled["data"]


async def test_only_admin_edits(
    client: AsyncClient, admin: AdminLogin, sessionmaker: async_sessionmaker[AsyncSession]
) -> None:
    staff = await enrolled_device(client, admin, sessionmaker)
    headers = {"Authorization": f"Bearer {staff['access_token']}"}

    assert (await client.get(MACHINES, headers=headers)).status_code == 403
    body = {"name_l10n": {"de": "X"}, "category": "other"}
    assert (await client.post(WORK_TYPES, json=body, headers=headers)).status_code == 403


def _weingut(path: Path) -> Path:
    con = sqlite3.connect(path)
    con.execute(
        "CREATE TABLE maschinen (id INTEGER PRIMARY KEY, name TEXT, kosten REAL, "
        "kauf_datum TEXT, lebensdauer INTEGER, lebensstunden INTEGER)"
    )
    con.executemany(
        "INSERT INTO maschinen (name, kosten, kauf_datum, lebensdauer) VALUES (?, ?, ?, ?)",
        [
            ("Claas Arion 530", 107100, "2019-03-18 00:00:00", 10),
            ("Mulcher  Fehrenbach ", 3900, "2012-06-08 00:00:00", 20),
            ("Mulcher Fehrenbach", 6900, "2021-05-21 00:00:00", 20),
        ],
    )
    con.commit()
    con.close()
    return path


async def test_machines_are_taken_over_once_from_weingut_db(
    sessionmaker: async_sessionmaker[AsyncSession], tmp_path: Path
) -> None:
    source = _weingut(tmp_path / "Weingut.db")

    async with sessionmaker() as session:
        first = await import_machines(session, source)
        await session.commit()
    async with sessionmaker() as session:
        again = await import_machines(session, source)
        await session.commit()

    assert first.created == ["Claas Arion 530", "Mulcher Fehrenbach", "Mulcher Fehrenbach"]
    assert again.created == []
    assert len(again.skipped) == 3


async def test_missing_file_is_reported(
    sessionmaker: async_sessionmaker[AsyncSession], tmp_path: Path
) -> None:
    async with sessionmaker() as session:
        with pytest.raises(ValueError, match="nicht gefunden"):
            await import_machines(session, tmp_path / "nope.db")
