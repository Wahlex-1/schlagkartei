"""Tasks created by `staff`, provisional for a week and erasable by `admin` (ADR-126)."""

import uuid
from datetime import UTC, datetime, timedelta
from typing import Any

import pytest
from httpx import AsyncClient
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker

from app.ids import uuid7
from app.models import Task
from tests.conftest import AdminLogin, bearer
from tests.test_done_tasks import DAY, spraying
from tests.test_fertilising import module as module  # fixture
from tests.test_material_costs import new_fertiliser, record_of
from tests.test_spray_plans import refs as refs  # fixture
from tests.test_stock import stock_of
from tests.test_sync import pull_all, push
from tests.test_tasks import TASKS, create_task, event
from tests.test_tasks import people as people  # fixture
from tests.test_work_sessions import MORNING, entry
from tests.test_work_sessions import work_types as work_types  # fixture


def payload(work_type: str, plots: list[str], **extra: Any) -> dict[str, Any]:
    return {"work_type_id": work_type, "plot_ids": plots, "due_date": DAY, **extra}


async def send(client: AsyncClient, token: str, *rows: tuple[str, Any, dict[str, Any]]) -> Any:
    return [(r["status"], r["reason"]) for r in await push(client, token, *rows)]


async def task_row(client: AsyncClient, token: str, task_id: Any) -> dict[str, Any]:
    [row] = [
        c["data"]
        for c in await pull_all(client, token)
        if c["table"] == "tasks" and c["id"] == str(task_id)
    ]
    return dict(row)


async def erase(client: AsyncClient, admin: AdminLogin, task_id: Any) -> Any:
    return await client.delete(f"{TASKS}/{task_id}", headers=admin.headers)


async def expire(sessionmaker: async_sessionmaker[AsyncSession], task_id: uuid.UUID) -> None:
    async with sessionmaker() as session, session.begin():
        task = await session.get(Task, task_id)
        assert task is not None
        task.provisional_until = datetime.now(UTC) - timedelta(minutes=1)


async def test_staff_create_a_task_with_products_that_stays_provisional_for_a_week(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    work_types: dict[str, str],
    people: dict[str, Any],
) -> None:
    staff, anna = people["staff"], people["anna"]
    plots = [p["id"] for p in refs["plots"]]
    task_id = uuid7()
    body = payload(
        work_types["plant_protection"],
        plots,
        title=" Botrytis ",
        materials=[{"product_id": refs["products"][0]["id"], "amount_per_ha": 1.6}],
        treatment={"water_l_per_ha": 400},
    )
    row = ("tasks", task_id, body)
    assert await send(client, staff["access_token"], row) == [("accepted", None)]
    assert await send(client, staff["access_token"], row) == [("duplicate", None)]

    task = await task_row(client, anna["access_token"], task_id)
    assert (task["title"], task["released"], task["active"]) == ("Botrytis", True, True)
    assert task["created_by"] == staff["user"]["id"]
    assert task["materials"][0]["product_name"] == refs["products"][0]["name"]
    until = datetime.fromisoformat(task["provisional_until"])
    assert timedelta(days=6, hours=23) < until - datetime.now(UTC) <= timedelta(days=7)
    listed = (await client.get(TASKS, headers=admin.headers)).json()
    [mine] = [t for t in listed if t["id"] == str(task_id)]
    assert mine["provisional_until"] is not None

    # Other content under the same id is a conflict; not once admin changed the task.
    other = ("tasks", task_id, {**body, "title": "Anders"})
    assert await send(client, staff["access_token"], other) == [("conflict", "content_differs")]
    changed = await client.put(
        f"{TASKS}/{task_id}",
        json={**{k: mine[k] for k in ("work_type_id", "plot_ids", "version")}, "title": "Neu"},
        headers=admin.headers,
    )
    assert changed.status_code == 200, changed.text
    assert await send(client, staff["access_token"], row) == [("duplicate", None)]
    assert (await task_row(client, anna["access_token"], task_id))["title"] == "Neu"


async def test_who_and_what_is_refused(
    client: AsyncClient,
    refs: dict[str, Any],
    work_types: dict[str, str],
    people: dict[str, Any],
) -> None:
    plots = [p["id"] for p in refs["plots"]]
    staff, anna = people["staff"]["access_token"], people["anna"]["access_token"]
    good = payload(work_types["pruning"], plots)
    assert await send(client, anna, ("tasks", uuid7(), good)) == [("rejected", "forbidden")]
    product = [{"product_id": refs["products"][0]["id"], "amount_per_ha": 1}]
    for body, reason in [
        ({**good, "plot_ids": [str(uuid7())]}, "plot_unknown"),
        ({**good, "work_type_id": str(uuid7())}, "work_type_unknown"),
        ({**good, "assigned_user_ids": [str(uuid7())]}, "crew_unknown"),
        ({**good, "materials": product}, "materials_not_allowed"),
        ({**good, "treatment": {}}, "treatment_not_allowed"),
        ({**good, "plot_ids": []}, "invalid_payload:plot_ids"),
        # Drafts are for admin.
        ({**good, "released": False}, "invalid_payload:released"),
    ]:
        assert await send(client, staff, ("tasks", uuid7(), body)) == [("rejected", reason)]


