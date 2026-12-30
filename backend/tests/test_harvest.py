"""Harvest: loads with their weight per plot, finished plots (ADR-131)."""

import uuid
from typing import Any

import pytest
from httpx import AsyncClient
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker

from app.ids import uuid7
from app.models import UserRole
from tests.conftest import AdminLogin, bearer, enrolled_device
from tests.test_plots import create_plot
from tests.test_sync import pull_all, push

pytestmark = pytest.mark.usefixtures("cadastre")
URL = "/api/v1/harvest"


def part(plot: str, kg: float, **extra: Any) -> dict[str, Any]:
    return {"plot_id": plot, "share": "1", "area_m2": "8000", "kg": str(kg), **extra}


def load(*parts: dict[str, Any], **extra: Any) -> dict[str, Any]:
    return {
        "harvested_on": "2026-09-14",
        "season": 2026,
        "net_kg": str(sum(float(p["kg"]) for p in parts)),
        "parts": list(parts),
        "split": "area",
        **extra,
    }


@pytest.fixture
async def staff(
    client: AsyncClient, admin: AdminLogin, sessionmaker: async_sessionmaker[AsyncSession]
) -> str:
    device = await enrolled_device(client, admin, sessionmaker, role=UserRole.staff)
    return str(device["access_token"])


@pytest.fixture
async def plots(client: AsyncClient, admin: AdminLogin) -> tuple[str, str]:
    one = await create_plot(client, admin, "100")
    two = await create_plot(client, admin, "101")
    return one["id"], two["id"]


async def push_one(
    client: AsyncClient, token: str, payload: dict[str, Any], table: str = "harvest_loads"
) -> tuple[uuid.UUID, dict[str, Any]]:
    row_id = uuid7()
    [result] = await push(client, token, (table, row_id, payload))
    return row_id, result


async def test_load_from_two_plots_is_kept_and_reaches_devices_and_web(
    client: AsyncClient, admin: AdminLogin, staff: str, plots: tuple[str, str]
) -> None:
    payload = load(
        part(plots[0], 4000),
        part(plots[1], 2000.5, share="0.3", rows="12", rows_total=40, area_m2="2400"),
        gross_kg="14000.5",
        tare_kg="8000",
        oechsle="85",
        buyer="Genossenschaft",
        ticket_number="L-17",
    )
    row_id = uuid7()
    change = ("harvest_loads", row_id, payload)
    assert (await push(client, staff, change))[0]["status"] == "accepted"
    # Sent again after a lost answer (rule 3).
    assert (await push(client, staff, change))[0]["status"] == "duplicate"
    other = ("harvest_loads", row_id, {**payload, "buyer": "Kellerei"})
    assert (await push(client, staff, other))[0]["status"] == "conflict"

    [row] = [c for c in await pull_all(client, staff) if c["id"] == str(row_id)]
    assert float(row["data"]["net_kg"]) == 6000.5
    second = row["data"]["parts"][1]
    assert (second["plot_id"], float(second["rows"]), second["rows_total"]) == (plots[1], 12, 40)

    web = (await client.get(URL, headers=admin.headers)).json()
    [found] = [x for x in web["loads"] if x["id"] == str(row_id)]
    assert found["ticket_number"] == "L-17"
    assert [float(p["kg"]) for p in found["parts"]] == [4000, 2000.5]


@pytest.mark.parametrize(
    "change",
    [
        {"net_kg": "3999"},
        {"net_kg": "0"},
        {"parts": []},
        {"gross_kg": "9000"},
        {"gross_kg": "9000", "tare_kg": "4000"},
        {"season": 2027},
        {"season": 2024},
        {"oechsle": "-1"},
    ],
)
async def test_what_does_not_add_up_is_refused(
    client: AsyncClient, staff: str, plots: tuple[str, str], change: dict[str, Any]
) -> None:
    _, result = await push_one(client, staff, {**load(part(plots[0], 4000)), **change})

    assert result["status"] == "rejected"
    assert result["reason"].startswith("invalid_payload")


