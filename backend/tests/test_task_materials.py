"""Products, treatment and drafts of a task (ADR-124)."""

import uuid
from typing import Any

import pytest
from httpx import AsyncClient
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker

from app.ids import uuid7
from app.models import Product
from app.research.dataset import build_dataset
from tests.conftest import AdminLogin, bearer
from tests.test_done_tasks import DAY, DONE, body_of, change, hours, send, spraying
from tests.test_fertilising import BASE, VINE_2026
from tests.test_fertilising import module as module  # fixture
from tests.test_material_costs import new_fertiliser, record_of
from tests.test_spray_plans import refs as refs  # fixture
from tests.test_sync import pull_all, push
from tests.test_tasks import TASKS, create_task, event
from tests.test_tasks import people as people  # fixture
from tests.test_work_sessions import work_types as work_types  # fixture

USE = "024613-00/00-001"


async def put(
    client: AsyncClient, admin: AdminLogin, task: dict[str, Any], code: int = 200, **body: Any
) -> Any:
    """As an app from before ADR-124 sends it, plus `body`."""
    old = ("title", "work_type_id", "plot_ids", "due_date", "priority", "notes", "version")
    response = await client.put(
        f"{TASKS}/{task['id']}",
        json={**{k: task[k] for k in (*old, "assigned_user_ids")}, **body},
        headers=admin.headers,
    )
    assert response.status_code == code, response.text
    return response.json()


async def patch_product(
    sessionmaker: async_sessionmaker[AsyncSession], product: dict[str, Any], **values: Any
) -> None:
    async with sessionmaker() as session, session.begin():
        row = await session.get(Product, uuid.UUID(product["id"]))
        assert row is not None
        for name, value in values.items():
            setattr(row, name, value)


@pytest.fixture
async def spray_task(
    client: AsyncClient, admin: AdminLogin, refs: dict[str, Any], work_types: dict[str, str]
) -> dict[str, Any]:
    first, second = refs["products"][:2]
    plots = [p["id"] for p in refs["plots"]]
    task: dict[str, Any] = await create_task(
        client,
        admin,
        work_type_id=work_types["plant_protection"],
        plot_ids=plots,
        due_date="2026-06-02",
        materials=[
            # Name and unit of the client do not count.
            {"product_id": second["id"], "amount_per_ha": 0.1234, "product_name": "x"},
            {"product_id": first["id"], "amount_per_ha": 3.2, "use_ids": [USE], "unit": "kg"},
        ],
        treatment={
            "water_l_per_ha": 400,
            "bbch_stage": "61",
            "plot_crops": [{"plot_id": p, "season": 2026, "crop_eppo_code": "TRZAW"} for p in plots]
            + [{"plot_id": str(uuid7()), "season": 2026, "crop_eppo_code": "ZEAMX"}],
        },
    )
    return task


async def test_a_task_carries_products_and_treatment_to_every_device(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    spray_task: dict[str, Any],
    people: dict[str, Any],
) -> None:
    first, second = refs["products"][:2]
    assert spray_task["materials"] == [
        {
            "product_id": second["id"],
            "amount_per_ha": 0.1234,
            "use_ids": [],
            "product_name": second["name"],
            "unit": "l",
        },
        {
            "product_id": first["id"],
            "amount_per_ha": 3.2,
            "use_ids": [USE],
            "product_name": first["name"],
            "unit": "l",
        },
    ]
    assert spray_task["treatment"] == {
        "treated_share_pct": 100,
        "water_l_per_ha": 400,
        "tank_volume_l": None,
        "bbch_stage": "61",
        "plot_crops": [
            {"plot_id": p["id"], "season": 2026, "crop_eppo_code": "TRZAW"} for p in refs["plots"]
        ],
    }
    assert spray_task["released"] is True
    fields = ("materials", "treatment", "released")
    listed = (await client.get(TASKS, headers=admin.headers)).json()
    row = next(t for t in listed if t["id"] == spray_task["id"])
    assert [row[f] for f in fields] == [spray_task[f] for f in fields]

    # Seasonal workers get no products, but the names with the task.
    rows = await pull_all(client, people["anna"]["access_token"])
    assert not [c for c in rows if c["table"] == "products"]
    data = next(c["data"] for c in rows if c["id"] == spray_task["id"])
    assert [data[f] for f in fields] == [spray_task[f] for f in fields]
    response = await client.get("/api/v1/sync/pull", headers=admin.headers)
    assert "task_materials" in response.json()["features"]


