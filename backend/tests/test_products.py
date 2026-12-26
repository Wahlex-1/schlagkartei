"""BVL reference data and the farm's product list (docs/SPEC.md §4, §8, ADR-024)."""

from datetime import UTC, date, datetime
from typing import Any

import pytest
from httpx import AsyncClient
from sqlalchemy import delete, select, text
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker

from app.bvl import reference, service
from app.bvl.scheduler import seconds_until
from app.bvl.service import sync_bvl
from app.models import BvlProduct, PlotCrop, Product, StockMovement, UserRole
from tests import bvl_data
from tests.bvl_data import ADJUVANT, FakeFetcher
from tests.conftest import AdminLogin, bearer, enrolled_device
from tests.test_plot_description import module_on  # noqa: F401 - fixture
from tests.test_plots import create_plot
from tests.test_sync import pull_all

ADMIN = "/api/v1/admin"


async def run_sync(
    sessionmaker: async_sessionmaker[AsyncSession], fetcher: FakeFetcher, *, force: bool = False
) -> Any:
    async with sessionmaker() as session:
        return await sync_bvl(session, fetcher, force=force)


@pytest.fixture
async def bvl(sessionmaker: async_sessionmaker[AsyncSession]) -> FakeFetcher:
    """Fresh reference data, an empty product list and no wheat for each test."""
    async with sessionmaker() as session:
        # Stock movements are append-only; bypass the trigger to clear them.
        await session.execute(text("SET LOCAL session_replication_role = replica"))
        await session.execute(delete(StockMovement))
        await session.execute(delete(Product))
        await session.execute(
            delete(PlotCrop).where(PlotCrop.crop_eppo_code == bvl_data.WINTER_WHEAT)
        )
        await session.commit()
    fetcher = FakeFetcher()
    await run_sync(sessionmaker, fetcher, force=True)
    return fetcher


async def add_from_bvl(
    client: AsyncClient, admin: AdminLogin, number: str, **extra: Any
) -> dict[str, Any]:
    response = await client.post(
        f"{ADMIN}/products/from-bvl",
        json={"registration_number": number, **extra},
        headers=admin.headers,
    )
    assert response.status_code == 201, response.text
    result: dict[str, Any] = response.json()
    return result


# --- reference data -------------------------------------------------------------


def test_bvl_dates_are_berlin_calendar_days() -> None:
    assert reference.berlin_date("2027-12-30T23:00:00Z") == date(2027, 12, 31)
    assert reference.berlin_date("2027-06-29T22:00:00Z") == date(2027, 6, 30)
    assert reference.berlin_date(None) is None


def test_uses_match_crops_through_groups_and_exclusions() -> None:
    groups = {
        bvl_data.WINTER_WHEAT: [bvl_data.WHEAT],
        bvl_data.WHEAT: [bvl_data.CEREALS],
        bvl_data.OATS: [bvl_data.CEREALS],
    }
    use = {
        "crops": [
            {"code": bvl_data.CEREALS, "excluded": False},
            {"code": bvl_data.OATS, "excluded": True},
        ]
    }

    farm = ["VITVI", bvl_data.WINTER_WHEAT, bvl_data.OATS]
    assert reference.matched_crops(use, farm, groups) == [bvl_data.WINTER_WHEAT]


def test_reference_resolves_codes() -> None:
    ref = reference.build_reference(bvl_data.tables())
    vine = next(p for p in ref.products if p["registration_number"] == bvl_data.VINE)
    expired = next(p for p in ref.products if p["registration_number"] == bvl_data.EXPIRED)
    use = vine["uses"][0]

    assert vine["manufacturer"] == "Test Agrar GmbH"  # from the latest application
    assert vine["authorized_until"] == date(2027, 12, 31)
    assert vine["active_substances"] == [{"name": "Testazol", "content": 250, "unit": "g/l"}]
    assert use["crops"] == [{"code": "VITVI", "name": "Weinrebe", "excluded": False}]
    assert use["field"] == "Weinbau"
    assert [(d["condition"], d["amount"], d["unit"]) for d in use["doses"]] == [
        ("Basisaufwand:", 0.2, "l/ha"),
        ("ES 61:", 0.4, "l/ha"),
    ]
    assert use["waiting_periods"][0]["days"] == 35
    assert use["restrictions"] == [
        {"code": "NW606", "distance_m": 5, "reduced_distances": "50%  5,75%  5", "condition": True}
    ]
    assert expired["status"] == "expired"
    assert expired["use_by"] == date(2027, 6, 30)
    assert ref.restriction_texts["NW605"].startswith("Abstand")


