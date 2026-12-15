"""Work recorded for a crew, entered afterwards with from-to times (docs/SPEC.md §2, ADR-031)."""

import uuid
from typing import Any

import pytest
from httpx import AsyncClient
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker

from app.ids import uuid7
from app.models import UserRole
from tests.conftest import AdminLogin, enrolled_device
from tests.test_spray_plans import refs as refs  # fixture
from tests.test_sync import pull_all, push

WORK_TYPES = "/api/v1/admin/work-types"
USERS = "/api/v1/admin/users"

MORNING = ("2026-05-04T07:00:00+02:00", "2026-05-04T09:30:00+02:00")
NOON = ("2026-05-04T09:45:00+02:00", "2026-05-04T12:00:00+02:00")


@pytest.fixture
async def work_types(client: AsyncClient, admin: AdminLogin) -> dict[str, str]:
    rows = (await client.get(WORK_TYPES, headers=admin.headers)).json()
    return {t["key"]: t["id"] for t in rows if t["key"]}


@pytest.fixture
async def staff(
    client: AsyncClient, admin: AdminLogin, sessionmaker: async_sessionmaker[AsyncSession]
) -> dict[str, Any]:
    return await enrolled_device(client, admin, sessionmaker, role=UserRole.staff)


@pytest.fixture
async def seasonal(
    client: AsyncClient, admin: AdminLogin, sessionmaker: async_sessionmaker[AsyncSession]
) -> dict[str, Any]:
    return await enrolled_device(client, admin, sessionmaker, role=UserRole.seasonal)


def entry(
    work_type_id: str,
    crew: list[str],
    segments: list[tuple[str | None, tuple[str, str]]],
    **extra: Any,
) -> dict[str, Any]:
    """The same plots and times for every person of the crew."""
    return {
        "crew_user_ids": crew,
        "work_type_id": work_type_id,
        "started_at": segments[0][1][0],
        "ended_at": segments[-1][1][1],
        "records": [
            {
                "id": str(uuid7()),
                "user_id": user,
                "plot_id": plot,
                "started_at": times[0],
                "ended_at": times[1],
                **({"worked_area_m2": 2500.0} if plot else {}),
            }
            for user in crew
            for plot, times in segments
        ],
        **extra,
    }


def mirror(original: dict[str, Any], original_id: uuid.UUID) -> dict[str, Any]:
    return {
        **original,
        "is_reversal": True,
        "corrects_id": str(original_id),
        "records": [{**r, "id": str(uuid7())} for r in original["records"]],
    }


async def record(
    client: AsyncClient, token: str, payload: dict[str, Any], row_id: uuid.UUID | None = None
) -> tuple[uuid.UUID, str, str | None]:
    row_id = row_id or uuid7()
    [result] = await push(client, token, ("work_sessions", row_id, payload))
    return row_id, result["status"], result["reason"]


async def grant_crew_lead(client: AsyncClient, admin: AdminLogin, user_id: str) -> None:
    user = next(
        u for u in (await client.get(USERS, headers=admin.headers)).json() if u["id"] == user_id
    )
    response = await client.patch(
        f"{USERS}/{user_id}",
        json={"version": user["version"], "can_lead_crew": True},
        headers=admin.headers,
    )
    assert response.status_code == 200, response.text
    assert response.json()["can_lead_crew"] is True


async def test_staff_record_a_crew_on_two_plots_as_one_record_per_person_and_plot(
    client: AsyncClient,
    refs: dict[str, Any],
    work_types: dict[str, str],
    staff: dict[str, Any],
    seasonal: dict[str, Any],
) -> None:
    plots = [p["id"] for p in refs["plots"]]
    crew = [staff["user"]["id"], seasonal["user"]["id"]]
    payload = entry(work_types["pruning"], crew, [(plots[0], MORNING), (plots[1], NOON)])

    row_id, status, reason = await record(client, staff["access_token"], payload)

    assert (status, reason) == ("accepted", None)
    rows = await pull_all(client, staff["access_token"])
    session = next(c for c in rows if c["id"] == str(row_id))
    assert session["data"]["started_at"] == "2026-05-04T05:00:00+00:00"
    assert sorted(session["data"]["crew_user_ids"]) == sorted(crew)
    records = [
        c["data"]
        for c in rows
        if c["table"] == "work_records" and c["data"]["session_id"] == str(row_id)
    ]
    assert len(records) == 4
    assert {r["field_time_s"] for r in records} == {9000, 8100}
    assert {r["work_type_id"] for r in records} == {work_types["pruning"]}
    # The same push again is a duplicate, a changed one a conflict (rule 3).
    assert (await record(client, staff["access_token"], payload, row_id))[1] == "duplicate"
    changed = {**payload, "note": "anders"}
    assert (await record(client, staff["access_token"], changed, row_id))[1] == "conflict"

    # The seasonal worker sees the entry, but only their own records (§2).
    seen = await pull_all(client, seasonal["access_token"])
    assert any(c["id"] == str(row_id) for c in seen)
    own = [
        c["data"]
        for c in seen
        if c["table"] == "work_records" and c["data"]["session_id"] == str(row_id)
    ]
    assert len(own) == 2
    assert {r["user_id"] for r in own} == {seasonal["user"]["id"]}


