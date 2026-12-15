"""Key figures and costs (docs/SPEC.md §9, ADR-034).

The test database is shared, so the figures are taken from a season far in the
future and from plots and products created here.
"""

from datetime import date
from typing import Any

import pytest
from httpx import AsyncClient
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker

from app.ids import uuid7
from app.models import UserRole
from app.reports.service import build_report
from tests.conftest import AdminLogin, enrolled_device
from tests.test_machines import event
from tests.test_spray_applications import application
from tests.test_spray_applications import record as record_application
from tests.test_spray_plans import refs as refs  # fixture
from tests.test_stock import book, movement
from tests.test_sync import push
from tests.test_tasks import create_task
from tests.test_work_sessions import entry, mirror, record, work_types  # noqa: F401

ADMIN = "/api/v1/admin"
SEASON = 2031


@pytest.fixture
async def people(
    client: AsyncClient, admin: AdminLogin, sessionmaker: async_sessionmaker[AsyncSession]
) -> dict[str, dict[str, Any]]:
    return {
        "staff": await enrolled_device(client, admin, sessionmaker, role=UserRole.staff),
        "seasonal": await enrolled_device(client, admin, sessionmaker, role=UserRole.seasonal),
    }


async def add_rate(client: AsyncClient, admin: AdminLogin, **body: Any) -> dict[str, Any]:
    response = await client.post(f"{ADMIN}/cost-rates", json=body, headers=admin.headers)
    assert response.status_code == 201, response.text
    result: dict[str, Any] = response.json()
    return result


async def add_machine(client: AsyncClient, admin: AdminLogin, **body: Any) -> str:
    response = await client.post(f"{ADMIN}/machines", json=body, headers=admin.headers)
    assert response.status_code == 201, response.text
    machine_id: str = response.json()["id"]
    return machine_id


async def report(client: AsyncClient, admin: AdminLogin, **query: Any) -> dict[str, Any]:
    response = await client.get(
        f"{ADMIN}/reports",
        # season=None asks for the period from/to only.
        params={k: v for k, v in {"season": SEASON, **query}.items() if v is not None},
        headers=admin.headers,
    )
    assert response.status_code == 200, response.text
    result: dict[str, Any] = response.json()
    return result


def lines(rows: list[dict[str, Any]], **match: Any) -> list[dict[str, Any]]:
    return [r for r in rows if all(r[k] == v for k, v in match.items())]