def test_next_nightly_run_is_in_berlin_time() -> None:
    # 01:30 UTC on 29.10.2026 is 02:30 in Berlin (CET)
    assert seconds_until(3, datetime(2026, 10, 29, 1, 30, tzinfo=UTC)) == 30 * 60
    assert seconds_until(3, datetime(2026, 10, 29, 2, 30, tzinfo=UTC)) == 23.5 * 3600


async def test_unchanged_bvl_data_is_not_loaded_again(
    bvl: FakeFetcher, sessionmaker: async_sessionmaker[AsyncSession]
) -> None:
    fetcher = FakeFetcher()

    same = await run_sync(sessionmaker, fetcher)
    fetcher.data["stand"] = [{"datum": "2026-11-01T08:00:00Z"}]
    newer = await run_sync(sessionmaker, fetcher)

    assert same.reloaded is False
    assert newer.reloaded is True
    assert newer.products == 6  # 4 products, 2 adjuvants
    assert fetcher.calls.count("stand") == 2
    assert fetcher.calls.count("mittel") == 1


# --- search and product list ------------------------------------------------------


@pytest.mark.usefixtures("bvl")
async def test_search_by_name_or_number_shows_farm_uses(
    client: AsyncClient, admin: AdminLogin
) -> None:
    by_name = await client.get(f"{ADMIN}/bvl/products", params={"q": "test"}, headers=admin.headers)
    by_number = await client.get(
        f"{ADMIN}/bvl/products", params={"q": "000001"}, headers=admin.headers
    )

    assert by_name.status_code == 200, by_name.text
    names = [p["name"] for p in by_name.json()]
    assert names == ["Apfel Test", "Getreide Test", "Rebschutz Test", "Alt Test"]
    counts = {p["name"]: p["farm_use_count"] for p in by_name.json()}
    assert counts["Rebschutz Test"] == 1
    assert counts["Apfel Test"] == 0
    assert [p["registration_number"] for p in by_number.json()] == [bvl_data.VINE]


@pytest.mark.parametrize(
    ("codes", "unit"), [(["LH"], "l"), (["KH"], "kg"), (["AD"], "pcs"), (["%%"], "l"), ([], "l")]
)
def test_the_unit_follows_the_doses(codes: list[str], unit: str) -> None:
    assert reference.unit_for({"unit_code": c} for c in codes) == unit


@pytest.mark.usefixtures("bvl")
async def test_product_from_bvl_keeps_vine_uses_only(
    client: AsyncClient, admin: AdminLogin
) -> None:
    product = await add_from_bvl(client, admin, bvl_data.VINE)

    assert product["kind"] == "ppp"
    assert product["source"] == "bvl"
    assert product["name"] == "Rebschutz Test"
    assert product["registration_number"] == bvl_data.VINE
    assert product["manufacturer"] == "Test Agrar GmbH"
    assert product["unit"] == "l"
    assert product["approval_status"] == "authorized"
    assert product["authorized_until"] == "2027-12-31"
    assert [u["id"] for u in product["uses"]] == [f"{bvl_data.VINE}/00-001"]
    assert product["uses"][0]["farm_crops"] == ["VITVI"]
    assert product["uses"][0]["purposes"] == [
        {"code": "NPAWK", "name": "Nutzung als Tafel- und Keltertraube"}
    ]
    assert product["uses"][0]["restrictions"][0]["text"] == "Mindestabstand 5 m."
    assert product["restrictions"][0]["code"] == "NW605"


@pytest.mark.usefixtures("bvl", "cadastre")
async def test_arable_crop_adds_its_uses_at_once(
    client: AsyncClient, admin: AdminLogin, sessionmaker: async_sessionmaker[AsyncSession]
) -> None:
    product = await add_from_bvl(client, admin, bvl_data.CEREAL)
    field = await create_plot(client, admin, "103", kind="arable", name="Acker")
    crop = {
        "season": datetime.now(UTC).year + 1,
        "crop_eppo_code": bvl_data.WINTER_WHEAT,
        "crop_name": "Winterweizen",
    }
    response = await client.post(
        f"{ADMIN}/plots/{field['id']}/crops", json=crop, headers=admin.headers
    )
    assert response.status_code == 201, response.text

    refreshed = (await client.get(f"{ADMIN}/products", headers=admin.headers)).json()[0]
    result = await run_sync(sessionmaker, FakeFetcher())

    assert product["uses"] == []
    assert product["unit"] == "kg"
    assert refreshed["uses"][0]["farm_crops"] == [bvl_data.WINTER_WHEAT]
    assert refreshed["version"] == product["version"] + 1
    # Nothing is left for the nightly run.
    assert result.updated_products == 0