async def test_erasing_takes_back_everything_booked_for_the_task(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    work_types: dict[str, str],
    people: dict[str, Any],
) -> None:
    staff = people["staff"]
    token, me = staff["access_token"], staff["user"]["id"]
    plots = [p["id"] for p in refs["plots"]]
    product = refs["products"][0]
    before = await stock_of(client, admin, product)
    task_id = uuid7()
    application, booked = spraying(refs, me, task_id=str(task_id))
    work = entry(work_types["plant_protection"], [me], [(plots[0], MORNING)], task_id=str(task_id))
    work_id, tick = uuid7(), {"task_id": str(task_id), "kind": "plot_done", "plot_id": plots[0]}
    # All of it in one push, the task first, as a phone sends it after a day offline.
    results = await send(
        client,
        token,
        ("tasks", task_id, payload(work_types["plant_protection"], plots, title="Versehen")),
        ("spray_applications", application["id"], application["payload"]),
        ("stock_movements", booked["id"], booked["payload"]),
        ("work_sessions", work_id, work),
        ("task_events", uuid7(), {**tick, "ts": MORNING[0]}),
    )
    assert results == [("accepted", None)] * 5
    assert await stock_of(client, admin, product) == pytest.approx(before - 1.6)

    assert (await erase(client, admin, task_id)).status_code == 204
    assert (await erase(client, admin, task_id)).status_code == 204
    assert await stock_of(client, admin, product) == pytest.approx(before)

    async def listed(path: str) -> str:
        response = await client.get(path, headers=admin.headers)
        assert response.status_code == 200, response.text
        return response.text

    # Nothing of it is left in what the browser gets.
    for path in (
        TASKS,
        "/api/v1/tasks",
        "/api/v1/tasks/events",
        "/api/v1/work-sessions",
        "/api/v1/admin/spray-applications",
        f"/api/v1/admin/stock/{product['id']}/movements",
        f"/api/v1/admin/spray-applications/export?from={DAY}&to={DAY}&format=json",
    ):
        text = await listed(path)
        for gone in (task_id, work_id, application["id"], booked["id"]):
            assert str(gone) not in text, path

    # The devices get the reversals first and the emptied task last.
    rows = await pull_all(client, token)
    order = [
        c["table"]
        for c in rows
        if str(task_id) in (c["id"], c["data"].get("task_id"))
        and (c["table"] == "tasks" or c["data"].get("is_reversal"))
    ]
    assert order == ["spray_applications", "work_sessions", "tasks"]
    shell = await task_row(client, token, task_id)
    assert shell["erased_at"] is not None
    assert (shell["title"], shell["materials"], shell["active"]) == (None, [], False)

    # A repeated push does not bring it back; work that arrives later is kept.
    again = ("tasks", task_id, payload(work_types["plant_protection"], plots, title="Versehen"))
    assert await send(client, token, again) == [("duplicate", None)]
    late = uuid7()
    late_work = entry(
        work_types["plant_protection"], [me], [(plots[1], MORNING)], task_id=str(task_id)
    )
    assert await send(client, token, ("work_sessions", late, late_work)) == [("accepted", None)]
    assert str(late) in await listed("/api/v1/work-sessions")


@pytest.mark.usefixtures("module")
async def test_erasing_takes_back_fertiliser_records_and_their_stock(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    work_types: dict[str, str],
    people: dict[str, Any],
) -> None:
    staff = people["staff"]
    plots = [p["id"] for p in refs["plots"]]
    fertiliser = await new_fertiliser(client, admin)
    before = await stock_of(client, admin, fertiliser)
    task_id, record_id = uuid7(), uuid7()
    record = record_of(refs["plots"][0], fertiliser, staff["user"]["id"], task_id=str(task_id))
    results = await send(
        client,
        staff["access_token"],
        ("tasks", task_id, payload(work_types["fertilising"], plots[:1])),
        ("fertiliser_records", record_id, record),
    )
    assert results == [("accepted", None)] * 2
    assert await stock_of(client, admin, fertiliser) < before
    assert (await erase(client, admin, task_id)).status_code == 204
    assert await stock_of(client, admin, fertiliser) == pytest.approx(before)
    movements = await client.get(
        f"/api/v1/admin/stock/{fertiliser['id']}/movements", headers=admin.headers
    )
    assert not [m for m in movements.json() if m["kind"] == "consumption"]


async def test_after_a_week_the_task_is_fixed(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    work_types: dict[str, str],
    people: dict[str, Any],
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    plots = [p["id"] for p in refs["plots"]]
    task_id = uuid7()
    token = people["staff"]["access_token"]
    await send(client, token, ("tasks", task_id, payload(work_types["pruning"], plots)))
    refused = await client.delete(f"{TASKS}/{task_id}", headers=bearer(token))
    assert refused.status_code == 403
    await expire(sessionmaker, task_id)

    answer = await erase(client, admin, task_id)
    assert (answer.status_code, answer.json()["code"]) == (409, "task_fixed")
    version = (await task_row(client, token, task_id))["version"]
    hidden = await client.patch(
        f"{TASKS}/{task_id}", json={"version": version, "active": False}, headers=admin.headers
    )
    assert (hidden.status_code, hidden.json()["code"]) == (409, "task_fixed")
    # It can still be cancelled like any other.
    status, _reason, _id = await event(client, admin.access_token, str(task_id), "cancelled")
    assert status == "accepted"


async def test_tasks_of_admin_are_never_provisional(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    work_types: dict[str, str],
) -> None:
    task = await create_task(
        client, admin, work_type_id=work_types["pruning"], plot_ids=[refs["plots"][0]["id"]]
    )
    assert (task["created_by"], task["provisional_until"]) == (str(admin.user_id), None)
    assert (await erase(client, admin, task["id"])).status_code == 409
    assert (await erase(client, admin, uuid7())).status_code == 404
    hidden = await client.patch(
        f"{TASKS}/{task['id']}",
        json={"version": task["version"], "active": False},
        headers=admin.headers,
    )
    assert hidden.status_code == 200
