"""Tasks created as already done, with their work or legal record (ADR-112)."""

import csv
import io
import uuid
from datetime import timedelta
from typing import Any

import pytest
from httpx import AsyncClient
from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker

from app.farm import Modules, store_modules
from app.ids import uuid7
from app.models import (
    FertiliserRecord,
    SprayApplication,
    StockMovement,
    SyncConflict,
    Task,
    WorkSession,
)
from app.reports.service import berlin_today
from app.research.dataset import build_dataset
from tests.conftest import AdminLogin, bearer
from tests.test_fertilising import module as module  # fixture
from tests.test_material_costs import bookings, new_fertiliser, record_of
from tests.test_reports import add_machine, add_rate, lines, report
from tests.test_spray_applications import application
from tests.test_spray_applications import mirror as application_mirror
from tests.test_spray_plans import refs as refs  # fixture
from tests.test_stock import book, movement, stock_of
from tests.test_sync import pull_all, push
from tests.test_tasks import event
from tests.test_tasks import people as people  # fixture
from tests.test_work_sessions import entry
from tests.test_work_sessions import mirror as work_mirror
from tests.test_work_sessions import work_types as work_types  # fixture

DONE = "/api/v1/admin/tasks/done"
DAY = "2021-06-02"
NOON = (f"{DAY}T12:00:00+02:00",) * 2
Change = dict[str, Any]


def change(table: str, payload: dict[str, Any]) -> Change:
    return {"table": table, "id": str(uuid7()), "payload": payload}


def body_of(work_type: str, plots: list[str], *changes: Change, **extra: Any) -> dict[str, Any]:
    task_id = str(uuid7())
    for c in changes:
        if c["table"] != "stock_movements":
            c["payload"]["task_id"] = task_id
    return {
        "id": task_id,
        "work_type_id": work_type,
        "plot_ids": plots,
        "done_on": DAY,
        "changes": list(changes),
        **extra,
    }


def hours(work_type: str, crew: list[str], plots: list[str], seconds: list[int]) -> Change:
    """Hours only: every plot at noon, the time in the field time alone."""
    work = entry(work_type, crew, [(p, NOON) for p in plots], source="hours")
    for r in work["records"]:
        r["field_time_s"] = seconds[plots.index(r["plot_id"])]
    return change("work_sessions", work)


def spraying(refs: dict[str, Any], user: str, **extra: Any) -> list[Change]:
    """An application on both plots with its consumption of 1.6."""
    times = {"started_at": f"{DAY}T07:30:00+02:00", "ended_at": f"{DAY}T09:00:00+02:00"}
    done = change("spray_applications", application(refs, user, **{**times, **extra}))
    booked = movement(
        refs["products"][0], "consumption", -1.6, spray_application_id=done["id"], ts=NOON[0]
    )
    return [done, change("stock_movements", booked)]


async def send(
    client: AsyncClient, admin: AdminLogin, body: dict[str, Any], code: int = 201
) -> Any:
    response = await client.post(DONE, json=body, headers=admin.headers)
    assert response.status_code == code, response.text
    return response.json()


async def refused(client: AsyncClient, admin: AdminLogin, body: dict[str, Any]) -> str:
    return str((await send(client, admin, body, 422))["code"])


async def ticked(client: AsyncClient, admin: AdminLogin, task_id: str) -> set[str]:
    """Plots with a valid tick, as every device computes them from the events."""
    rows = [
        {**c["data"], "id": c["id"]}
        for c in await pull_all(client, admin.access_token)
        if c["table"] == "task_events" and c["data"]["task_id"] == task_id
    ]
    gone = {e["corrects_id"] for e in rows if e["is_reversal"]}
    return {
        e["plot_id"]
        for e in rows
        if e["kind"] == "plot_done" and not e["is_reversal"] and e["id"] not in gone
    }


async def stored(sessionmaker: async_sessionmaker[AsyncSession], body: dict[str, Any]) -> int:
    """How many rows of a request are in the database."""
    models = {
        "work_sessions": WorkSession,
        "spray_applications": SprayApplication,
        "fertiliser_records": FertiliserRecord,
        "stock_movements": StockMovement,
    }
    async with sessionmaker() as session:
        found = int(await session.get(Task, uuid.UUID(body["id"])) is not None)
        for c in body["changes"]:
            found += (await session.get(models[c["table"]], uuid.UUID(c["id"]))) is not None
    return found


