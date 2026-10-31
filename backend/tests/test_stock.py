"""Stock movements and stock (docs/SPEC.md §3 Phase 1 acceptance, §4, ADR-025)."""

import uuid
from typing import Any

import pytest
from httpx import AsyncClient
from sqlalchemy import text
from sqlalchemy.exc import DBAPIError
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker

from app.ids import uuid7
from app.models import UserRole
from tests.conftest import AdminLogin, enrolled_device
from tests.test_sync import pull_all, push

ADMIN = "/api/v1/admin"
TS = "2026-10-31T10:00:00+01:00"


@pytest.fixture
async def product(client: AsyncClient, admin: AdminLogin) -> dict[str, Any]:
    response = await client.post(
        f"{ADMIN}/products",
        json={
            "kind": "fertilizer",
            "name": f"Blattdünger {uuid.uuid4().hex[:6]}",
            "unit": "l",
            "package_size": 5,
        },
        headers=admin.headers,
    )
    assert response.status_code == 201, response.text
    result: dict[str, Any] = response.json()
    return result


def movement(product: dict[str, Any], kind: str, quantity: float, **extra: Any) -> dict[str, Any]:
    return {"product_id": product["id"], "kind": kind, "quantity": quantity, "ts": TS, **extra}


async def book(
    client: AsyncClient, token: str, payload: dict[str, Any], row_id: uuid.UUID | None = None
) -> tuple[uuid.UUID, str, str | None]:
    row_id = row_id or uuid7()
    [result] = await push(client, token, ("stock_movements", row_id, payload))
    return row_id, result["status"], result["reason"]


async def stock_of(client: AsyncClient, admin: AdminLogin, product: dict[str, Any]) -> float:
    response = await client.get(f"{ADMIN}/stock", headers=admin.headers)
    assert response.status_code == 200, response.text
    return next((s["quantity"] for s in response.json() if s["product_id"] == product["id"]), 0.0)


async def test_stock_follows_purchases_inventory_and_outgoing(
    client: AsyncClient, admin: AdminLogin, product: dict[str, Any]
) -> None:
    token = admin.access_token
    bookings = [
        movement(product, "purchase", 20, package_count=4, package_size=5, unit_price=12.5),
        movement(product, "purchase", 0.5, notes="Rest aus Muster"),
        movement(product, "return", -5, package_count=1, package_size=5),
        movement(product, "disposal", -0.25),
        # Counted 14 l against 15.25 l booked.
        movement(product, "inventory_correction", -1.25, counted_quantity=14),
    ]
    for payload in bookings:
        assert (await book(client, token, payload))[1] == "accepted"

    assert await stock_of(client, admin, product) == 14

    response = await client.get(f"{ADMIN}/stock/{product['id']}/movements", headers=admin.headers)
    assert response.status_code == 200, response.text
    rows = response.json()
    assert len(rows) == 5
    purchase = next(r for r in rows if r["package_count"] == 4)
    assert purchase["unit_price"] == 12.5
    assert purchase["ts"] == "2026-10-31T09:00:00Z"
    assert purchase["created_by_name"]


async def test_reversal_cancels_its_original_once(
    client: AsyncClient, admin: AdminLogin, product: dict[str, Any]
) -> None:
    token = admin.access_token
    original, _, _ = await book(client, token, movement(product, "purchase", 10))
    reversal = movement(product, "purchase", -10, is_reversal=True, corrects_id=str(original))

    assert (await book(client, token, reversal))[1:] == ("accepted", None)
    assert await stock_of(client, admin, product) == 0
    assert (await book(client, token, reversal))[1:] == ("rejected", "already_reversed")
    # The replacement points to the original as well.
    fixed = movement(product, "purchase", 12, corrects_id=str(original))
    assert (await book(client, token, fixed))[1] == "accepted"
    assert await stock_of(client, admin, product) == 12


