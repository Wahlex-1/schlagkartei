"""Fertiliser out of the stock, density, fixed prices and material costs (ADR-110)."""

import asyncio
import uuid
from datetime import date
from decimal import Decimal
from typing import Any

import pytest
from httpx import AsyncClient
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker

from app.ids import uuid7
from app.models import FertiliserRecord, StockMovement, StockMovementKind, UserRole
from app.research.benchmark import own_values
from tests.conftest import AdminLogin, enrolled_device
from tests.test_fertilising import BASE
from tests.test_fertilising import module as module  # fixture
from tests.test_plots import create_plot
from tests.test_reports import lines, report
from tests.test_spray_applications import application
from tests.test_spray_applications import record as record_application
from tests.test_spray_plans import refs as refs  # fixture
from tests.test_stock import book, movement, stock_of
from tests.test_sync import pull_all, push

ADMIN = "/api/v1/admin"
PRICES = f"{ADMIN}/product-prices"


async def new_fertiliser(
    client: AsyncClient, admin: AdminLogin, unit: str = "kg", **extra: Any
) -> dict[str, Any]:
    response = await client.post(
        f"{ADMIN}/products",
        json={"kind": "fertilizer", "name": f"Dünger {uuid7().hex[-8:]}", "unit": unit, **extra},
        headers=admin.headers,
    )
    assert response.status_code == 201, response.text
    result: dict[str, Any] = response.json()
    return result


@pytest.fixture
async def plot(client: AsyncClient, admin: AdminLogin, cadastre: None) -> dict[str, Any]:
    return await create_plot(client, admin, "101", name=f"Lager {uuid.uuid4().hex[:4]}")


@pytest.fixture
async def staff(
    client: AsyncClient, admin: AdminLogin, sessionmaker: async_sessionmaker[AsyncSession]
) -> dict[str, Any]:
    device: dict[str, Any] = await enrolled_device(client, admin, sessionmaker, UserRole.staff)
    return device


def record_of(
    plot: dict[str, Any], product: dict[str, Any], user_id: str, **extra: Any
) -> dict[str, Any]:
    """300 kg/ha on 2 ha: 600 kg."""
    return {
        "plot_id": plot["id"],
        "product_id": product["id"],
        "applied_on": "2032-04-10",
        "season": 2032,
        "amount_kg_per_ha": "300",
        "area_m2": "20000",
        "applicator_user_id": user_id,
        **extra,
    }


async def send(client: AsyncClient, token: str, payload: dict[str, Any]) -> uuid.UUID:
    row_id = uuid7()
    [result] = await push(client, token, ("fertiliser_records", row_id, payload))
    assert result["status"] == "accepted", result
    return row_id


async def bookings(
    client: AsyncClient, admin: AdminLogin, product: dict[str, Any]
) -> list[dict[str, Any]]:
    response = await client.get(f"{ADMIN}/stock/{product['id']}/movements", headers=admin.headers)
    result: list[dict[str, Any]] = response.json()
    return result


async def legacy_record(
    sessionmaker: async_sessionmaker[AsyncSession],
    payload: dict[str, Any],
    name: str,
) -> uuid.UUID:
    """A record as the migration leaves it: nothing booked."""
    async with sessionmaker() as session:
        row = FertiliserRecord(
            id=uuid7(),
            plot_id=uuid.UUID(payload["plot_id"]),
            product_id=uuid.UUID(payload["product_id"]),
            applied_on=date.fromisoformat(payload["applied_on"]),
            season=payload["season"],
            amount_kg_per_ha=Decimal(payload["amount_kg_per_ha"]),
            area_m2=Decimal(payload["area_m2"]),
            applicator_user_id=uuid.UUID(payload["applicator_user_id"]),
            created_by=uuid.UUID(payload["applicator_user_id"]),
            product_name=name,
            n_per_dt=Decimal(0),
            n_effect_pct=Decimal(100),
            p2o5_per_dt=Decimal(0),
            k2o_per_dt=Decimal(0),
        )
        session.add(row)
        await session.commit()
        assert row.books_stock is False
        return row.id


