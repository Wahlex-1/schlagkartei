"""Leases, plough swaps and agreements as an optional module (ADR-089)."""

from datetime import date
from decimal import Decimal
from typing import Any

import pytest
from httpx import AsyncClient
from sqlalchemy import delete
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker

from app.land.terms import LeaseStatus, due_on, next_payday, terms, yearly_rent
from app.models import (
    Agreement,
    AgreementFile,
    FarmSetting,
    LandParcel,
    Lease,
    Lessor,
    PloughSwap,
    UserRole,
)
from tests.conftest import DISTRICT, AdminLogin, bearer, enrolled_device
from tests.test_sync import pull_all

LAND = "/api/v1/admin/land"
MODULES = "/api/v1/admin/settings/modules"

PDF = b"%PDF-1.4\n% a lease\n%%EOF\n"


async def _reset(sessionmaker: async_sessionmaker[AsyncSession]) -> None:
    async with sessionmaker() as session:
        for model in (PloughSwap, Lease, AgreementFile, Agreement, Lessor, LandParcel):
            await session.execute(delete(model))
        await session.execute(delete(FarmSetting).where(FarmSetting.key == "modules"))
        await session.commit()


async def _switch(client: AsyncClient, admin: AdminLogin, on: bool) -> None:
    current = (await client.get("/api/v1/settings/modules", headers=admin.headers)).json()
    response = await client.put(
        MODULES, json={"version": current["version"], "leases": on}, headers=admin.headers
    )
    assert response.status_code == 200, response.text


async def _post(client: AsyncClient, admin: AdminLogin, path: str, body: dict[str, Any]) -> Any:
    response = await client.post(f"{LAND}/{path}", json=body, headers=admin.headers)
    assert response.status_code == 201, response.text
    return response.json()


@pytest.fixture
async def land(
    client: AsyncClient,
    admin: AdminLogin,
    sessionmaker: async_sessionmaker[AsyncSession],
    cadastre: None,
) -> None:
    await _reset(sessionmaker)
    await _switch(client, admin, True)


async def test_module_is_off_until_switched_on_and_devices_receive_it(
    client: AsyncClient,
    admin: AdminLogin,
    sessionmaker: async_sessionmaker[AsyncSession],
    cadastre: None,
) -> None:
    await _reset(sessionmaker)
    staff = await enrolled_device(client, admin, sessionmaker, UserRole.staff)

    modules = await client.get("/api/v1/settings/modules", headers=bearer(staff["access_token"]))
    assert modules.json() == {
        "leases": False,
        "fertilising": False,
        "spray": True,
        "stock": True,
        "machines": True,
        "alerts": True,
        "gps": True,
        "costs": False,
        "research": True,
        "weingut": False,
        "assistant": False,
        "plot_description": False,
        "harvest": True,
        "version": None,
    }
    off = await client.get(LAND, headers=admin.headers)
    assert off.status_code == 404
    assert off.json()["code"] == "module_off"
    by_staff = await client.put(
        MODULES, json={"version": None, "leases": True}, headers=bearer(staff["access_token"])
    )
    assert by_staff.status_code == 403

    await _switch(client, admin, True)
    assert (await client.get(LAND, headers=admin.headers)).status_code == 200
    # Only the farm manager; others do not see leases at all.
    assert (await client.get(LAND, headers=bearer(staff["access_token"]))).status_code == 403
    rows = await pull_all(client, staff["access_token"])
    [setting] = [r for r in rows if r["table"] == "farm_settings" and r["data"]["key"] == "modules"]
    assert setting["data"]["value"]["leases"] is True
    assert setting["data"]["value"]["fertilising"] is False

    # Switching off hides; the data stay.
    await _post(
        client,
        admin,
        "parcels",
        {"district_number": DISTRICT, "parcel_number": "100", "tenure": "owned"},
    )
    await _switch(client, admin, False)
    assert (await client.get(LAND, headers=admin.headers)).status_code == 404
    await _switch(client, admin, True)
    assert len((await client.get(LAND, headers=admin.headers)).json()["parcels"]) == 1