async def test_an_unchanged_save_keeps_the_version_and_an_older_app_the_products(
    client: AsyncClient, admin: AdminLogin, refs: dict[str, Any], spray_task: dict[str, Any]
) -> None:
    fields = ("materials", "treatment", "released")
    same = await put(client, admin, spray_task, **{k: spray_task[k] for k in fields})
    assert same == spray_task

    older = await put(client, admin, spray_task, notes="früh anfangen")
    assert older["version"] == spray_task["version"] + 1
    assert [older[k] for k in fields] == [spray_task[k] for k in fields]
    # A plot taken out takes its crop along, also in an older app.
    second = refs["plots"][1]["id"]
    fewer = await put(client, admin, older, plot_ids=[second])
    assert [c["plot_id"] for c in fewer["treatment"]["plot_crops"]] == [second]
    assert fewer["materials"] == spray_task["materials"]

    cleared = await put(client, admin, fewer, materials=[], treatment=None)
    assert (cleared["materials"], cleared["treatment"]) == ([], None)
    assert (await put(client, admin, cleared, materials=[], treatment=None)) == cleared


async def test_another_work_type_drops_products_only_where_they_no_longer_fit(
    client: AsyncClient, admin: AdminLogin, work_types: dict[str, str], spray_task: dict[str, Any]
) -> None:
    herbicide = await put(client, admin, spray_task, work_type_id=work_types["herbicide"])
    assert herbicide["materials"] == spray_task["materials"]
    assert herbicide["treatment"] == spray_task["treatment"]
    fertilising = await put(client, admin, herbicide, work_type_id=work_types["fertilising"])
    assert (fertilising["materials"], fertilising["treatment"]) == ([], None)


async def test_fertilisers_are_in_kg_and_nothing_else_is_allowed(
    client: AsyncClient, admin: AdminLogin, refs: dict[str, Any], work_types: dict[str, str]
) -> None:
    fertiliser = await new_fertiliser(client, admin, unit="l", density_kg_per_l=1.2)
    chosen = [{"product_id": fertiliser["id"], "amount_per_ha": 250}]
    base = {"plot_ids": [refs["plots"][0]["id"]]}
    for key in ("fertilising", "slurry_spreading"):
        task = await create_task(
            client, admin, **base, work_type_id=work_types[key], materials=chosen
        )
        assert [(m["amount_per_ha"], m["unit"]) for m in task["materials"]] == [(250, "kg")]
    # From kg to the unit of the product: the amount would mean something else.
    moved = await put(client, admin, task, work_type_id=work_types["plant_protection"])
    assert moved["materials"] == []

    other = [{"product_id": refs["products"][0]["id"], "amount_per_ha": 1}]
    unknown = [{"product_id": str(uuid7()), "amount_per_ha": 1}]
    for key, extra, code in (
        ("fertilising", {"materials": other}, "product_not_fertiliser"),
        ("fertilising", {"materials": unknown}, "product_not_found"),
        ("plant_protection", {"materials": unknown}, "product_not_found"),
        ("pruning", {"materials": other}, "materials_not_allowed"),
        ("pruning", {"treatment": {}}, "treatment_not_allowed"),
        ("fertilising", {"treatment": {}}, "treatment_not_allowed"),
    ):
        response = await client.post(
            TASKS, json={**base, "work_type_id": work_types[key], **extra}, headers=admin.headers
        )
        assert (response.status_code, response.json()["code"]) == (422, code)
    # Empty values say nothing and are fine for every work type.
    plain = await create_task(
        client, admin, **base, work_type_id=work_types["pruning"], materials=[], treatment=None
    )
    assert (plain["materials"], plain["treatment"], plain["released"]) == ([], None, True)