async def test_parts_of_a_plot_are_checked(
    client: AsyncClient, staff: str, plots: tuple[str, str]
) -> None:
    for wrong in (
        {"share": "0"},
        {"share": "1.1"},
        {"rows": "12"},
        {"rows": "41", "rows_total": 40},
    ):
        _, result = await push_one(client, staff, load(part(plots[0], 4000, **wrong)))
        assert result["status"] == "rejected", wrong
    _, twice = await push_one(client, staff, load(part(plots[0], 1), part(plots[0], 1)))
    assert twice["status"] == "rejected"
    _, unknown = await push_one(client, staff, load(part(str(uuid7()), 1)))
    assert unknown["reason"] == "plot_unknown"


async def test_late_harvest_counts_for_the_year_it_grew_in(
    client: AsyncClient, staff: str, plots: tuple[str, str]
) -> None:
    for day in ("2026-11-20", "2027-01-08"):
        _, result = await push_one(
            client, staff, load(part(plots[0], 4000), harvested_on=day, season=2026)
        )
        assert result["status"] == "accepted", day


async def test_change_is_a_reversal_plus_a_new_load(
    client: AsyncClient, staff: str, plots: tuple[str, str]
) -> None:
    payload = load(part(plots[0], 4000))
    old, _ = await push_one(client, staff, payload)
    reversal = {**payload, "corrects_id": str(old), "is_reversal": True}

    _, wrong = await push_one(
        client, staff, {**load(part(plots[0], 3000)), "is_reversal": True, "corrects_id": str(old)}
    )
    assert wrong["reason"] == "reversal_mismatch"
    _, elsewhere = await push_one(
        client, staff, {**load(part(plots[1], 4000)), "is_reversal": True, "corrects_id": str(old)}
    )
    assert elsewhere["reason"] == "reversal_mismatch"
    _, done = await push_one(client, staff, reversal)
    assert done["status"] == "accepted"
    _, again = await push_one(client, staff, reversal)
    assert again["reason"] == "already_reversed"
    _, new = await push_one(client, staff, {**load(part(plots[0], 4200)), "corrects_id": str(old)})
    assert new["status"] == "accepted"
    # A second phone changed the same load while offline: its weight must not count twice.
    late = {**load(part(plots[0], 4100)), "corrects_id": str(old)}
    assert (await push_one(client, staff, late))[1]["reason"] == "already_corrected"


async def test_finished_plot_is_marked_and_opened_again(
    client: AsyncClient, admin: AdminLogin, staff: str, plots: tuple[str, str]
) -> None:
    for finished in (True, False):
        mark = {"plot_id": plots[0], "season": 2026, "finished": finished}
        _, result = await push_one(client, staff, mark, "harvest_marks")
        assert result["status"] == "accepted"
    marks = (await client.get(URL, headers=admin.headers)).json()["marks"]
    assert [m["finished"] for m in marks if m["plot_id"] == plots[0]] == [True, False]


async def test_seasonal_workers_neither_see_nor_record_the_harvest(
    client: AsyncClient,
    admin: AdminLogin,
    staff: str,
    plots: tuple[str, str],
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    await push_one(client, staff, load(part(plots[0], 4000)))
    device = await enrolled_device(client, admin, sessionmaker, role=UserRole.seasonal)
    token = device["access_token"]

    _, result = await push_one(client, token, load(part(plots[0], 4000)))
    assert result["reason"] == "forbidden"
    assert not [c for c in await pull_all(client, token) if c["table"].startswith("harvest")]
    assert (await client.get(URL, headers=bearer(token))).status_code == 403


async def test_module_can_be_switched_off(client: AsyncClient, admin: AdminLogin) -> None:
    modules = "/api/v1/admin/settings/modules"
    before = (await client.get("/api/v1/settings/modules", headers=admin.headers)).json()
    off = await client.put(
        modules, json={"version": before["version"], "harvest": False}, headers=admin.headers
    )
    assert off.status_code == 200
    assert (await client.get(URL, headers=admin.headers)).json() == {"code": "module_off"}
    await client.put(
        modules, json={"version": off.json()["version"], "harvest": True}, headers=admin.headers
    )
    assert (await client.get(URL, headers=admin.headers)).status_code == 200