async def test_lease_with_contract_file_and_payday(
    client: AsyncClient, admin: AdminLogin, land: None
) -> None:
    parcel = await _post(
        client,
        admin,
        "parcels",
        {"district_number": DISTRICT, "parcel_number": "101", "tenure": "leased"},
    )
    assert parcel["district"] == "Testdorf"
    assert parcel["geometry"]["type"] == "MultiPolygon"
    twice = await client.post(
        f"{LAND}/parcels",
        json={"cadastral_parcel_id": parcel["cadastral_parcel_id"], "tenure": "leased"},
        headers=admin.headers,
    )
    assert twice.status_code == 409
    assert twice.json()["code"] == "parcel_exists"

    lessor = await _post(
        client, admin, "lessors", {"name": "Muster Erika", "address": " Hauptstr. 1 "}
    )
    assert lessor["address"] == "Hauptstr. 1"
    agreement = await _post(
        client,
        admin,
        "agreements",
        {"kind": "written", "title": "Pachtvertrag Muster", "partner": "Muster Erika"},
    )
    upload = await client.post(
        f"{LAND}/agreements/{agreement['id']}/files",
        params={"filename": "Muster 2020bis2030.pdf"},
        content=PDF,
        headers=admin.headers,
    )
    assert upload.status_code == 201, upload.text
    assert upload.json()["content_type"] == "application/pdf"
    not_a_document = await client.post(
        f"{LAND}/agreements/{agreement['id']}/files",
        params={"filename": "x.exe"},
        content=b"MZ\x90\x00",
        headers=admin.headers,
    )
    assert not_a_document.status_code == 415
    download = await client.get(f"{LAND}/files/{upload.json()['id']}", headers=admin.headers)
    assert download.status_code == 200
    assert download.content == PDF

    lease = await _post(
        client,
        admin,
        "leases",
        {
            "land_parcel_id": parcel["id"],
            "lessor_id": lessor["id"],
            "agreement_id": agreement["id"],
            "starts_on": "2020-11-11",
            "ends_on": "2021-11-11",
            "renews_years": 1,
            "notice_months": 3,
            "rent_per_a": "6.5",
        },
    )
    # Renewed silently every year since 2021.
    assert lease["status"] == "renewed"
    assert date.fromisoformat(lease["current_end"]) >= date.today()
    assert lease["yearly_rent"] is not None

    overview = (await client.get(LAND, headers=admin.headers)).json()
    assert [a["files"][0]["filename"] for a in overview["agreements"]] == ["Muster 2020bis2030.pdf"]
    assert overview["leases"][0]["lessor_id"] == lessor["id"]

    day = (await client.get(f"{LAND}/payday", headers=admin.headers)).json()
    assert day["day"].endswith("-11-11")
    [line] = day["lines"]
    assert line["name"] == "Muster Erika"
    assert Decimal(line["amount"]) == Decimal(lease["yearly_rent"])
    assert Decimal(day["total"]) == Decimal(line["amount"])

    # The parcel cannot go while a lease hangs on it; the lessor neither.
    assert (
        await client.delete(f"{LAND}/parcels/{parcel['id']}", headers=admin.headers)
    ).status_code == 409
    assert (
        await client.delete(f"{LAND}/lessors/{lessor['id']}", headers=admin.headers)
    ).status_code == 409
    # Deleting the agreement keeps the lease without the link.
    assert (
        await client.delete(f"{LAND}/agreements/{agreement['id']}", headers=admin.headers)
    ).status_code == 204
    after = (await client.get(LAND, headers=admin.headers)).json()
    assert after["leases"][0]["agreement_id"] is None

    stale = await client.patch(
        f"{LAND}/leases/{lease['id']}", json={"version": 99, "note": "x"}, headers=admin.headers
    )
    assert stale.status_code == 409