@pytest.mark.usefixtures("bvl", "cadastre", "module_on")
@pytest.mark.parametrize("way", ["change", "survey", "bulk"])
async def test_every_way_to_enter_a_crop_refreshes_the_products(
    client: AsyncClient, admin: AdminLogin, way: str
) -> None:
    await add_from_bvl(client, admin, bvl_data.CEREAL)
    field = await create_plot(client, admin, "103", kind="arable", name="Acker")
    season = datetime.now(UTC).year + 1
    wheat = {"crop_eppo_code": bvl_data.WINTER_WHEAT, "crop_name": "Winterweizen"}

    async def uses() -> list[Any]:
        products = (await client.get(f"{ADMIN}/products", headers=admin.headers)).json()
        found: list[Any] = products[0]["uses"]
        return found

    if way == "change":
        beet = {"season": season, "crop_eppo_code": "BEAVA", "crop_name": "Zuckerrübe"}
        url = f"{ADMIN}/plots/{field['id']}/crops"
        crop = (await client.post(url, json=beet, headers=admin.headers)).json()
        assert await uses() == []
        response = await client.patch(
            f"{ADMIN}/plot-crops/{crop['id']}",
            json={"version": crop["version"], **wheat},
            headers=admin.headers,
        )
    else:
        if way == "survey":
            response = await client.put(
                f"{ADMIN}/plots/{field['id']}/seasons/{season}",
                json={"catch_crop": "keine", "crop": wheat},
                headers=admin.headers,
            )
        else:
            response = await client.post(
                f"{ADMIN}/plot-seasons/bulk",
                json={"season": season, "plot_ids": [field["id"]], "crop": wheat},
                headers=admin.headers,
            )
    assert response.status_code == 200, response.text
    assert [u["farm_crops"] for u in await uses()] == [[bvl_data.WINTER_WHEAT]]


@pytest.mark.usefixtures("bvl", "cadastre")
async def test_failing_refresh_does_not_lose_the_crop(
    client: AsyncClient, admin: AdminLogin, monkeypatch: pytest.MonkeyPatch
) -> None:
    calls = 0

    async def broken(session: AsyncSession) -> int:
        nonlocal calls
        calls += 1
        await session.execute(text("SELECT 1 / 0"))
        return 0

    monkeypatch.setattr(service, "refresh_products", broken)
    for count, name in ((1, "Acker A"), (1, "Acker B")):
        field = await create_plot(client, admin, "103", kind="arable", name=name)
        url = f"{ADMIN}/plots/{field['id']}/crops"
        crop = {
            "season": datetime.now(UTC).year + 1,
            "crop_eppo_code": bvl_data.WINTER_WHEAT,
            "crop_name": "Winterweizen",
        }
        response = await client.post(url, json=crop, headers=admin.headers)
        assert response.status_code == 201, response.text
        assert response.json()["crop_eppo_code"] == bvl_data.WINTER_WHEAT
        plot = (await client.get(f"{ADMIN}/plots/{field['id']}", headers=admin.headers)).json()
        assert [c["crop_eppo_code"] for c in plot["crops"]] == [bvl_data.WINTER_WHEAT]
        # The second plot has a crop the farm already grows: no refresh.
        assert calls == count