async def test_labour_and_machine_costs_with_the_rate_valid_on_the_day(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    work_types: dict[str, str],  # noqa: F811
    people: dict[str, dict[str, Any]],
) -> None:
    plots = [p["id"] for p in refs["plots"]]
    staff, seasonal = people["staff"]["user"]["id"], people["seasonal"]["user"]["id"]
    token = people["staff"]["access_token"]
    pruning = work_types["pruning"]
    tractor = await add_machine(client, admin, name=f"Schlepper {uuid7().hex[:6]}")
    mulcher = await add_machine(
        client,
        admin,
        name=f"Mulcher {uuid7().hex[:6]}",
        purchase_price=50000,
        service_life_years=10,
        annual_hours=500,
    )
    # A person's own rate goes before the rate of the role; a later rate from its day on.
    await add_rate(
        client, admin, subject_type="user", user_id=staff, rate_per_hour=20, valid_from="2030-11-01"
    )
    await add_rate(
        client,
        admin,
        subject_type="user",
        user_id=seasonal,
        rate_per_hour=15,
        valid_from="2030-11-01",
    )
    await add_rate(
        client,
        admin,
        subject_type="user",
        user_id=seasonal,
        rate_per_hour=16,
        valid_from="2031-06-01",
    )
    duplicate = await client.post(
        f"{ADMIN}/cost-rates",
        json={
            "subject_type": "user",
            "user_id": seasonal,
            "rate_per_hour": 99,
            "valid_from": "2031-06-01",
        },
        headers=admin.headers,
    )
    assert duplicate.status_code == 409
    await add_rate(
        client,
        admin,
        subject_type="machine",
        machine_id=tractor,
        rate_per_hour=30,
        valid_from="2030-11-01",
    )

    crew = [staff, seasonal]
    may = ("2031-05-04T07:00:00+02:00", "2031-05-04T09:30:00+02:00")
    july = ("2031-07-01T07:00:00+02:00", "2031-07-01T08:00:00+02:00")
    first = entry(pruning, crew, [(plots[0], may)], machine_id=tractor, implement_id=mulcher)
    assert (await record(client, token, first))[1] == "accepted"
    assert (await record(client, token, entry(pruning, crew, [(plots[1], july)])))[1] == (
        "accepted"
    )
    wrong = entry(pruning, crew, [(plots[1], july)])
    wrong_id, status, _ = await record(client, token, wrong)
    assert status == "accepted"
    assert (await record(client, token, mirror(wrong, wrong_id)))[1] == "accepted"
    gps = entry(
        pruning,
        [staff],
        [(plots[1], ("2031-08-01T07:10:00+02:00", "2031-08-01T08:00:00+02:00"))],
        source="gps",
    )
    gps["started_at"] = "2031-08-01T07:00:00+02:00"
    gps["records"][0] |= {"field_time_s": 3000, "transit_time_s": 600}
    assert (await record(client, token, gps))[1] == "accepted"
    # Next season.
    later = ("2031-11-02T07:00:00+01:00", "2031-11-02T08:00:00+01:00")
    assert (await record(client, token, entry(pruning, crew, [(plots[0], later)])))[1] == (
        "accepted"
    )

    r = await report(client, admin)
    assert (r["first_day"], r["last_day"]) == ("2030-11-01", "2031-10-31")
    [on_first] = lines(r["labour"], plot_id=plots[0], work_type_id=pruning)
    assert on_first["field_time_s"] == 2 * 9000
    assert on_first["worked_area_m2"] == 2500
    assert on_first["cost"] == 2.5 * 20 + 2.5 * 15
    [on_second] = lines(r["labour"], plot_id=plots[1], work_type_id=pruning)
    assert on_second["field_time_s"] == 2 * 3600 + 3000
    assert on_second["transit_time_s"] == 600
    assert on_second["cost"] == 20 + 16 + 20
    assert on_second["hours_without_rate"] == 0
    assert lines(r["machines"], machine_id=tractor) == [
        {
            "machine_id": tractor,
            "plot_id": plots[0],
            "work_type_id": pruning,
            "time_s": 9000,
            "cost": 75.0,
            "estimated_cost": 0.0,
            "hours_without_rate": 0.0,
        }
    ]
    # 5000 depreciation + 1250 interest + 500 housing + 250 insurance over 500 h:
    # 14 EUR/h, no fuel or repairs without a kind (ADR-077).
    [mulched] = lines(r["machines"], machine_id=mulcher)
    assert mulched["cost"] == 35.0
    assert r["machine_names"][tractor].startswith("Schlepper")

    without_transit = await report(client, admin, include_transit="false")
    [on_second] = lines(without_transit["labour"], plot_id=plots[1], work_type_id=pruning)
    assert on_second["cost"] == pytest.approx(20 + 16 + 20 * 3000 / 3600, abs=0.01)


async def test_hours_without_a_rate_are_shown(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    work_types: dict[str, str],  # noqa: F811
    people: dict[str, dict[str, Any]],
) -> None:
    plots = [p["id"] for p in refs["plots"]]
    me = [people["staff"]["user"]["id"]]
    day = ("2031-03-03T08:00:00+01:00", "2031-03-03T09:00:00+01:00")
    payload = entry(work_types["pruning"], me, [(plots[0], day)])
    assert (await record(client, people["staff"]["access_token"], payload))[1] == "accepted"

    r = await report(client, admin, **{"from": "2031-03-03", "to": "2031-03-03"})
    [line] = lines(r["labour"], plot_id=plots[0])
    assert line["cost"] == 0
    assert line["hours_without_rate"] == 1