async def test_plough_swap_chain_and_oral_agreement(
    client: AsyncClient, admin: AdminLogin, land: None
) -> None:
    own = await _post(
        client,
        admin,
        "parcels",
        {"district_number": DISTRICT, "parcel_number": "100", "tenure": "owned"},
    )
    middle = await _post(
        client,
        admin,
        "parcels",
        {"district_number": DISTRICT, "parcel_number": "102/1", "tenure": "swapped_in"},
    )
    worked = await _post(
        client,
        admin,
        "parcels",
        {"district_number": DISTRICT, "parcel_number": "103", "tenure": "swapped_in"},
    )
    outside = await _post(
        client,
        admin,
        "parcels",
        {
            "district_number": "9999",
            "district": "Nachbardorf",
            "parcel_number": "7",
            "area_m2": "1200",
            "tenure": "other",
        },
    )
    assert outside["geometry"] is None
    oral = await _post(
        client,
        admin,
        "agreements",
        {
            "kind": "oral",
            "title": "Tausch per Handschlag",
            "note": "Beim Herbstfest 2019 besprochen",
        },
    )
    first = await _post(
        client,
        admin,
        "swaps",
        {
            "given_parcel_id": own["id"],
            "received_parcel_id": middle["id"],
            "partner": "Nachbar Hans",
            "agreement_id": oral["id"],
            "compensation_per_year": "50",
            "compensation_payer": "farm",
        },
    )
    second = await _post(
        client,
        admin,
        "swaps",
        {"given_parcel_id": middle["id"], "received_parcel_id": worked["id"], "partner": "Schmitt"},
    )
    assert first["ended"] is False
    same = await client.post(
        f"{LAND}/swaps",
        json={"given_parcel_id": own["id"], "received_parcel_id": own["id"]},
        headers=admin.headers,
    )
    assert same.status_code == 422
    nothing = await client.post(f"{LAND}/swaps", json={}, headers=admin.headers)
    assert nothing.json()["code"] == "swap_needs_parcel"

    overview = (await client.get(LAND, headers=admin.headers)).json()
    swaps = {s["id"]: s for s in overview["swaps"]}
    # The chain: what was received first is given on in the second step.
    assert swaps[first["id"]]["received_parcel_id"] == swaps[second["id"]]["given_parcel_id"]

    ended = await client.patch(
        f"{LAND}/swaps/{second['id']}",
        json={"version": second["version"], "ends_on": "2020-01-01"},
        headers=admin.headers,
    )
    assert ended.json()["ended"] is True


async def test_imac_may_write_land_data(
    client: AsyncClient,
    admin: AdminLogin,
    sessionmaker: async_sessionmaker[AsyncSession],
    land: None,
) -> None:
    """The Weingut sync keeps the leases in step (ADR-064, ADR-089)."""
    from tests.conftest import enroll, enrollment_token

    response = await enroll(client, await enrollment_token(client, admin, admin.user_id), "macos")
    token = response.json()["access_token"]
    allowed = await client.post(f"{LAND}/lessors", json={"name": "Vom iMac"}, headers=bearer(token))
    assert allowed.status_code == 201
    elsewhere = await client.put(
        MODULES, json={"version": 1, "leases": False}, headers=bearer(token)
    )
    assert elsewhere.status_code == 403


def _lease(**kwargs: Any) -> Lease:
    return Lease(**kwargs)


def test_terms() -> None:
    today = date(2026, 12, 10)
    assert terms(_lease(ends_on=date(2031, 11, 11)), today).status == LeaseStatus.running
    ending = terms(_lease(ends_on=date(2027, 11, 11), notice_months=12), today)
    assert ending.status == LeaseStatus.ending
    assert ending.notice_by == date(2026, 11, 11)
    renewed = terms(_lease(ends_on=date(2020, 11, 11), renews_years=1), today)
    assert (renewed.status, renewed.end) == (LeaseStatus.renewed, date(2027, 11, 11))
    assert terms(_lease(ends_on=date(2025, 11, 11)), today).status == LeaseStatus.ended
    assert terms(_lease(starts_on=date(2027, 1, 1)), today).status == LeaseStatus.upcoming
    assert terms(_lease(), today).status == LeaseStatus.running
    # Notice of 3 months before 31 May falls on the last day of February.
    assert terms(_lease(ends_on=date(2027, 5, 31), notice_months=3), today).notice_by == date(
        2027, 2, 28
    )


def test_rent_and_payday() -> None:
    assert yearly_rent(_lease(rent_per_a=Decimal("6")), Decimal("9157")) == Decimal("549.42")
    assert yearly_rent(
        _lease(rent_per_a=Decimal("6"), leased_area_m2=Decimal("5000")), Decimal("9157")
    ) == Decimal("300.00")
    assert yearly_rent(_lease(rent_per_year=Decimal("25")), None) == Decimal("25")
    assert yearly_rent(_lease(rent_per_a=Decimal("6")), None) is None
    assert next_payday(date(2026, 12, 10)) == date(2027, 11, 11)
    assert next_payday(date(2026, 11, 11)) == date(2026, 11, 11)
    # A lease ending on Martini is still paid then; one starting later is not.
    assert due_on(_lease(ends_on=date(2027, 11, 11)), date(2027, 11, 11))
    assert not due_on(_lease(starts_on=date(2027, 11, 12)), date(2027, 11, 11))