@pytest.mark.usefixtures("cadastre")
async def test_farm_crops_follow_the_farm_year(
    client: AsyncClient,
    admin: AdminLogin,
    sessionmaker: async_sessionmaker[AsyncSession],
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    field = await create_plot(client, admin, "103", kind="arable", name="Jahreswechsel")
    for season, code in ((2041, "ZZALT"), (2042, "ZZNEU")):
        response = await client.post(
            f"{ADMIN}/plots/{field['id']}/crops",
            json={"season": season, "crop_eppo_code": code, "crop_name": code},
            headers=admin.headers,
        )
        assert response.status_code == 201, response.text

    async def crops(today: date) -> set[str]:
        monkeypatch.setattr(service, "_today", lambda: today)
        async with sessionmaker() as session:
            return await service.farm_crops(session) & {"ZZALT", "ZZNEU"}

    assert await crops(date(2041, 10, 31)) == {"ZZALT", "ZZNEU"}
    # The old crop stays until New Year for treatments recorded late (ADR-109).
    assert await crops(date(2041, 12, 31)) == {"ZZALT", "ZZNEU"}
    assert await crops(date(2042, 1, 1)) == {"ZZNEU"}


@pytest.mark.usefixtures("bvl")
async def test_refresh_follows_bvl_changes_and_skips_unchanged(
    client: AsyncClient, admin: AdminLogin, sessionmaker: async_sessionmaker[AsyncSession]
) -> None:
    product = await add_from_bvl(client, admin, bvl_data.VINE, name="Rebschutz")

    unchanged = await run_sync(sessionmaker, FakeFetcher())
    extended = FakeFetcher(
        bvl_data.tables(as_of="2026-11-01T08:00:00Z", vine_until="2030-12-30T23:00:00Z")
    )
    changed = await run_sync(sessionmaker, extended)
    gone = FakeFetcher(bvl_data.tables(as_of="2026-12-01T08:00:00Z"))
    gone.data["mittel"] = [m for m in gone.data["mittel"] if m["kennr"] != bvl_data.VINE]
    await run_sync(sessionmaker, gone)
    rows = (await client.get(f"{ADMIN}/products", headers=admin.headers)).json()

    assert unchanged.updated_products == 0
    assert changed.updated_products == 1
    assert rows[0]["name"] == "Rebschutz"  # own name is kept
    assert rows[0]["authorized_until"] == "2030-12-31"
    assert rows[0]["approval_status"] == "unknown"
    assert rows[0]["version"] == product["version"] + 2


@pytest.mark.usefixtures("bvl")
async def test_expired_product_carries_use_by_date(client: AsyncClient, admin: AdminLogin) -> None:
    product = await add_from_bvl(client, admin, bvl_data.EXPIRED)

    assert product["approval_status"] == "expired"
    assert product["use_by"] == "2027-06-30"
    assert product["uses"] == []


@pytest.mark.usefixtures("bvl")
async def test_product_is_listed_once_until_deactivated(
    client: AsyncClient, admin: AdminLogin
) -> None:
    product = await add_from_bvl(client, admin, bvl_data.VINE)
    again = await client.post(
        f"{ADMIN}/products/from-bvl",
        json={"registration_number": bvl_data.VINE},
        headers=admin.headers,
    )
    unknown = await client.post(
        f"{ADMIN}/products/from-bvl",
        json={"registration_number": "999999-99"},
        headers=admin.headers,
    )
    deactivated = await client.patch(
        f"{ADMIN}/products/{product['id']}",
        json={"version": product["version"], "active": False},
        headers=admin.headers,
    )
    search = await client.get(f"{ADMIN}/bvl/products", params={"q": "Reb"}, headers=admin.headers)

    assert again.json() == {"code": "product_exists"}
    assert unknown.json() == {"code": "bvl_product_not_found"}
    assert deactivated.status_code == 200, deactivated.text
    assert search.json()[0]["product_id"] is None
    await add_from_bvl(client, admin, bvl_data.VINE)


@pytest.mark.usefixtures("bvl")
async def test_bvl_crops_are_found_by_name_and_code(
    client: AsyncClient, admin: AdminLogin, sessionmaker: async_sessionmaker[AsyncSession]
) -> None:
    await run_sync(sessionmaker, FakeFetcher(), force=True)

    async def search(q: str) -> list[dict[str, str]]:
        response = await client.get(f"{ADMIN}/bvl/crops", params={"q": q}, headers=admin.headers)
        assert response.status_code == 200, response.text
        result: list[dict[str, str]] = response.json()
        return result

    by_code = await search(bvl_data.WINTER_WHEAT.lower())
    assert [c["code"] for c in by_code] == [bvl_data.WINTER_WHEAT]
    name = by_code[0]["name"]
    assert by_code[0] in await search(name[1:].upper())
    assert await search("gibt es nicht") == []


async def test_manual_products_need_registration_for_plant_protection(
    client: AsyncClient, admin: AdminLogin
) -> None:
    ppp = await client.post(
        f"{ADMIN}/products",
        json={"kind": "ppp", "name": "Notfallmittel", "unit": "l"},
        headers=admin.headers,
    )
    fertilizer = await client.post(
        f"{ADMIN}/products",
        json={"kind": "fertilizer", "name": "Bittersalz", "unit": "kg", "manufacturer": "K+S"},
        headers=admin.headers,
    )

    assert ppp.status_code == 422
    assert fertilizer.status_code == 201, fertilizer.text
    body = fertilizer.json()
    assert (body["source"], body["approval_status"], body["uses"]) == ("manual", None, [])

    renamed = await client.patch(
        f"{ADMIN}/products/{body['id']}",
        json={"version": body["version"], "name": "Bittersalz EPSO", "manufacturer": None},
        headers=admin.headers,
    )
    stale = await client.patch(
        f"{ADMIN}/products/{body['id']}",
        json={"version": body["version"], "name": "x"},
        headers=admin.headers,
    )
    assert renamed.json()["name"] == "Bittersalz EPSO"
    assert renamed.json()["manufacturer"] is None
    assert stale.json() == {"code": "version_conflict"}


@pytest.mark.usefixtures("bvl")
async def test_products_are_pulled_but_not_by_seasonal(
    client: AsyncClient, admin: AdminLogin, sessionmaker: async_sessionmaker[AsyncSession]
) -> None:
    product = await add_from_bvl(client, admin, bvl_data.VINE)
    staff = await enrolled_device(client, admin, sessionmaker, role=UserRole.staff)
    seasonal = await enrolled_device(client, admin, sessionmaker, role=UserRole.seasonal)

    staff_rows = await pull_all(client, staff["access_token"])
    seasonal_rows = await pull_all(client, seasonal["access_token"])

    pulled = next(r for r in staff_rows if r["id"] == product["id"])
    assert pulled["table"] == "products"
    assert pulled["data"]["authorized_until"] == "2027-12-31"
    assert pulled["data"]["uses"][0]["doses"][0]["amount"] == 0.2
    assert not any(r["table"] == "products" for r in seasonal_rows)


async def test_product_admin_needs_admin_role(
    client: AsyncClient, admin: AdminLogin, sessionmaker: async_sessionmaker[AsyncSession]
) -> None:
    device = await enrolled_device(client, admin, sessionmaker, role=UserRole.staff)

    for path in ("/products", "/bvl/status"):
        response = await client.get(f"{ADMIN}{path}", headers=bearer(device["access_token"]))
        assert response.status_code == 403


@pytest.mark.usefixtures("bvl")
async def test_bvl_status_reports_data_date(client: AsyncClient, admin: AdminLogin) -> None:
    response = await client.get(f"{ADMIN}/bvl/status", headers=admin.headers)

    assert response.json()["data_as_of"].startswith("2026-10-01T08:40:57")
    assert response.json()["products"] == 6


@pytest.mark.usefixtures("bvl")
async def test_adjuvants_come_from_the_bvl_list(client: AsyncClient, admin: AdminLogin) -> None:
    """Zusatzstoffe such as MERO, with the end of their approval (ADR-076)."""
    product = await add_from_bvl(client, admin, ADJUVANT)

    # "other", so apps that do not know adjuvants keep working
    assert product["kind"] == "other"
    assert product["name"] == "MERO"
    assert product["approval_status"] == "authorized"
    assert product["authorized_until"] == "2031-10-03"
    expired = await add_from_bvl(client, admin, "008282-00")
    assert expired["approval_status"] == "expired"


async def test_data_without_adjuvants_is_loaded_again(
    sessionmaker: async_sessionmaker[AsyncSession], bvl: FakeFetcher
) -> None:
    """Servers that loaded the BVL data before ADR-076 get the adjuvants without waiting."""
    async with sessionmaker() as session:
        await session.execute(delete(BvlProduct).where(BvlProduct.adjuvant))
        await session.commit()

    again = await run_sync(sessionmaker, bvl)
    then = await run_sync(sessionmaker, bvl)

    assert again.reloaded is True
    assert then.reloaded is False


async def test_data_without_purposes_is_loaded_again(
    sessionmaker: async_sessionmaker[AsyncSession], bvl: FakeFetcher
) -> None:
    """The same for the purposes of the uses (ADR-113); a use without one has an empty list."""
    async with sessionmaker() as session:
        for product in await session.scalars(select(BvlProduct)):
            product.uses = [
                {k: v for k, v in use.items() if k != "purposes"} for use in product.uses
            ]
        await session.commit()

    again = await run_sync(sessionmaker, bvl)
    then = await run_sync(sessionmaker, bvl)

    assert (again.reloaded, then.reloaded) == (True, False)
    async with sessionmaker() as session:
        cereal = await session.get(BvlProduct, bvl_data.CEREAL)
        assert cereal is not None
        assert [u["purposes"] for u in cereal.uses] == [[]]


async def test_empty_purpose_table_is_not_taken_for_no_restriction(
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    await run_sync(
        sessionmaker, FakeFetcher(bvl_data.tables() | {"awg_verwendungszweck": []}), force=True
    )
    async with sessionmaker() as session:
        vine = await session.get(BvlProduct, bvl_data.VINE)
        assert vine is not None
        assert all("purposes" not in u for u in vine.uses)