async def test_helpers_without_a_name_count_at_the_helper_rate(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    work_types: dict[str, str],  # noqa: F811
    people: dict[str, dict[str, Any]],
) -> None:
    plots = [p["id"] for p in refs["plots"]]
    await add_rate(
        client, admin, subject_type="role", role="staff", rate_per_hour=20, valid_from="2031-01-01"
    )
    await add_rate(client, admin, subject_type="helper", rate_per_hour=15, valid_from="2031-01-01")
    me = [people["staff"]["user"]["id"]]
    day = ("2031-03-05T08:00:00+01:00", "2031-03-05T09:00:00+01:00")
    payload = entry(work_types["pruning"], me, [(plots[0], day)], helpers=2)
    assert (await record(client, people["staff"]["access_token"], payload))[1] == "accepted"

    r = await report(client, admin, **{"from": "2031-03-05", "to": "2031-03-05"})
    [line] = lines(r["labour"], plot_id=plots[0])
    assert line["field_time_s"] == 3 * 3600
    assert (line["cost"], line["hours_without_rate"]) == (50.0, 0)
    # The area is worked once, however many helped.
    assert line["worked_area_m2"] == 2500.0

    seasonal = [people["seasonal"]["user"]["id"]]
    alone = entry(work_types["pruning"], seasonal, [(plots[1], day)], helpers=1)
    assert (await record(client, people["seasonal"]["access_token"], alone))[1:] == (
        "rejected",
        "crew_forbidden",
    )


async def test_a_plot_booked_whole_twice_counts_once_per_pass(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    work_types: dict[str, str],  # noqa: F811
    people: dict[str, dict[str, Any]],
) -> None:
    """Two crews or several days each booking the whole plot (ADR-055)."""
    plot, other = refs["plots"][0]["id"], refs["plots"][1]["id"]
    area = {p["id"]: p["area_m2_official"] or p["area_m2_calc"] for p in refs["plots"]}
    staff = people["staff"]
    me = [staff["user"]["id"]]
    task = await create_task(
        client,
        admin,
        work_type_id=work_types["pruning"],
        plot_ids=[plot],
        assigned_user_ids=me,
    )

    def work(day: str, start: str, end: str, at: str = plot, **extra: Any) -> dict[str, Any]:
        times = (f"2031-02-{day}T{start}:00+01:00", f"2031-02-{day}T{end}:00+01:00")
        payload = entry(work_types["pruning"], me, [(at, times)], **extra)
        for r in payload["records"]:
            r["worked_area_m2"] = area[at]
        return payload

    # Pruning in one task, on two days, each time booked as the whole plot.
    for payload in (
        work("10", "08:00", "12:00", task_id=task["id"]),
        work("11", "08:00", "10:00", task_id=task["id"]),
    ):
        assert (await record(client, staff["access_token"], payload))[1] == "accepted"
    r = await report(client, admin, **{"from": "2031-02-10", "to": "2031-02-11"})
    [line] = lines(r["labour"], plot_id=plot, work_type_id=work_types["pruning"])
    assert line["field_time_s"] == 6 * 3600
    assert line["worked_area_m2"] == area[plot]

    # Part of the plot first, then "whole plot": that is the rest of it, also when
    # the part lies before the period (ADR-079).
    rest_task = await create_task(
        client,
        admin,
        work_type_id=work_types["pruning"],
        plot_ids=[plot],
        assigned_user_ids=me,
    )
    part = work("14", "08:00", "09:00", task_id=rest_task["id"])
    for r in part["records"]:
        r["worked_area_m2"] = round(area[plot] * 0.25, 1)
        r["worked_share_pct"] = 25
    for payload in (part, work("15", "08:00", "12:00", task_id=rest_task["id"])):
        assert (await record(client, staff["access_token"], payload))[1] == "accepted"
    for first_day, expected in (("2031-02-14", area[plot]), ("2031-02-15", area[plot] * 0.75)):
        period = {"season": None, "from": first_day, "to": "2031-02-15"}
        r = await report(client, admin, **period)
        [line] = lines(r["labour"], plot_id=plot, work_type_id=work_types["pruning"])
        assert line["worked_area_m2"] == pytest.approx(expected, abs=0.1)

    # Without a task: twice on one day is one pass, another day is a new one.
    for payload in (
        work("20", "08:00", "09:00", other),
        work("20", "10:00", "11:00", other),
        work("21", "08:00", "09:00", other),
    ):
        assert (await record(client, staff["access_token"], payload))[1] == "accepted"
    r = await report(client, admin, **{"from": "2031-02-20", "to": "2031-02-21"})
    [line] = lines(r["labour"], plot_id=other, work_type_id=work_types["pruning"])
    assert line["worked_area_m2"] == 2 * area[other]


