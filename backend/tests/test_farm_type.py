"""Vineyard, arable or both: chosen on the first sign-in (ADR-061)."""

from httpx import AsyncClient
from sqlalchemy import delete
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker

from app.models import FarmSetting, UserRole
from tests.conftest import AdminLogin, bearer, enrolled_device
from tests.test_sync import pull_all

URL = "/api/v1/settings/farm-type"
ADMIN_URL = "/api/v1/admin/settings/farm-type"


async def test_choose_farm_type_and_devices_receive_it(
    client: AsyncClient, admin: AdminLogin, sessionmaker: async_sessionmaker[AsyncSession]
) -> None:
    async with sessionmaker() as session:
        await session.execute(delete(FarmSetting).where(FarmSetting.key == "farm_type"))
        await session.commit()
    staff = await enrolled_device(client, admin, sessionmaker, UserRole.staff)
    staff_headers = bearer(staff["access_token"])

    # Not chosen yet: everything is shown.
    before = (await client.get(URL, headers=staff_headers)).json()
    assert before == {"chosen": False, "vineyard": True, "arable": True, "version": None}

    only_staff = await client.put(
        ADMIN_URL, json={"version": None, "vineyard": True, "arable": False}, headers=staff_headers
    )
    assert only_staff.status_code == 403
    nothing = await client.put(
        ADMIN_URL, json={"version": None, "vineyard": False, "arable": False}, headers=admin.headers
    )
    assert nothing.status_code == 422
    assert nothing.json()["code"] == "farm_type_empty"

    chosen = await client.put(
        ADMIN_URL, json={"version": None, "vineyard": False, "arable": True}, headers=admin.headers
    )
    assert chosen.status_code == 200, chosen.text
    assert chosen.json() == {"chosen": True, "vineyard": False, "arable": True, "version": 1}
    stale = await client.put(
        ADMIN_URL, json={"version": None, "vineyard": True, "arable": True}, headers=admin.headers
    )
    assert stale.status_code == 409

    assert (await client.get(URL, headers=staff_headers)).json()["chosen"] is True
    rows = await pull_all(client, staff["access_token"])
    [setting] = [
        r for r in rows if r["table"] == "farm_settings" and r["data"]["key"] == "farm_type"
    ]
    assert setting["data"]["value"] == {"vineyard": False, "arable": True}

    changed = await client.put(
        ADMIN_URL, json={"version": 1, "vineyard": True, "arable": True}, headers=admin.headers
    )
    assert changed.json()["version"] == 2


async def test_farm_details_stay_on_the_server(
    client: AsyncClient, admin: AdminLogin, sessionmaker: async_sessionmaker[AsyncSession]
) -> None:
    """Name, address and Betriebsnummer are not needed on any device."""
    farm = (await client.get("/api/v1/admin/settings/farm", headers=admin.headers)).json()
    saved = await client.put(
        "/api/v1/admin/settings/farm",
        json={
            "version": farm["version"],
            "details": {"name": "Testhof", "address": "Weg 1", "farm_number": "276000000000001"},
        },
        headers=admin.headers,
    )
    assert saved.status_code == 200, saved.text
    for role in (UserRole.seasonal, UserRole.staff, UserRole.admin):
        device = await enrolled_device(client, admin, sessionmaker, role)
        rows = await pull_all(client, device["access_token"])
        keys = {r["data"]["key"] for r in rows if r["table"] == "farm_settings"}
        assert "farm" not in keys, role
        assert "276000000000001" not in str(rows)
    # Other tests start without stored farm details.
    async with sessionmaker() as session:
        await session.execute(delete(FarmSetting).where(FarmSetting.key == "farm"))
        await session.commit()