async def test_a_record_books_its_consumption_once_and_a_reversal_takes_it_back(
    client: AsyncClient,
    admin: AdminLogin,
    plot: dict[str, Any],
    staff: dict[str, Any],
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    # What any app sends, also an older one: the record alone. The server books.
    product = await new_fertiliser(client, admin)
    await book(client, admin.access_token, movement(product, "purchase", 1000))
    payload = record_of(plot, product, staff["user"]["id"])
    row_id = await send(client, staff["access_token"], payload)
    assert await stock_of(client, admin, product) == 400
    # The device repeats an upload whose answer it never got.
    [again] = await push(client, staff["access_token"], ("fertiliser_records", row_id, payload))
    assert again["status"] == "duplicate"
    assert await stock_of(client, admin, product) == 400

    [consumption] = [b for b in await bookings(client, admin, product) if b["quantity"] < 0]
    assert consumption["kind"] == "consumption"
    assert consumption["fertiliser_record_id"] == str(row_id)
    assert consumption["created_by"] == staff["user"]["id"]
    pulled = [
        c["data"]
        for c in await pull_all(client, staff["access_token"])
        if c["id"] == consumption["id"]
    ]
    assert pulled[0]["fertiliser_record_id"] == str(row_id)

    reversal = {**payload, "is_reversal": True, "corrects_id": str(row_id)}
    await send(client, staff["access_token"], reversal)
    assert await stock_of(client, admin, product) == 1000
    [twice] = await push(client, staff["access_token"], ("fertiliser_records", uuid7(), reversal))
    assert (twice["status"], twice["reason"]) == ("rejected", "already_reversed")
    assert await stock_of(client, admin, product) == 1000

    # The database refuses a second booking for one record, whoever writes it.
    async with sessionmaker() as session:
        session.add(
            StockMovement(
                product_id=uuid.UUID(product["id"]),
                kind=StockMovementKind.consumption,
                quantity=Decimal(-1),
                ts=(await session.get_one(StockMovement, uuid.UUID(consumption["id"]))).ts,
                fertiliser_record_id=row_id,
                created_by=uuid.UUID(staff["user"]["id"]),
            )
        )
        with pytest.raises(IntegrityError):
            await session.commit()


async def test_a_correction_replaces_the_consumption(
    client: AsyncClient, admin: AdminLogin, plot: dict[str, Any], staff: dict[str, Any]
) -> None:
    first, second = await new_fertiliser(client, admin), await new_fertiliser(client, admin)
    payload = record_of(plot, first, staff["user"]["id"])
    row_id = await send(client, staff["access_token"], payload)
    assert await stock_of(client, admin, first) == -600
    # Changed in the app: reversal plus new row, here with another fertiliser and area.
    corrected = {**payload, "product_id": second["id"], "area_m2": "10000"}
    results = await push(
        client,
        staff["access_token"],
        (
            "fertiliser_records",
            uuid7(),
            {**payload, "is_reversal": True, "corrects_id": str(row_id)},
        ),
        ("fertiliser_records", uuid7(), {**corrected, "corrects_id": str(row_id)}),
    )
    assert [r["status"] for r in results] == ["accepted", "accepted"]
    assert await stock_of(client, admin, first) == 0
    assert await stock_of(client, admin, second) == -300


async def test_the_office_corrects_and_deletes_with_the_stock(
    client: AsyncClient,
    admin: AdminLogin,
    plot: dict[str, Any],
    staff: dict[str, Any],
    module: None,
) -> None:
    product = await new_fertiliser(client, admin)
    payload = record_of(plot, product, staff["user"]["id"])
    row_id = await send(client, staff["access_token"], payload)
    new_id = str(uuid7())
    response = await client.post(
        f"{BASE}/records/{row_id}/correct",
        params={"reversal_id": str(uuid7())},
        json={**payload, "id": new_id, "amount_kg_per_ha": "100"},
        headers=admin.headers,
    )
    assert response.status_code == 200, response.text
    assert await stock_of(client, admin, product) == -200
    response = await client.post(
        f"{BASE}/records/{new_id}/reverse", json={"id": str(uuid7())}, headers=admin.headers
    )
    assert response.status_code == 204, response.text
    assert await stock_of(client, admin, product) == 0


async def test_old_records_never_move_the_stock(
    client: AsyncClient,
    admin: AdminLogin,
    plot: dict[str, Any],
    staff: dict[str, Any],
    module: None,
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    product = await new_fertiliser(client, admin)
    await book(client, admin.access_token, movement(product, "purchase", 1000))
    payload = record_of(plot, product, staff["user"]["id"])
    kept, corrected, deleted = [
        await legacy_record(sessionmaker, payload, product["name"]) for _ in range(3)
    ]
    for old in (corrected, deleted):
        await send(
            client,
            staff["access_token"],
            {**payload, "is_reversal": True, "corrects_id": str(old)},
        )
    replacement = await send(
        client,
        staff["access_token"],
        {**payload, "amount_kg_per_ha": "500", "corrects_id": str(corrected)},
    )
    # Also the correction of the correction, and new content for the year.
    changed = {**payload, "amount_kg_per_ha": "500"}
    await send(
        client,
        staff["access_token"],
        {**changed, "is_reversal": True, "corrects_id": str(replacement)},
    )
    await send(client, staff["access_token"], {**payload, "corrects_id": str(replacement)})
    response = await client.patch(
        f"{BASE}/fertilisers/{product['id']}",
        json={
            "version": product["version"],
            "name": product["name"],
            "n_per_dt": 12,
            "apply_to_season": 2032,
        },
        headers=admin.headers,
    )
    assert response.status_code == 200, response.text
    assert response.json()["corrected"] == 2  # [kept] and the last correction
    assert await stock_of(client, admin, product) == 1000
    assert len(await bookings(client, admin, product)) == 1
    assert kept


async def test_litres_need_a_density_and_can_be_booked_later(
    client: AsyncClient,
    admin: AdminLogin,
    plot: dict[str, Any],
    staff: dict[str, Any],
    module: None,
) -> None:
    liquid = await new_fertiliser(client, admin, "l")
    pieces = await new_fertiliser(client, admin, "pcs")
    for product in (liquid, pieces):
        await send(client, staff["access_token"], record_of(plot, product, staff["user"]["id"]))
        # No guess: nothing is booked, the report says so.
        assert await bookings(client, admin, product) == []
    r = await report(client, admin, season=2032)
    [line] = lines(r["material"], product_id=liquid["id"])
    assert (line["quantity"], line["cost"], line["kg_not_converted"]) == (0, 0, 600)
    assert line["quantity_without_price"] == 0

    async def patch(product: dict[str, Any], **extra: Any) -> dict[str, Any]:
        response = await client.patch(
            f"{BASE}/fertilisers/{product['id']}",
            json={"version": product["version"], "name": product["name"], "n_per_dt": 28} | extra,
            headers=admin.headers,
        )
        assert response.status_code == 200, response.text
        result: dict[str, Any] = response.json()
        return result

    # The density entered, and the records of the year follow on request.
    saved = await patch(liquid, density_kg_per_l=1.25)
    assert saved["density_kg_per_l"] == 1.25
    assert await stock_of(client, admin, liquid) == 0
    # An older app does not send the new fields: they stay.
    saved = await patch(saved)
    assert (saved["density_kg_per_l"], saved["unit"]) == (1.25, "l")
    saved = await patch(saved, apply_to_season=2032)
    assert saved["corrected"] == 1
    assert await stock_of(client, admin, liquid) == -480
    # Once more: nothing left to correct.
    saved = await patch(saved, apply_to_season=2032)
    assert saved["corrected"] == 0
    # A better density alone: the stock follows, still one consumption.
    saved = await patch(saved, density_kg_per_l=1.2, apply_to_season=2032)
    assert saved["corrected"] == 1
    assert await stock_of(client, admin, liquid) == -500


async def test_staff_books_only_through_own_records(
    client: AsyncClient, admin: AdminLogin, plot: dict[str, Any], staff: dict[str, Any]
) -> None:
    product = await new_fertiliser(client, admin)
    row_id = await send(client, admin.access_token, record_of(plot, product, staff["user"]["id"]))
    other = record_of(plot, product, str(admin.user_id))
    [denied] = await push(client, staff["access_token"], ("fertiliser_records", uuid7(), other))
    assert (denied["status"], denied["reason"]) == ("rejected", "applicator_forbidden")
    # No device books the consumption itself: it would count twice.
    own = movement(product, "consumption", -600, fertiliser_record_id=str(row_id))
    for token in (staff["access_token"], admin.access_token):
        _, status, reason = await book(client, token, own)
        assert (status, reason) == ("rejected", "invalid_payload:fertiliser_record_id")
    _, status, reason = await book(
        client, staff["access_token"], movement(product, "consumption", -600)
    )
    assert (status, reason) == ("rejected", "forbidden")
    # Nor can the booking be cancelled apart from its record, as an older app offers it.
    [booking] = await bookings(client, admin, product)
    undo = movement(product, "consumption", 600, is_reversal=True, corrects_id=booking["id"])
    _, status, reason = await book(client, admin.access_token, undo)
    assert (status, reason) == ("rejected", "belongs_to_fertiliser_record")
    assert await stock_of(client, admin, product) == -600


async def add_price(
    client: AsyncClient, admin: AdminLogin, product: dict[str, Any], price: float, day: str
) -> dict[str, Any]:
    response = await client.post(
        PRICES,
        json={"product_id": product["id"], "price": price, "valid_from": day},
        headers=admin.headers,
    )
    assert response.status_code == 201, response.text
    result: dict[str, Any] = response.json()
    return result


async def test_purchase_before_fixed_price_before_later_purchase(
    client: AsyncClient,
    admin: AdminLogin,
    plot: dict[str, Any],
    staff: dict[str, Any],
) -> None:
    product = await new_fertiliser(client, admin)
    token = staff["access_token"]
    for day in ("2032-02-10", "2032-03-10", "2032-04-10", "2032-05-10"):
        await send(client, token, record_of(plot, product, staff["user"]["id"], applied_on=day))

    async def cost(day: str) -> tuple[float, float]:
        r = await report(client, admin, season=None, **{"from": day, "to": day})
        [line] = lines(r["material"], product_id=product["id"], plot_id=plot["id"])
        assert line["quantity"] == 600
        return line["cost"], line["quantity_without_price"]

    assert await cost("2032-04-10") == (0, 600)
    # Bought in the evening of 10 May only: that day by the purchase, before it the
    # first later purchase as so far.
    may = movement(product, "purchase", 5000, unit_price=0.5, ts="2032-05-10T18:00:00+02:00")
    assert (await book(client, admin.access_token, may))[1] == "accepted"
    assert await cost("2032-02-10") == (300, 0)
    assert await cost("2032-05-10") == (300, 0)
    # Fixed prices valid from March and April go before a later purchase only.
    march = await add_price(client, admin, product, 0.3, "2032-03-01")
    await add_price(client, admin, product, 0.4, "2032-04-01")
    assert await cost("2032-02-10") == (300, 0)
    assert await cost("2032-03-10") == (180, 0)
    assert await cost("2032-04-10") == (240, 0)
    assert await cost("2032-05-10") == (300, 0)
    # Removed: back to the later purchase.
    response = await client.patch(
        f"{PRICES}/{march['id']}",
        json={"version": march["version"], "active": False},
        headers=admin.headers,
    )
    assert response.status_code == 200, response.text
    assert await cost("2032-03-10") == (300, 0)


async def test_a_fixed_price_values_plant_protection_too(
    client: AsyncClient, admin: AdminLogin, refs: dict[str, Any], staff: dict[str, Any]
) -> None:
    product = refs["products"][0]
    payload = application(refs, staff["user"]["id"])
    payload |= {"started_at": "2032-06-02T07:30:00+02:00", "ended_at": "2032-06-02T09:00:00+02:00"}
    assert (await record_application(client, staff["access_token"], payload))[1] == "accepted"
    total = next(i for i in payload["items"] if i["product_id"] == product["id"])["total_quantity"]
    await add_price(client, admin, product, 10, "2032-06-02")
    # Another purchase on the same day, but after the spraying, goes first.
    r = await report(client, admin, season=2032)
    assert sum(x["cost"] for x in lines(r["material"], product_id=product["id"])) == (
        pytest.approx(total * 10)
    )
    later = movement(product, "purchase", 5, unit_price=12, ts="2032-06-02T17:00:00+02:00")
    assert (await book(client, admin.access_token, later))[1] == "accepted"
    r = await report(client, admin, season=2032)
    assert sum(x["cost"] for x in lines(r["material"], product_id=product["id"])) == (
        pytest.approx(total * 12)
    )


async def test_fixed_prices_are_kept_by_admin_and_never_reach_a_device(
    client: AsyncClient, admin: AdminLogin, staff: dict[str, Any]
) -> None:
    product = await new_fertiliser(client, admin)
    price = await add_price(client, admin, product, 0.4321, "2032-01-01")
    body = {"product_id": product["id"], "price": 1, "valid_from": "2032-01-01"}
    taken = await client.post(PRICES, json=body, headers=admin.headers)
    assert (taken.status_code, taken.json()["code"]) == (409, "price_exists")
    unknown = await client.post(
        PRICES, json=body | {"product_id": str(uuid7())}, headers=admin.headers
    )
    assert unknown.status_code == 422
    stale = await client.patch(
        f"{PRICES}/{price['id']}", json={"version": 9, "price": 1}, headers=admin.headers
    )
    assert stale.status_code == 409
    listed = await client.get(PRICES, params={"product_id": product["id"]}, headers=admin.headers)
    assert [p["price"] for p in listed.json()] == [0.4321]

    headers = {"Authorization": f"Bearer {staff['access_token']}"}
    assert (await client.get(PRICES, headers=headers)).status_code == 403
    assert (await client.post(PRICES, json=body, headers=headers)).status_code == 403
    rows = await pull_all(client, staff["access_token"])
    assert not [c for c in rows if c["id"] == price["id"] or "price" in c["table"]]
    [mine] = [c for c in rows if c["id"] == product["id"]]
    assert not [k for k in mine["data"] if "price" in k]


async def test_fertiliser_costs_stay_out_of_the_farm_comparison(
    client: AsyncClient,
    admin: AdminLogin,
    plot: dict[str, Any],
    staff: dict[str, Any],
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    async with sessionmaker() as session:
        before = await own_values(session, 2032)
    product = await new_fertiliser(client, admin)
    await add_price(client, admin, product, 1, "2032-01-01")
    await send(client, staff["access_token"], record_of(plot, product, staff["user"]["id"]))
    async with sessionmaker() as session:
        assert await own_values(session, 2032) == before


async def test_two_devices_reversing_at_once_put_back_once(
    client: AsyncClient, admin: AdminLogin, plot: dict[str, Any], staff: dict[str, Any]
) -> None:
    product = await new_fertiliser(client, admin)
    payload = record_of(plot, product, staff["user"]["id"])
    row_id = await send(client, staff["access_token"], payload)
    reversal = {**payload, "is_reversal": True, "corrects_id": str(row_id)}
    results = await asyncio.gather(
        push(client, staff["access_token"], ("fertiliser_records", uuid7(), reversal)),
        push(client, admin.access_token, ("fertiliser_records", uuid7(), reversal)),
    )
    assert sorted(r[0]["status"] for r in results) == ["accepted", "rejected"]
    assert await stock_of(client, admin, product) == 0