async def test_work_ticked_off_is_not_in_the_report(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    work_types: dict[str, str],  # noqa: F811
    people: dict[str, dict[str, Any]],
) -> None:
    plots = [p["id"] for p in refs["plots"]]
    me = [people["staff"]["user"]["id"]]
    moment = ("2031-03-04T10:00:00+01:00",) * 2
    payload = entry(work_types["pruning"], me, [(plots[0], moment)], source="check")
    assert (await record(client, people["staff"]["access_token"], payload))[1] == "accepted"

    r = await report(client, admin, **{"from": "2031-03-04", "to": "2031-03-04"})
    assert lines(r["labour"], plot_id=plots[0]) == []


async def test_work_ticked_off_in_a_task_costs_the_hours_of_the_task(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    work_types: dict[str, str],  # noqa: F811
    people: dict[str, dict[str, Any]],
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    """Only the cost is estimated, never hours, area or research (ADR-080)."""
    plots = [p["id"] for p in refs["plots"]]
    staff = people["staff"]["user"]["id"]
    token = people["staff"]["access_token"]
    pruning = work_types["pruning"]
    tractor = await add_machine(client, admin, name=f"Schlepper {uuid7().hex[:6]}")
    await add_rate(
        client, admin, subject_type="user", user_id=staff, rate_per_hour=30, valid_from="2033-01-01"
    )
    await add_rate(client, admin, subject_type="helper", rate_per_hour=15, valid_from="2033-01-01")
    await add_rate(
        client,
        admin,
        subject_type="machine",
        machine_id=tractor,
        rate_per_hour=40,
        valid_from="2033-01-01",
    )
    task = await create_task(
        client, admin, work_type_id=pruning, plot_ids=plots[:2], assigned_user_ids=[staff]
    )
    # With times: 2 h for staff and one helper on 2500 m² = 4 AKh, 2 h tractor.
    timed = entry(
        pruning,
        [staff],
        [(plots[0], ("2033-03-01T08:00:00+01:00", "2033-03-01T10:00:00+01:00"))],
        helpers=1,
        task_id=task["id"],
        machine_id=tractor,
    )
    assert (await record(client, token, timed))[1] == "accepted"
    # Ticked off a week later by staff alone: the same area, so 4 h for one person.
    moment = ("2033-03-08T10:00:00+01:00",) * 2
    ticked = entry(
        pruning,
        [staff],
        [(plots[1], moment)],
        source="check",
        task_id=task["id"],
        machine_id=tractor,
    )
    assert (await record(client, token, ticked))[1] == "accepted"

    period = {"season": None, "from": "2033-03-08", "to": "2033-03-08"}
    r = await report(client, admin, **period)
    [line] = lines(r["labour"], plot_id=plots[1])
    assert (line["field_time_s"], line["worked_area_m2"]) == (0, 0)
    assert (line["cost"], line["estimated_cost"]) == (120.0, 120.0)
    [machine] = lines(r["machines"], plot_id=plots[1])
    assert (machine["time_s"], machine["cost"], machine["estimated_cost"]) == (0, 80.0, 80.0)

    # Without a task there is nothing to go by.
    loose = entry(pruning, [staff], [(plots[0], moment)], source="check")
    assert (await record(client, token, loose))[1] == "accepted"
    r = await report(client, admin, **period)
    assert lines(r["labour"], plot_id=plots[0]) == []

    # Work with times keeps its own cost, none of it estimated.
    period["from"] = "2033-03-01"
    [line] = lines((await report(client, admin, **period))["labour"], plot_id=plots[0])
    assert (line["cost"], line["estimated_cost"]) == (90.0, 0)

    # Research and other uses of the report go without the estimate.
    async with sessionmaker() as session:
        day = date(2033, 3, 8)
        plain = await build_report(session, day, day, include_transit=False)
    assert [x for x in plain.labour if str(x.plot_id) == plots[1]] == []


async def test_material_costs_at_the_moving_average_price(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    people: dict[str, dict[str, Any]],
) -> None:
    plots = [p["id"] for p in refs["plots"]]
    sulphur, copper = refs["products"][0], refs["products"][1]
    for ts, price in (("2031-01-10T10:00:00+01:00", 10), ("2031-03-01T10:00:00+01:00", 20)):
        booking = movement(sulphur, "purchase", 10, unit_price=price, ts=ts)
        assert (await book(client, admin.access_token, booking))[1] == "accepted"
    after = movement(sulphur, "purchase", 10, unit_price=40, ts="2031-07-01T10:00:00+02:00")
    assert (await book(client, admin.access_token, after))[1] == "accepted"

    staff = people["staff"]
    payload = application(refs, staff["user"]["id"])
    payload |= {"started_at": "2031-06-02T07:30:00+02:00", "ended_at": "2031-06-02T09:00:00+02:00"}
    payload["items"].append(
        {"id": str(uuid7()), "product_id": copper["id"], "dose_per_ha": 0.4, "total_quantity": 1.0}
    )
    assert (await record_application(client, staff["access_token"], payload))[1] == "accepted"

    r = await report(client, admin)
    for plot in plots:
        [s] = lines(r["material"], plot_id=plot, product_id=sulphur["id"])
        assert (s["quantity"], s["cost"]) == (0.8, 12.0)
        [c] = lines(r["material"], plot_id=plot, product_id=copper["id"])
        assert (c["quantity"], c["cost"], c["quantity_without_price"]) == (0.5, 0.0, 0.5)
    assert r["products"][sulphur["id"]]["unit"]


async def test_reports_and_rates_are_for_admin_only(
    client: AsyncClient, people: dict[str, dict[str, Any]]
) -> None:
    headers = {"Authorization": f"Bearer {people['staff']['access_token']}"}
    assert (await client.get(f"{ADMIN}/reports?season=2031", headers=headers)).status_code == 403
    assert (await client.get(f"{ADMIN}/cost-rates", headers=headers)).status_code == 403


async def test_impossible_periods_are_refused(client: AsyncClient, admin: AdminLogin) -> None:
    for query in ("season=0", "season=99999", "from=0001-01-01&to=2999-12-31"):
        response = await client.get(f"{ADMIN}/reports?{query}", headers=admin.headers)
        assert response.status_code == 422, query


async def test_a_rate_names_exactly_its_subject(client: AsyncClient, admin: AdminLogin) -> None:
    response = await client.post(
        f"{ADMIN}/cost-rates",
        json={"subject_type": "role", "rate_per_hour": 20, "valid_from": "2031-01-01"},
        headers=admin.headers,
    )
    assert response.status_code == 422


async def test_machine_rate_with_defaults_added_hours_and_meter(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    work_types: dict[str, str],  # noqa: F811
    people: dict[str, dict[str, Any]],
) -> None:
    """The course example A1 at 400 h, with diesel at 1.30 from a later season on."""
    season = 2036
    response = await client.post(
        f"{ADMIN}/cost-defaults",
        json={
            "valid_from": "2035-11-01",
            "diesel_price": 1.30,
            "oil_share_pct": 1,
            "oil_price": 3,
            "interest_pct": 5,
            "housing_pct": 1,
            "insurance_pct": 0.5,
            "tractor_fuel_l_per_h": 6,
            "tractor_repair_per_h": 4,
        },
        headers=admin.headers,
    )
    assert response.status_code == 201, response.text
    defaults = (await client.get(f"{ADMIN}/cost-defaults", headers=admin.headers)).json()
    # The farm starts with diesel at 1.80 (migration), the new set comes after it.
    assert defaults[0]["valid_from"] == "2000-01-01"
    assert float(defaults[0]["diesel_price"]) == 1.8
    assert defaults[-1]["valid_from"] == "2035-11-01"

    tractor = await add_machine(
        client,
        admin,
        name=f"Schlepper {uuid7().hex[:6]}",
        kind="tractor",
        purchase_price=80000,
        residual_value=25000,
        service_life_years=10,
        annual_hours=400,
    )
    staff = people["staff"]
    day = ("2036-04-01T08:00:00+02:00", "2036-04-01T10:00:00+02:00")
    work = entry(work_types["pruning"], [staff["user"]["id"]], [(refs["plots"][0]["id"], day)])
    work["machine_id"] = tractor
    assert (await record(client, staff["access_token"], work))[1] == "accepted"

    added = await client.post(
        f"{ADMIN}/machine-hours",
        json={"machine_id": tractor, "day": "2036-10-31", "hours": 8, "note": "nicht erfasst"},
        headers=admin.headers,
    )
    assert added.status_code == 201, added.text
    removed = await client.post(
        f"{ADMIN}/machine-hours",
        json={"machine_id": tractor, "day": "2036-10-31", "hours": 99},
        headers=admin.headers,
    )
    gone = await client.patch(
        f"{ADMIN}/machine-hours/{removed.json()['id']}",
        json={"version": removed.json()["version"], "active": False},
        headers=admin.headers,
    )
    assert gone.status_code == 200

    rates = (await client.get(f"{ADMIN}/machine-rates", headers=admin.headers)).json()
    [today] = [x for x in rates if x["machine_id"] == tractor]
    # Today the migration's diesel at 1.80 counts: 9325 / 400 + 4 + 6 * 1.80 + 0.18.
    assert float(today["fixed_per_year"]) == 9325
    assert float(today["rate"]) == pytest.approx(9325 / 400 + 4 + 10.8 + 0.18, abs=0.01)

    r = await report(client, admin, season=season)
    [line] = lines(r["machines"], machine_id=tractor)
    assert line["cost"] == pytest.approx(2 * 35.2925, abs=0.01)
    [y] = lines(r["machine_years"], machine_id=tractor)
    assert y["recorded_hours"] == 2
    assert y["added_hours"] == 8
    assert y["added_cost"] == pytest.approx(8 * 35.2925, abs=0.01)
    assert y["rate"] == pytest.approx(35.29, abs=0.01)
    assert y["rate_entered"] is False
    assert y["planned_hours"] == 400
    assert y["fixed_cost"] == 9325
    assert y["running_per_h"] == pytest.approx(11.98)
    # 10 h charged at 35.29, but the fixed costs of the whole year are real.
    assert y["charged"] == pytest.approx(10 * 35.2925, abs=0.01)
    assert y["actual_cost"] == pytest.approx(9325 + 10 * 11.98, abs=0.01)


async def test_meter_hours_from_two_readings(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    work_types: dict[str, str],  # noqa: F811
    people: dict[str, dict[str, Any]],
) -> None:
    machine = await add_machine(client, admin, name=f"Schlepper {uuid7().hex[:6]}")
    token = people["staff"]["access_token"]
    for ts, hours in [
        ("2037-10-15T12:00:00+02:00", 1200),
        ("2038-03-01T12:00:00+01:00", 1250),
        ("2038-10-30T12:00:00+01:00", 1530),
    ]:
        payload = event(machine, "hour_meter_reading", hours=hours) | {"ts": ts}
        [result] = await push(client, token, ("machine_events", uuid7(), payload))
        assert result["status"] == "accepted", result
    added = await client.post(
        f"{ADMIN}/machine-hours",
        json={"machine_id": machine, "day": "2038-06-01", "hours": 3},
        headers=admin.headers,
    )
    assert added.status_code == 201
    r = await report(client, admin, season=2038)
    [y] = lines(r["machine_years"], machine_id=machine)
    assert y["meter_hours"] == 330
    assert y["added_hours"] == 3
    # No price: no rate, the added hours are flagged.
    assert y["rate"] is None
    assert y["added_hours_without_rate"] == 3
