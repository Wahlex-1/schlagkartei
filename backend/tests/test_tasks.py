"""Tasks and task events (docs/SPEC.md §4, ADR-032)."""

import uuid
from typing import Any

import pytest
from httpx import AsyncClient
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker

from app.ids import uuid7
from app.models import Task, UserRole
from tests.conftest import AdminLogin, bearer, enrolled_device
from tests.test_spray_plans import refs as refs  # fixture
from tests.test_spray_plans import stored_plan
from tests.test_sync import pull_all, push
from tests.test_work_sessions import MORNING, entry, record
from tests.test_work_sessions import work_types as work_types  # fixture

TASKS = "/api/v1/admin/tasks"
NOW = "2026-05-04T10:00:00+02:00"


@pytest.fixture
async def people(
    client: AsyncClient, admin: AdminLogin, sessionmaker: async_sessionmaker[AsyncSession]
) -> dict[str, Any]:
    return {
        "staff": await enrolled_device(client, admin, sessionmaker, role=UserRole.staff),
        "anna": await enrolled_device(client, admin, sessionmaker, role=UserRole.seasonal),
        "bogdan": await enrolled_device(client, admin, sessionmaker, role=UserRole.seasonal),
    }


async def create_task(client: AsyncClient, admin: AdminLogin, **body: Any) -> Any:
    response = await client.post(TASKS, json=body, headers=admin.headers)
    assert response.status_code == 201, response.text
    return response.json()


async def event(
    client: AsyncClient, token: str, task_id: str, kind: str, **extra: Any
) -> tuple[str, str | None, str]:
    row_id = uuid7()
    [result] = await push(
        client,
        token,
        ("task_events", row_id, {"task_id": task_id, "kind": kind, "ts": NOW, **extra}),
    )
    return result["status"], result["reason"], str(row_id)


async def test_admin_plans_a_task_and_seasonal_workers_see_their_own_in_the_web(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    work_types: dict[str, str],
    people: dict[str, Any],
) -> None:
    plots = [p["id"] for p in refs["plots"]]
    anna = people["anna"]
    task = await create_task(
        client,
        admin,
        title=" Rebschnitt Kirchberg ",
        work_type_id=work_types["pruning"],
        plot_ids=plots,
        due_date="2026-02-28",
        priority="high",
        assigned_user_ids=[anna["user"]["id"]],
    )
    assert task["title"] == "Rebschnitt Kirchberg"
    assert task["version"] == 1

    for person in people.values():
        rows = await pull_all(client, person["access_token"])
        assert any(c["id"] == task["id"] for c in rows)
    own = (await client.get("/api/v1/tasks", headers=bearer(anna["access_token"]))).json()
    other = (
        await client.get("/api/v1/tasks", headers=bearer(people["bogdan"]["access_token"]))
    ).json()
    assert task["id"] in {t["id"] for t in own}
    assert task["id"] not in {t["id"] for t in other}

    body = {k: task[k] for k in ("work_type_id", "plot_ids", "due_date", "priority", "notes")}
    unchanged = await client.put(
        f"{TASKS}/{task['id']}",
        json={
            **body,
            "title": task["title"],
            "assigned_user_ids": [anna["user"]["id"]],
            "version": 1,
        },
        headers=admin.headers,
    )
    assert unchanged.json()["version"] == 1
    stale = await client.put(
        f"{TASKS}/{task['id']}",
        json={**body, "assigned_user_ids": [], "version": 0},
        headers=admin.headers,
    )
    assert stale.status_code == 409