@pytest.mark.parametrize(
    "change",
    [
        {"materials": [{"amount_per_ha": 0}]},
        {"materials": [{"amount_per_ha": 1.23456}]},
        {"materials": [{"amount_per_ha": 1}, {"amount_per_ha": 2}]},
        {"treatment": {"treated_share_pct": 101}},
        {"treatment": {"water_l_per_ha": 0}},
        {"treatment": {"bbch_stage": "1a"}},
        {"treatment": {"plot_crops": [{"season": 1, "crop_eppo_code": "TRZAW"}]}},
        {"treatment": {"plot_crops": [{"season": 2026, "crop_eppo_code": "TRZAW"}] * 2}},
    ],
)
async def test_invalid_values_are_rejected(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    work_types: dict[str, str],
    change: dict[str, Any],
) -> None:
    plot, product = refs["plots"][0]["id"], refs["products"][0]["id"]
    body: dict[str, Any] = {"work_type_id": work_types["plant_protection"], "plot_ids": [plot]}
    if "materials" in change:
        body["materials"] = [{"product_id": product, **m} for m in change["materials"]]
    else:
        treatment = dict(change["treatment"])
        if "plot_crops" in treatment:
            treatment["plot_crops"] = [{"plot_id": plot, **c} for c in treatment["plot_crops"]]
        body["treatment"] = treatment
    response = await client.post(TASKS, json=body, headers=admin.headers)
    assert response.status_code == 422
    assert response.json()["detail"][0]["loc"][1] in change


