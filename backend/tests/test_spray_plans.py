"""Spray plans (docs/SPEC.md §3 Phase 1, §4, §8, ADR-026)."""

import uuid
from typing import Any

import pytest
from httpx import AsyncClient
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker

from app.ids import uuid7
from app.models import UserRole
from tests.conftest import AdminLogin, enrolled_device
from tests.test_plots import create_plot
from tests.test_sync import pull_all

PLANS = "/api/v1/admin/spray-plans"


async def new_product(client: AsyncClient, admin: AdminLogin, name: str) -> dict[str, Any]:
    response = await client.post(
        "/api/v1/admin/products",
        json={"kind": "other", "name": f"{name} {uuid.uuid4().hex[:6]}", "unit": "l"},
        headers=admin.headers,
    )
    assert response.status_code == 201, response.text
    result: dict[str, Any] = response.json()
    return result


@pytest.fixture
async def refs(client: AsyncClient, admin: AdminLogin, cadastre: None) -> dict[str, Any]:
    return {
        "plots": [
            await create_plot(client, admin, "101", name="Kirchberg"),
            await create_plot(client, admin, "100", name="Sonnenhang"),
        ],
        "products": [
            await new_product(client, admin, "Netzschwefel"),
            await new_product(client, admin, "Kupfer"),
            await new_product(client, admin, "Haftmittel"),
        ],
    }


def plan_body(refs: dict[str, Any], **extra: Any) -> dict[str, Any]:
    return {
        "planned_date": "2026-06-02",
        "plot_ids": [p["id"] for p in refs["plots"]],
        "treated_share_pct": 100,
        "water_l_per_ha": 400,
        "tank_volume_l": 1000,
        "items": [
            {"product_id": refs["products"][0]["id"], "dose_per_ha": 3.2},
            {"product_id": refs["products"][1]["id"], "dose_per_ha": 0.4},
        ],
        **extra,
    }


async def create_plan(client: AsyncClient, admin: AdminLogin, body: dict[str, Any]) -> Any:
    response = await client.post(PLANS, json=body, headers=admin.headers)
    assert response.status_code == 201, response.text
    return response.json()


async def test_plan_is_created_with_its_items(
    client: AsyncClient, admin: AdminLogin, refs: dict[str, Any]
) -> None:
    plan = await create_plan(client, admin, plan_body(refs, notes="Oidium"))

    assert plan["status"] == "draft"
    assert plan["water_l_per_ha"] == 400
    assert [(i["product_id"], i["dose_per_ha"]) for i in plan["items"]] == [
        (refs["products"][0]["id"], 3.2),
        (refs["products"][1]["id"], 0.4),
    ]
    listed = (await client.get(PLANS, headers=admin.headers)).json()
    assert plan["id"] in [p["id"] for p in listed]


async def test_update_replaces_items_and_bumps_the_version(
    client: AsyncClient, admin: AdminLogin, refs: dict[str, Any]
) -> None:
    plan = await create_plan(client, admin, plan_body(refs))
    first, second, third = (p["id"] for p in refs["products"])
    items = [{"product_id": third, "dose_per_ha": 0.1}, {"product_id": first, "dose_per_ha": 2.5}]

    response = await client.put(
        f"{PLANS}/{plan['id']}",
        json={**plan_body(refs, treated_share_pct=33, items=items), "version": plan["version"]},
        headers=admin.headers,
    )

    assert response.status_code == 200, response.text
    updated = response.json()
    assert updated["version"] > plan["version"]
    assert updated["treated_share_pct"] == 33
    assert [(i["product_id"], i["dose_per_ha"]) for i in updated["items"]] == [
        (third, 0.1),
        (first, 2.5),
    ]
    # The item of the first product is kept and changed, not replaced.
    assert updated["items"][1]["id"] == plan["items"][0]["id"]
    assert second not in [i["product_id"] for i in updated["items"]]

    stale = await client.put(
        f"{PLANS}/{plan['id']}",
        json={**plan_body(refs), "version": plan["version"]},
        headers=admin.headers,
    )
    assert stale.status_code == 409
    assert stale.json()["code"] == "version_conflict"


async def test_status_and_removal(
    client: AsyncClient, admin: AdminLogin, refs: dict[str, Any]
) -> None:
    plan = await create_plan(client, admin, plan_body(refs))

    released = await client.patch(
        f"{PLANS}/{plan['id']}",
        json={"version": plan["version"], "status": "released"},
        headers=admin.headers,
    )
    assert released.json()["status"] == "released"
    removed = await client.patch(
        f"{PLANS}/{plan['id']}",
        json={"version": released.json()["version"], "active": False},
        headers=admin.headers,
    )
    assert removed.status_code == 200, removed.text
    listed = (await client.get(PLANS, headers=admin.headers)).json()
    assert plan["id"] not in [p["id"] for p in listed]


@pytest.mark.parametrize(
    ("change", "code"),
    [
        ({"plot_ids": []}, "validation_error"),
        ({"items": []}, "validation_error"),
        ({"treated_share_pct": 101}, "validation_error"),
        ({"water_l_per_ha": 0}, "validation_error"),
        ({"plot_ids": ["DUP", "DUP"]}, "validation_error"),
        ({"plot_ids": [str(uuid7())]}, "plot_not_found"),
        ({"items": [{"product_id": str(uuid7()), "dose_per_ha": 1}]}, "product_not_found"),
    ],
)
async def test_invalid_plans_are_rejected(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    change: dict[str, Any],
    code: str,
) -> None:
    if change.get("plot_ids") == ["DUP", "DUP"]:
        change = {"plot_ids": [refs["plots"][0]["id"]] * 2}

    response = await client.post(PLANS, json=plan_body(refs, **change), headers=admin.headers)

    assert response.status_code == 422, response.text
    assert response.json().get("code", "validation_error") == code


async def test_staff_pull_plans_and_seasonal_workers_do_not(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    plan = await create_plan(client, admin, plan_body(refs))
    staff = await enrolled_device(client, admin, sessionmaker, role=UserRole.staff)
    seasonal = await enrolled_device(client, admin, sessionmaker, role=UserRole.seasonal)

    staff_rows = await pull_all(client, staff["access_token"])
    pulled = next(c for c in staff_rows if c["id"] == plan["id"])
    assert pulled["table"] == "spray_plans"
    assert pulled["data"]["plot_ids"] == plan["plot_ids"]
    assert pulled["data"]["tank_volume_l"] == 1000
    items = [c for c in staff_rows if c["table"] == "spray_plan_items"]
    assert {i["id"] for i in plan["items"]} <= {i["id"] for i in items}
    seasonal_rows = await pull_all(client, seasonal["access_token"])
    assert not [c for c in seasonal_rows if c["table"].startswith("spray_plan")]