async def test_events_from_the_field_follow_assignment_and_role(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    work_types: dict[str, str],
    people: dict[str, Any],
) -> None:
    plots = [p["id"] for p in refs["plots"]]
    anna, bogdan, staff = (people[k]["access_token"] for k in ("anna", "bogdan", "staff"))
    task = await create_task(
        client,
        admin,
        work_type_id=work_types["tucking"],
        plot_ids=plots[:1],
        assigned_user_ids=[people["anna"]["user"]["id"]],
    )
    tid = task["id"]

    assert (await event(client, anna, tid, "started"))[0] == "accepted"
    assert (await event(client, bogdan, tid, "started"))[:2] == ("rejected", "task_forbidden")
    assert (await event(client, staff, tid, "comment", text="Draht gerissen"))[0] == "accepted"
    assert (await event(client, staff, tid, "comment"))[1].startswith("invalid_payload")
    assert (await event(client, anna, tid, "plot_done", plot_id=plots[1]))[:2] == (
        "rejected",
        "plot_not_in_task",
    )
    status, _, done_id = await event(client, anna, tid, "plot_done", plot_id=plots[0])
    assert status == "accepted"
    assert (await event(client, staff, tid, "done"))[:2] == ("rejected", "forbidden")
    assert (await event(client, admin.access_token, tid, "done"))[0] == "accepted"

    reversal = {"plot_id": plots[0], "is_reversal": True, "corrects_id": done_id}
    assert (await event(client, staff, tid, "plot_done", **reversal))[:2] == (
        "rejected",
        "reversal_forbidden",
    )
    assert (await event(client, anna, tid, "plot_done", **reversal))[0] == "accepted"
    assert (await event(client, anna, tid, "plot_done", **reversal))[:2] == (
        "rejected",
        "already_reversed",
    )
    events = (await client.get("/api/v1/tasks/events", headers=bearer(anna))).json()
    assert len([e for e in events if e["task_id"] == tid]) == 5


async def test_work_for_a_task_needs_the_assignment_for_seasonal_workers(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    work_types: dict[str, str],
    people: dict[str, Any],
) -> None:
    plot = refs["plots"][0]["id"]
    anna, bogdan = people["anna"], people["bogdan"]
    task = await create_task(
        client,
        admin,
        work_type_id=work_types["pruning"],
        plot_ids=[plot],
        assigned_user_ids=[anna["user"]["id"]],
    )

    def work(person: dict[str, Any], **extra: Any) -> dict[str, Any]:
        return entry(
            work_types["pruning"],
            [person["user"]["id"]],
            [(plot, MORNING)],
            task_id=task["id"],
            **extra,
        )

    assert (await record(client, bogdan["access_token"], work(bogdan)))[1:] == (
        "rejected",
        "task_forbidden",
    )
    row_id, status, _ = await record(client, anna["access_token"], work(anna, source="live"))
    assert status == "accepted"
    rows = await pull_all(client, admin.access_token)
    records = [
        c["data"]
        for c in rows
        if c["table"] == "work_records" and c["data"]["session_id"] == str(row_id)
    ]
    assert [(r["task_id"], r["source"]) for r in records] == [(task["id"], "live")]
    # The web reads the entries from the API and counts them towards the task's progress.
    web = (await client.get("/api/v1/work-sessions", headers=bearer(anna["access_token"]))).json()
    assert [s["task_id"] for s in web if s["id"] == str(row_id)] == [task["id"]]


async def test_the_task_of_a_former_plan_is_changed_like_any_other(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    work_types: dict[str, str],
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    """ADR-124: plots, date, work type and activity no longer follow the plan."""
    plan = await stored_plan(sessionmaker, refs)
    plots = [p["id"] for p in refs["plots"]]
    async with sessionmaker() as session, session.begin():
        row = Task(
            work_type_id=uuid.UUID(work_types["plant_protection"]),
            plot_ids=[uuid.UUID(p) for p in plots],
            spray_plan_id=uuid.UUID(plan["id"]),
        )
        session.add(row)
    url = f"{TASKS}/{row.id}"
    changed = await client.put(
        url,
        json={
            "work_type_id": work_types["tucking"],
            "plot_ids": plots[:1],
            "due_date": "2026-07-01",
            "version": 1,
        },
        headers=admin.headers,
    )
    assert changed.status_code == 200, changed.text
    task = changed.json()
    assert (task["plot_ids"], task["due_date"]) == (plots[:1], "2026-07-01")
    assert (task["work_type_id"], task["spray_plan_id"]) == (work_types["tucking"], plan["id"])
    removed = await client.patch(
        url, json={"version": task["version"], "active": False}, headers=admin.headers
    )
    assert removed.status_code == 200, removed.text
    assert removed.json()["active"] is False
