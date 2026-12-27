"""Spray plans of the time before tasks carried their products (ADR-026, ADR-124)."""

import uuid
from datetime import date
from decimal import Decimal
from typing import Any

import pytest
from httpx import AsyncClient
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker

from app.models import SprayPlan, SprayPlanItem, UserRole
from tests.conftest import AdminLogin, bearer, enrolled_device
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


async def stored_plan(
    sessionmaker: async_sessionmaker[AsyncSession], refs: dict[str, Any], **extra: Any
) -> dict[str, Any]:
    """A plan from before ADR-124; the API writes none any more."""
    async with sessionmaker() as session, session.begin():
        plan = SprayPlan(
            planned_date=date(2026, 6, 2),
            plot_ids=[uuid.UUID(p["id"]) for p in refs["plots"]],
            water_l_per_ha=400,
            tank_volume_l=1000,
            **extra,
        )
        session.add(plan)
        await session.flush()
        items = [
            SprayPlanItem(
                plan_id=plan.id,
                product_id=uuid.UUID(refs["products"][i]["id"]),
                dose_per_ha=Decimal(dose),
                position=i,
            )
            for i, dose in enumerate(("3.2", "0.4"))
        ]
        session.add_all(items)
    return {"id": str(plan.id), "items": [str(i.id) for i in items]}


async def listed_plan(client: AsyncClient, admin: AdminLogin, plan_id: str) -> Any:
    plans = (await client.get(PLANS, headers=admin.headers)).json()
    return next(p for p in plans if p["id"] == plan_id)


async def test_plans_are_read_only_now(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    """Whatever an older app sends, it hears that products belong to the task (ADR-124)."""
    plan = await stored_plan(sessionmaker, refs)
    before = await listed_plan(client, admin, plan["id"])
    assert [(i["product_id"], i["dose_per_ha"]) for i in before["items"]] == [
        (refs["products"][0]["id"], 3.2),
        (refs["products"][1]["id"], 0.4),
    ]
    body = {**before, "version": before["version"], "status": "released", "active": False}
    for method, url in (
        ("POST", PLANS),
        ("PUT", f"{PLANS}/{plan['id']}"),
        ("PATCH", f"{PLANS}/{plan['id']}"),
    ):
        response = await client.request(method, url, json=body, headers=admin.headers)
        assert (response.status_code, response.json()["code"]) == (410, "plans_replaced")
    assert await listed_plan(client, admin, plan["id"]) == before

    staff = await enrolled_device(client, admin, sessionmaker, role=UserRole.staff)
    refused = await client.post(PLANS, json=body, headers=bearer(staff["access_token"]))
    assert refused.status_code == 403


async def test_staff_pull_plans_and_seasonal_workers_do_not(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    crop = {"plot_id": refs["plots"][0]["id"], "season": 2027, "crop_eppo_code": "TRZAW"}
    plan = await stored_plan(sessionmaker, refs, plot_crops=[crop], bbch_stage="13")
    staff = await enrolled_device(client, admin, sessionmaker, role=UserRole.staff)
    seasonal = await enrolled_device(client, admin, sessionmaker, role=UserRole.seasonal)

    staff_rows = await pull_all(client, staff["access_token"])
    pulled = next(c for c in staff_rows if c["id"] == plan["id"])
    assert pulled["table"] == "spray_plans"
    assert pulled["data"]["plot_ids"] == [p["id"] for p in refs["plots"]]
    assert pulled["data"]["tank_volume_l"] == 1000
    assert (pulled["data"]["plot_crops"], pulled["data"]["bbch_stage"]) == ([crop], "13")
    items = [c for c in staff_rows if c["table"] == "spray_plan_items"]
    assert set(plan["items"]) <= {i["id"] for i in items}
    seasonal_rows = await pull_all(client, seasonal["access_token"])
    assert not [c for c in seasonal_rows if c["table"].startswith("spray_plan")]