async def test_ordinary_work_with_from_to_makes_a_done_task(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    work_types: dict[str, str],
    people: dict[str, Any],
) -> None:
    plots = [p["id"] for p in refs["plots"]]
    crew = [people["staff"]["user"]["id"], people["anna"]["user"]["id"]]
    times = [
        (plots[0], (f"{DAY}T08:00:00+02:00", f"{DAY}T10:00:00+02:00")),
        (plots[1], (f"{DAY}T10:00:00+02:00", f"{DAY}T12:00:00+02:00")),
    ]
    work = change("work_sessions", entry(work_types["pruning"], crew, times))
    body = body_of(work_types["pruning"], plots, work, title=" Gipfeln ", assigned_user_ids=crew)
    task = await send(client, admin, body)

    assert (task["id"], task["title"], task["due_date"]) == (body["id"], "Gipfeln", DAY)
    assert task["needs_record"] is False
    rows = await pull_all(client, people["staff"]["access_token"])
    records = [
        c["data"]
        for c in rows
        if c["table"] == "work_records" and c["data"]["session_id"] == work["id"]
    ]
    assert {(r["user_id"], r["plot_id"]) for r in records} == {(u, p) for u in crew for p in plots}
    assert {r["task_id"] for r in records} == {task["id"]}


async def test_a_repeated_request_changes_nothing_and_other_content_is_a_conflict(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    work_types: dict[str, str],
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    plots = [p["id"] for p in refs["plots"]]
    changes = spraying(refs, str(admin.user_id))
    body = body_of(work_types["plant_protection"], plots, *changes)
    before = await stock_of(client, admin, refs["products"][0])
    first = await send(client, admin, body)
    again = await send(client, admin, body, 200)
    assert again == first
    assert await stock_of(client, admin, refs["products"][0]) == pytest.approx(before - 1.6)
    assert await stored(sessionmaker, body) == 3

    other_dose = {**changes[0]["payload"], "bbch_stage": "65"}
    differing = [
        {**body, "title": "Anders"},
        {**body, "changes": [{**changes[0], "payload": other_dose}, changes[1]]},
        # The same task with a second application, e.g. from a form built anew.
        body_of(work_types["plant_protection"], plots, *spraying(refs, str(admin.user_id)))
        | {"id": body["id"]},
    ]
    for c in differing[2]["changes"]:
        if c["table"] == "spray_applications":
            c["payload"]["task_id"] = body["id"]
    for other in differing:
        assert (await send(client, admin, other, 409))["code"] == "done_task_differs"
    assert await stock_of(client, admin, refs["products"][0]) == pytest.approx(before - 1.6)
    async with sessionmaker() as session:
        logged = await session.scalar(
            select(func.count()).where(SyncConflict.row_id == uuid.UUID(body["id"]))
        )
        applications = await session.scalar(
            select(func.count()).where(SprayApplication.task_id == uuid.UUID(body["id"]))
        )
    assert (logged, applications) == (3, 1)


async def test_hours_without_clock_times_count_in_the_evaluation(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    work_types: dict[str, str],
    people: dict[str, Any],
) -> None:
    plots = [p["id"] for p in refs["plots"]]
    crew = [people["staff"]["user"]["id"], people["anna"]["user"]["id"]]
    for user in crew:
        await add_rate(
            client,
            admin,
            subject_type="user",
            user_id=user,
            rate_per_hour=20,
            valid_from="2021-01-01",
        )
    work = hours(work_types["tucking"], crew, plots, [5400, 5400])
    tractor = await add_machine(client, admin, name=f"Schlepper {uuid7().hex[:6]}")
    work["payload"]["machine_id"] = tractor
    await send(client, admin, body_of(work_types["tucking"], plots, work))

    r = await report(client, admin, **{"season": None, "from": DAY, "to": DAY})
    for plot in plots:
        found = lines(r["labour"], plot_id=plot)
        assert sum(x["field_time_s"] for x in found) == 2 * 5400
        assert sum(x["cost"] for x in found) == 60.0
        assert sum(x["estimated_cost"] for x in found) == 0
        # Once per entry, not per person.
        [machine] = lines(r["machines"], plot_id=plot, machine_id=tractor)
        assert machine["time_s"] == 5400


async def test_the_research_dataset_shows_no_invented_times(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    work_types: dict[str, str],
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    plots = [p["id"] for p in refs["plots"]]
    work = hours(work_types["tucking"], [str(admin.user_id)], plots, [5400, 5400])
    await send(client, admin, body_of(work_types["tucking"], plots, work))
    async with sessionmaker() as session:
        dataset = await build_dataset(session, uuid7(), "ab" * 32, (2021, 2))
    rows = list(csv.DictReader(io.StringIO(dataset.files["work.csv"].decode())))
    found = [r for r in rows if r["source"] == "hours"]
    assert found
    assert {(r["start"], r["end"], r["date"]) for r in found} == {("", "", DAY)}


async def test_hours_have_no_span_and_only_they_may(
    client: AsyncClient, admin: AdminLogin, refs: dict[str, Any], work_types: dict[str, str]
) -> None:
    plots = [p["id"] for p in refs["plots"]]
    me = [str(admin.user_id)]
    tucking = work_types["tucking"]

    def broken(**fields: Any) -> Change:
        work = hours(tucking, me, plots, [3600, 3600])
        work["payload"]["records"][0].update(fields)
        return work

    too_long = hours(tucking, me, plots, [50_000, 50_000])
    manual = hours(tucking, me, plots, [3600, 3600])
    manual["payload"]["source"] = "manual"
    span = broken()
    span["payload"]["ended_at"] = f"{DAY}T13:00:00+02:00"
    span["payload"]["records"][0]["ended_at"] = f"{DAY}T13:00:00+02:00"
    for work in (broken(field_time_s=0), broken(transit_time_s=60), too_long, manual, span):
        [result] = await push(
            client, admin.access_token, ("work_sessions", uuid7(), work["payload"])
        )
        assert result["status"] == "rejected"
        assert result["reason"].startswith("invalid_payload")


async def test_no_time_leaves_hours_unknown(
    client: AsyncClient, admin: AdminLogin, refs: dict[str, Any], work_types: dict[str, str]
) -> None:
    plot = refs["plots"][0]["id"]
    work = change(
        "work_sessions",
        entry(work_types["mulching"], [str(admin.user_id)], [(plot, NOON)], source="check"),
    )
    await send(client, admin, body_of(work_types["mulching"], [plot], work))
    r = await report(client, admin, **{"season": None, "from": DAY, "to": DAY})
    assert sum(x["field_time_s"] for x in lines(r["labour"], plot_id=plot)) == 0


async def test_plant_protection_with_hours_counts_area_and_material_once(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    work_types: dict[str, str],
) -> None:
    plots = [p["id"] for p in refs["plots"]]
    me = str(admin.user_id)
    key = work_types["plant_protection"]
    bought = movement(
        refs["products"][0], "purchase", 10, unit_price=5, ts="2021-01-10T10:00:00+01:00"
    )
    assert (await book(client, admin.access_token, bought))[1] == "accepted"
    work = hours(key, [me], plots, [3600, 1800])
    task = await send(client, admin, body_of(key, plots, *spraying(refs, me), work))
    assert task["needs_record"] is True
    assert await ticked(client, admin, task["id"]) == set(plots)

    r = await report(client, admin, **{"season": None, "from": DAY, "to": DAY})
    for plot, seconds in zip(plots, (3600, 1800), strict=True):
        [labour] = lines(r["labour"], plot_id=plot, work_type_id=key)
        assert (labour["field_time_s"], labour["worked_area_m2"]) == (seconds, 2500)
        [material] = lines(r["material"], plot_id=plot, product_id=refs["products"][0]["id"])
        assert (material["quantity"], material["cost"]) == (0.8, 4.0)
    web = (await client.get("/api/v1/admin/spray-applications", headers=admin.headers)).json()
    assert [a["task_id"] for a in web if a["task_id"] == task["id"]] == [task["id"]]


async def test_reversing_the_application_reopens_the_task(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    work_types: dict[str, str],
) -> None:
    plots = [p["id"] for p in refs["plots"]]
    me = str(admin.user_id)
    key = work_types["plant_protection"]
    changes = spraying(refs, me)
    task = await send(client, admin, body_of(key, plots, *changes))
    tid = task["id"]

    # Nobody ticks by hand what has no record.
    for kind, extra in (("done", {}), ("plot_done", {"plot_id": plots[0]})):
        assert (await event(client, admin.access_token, tid, kind, **extra))[:2] == (
            "rejected",
            "record_decides",
        )

    original = changes[0]
    # As an app from before this change sends it: without the task.
    reversal = application_mirror(original["payload"], uuid.UUID(original["id"]))
    del reversal["task_id"]
    [result] = await push(client, admin.access_token, ("spray_applications", uuid7(), reversal))
    assert result["status"] == "accepted", result
    assert await ticked(client, admin, tid) == set()

    # Recorded again, first one plot, then the other.
    for i, expected in ((0, {plots[0]}), (1, set(plots))):
        again = application(refs, me, [i], task_id=tid, started_at=f"{DAY}T10:00:00+02:00")
        again["ended_at"] = None
        [result] = await push(client, admin.access_token, ("spray_applications", uuid7(), again))
        assert result["status"] == "accepted", result
        assert await ticked(client, admin, tid) == expected

    moved = {k: task[k] for k in ("plot_ids", "due_date", "priority", "version")}
    response = await client.put(
        f"/api/v1/admin/tasks/{tid}",
        json={**moved, "work_type_id": work_types["pruning"]},
        headers=admin.headers,
    )
    assert (response.status_code, response.json()["code"]) == (409, "task_has_record")


async def test_reversed_work_leaves_a_recorded_task_done(
    client: AsyncClient, admin: AdminLogin, refs: dict[str, Any], work_types: dict[str, str]
) -> None:
    plots = [p["id"] for p in refs["plots"]]
    me = str(admin.user_id)
    key = work_types["plant_protection"]
    work = hours(key, [me], plots, [3600, 3600])
    task = await send(client, admin, body_of(key, plots, *spraying(refs, me), work))
    reversal = work_mirror(work["payload"], uuid.UUID(work["id"]))
    [result] = await push(client, admin.access_token, ("work_sessions", uuid7(), reversal))
    assert result["status"] == "accepted", result
    assert await ticked(client, admin, task["id"]) == set(plots)


async def test_everything_is_rolled_back_when_one_part_is_refused(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    work_types: dict[str, str],
    people: dict[str, Any],
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    plots = [p["id"] for p in refs["plots"]]
    me = str(admin.user_id)
    key = work_types["plant_protection"]
    before = await stock_of(client, admin, refs["products"][0])

    # Seasonal workers do not apply plant protection; the check of the push says so.
    seasonal = body_of(key, plots, *spraying(refs, people["anna"]["user"]["id"]))
    assert await refused(client, admin, seasonal) == "applicator_unknown"
    # The last part fails after the application and its stock are written.
    work = hours(key, [str(uuid7())], plots, [3600, 3600])
    late = body_of(key, plots, *spraying(refs, me), work)
    await refused(client, admin, late)
    nul = body_of(key, plots, *spraying(refs, me, notes="a\x00b"))
    assert await refused(client, admin, nul) == "invalid_payload:nul_character"

    for body in (seasonal, late, nul):
        assert await stored(sessionmaker, body) == 0
    assert await stock_of(client, admin, refs["products"][0]) == before


async def test_the_mandatory_record_cannot_be_left_out(
    client: AsyncClient, admin: AdminLogin, refs: dict[str, Any], work_types: dict[str, str]
) -> None:
    plots = [p["id"] for p in refs["plots"]]
    me = str(admin.user_id)
    key = work_types["plant_protection"]

    only_work = body_of(key, plots, hours(key, [me], plots, [60, 60]))
    assert await refused(client, admin, only_work) == "application_required"
    unbooked = body_of(key, plots, spraying(refs, me)[0])
    assert await refused(client, admin, unbooked) == "stock_mismatch"
    one, two = spraying(refs, me), spraying(refs, me)
    twice = body_of(key, plots, *one, *two)
    assert await refused(client, admin, twice) == "application_unexpected"
    part = body_of(key, plots, *spraying(refs, me, plots=[0]))
    assert await refused(client, admin, part) == "plots_mismatch"
    no_bbch = spraying(refs, me)
    del no_bbch[0]["payload"]["bbch_stage"]
    assert (await refused(client, admin, body_of(key, plots, *no_bbch))).startswith(
        "invalid_payload:bbch_stage"
    )
    other_day = body_of(key, plots, *spraying(refs, me), done_on="2021-06-03")
    assert await refused(client, admin, other_day) == "day_mismatch"


@pytest.mark.parametrize("kind", ["herbicide", "mating_disruption"])
async def test_other_plant_protection_needs_its_application(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    work_types: dict[str, str],
    kind: str,
) -> None:
    plots = [p["id"] for p in refs["plots"]]
    me = str(admin.user_id)
    key = work_types[kind]
    without = body_of(key, plots, hours(key, [me], plots, [60, 60]))
    assert await refused(client, admin, without) == "application_required"
    task = await send(client, admin, body_of(key, plots, *spraying(refs, me)))
    assert task["needs_record"] is True
    assert await ticked(client, admin, task["id"]) == set(plots)


@pytest.mark.parametrize("kind", ["slurry_spreading", "manure_spreading"])
async def test_organic_fertilising_needs_its_records(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    work_types: dict[str, str],
    module: None,
    kind: str,
) -> None:
    ids = [p["id"] for p in refs["plots"]]
    me = str(admin.user_id)
    key = work_types[kind]
    without = body_of(key, ids, hours(key, [me], ids, [60, 60]))
    assert await refused(client, admin, without) == "record_required"
    product = await new_fertiliser(client, admin)
    records = [
        change("fertiliser_records", record_of(plot, product, me, applied_on=DAY, season=2021))
        for plot in refs["plots"]
    ]
    task = await send(client, admin, body_of(key, ids, *records))
    assert task["needs_record"] is True
    assert await ticked(client, admin, task["id"]) == set(ids)


@pytest.mark.parametrize("kind", ["liming", "bird_nets"])
async def test_liming_and_nets_stay_ordinary_work(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    work_types: dict[str, str],
    module: None,
    kind: str,
) -> None:
    plots = [p["id"] for p in refs["plots"]]
    me = str(admin.user_id)
    key = work_types[kind]
    foreign = body_of(key, plots, *spraying(refs, me))
    assert await refused(client, admin, foreign) == "application_unexpected"
    body = body_of(key, plots, hours(key, [me], plots, [60, 60]))
    assert (await send(client, admin, body))["needs_record"] is False


async def test_ordinary_tasks_need_their_whole_work(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    work_types: dict[str, str],
    people: dict[str, Any],
) -> None:
    plots = [p["id"] for p in refs["plots"]]
    me = [str(admin.user_id)]
    key = work_types["pruning"]
    one_plot = body_of(key, plots, hours(key, me, plots[:1], [60]))
    assert await refused(client, admin, one_plot) == "plots_mismatch"
    foreign = body_of(key, plots, *spraying(refs, me[0]))
    assert await refused(client, admin, foreign) == "application_unexpected"
    tomorrow = (berlin_today() + timedelta(days=1)).isoformat()
    future = body_of(key, plots, hours(key, me, plots, [60, 60]), done_on=tomorrow)
    assert await refused(client, admin, future) == "in_future"
    body = body_of(key, plots, hours(key, me, plots, [60, 60]))
    body["changes"][0]["payload"]["task_id"] = str(uuid7())
    assert await refused(client, admin, body) == "task_mismatch"

    allowed = body_of(key, plots, hours(key, me, plots, [60, 60]))
    response = await client.post(
        DONE, json=allowed, headers=bearer(people["staff"]["access_token"])
    )
    assert response.status_code == 403


async def test_fertilising_books_every_fertiliser_once(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    work_types: dict[str, str],
    module: None,
) -> None:
    plots = refs["plots"]
    ids = [p["id"] for p in plots]
    me = str(admin.user_id)
    key = work_types["fertilising"]
    products = [await new_fertiliser(client, admin) for _ in range(2)]

    def records() -> list[Change]:
        return [
            change("fertiliser_records", record_of(plot, product, me, applied_on=DAY, season=2021))
            for product in products
            for plot in plots
        ]

    without = body_of(key, ids, hours(key, [me], ids, [60, 60]))
    assert await refused(client, admin, without) == "record_required"
    assert await refused(client, admin, body_of(key, ids, *records()[:1])) == "plots_mismatch"

    changes = records()
    body = body_of(key, ids, *changes, hours(key, [me], ids, [3600, 3600]))
    task = await send(client, admin, body)
    await send(client, admin, body, 200)
    assert task["needs_record"] is True
    assert await ticked(client, admin, task["id"]) == set(ids)
    for product in products:
        assert [b["quantity"] for b in await bookings(client, admin, product)] == [-600, -600]

    # A plot stays done until its last record is reversed.
    first_plot = [c for c in changes if c["payload"]["plot_id"] == ids[0]]
    for c, left in zip(first_plot, (set(ids), {ids[1]}), strict=True):
        reversal = {**c["payload"], "is_reversal": True, "corrects_id": c["id"]}
        [result] = await push(client, admin.access_token, ("fertiliser_records", uuid7(), reversal))
        assert result["status"] == "accepted", result
        assert await ticked(client, admin, task["id"]) == left


async def test_without_the_module_it_is_ordinary_work(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    work_types: dict[str, str],
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    async with sessionmaker() as session:
        await store_modules(session, Modules(spray=False, fertilising=False))
        await session.commit()
    plots = [p["id"] for p in refs["plots"]]
    try:
        for name in ("fertilising", "plant_protection"):
            work = hours(work_types[name], [str(admin.user_id)], plots, [60, 60])
            task = await send(client, admin, body_of(work_types[name], plots, work))
            assert task["needs_record"] is False
    finally:
        async with sessionmaker() as session:
            await store_modules(session, Modules())
            await session.commit()


async def test_apps_learn_that_the_server_knows_done_tasks(
    client: AsyncClient, admin: AdminLogin
) -> None:
    response = await client.get(
        "/api/v1/sync/pull", params={"cursor": 0, "limit": 1}, headers=admin.headers
    )
    assert "done_tasks" in response.json()["features"]