async def test_seasonal_worker_leads_a_crew_only_with_the_permission(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    work_types: dict[str, str],
    staff: dict[str, Any],
    seasonal: dict[str, Any],
) -> None:
    me = seasonal["user"]["id"]
    plot = refs["plots"][0]["id"]
    crew = [me, staff["user"]["id"]]
    token = seasonal["access_token"]

    assert (await record(client, token, entry(work_types["tucking"], crew, [(plot, MORNING)])))[
        1:
    ] == ("rejected", "crew_forbidden")
    assert (await record(client, token, entry(work_types["tucking"], [me], [(plot, MORNING)])))[
        1
    ] == "accepted"
    users = {c["id"] for c in await pull_all(client, token) if c["table"] == "users"}
    assert users == {me}

    await grant_crew_lead(client, admin, me)

    # All users come again, although their cursor position has passed them (ADR-031).
    users = {c["id"] for c in await pull_all(client, token) if c["table"] == "users"}
    assert staff["user"]["id"] in users
    people = (await client.get("/api/v1/work-sessions/people", headers=_bearer(token))).json()
    assert staff["user"]["id"] in {p["id"] for p in people}
    led = entry(work_types["tucking"], crew, [(plot, NOON)])
    row_id, status, _ = await record(client, token, led)
    assert status == "accepted"
    # As a crew leader they see the records of the whole crew.
    seen = [
        c
        for c in await pull_all(client, token)
        if c["table"] == "work_records" and c["data"]["session_id"] == str(row_id)
    ]
    assert len(seen) == 2


def _bearer(token: str) -> dict[str, str]:
    return {"Authorization": f"Bearer {token}"}


async def test_entries_need_from_to_times_without_overlap_and_the_same_for_everyone(
    client: AsyncClient,
    refs: dict[str, Any],
    work_types: dict[str, str],
    staff: dict[str, Any],
    seasonal: dict[str, Any],
) -> None:
    plots = [p["id"] for p in refs["plots"]]
    crew = [staff["user"]["id"], seasonal["user"]["id"]]
    token = staff["access_token"]
    pruning = work_types["pruning"]

    backwards = entry(pruning, crew[:1], [(plots[0], (MORNING[1], MORNING[0]))])
    overlap = entry(pruning, crew[:1], [(plots[0], MORNING), (plots[1], MORNING)])
    unequal = entry(pruning, crew, [(plots[0], MORNING)])
    unequal["records"][1]["ended_at"] = "2026-05-04T09:00:00+02:00"
    outside = entry(pruning, crew[:1], [(plots[0], MORNING)])
    outside["records"][0]["user_id"] = crew[1]
    without_plot = entry(pruning, crew[:1], [(None, MORNING)])
    workshop = entry(work_types["workshop"], crew[:1], [(None, MORNING)])

    for payload in (backwards, overlap, unequal, outside):
        _, status, reason = await record(client, token, payload)
        assert status == "rejected"
        assert reason is not None
        assert reason.startswith("invalid_payload")
    assert (await record(client, token, without_plot))[1:] == ("rejected", "plot_required")
    assert (await record(client, token, workshop))[1] == "accepted"


async def test_work_is_accepted_from_2000_to_2100_only(
    client: AsyncClient,
    refs: dict[str, Any],
    work_types: dict[str, str],
    staff: dict[str, Any],
) -> None:
    plot = refs["plots"][0]["id"]
    me = [staff["user"]["id"]]
    token = staff["access_token"]

    def at(year: int) -> dict[str, Any]:
        times = (f"{year}-05-04T08:00:00+02:00", f"{year}-05-04T10:00:00+02:00")
        return entry(work_types["pruning"], me, [(plot, times)])

    for year in (1999, 2101):
        _, status, reason = await record(client, token, at(year))
        assert status == "rejected", year
        assert reason is not None
        assert reason.startswith("invalid_payload"), reason
    for year in (2000, 2100):
        assert (await record(client, token, at(year)))[1] == "accepted", year