async def test_an_inactive_product_stays_where_it_is_but_is_not_added(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    work_types: dict[str, str],
    spray_task: dict[str, Any],
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    first, _, third = refs["products"]
    await patch_product(sessionmaker, first, active=False)
    await patch_product(sessionmaker, third, active=False)
    more = [{**m, "amount_per_ha": 2} for m in spray_task["materials"]]
    kept = await put(client, admin, spray_task, materials=more)
    assert [m["amount_per_ha"] for m in kept["materials"]] == [2, 2]

    added = [*more, {"product_id": third["id"], "amount_per_ha": 1}]
    refused = await put(client, admin, kept, 422, materials=added)
    assert refused["code"] == "product_not_found"
    response = await client.post(
        TASKS,
        json={
            "work_type_id": work_types["plant_protection"],
            "plot_ids": spray_task["plot_ids"],
            "materials": [{"product_id": first["id"], "amount_per_ha": 1}],
        },
        headers=admin.headers,
    )
    assert (response.status_code, response.json()["code"]) == (422, "product_not_found")


async def test_a_draft_is_for_admin_alone_but_reaches_the_devices(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    work_types: dict[str, str],
    people: dict[str, Any],
) -> None:
    anna, staff = people["anna"], people["staff"]
    draft = await create_task(
        client,
        admin,
        work_type_id=work_types["tucking"],
        plot_ids=[refs["plots"][0]["id"]],
        assigned_user_ids=[anna["user"]["id"]],
        released=False,
    )
    # The app hides it; older ones show and work on it as before.
    status, _, event_id = await event(client, staff["access_token"], draft["id"], "started")
    assert status == "accepted"

    async def seen(headers: dict[str, str]) -> tuple[bool, bool]:
        tasks = (await client.get("/api/v1/tasks", headers=headers)).json()
        events = (await client.get("/api/v1/tasks/events", headers=headers)).json()
        return draft["id"] in {t["id"] for t in tasks}, event_id in {e["id"] for e in events}

    assert await seen(admin.headers) == (True, True)
    for person in (anna, staff):
        token = person["access_token"]
        assert await seen(bearer(token)) == (False, False)
        [row] = [c for c in await pull_all(client, token) if c["id"] == draft["id"]]
        assert row["data"]["released"] is False
    everything = (await client.get(TASKS, headers=admin.headers)).json()
    assert draft["id"] in {t["id"] for t in everything}

    # An older app that saves it does not release it.
    saved = await put(client, admin, draft, notes="noch offen")
    assert saved["released"] is False
    released = await put(client, admin, saved, released=True)
    assert released["released"] is True
    for person in (anna, staff):
        assert await seen(bearer(person["access_token"])) == (True, True)
    assert await seen(bearer(people["bogdan"]["access_token"])) == (False, False)


async def test_a_done_task_keeps_its_products_and_a_repeat_is_still_the_same(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    work_types: dict[str, str],
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    plots = [p["id"] for p in refs["plots"]]
    product = refs["products"][0]
    body = body_of(
        work_types["plant_protection"],
        plots,
        *spraying(refs, str(admin.user_id)),
        materials=[{"product_id": product["id"], "amount_per_ha": 3.2}],
        treatment={"water_l_per_ha": 400},
    )
    task = await send(client, admin, body)
    assert [(m["product_name"], m["unit"]) for m in task["materials"]] == [(product["name"], "l")]
    assert task["treatment"]["water_l_per_ha"] == 400
    # Renamed and put away before the app asks again.
    await patch_product(sessionmaker, product, name="Neuer Name", active=False)
    assert await send(client, admin, body, 200) == task
    other = {**body, "materials": [{"product_id": product["id"], "amount_per_ha": 3}]}
    assert (await send(client, admin, other, 409))["code"] == "done_task_differs"

    work = hours(work_types["tucking"], [str(admin.user_id)], plots, [60, 60])
    wrong = body_of(work_types["tucking"], plots, work, materials=body["materials"])
    response = await client.post(DONE, json=wrong, headers=admin.headers)
    assert (response.status_code, response.json()["code"]) == (422, "materials_not_allowed")


@pytest.mark.usefixtures("module")
async def test_the_preview_adds_up_several_fertilisers(
    client: AsyncClient, admin: AdminLogin, refs: dict[str, Any], work_types: dict[str, str]
) -> None:
    async def post(path: str, body: dict[str, Any], code: int = 200) -> Any:
        response = await client.post(f"{BASE}/{path}", json=body, headers=admin.headers)
        assert response.status_code == code, response.text
        return response.json()

    async def product(name: str, **content: Any) -> str:
        body = {"name": f"{name} {uuid.uuid4().hex[:6]}", "p2o5_per_dt": 0, "k2o_per_dt": 0}
        return str((await post("fertilisers", {**body, **content}, 201))["id"])

    hill, other = refs["plots"]
    need = {"name": "Berg", "kind": "vineyard", "plot_ids": [hill["id"]], "inputs": VINE_2026}
    await post("needs", {**need, "season": 2026}, 201)
    mineral = await product("Mineral", n_per_dt=20)
    manure = await product(
        "Mist", n_per_dt=0.5, n_effect_pct=50, p2o5_per_dt=0.3, solid_organic=True
    )
    materials = [
        {"product_id": mineral, "amount_per_ha": 100},
        {"product_id": manure, "amount_per_ha": 10_000},
    ]
    body = {"planned_date": "2026-04-10", "plot_ids": [hill["id"], other["id"]]}

    first, second = await post("preview", {**body, "materials": materials})
    # 20 kg mineral N and 50 kg organic N, half of it available.
    planned = first["planned"]
    assert (planned["n_total"], planned["n_available"], planned["p2o5"]) == (70, 45, 30)
    assert (first["n_limit"], first["applied"]["n_available"], first["remaining_n"]) == (50, 0, 5)
    assert first["amount_kg"] == pytest.approx(10_100 * first["area_m2"] / 10_000, abs=0.1)
    assert (second["n_limit"], second["remaining_n"]) == (None, None)
    assert [w["code"] for w in second["warnings"]] == ["no_need"]
    [empty, _] = await post("preview", body)
    assert (empty["planned"]["n_total"], empty["amount_kg"], empty["remaining_n"]) == (0, 0, 50)
    # In winter each fertiliser has its own closed period, vineyards for mineral ones
    # and solid manure.
    winter = {**body, "planned_date": "2026-01-10"}
    [closed, _] = await post("preview", {**winter, "materials": materials})
    periods = [w["params"] for w in closed["warnings"] if w["code"] == "closed_period"]
    alone = []
    for m in materials:
        [row, _] = await post("preview", {**winter, "materials": [m]})
        alone += [w["params"] for w in row["warnings"] if w["code"] == "closed_period"]
    assert alone
    assert periods == [p for i, p in enumerate(alone) if p not in alone[:i]]

    # What was recorded for the task is not counted on top of what it plans.
    task = await create_task(
        client,
        admin,
        work_type_id=work_types["fertilising"],
        plot_ids=[hill["id"]],
        materials=materials,
    )
    record = {
        "id": str(uuid7()),
        "plot_id": hill["id"],
        "product_id": mineral,
        "applied_on": "2026-04-10",
        "season": 2026,
        "amount_kg_per_ha": 100,
        "applicator_user_id": str(admin.user_id),
        "task_id": task["id"],
    }
    assert (await post("records", record, 201))["task_id"] == task["id"]
    ask = {**body, "plot_ids": [hill["id"]], "materials": materials}
    [new] = await post("preview", ask)
    assert (new["applied"]["n_available"], new["remaining_n"], new["recorded"]) == (20, -15, False)
    [mine] = await post("preview", {**ask, "task_id": task["id"]})
    assert (mine["applied"]["n_available"], mine["remaining_n"], mine["recorded"]) == (0, 5, True)

    # A correction without a task keeps it.
    corrected = {k: v for k, v in record.items() if k != "task_id"} | {"id": str(uuid7())}
    again = await post(f"records/{record['id']}/correct?reversal_id={uuid7()}", corrected)
    assert again["task_id"] == task["id"]

    for wrong, code in (
        ({"task_id": str(uuid7())}, "task_not_found"),
        ({"materials": [{"product_id": str(uuid7()), "amount_per_ha": 1}]}, "product_not_found"),
        (
            {"materials": [{"product_id": refs["products"][0]["id"], "amount_per_ha": 1}]},
            "product_not_fertiliser",
        ),
        ({"plot_ids": [str(uuid7())]}, "plot_unknown"),
    ):
        assert (await post("preview", {**ask, **wrong}, 422))["code"] == code
    double = await client.post(
        f"{BASE}/preview", json={**ask, "materials": materials[:1] * 2}, headers=admin.headers
    )
    assert double.status_code == 422


async def test_products_of_a_task_stay_out_of_the_research_data(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    work_types: dict[str, str],
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    name = f"Geheimmittel {uuid.uuid4().hex[:8]}"
    await patch_product(sessionmaker, refs["products"][0], name=name)
    plots = [p["id"] for p in refs["plots"]]
    work = hours(work_types["plant_protection"], [str(admin.user_id)], plots, [3600, 3600])
    body = body_of(
        work_types["plant_protection"],
        plots,
        *spraying(refs, str(admin.user_id)),
        work,
        materials=[{"product_id": refs["products"][0]["id"], "amount_per_ha": 3.2}],
    )
    assert (await send(client, admin, body))["materials"][0]["product_name"] == name
    async with sessionmaker() as session:
        dataset = await build_dataset(session, uuid7(), "ab" * 32, (2021, 2))
    everything = b"\n".join(dataset.files.values()).decode()
    assert DAY in everything
    assert name not in everything
    assert refs["products"][0]["id"] not in everything


async def test_changing_the_task_never_changes_its_record(
    client: AsyncClient, admin: AdminLogin, refs: dict[str, Any], work_types: dict[str, str]
) -> None:
    fertiliser = await new_fertiliser(client, admin)
    plot = refs["plots"][0]
    task = await create_task(
        client,
        admin,
        work_type_id=work_types["fertilising"],
        plot_ids=[plot["id"]],
        materials=[{"product_id": fertiliser["id"], "amount_per_ha": 300}],
    )
    payload = {**record_of(plot, fertiliser, str(admin.user_id)), "task_id": task["id"]}
    row = change("fertiliser_records", payload)
    [result] = await push(client, admin.access_token, (row["table"], row["id"], payload))
    assert result["status"] == "accepted", result

    async def record() -> Any:
        rows = await pull_all(client, admin.access_token)
        return next(c for c in rows if c["id"] == row["id"])

    before = await record()
    await put(client, admin, task, materials=[{"product_id": fertiliser["id"], "amount_per_ha": 1}])
    assert await record() == before