@pytest.mark.parametrize(
    "payload",
    [
        {"quantity": 9},  # does not negate the original
        {"kind": "disposal", "quantity": -10},  # other kind
    ],
)
async def test_reversal_must_mirror_the_original(
    client: AsyncClient, admin: AdminLogin, product: dict[str, Any], payload: dict[str, Any]
) -> None:
    token = admin.access_token
    original, _, _ = await book(client, token, movement(product, "purchase", 10))
    reversal = {
        **movement(product, "purchase", -10, is_reversal=True, corrects_id=str(original)),
        **payload,
    }

    assert (await book(client, token, reversal))[1:] == ("rejected", "reversal_mismatch")


@pytest.mark.parametrize(
    ("kind", "quantity", "extra"),
    [
        ("purchase", -5, {}),
        ("disposal", 5, {}),
        ("purchase", 0, {}),
        ("purchase", 15, {"package_count": 4, "package_size": 5}),
        ("purchase", 20, {"package_count": 4}),
        ("disposal", -5, {"unit_price": 2}),
        ("inventory_correction", 3, {}),
        ("purchase", 3, {"counted_quantity": 3}),
        ("purchase", 1.0005, {}),
    ],
)
async def test_inconsistent_bookings_are_rejected(
    client: AsyncClient,
    admin: AdminLogin,
    product: dict[str, Any],
    kind: str,
    quantity: float,
    extra: dict[str, Any],
) -> None:
    _, status, reason = await book(
        client, admin.access_token, movement(product, kind, quantity, **extra)
    )

    assert status == "rejected"
    assert reason is not None
    assert reason.startswith("invalid_payload")


async def test_unknown_product_is_rejected(client: AsyncClient, admin: AdminLogin) -> None:
    payload = movement({"id": str(uuid7())}, "purchase", 1)

    assert (await book(client, admin.access_token, payload))[1:] == (
        "rejected",
        "product_unknown",
    )


async def test_only_admin_books_and_seasonal_workers_see_no_stock(
    client: AsyncClient,
    admin: AdminLogin,
    product: dict[str, Any],
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    row_id, _, _ = await book(client, admin.access_token, movement(product, "purchase", 5))
    staff = await enrolled_device(client, admin, sessionmaker, role=UserRole.staff)
    seasonal = await enrolled_device(client, admin, sessionmaker, role=UserRole.seasonal)

    _, status, reason = await book(client, staff["access_token"], movement(product, "purchase", 5))
    assert (status, reason) == ("rejected", "forbidden")
    staff_rows = await pull_all(client, staff["access_token"])
    pulled = [c for c in staff_rows if c["id"] == str(row_id)]
    assert pulled[0]["table"] == "stock_movements"
    assert pulled[0]["data"]["quantity"] == 5
    seasonal_rows = await pull_all(client, seasonal["access_token"])
    assert not [c for c in seasonal_rows if c["table"] == "stock_movements"]
    response = await client.get(
        f"{ADMIN}/stock", headers={"Authorization": f"Bearer {staff['access_token']}"}
    )
    assert response.status_code == 403


async def test_stock_movements_cannot_be_changed_in_database(
    client: AsyncClient,
    admin: AdminLogin,
    product: dict[str, Any],
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    row_id, _, _ = await book(client, admin.access_token, movement(product, "purchase", 5))

    async with sessionmaker() as session:
        with pytest.raises(DBAPIError, match="append-only"):
            await session.execute(
                text("UPDATE stock_movements SET quantity = 6 WHERE id = :id"), {"id": row_id}
            )


async def test_package_size_is_kept_and_editable(
    client: AsyncClient, admin: AdminLogin, product: dict[str, Any]
) -> None:
    assert product["package_size"] == 5

    response = await client.patch(
        f"{ADMIN}/products/{product['id']}",
        json={"version": product["version"], "package_size": None},
        headers=admin.headers,
    )

    assert response.status_code == 200, response.text
    assert response.json()["package_size"] is None