async def test_reversal_by_the_recording_person_or_admin_only(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    work_types: dict[str, str],
    staff: dict[str, Any],
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    other = await enrolled_device(client, admin, sessionmaker, role=UserRole.staff)
    plot = refs["plots"][0]["id"]
    payload = entry(work_types["mulching"], [staff["user"]["id"]], [(plot, MORNING)])
    first, _, _ = await record(client, staff["access_token"], payload)
    again = entry(work_types["mulching"], [staff["user"]["id"]], [(plot, NOON)])
    second, status, _ = await record(client, staff["access_token"], again)
    assert status == "accepted"

    assert (await record(client, other["access_token"], mirror(payload, first)))[1:] == (
        "rejected",
        "reversal_forbidden",
    )
    changed = mirror(payload, first)
    changed["records"][0]["worked_area_m2"] = 100.0
    assert (await record(client, staff["access_token"], changed))[1:] == (
        "rejected",
        "reversal_mismatch",
    )
    assert (await record(client, staff["access_token"], mirror(payload, first)))[1] == "accepted"
    assert (await record(client, admin.access_token, mirror(payload, first)))[1:] == (
        "rejected",
        "already_reversed",
    )
    assert (await record(client, admin.access_token, mirror(again, second)))[1] == "accepted"


async def test_gps_entries_may_overlap_and_bring_their_split_times(
    client: AsyncClient,
    refs: dict[str, Any],
    work_types: dict[str, str],
    staff: dict[str, Any],
) -> None:
    """Border row of two plots at once, time split equally (ADR-033)."""
    plots = [p["id"] for p in refs["plots"]]
    me = [staff["user"]["id"]]
    token = staff["access_token"]
    pruning = work_types["pruning"]
    a = ("2026-05-04T07:00:00+02:00", "2026-05-04T08:00:00+02:00")
    b = ("2026-05-04T07:30:00+02:00", "2026-05-04T08:30:00+02:00")

    def gps(times: list[tuple[int, int]]) -> dict[str, Any]:
        payload = entry(pruning, me, [(plots[0], a), (plots[1], b)], source="gps")
        for r, (field, transit) in zip(payload["records"], times, strict=True):
            r["field_time_s"] = field
            r["transit_time_s"] = transit
        return payload

    as_manual = entry(pruning, me, [(plots[0], a), (plots[1], b)])
    assert (await record(client, token, as_manual))[1] == "rejected"
    too_long = gps([(3600, 0), (2700, 0)])
    assert (await record(client, token, too_long))[1] == "rejected"
    beyond_record = gps([(3700, 0), (1700, 0)])
    assert (await record(client, token, beyond_record))[1] == "rejected"

    payload = gps([(2700, 0), (2700, 0)])
    row_id, status, reason = await record(client, token, payload)
    assert (status, reason) == ("accepted", None)
    assert (await record(client, token, payload, row_id))[1] == "duplicate"
    rows = await pull_all(client, token)
    records = [
        c["data"]
        for c in rows
        if c["table"] == "work_records" and c["data"]["session_id"] == str(row_id)
    ]
    assert sorted((r["field_time_s"], r["transit_time_s"]) for r in records) == [
        (2700, 0),
        (2700, 0),
    ]
    assert all(r["source"] == "gps" for r in records)

    manual = entry(pruning, me, [(plots[0], NOON)])
    manual_id, status, _ = await record(client, token, manual)
    assert status == "accepted"
    assert (await record(client, token, manual, manual_id))[1] == "duplicate"
    wrong = entry(pruning, me, [(plots[0], NOON)])
    wrong["records"][0]["field_time_s"] = 60
    assert (await record(client, token, wrong))[1] == "rejected"


async def test_live_entries_start_before_the_first_plot_with_the_way_as_transit(
    client: AsyncClient,
    refs: dict[str, Any],
    work_types: dict[str, str],
    staff: dict[str, Any],
) -> None:
    """Tapped on the map: the time until the first plot is the way to it (ADR-036)."""
    plot = refs["plots"][0]["id"]
    me = [staff["user"]["id"]]
    token = staff["access_token"]
    live = entry(work_types["pruning"], me, [(plot, MORNING)], source="live")
    live["started_at"] = "2026-05-04T06:50:00+02:00"
    live["records"][0]["transit_time_s"] = 600
    assert (await record(client, token, live))[1] == "accepted"

    manual = entry(work_types["pruning"], me, [(plot, NOON)])
    manual["started_at"] = "2026-05-04T09:40:00+02:00"
    assert (await record(client, token, manual))[1] == "rejected"
    too_much = entry(work_types["pruning"], me, [(plot, NOON)], source="live")
    too_much["records"][0]["transit_time_s"] = 600
    assert (await record(client, token, too_much))[1] == "rejected"


async def test_work_ticked_off_has_no_times(
    client: AsyncClient,
    refs: dict[str, Any],
    work_types: dict[str, str],
    staff: dict[str, Any],
) -> None:
    """Only ticked off (ADR-047): each plot once, at the moment it was ticked."""
    plots = [p["id"] for p in refs["plots"]]
    me = [staff["user"]["id"]]
    token = staff["access_token"]
    first, second = ("2026-05-05T10:00:00+02:00",) * 2, ("2026-05-05T10:05:00+02:00",) * 2
    ticked = entry(work_types["pruning"], me, [(plots[0], first), (plots[1], second)])
    assert (await record(client, token, {**ticked, "source": "check"}))[1] == "accepted"

    # Without times only as "check", and then really without.
    assert (await record(client, token, entry(work_types["pruning"], me, [(plots[0], first)])))[
        1
    ] == "rejected"
    timed = entry(work_types["pruning"], me, [(plots[0], MORNING)], source="check")
    assert (await record(client, token, timed))[1] == "rejected"
    twice = entry(work_types["pruning"], me, [(plots[0], first), (plots[0], second)])
    assert (await record(client, token, {**twice, "source": "check"}))[1] == "rejected"
    no_plot = entry(work_types["pruning"], me, [(None, first)], source="check")
    assert (await record(client, token, no_plot))[1] == "rejected"
