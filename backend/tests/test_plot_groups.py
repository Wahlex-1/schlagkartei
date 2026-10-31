"""Plot groups (docs/SPEC.md §4, ADR-027)."""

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

GROUPS = "/api/v1/admin/plot-groups"


def unique(name: str) -> str:
    return f"{name} {uuid.uuid4().hex[:6]}"


async def create_group(client: AsyncClient, admin: AdminLogin, **body: Any) -> dict[str, Any]:
    response = await client.post(
        GROUPS,
        json={"name": unique("Kirchberg"), "color": "#7B1FA2", **body},
        headers=admin.headers,
    )
    assert response.status_code == 201, response.text
    result: dict[str, Any] = response.json()
    return result


@pytest.fixture
async def plots(client: AsyncClient, admin: AdminLogin, cadastre: None) -> list[dict[str, Any]]:
    return [
        await create_plot(client, admin, "100", name="Oben"),
        await create_plot(client, admin, "101", name="Unten"),
    ]


async def test_a_plot_can_be_in_several_groups(
    client: AsyncClient, admin: AdminLogin, plots: list[dict[str, Any]]
) -> None:
    ids = [p["id"] for p in plots]
    site = await create_group(client, admin, plot_ids=ids)
    round_ = await create_group(client, admin, name=unique("Montag"), plot_ids=ids[:1])

    listed = {g["id"]: g for g in (await client.get(GROUPS, headers=admin.headers)).json()}
    assert listed[site["id"]]["plot_ids"] == ids
    assert listed[round_["id"]]["plot_ids"] == ids[:1]


async def test_group_is_renamed_refilled_and_removed(
    client: AsyncClient, admin: AdminLogin, plots: list[dict[str, Any]]
) -> None:
    group = await create_group(client, admin, plot_ids=[plots[0]["id"]])

    response = await client.patch(
        f"{GROUPS}/{group['id']}",
        json={"version": group["version"], "name": "Sonnenhang", "plot_ids": [plots[1]["id"]]},
        headers=admin.headers,
    )
    assert response.status_code == 200, response.text
    changed = response.json()
    assert (changed["name"], changed["plot_ids"]) == ("Sonnenhang", [plots[1]["id"]])

    stale = await client.patch(
        f"{GROUPS}/{group['id']}", json={"version": group["version"]}, headers=admin.headers
    )
    assert stale.status_code == 409
    removed = await client.patch(
        f"{GROUPS}/{group['id']}",
        json={"version": changed["version"], "active": False},
        headers=admin.headers,
    )
    assert removed.status_code == 200
    # The name is free again once the group is removed.
    await create_group(client, admin, name="Sonnenhang")


async def test_names_are_unique_and_plots_must_exist(
    client: AsyncClient, admin: AdminLogin, plots: list[dict[str, Any]]
) -> None:
    group = await create_group(client, admin)

    duplicate = await client.post(
        GROUPS, json={"name": group["name"].upper(), "color": "#000000"}, headers=admin.headers
    )
    assert duplicate.status_code == 409
    assert duplicate.json()["code"] == "plot_group_exists"
    unknown = await client.post(
        GROUPS,
        json={"name": unique("X"), "color": "#000000", "plot_ids": [str(uuid7())]},
        headers=admin.headers,
    )
    assert unknown.json()["code"] == "plot_not_found"
    bad_color = await client.post(
        GROUPS, json={"name": unique("X"), "color": "rot"}, headers=admin.headers
    )
    assert bad_color.status_code == 422


async def test_successor_period_stays_in_the_group(
    client: AsyncClient, admin: AdminLogin, plots: list[dict[str, Any]]
) -> None:
    plot = plots[0]
    group = await create_group(client, admin, plot_ids=[plot["id"]])

    response = await client.post(
        f"/api/v1/admin/plots/{plot['id']}/successor",
        json={
            "version": plot["version"],
            "valid_from": "2027-03-01",
            "name": "Oben neu",
            "kind": "vineyard",
        },
        headers=admin.headers,
    )
    assert response.status_code == 201, response.text

    listed = {g["id"]: g for g in (await client.get(GROUPS, headers=admin.headers)).json()}
    assert listed[group["id"]]["plot_ids"] == [plot["id"], response.json()["id"]]


async def test_every_role_pulls_the_groups(
    client: AsyncClient,
    admin: AdminLogin,
    plots: list[dict[str, Any]],
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    group = await create_group(client, admin, plot_ids=[plots[0]["id"]])
    seasonal = await enrolled_device(client, admin, sessionmaker, role=UserRole.seasonal)

    pulled = next(
        c for c in await pull_all(client, seasonal["access_token"]) if c["id"] == group["id"]
    )

    assert pulled["table"] == "plot_groups"
    assert pulled["data"]["plot_ids"] == [plots[0]["id"]]
    assert pulled["data"]["color"] == "#7B1FA2"
