"""GPS parameters and raw track chunks (docs/SPEC.md §7, §12, ADR-035)."""

from datetime import UTC, datetime, timedelta
from typing import Any

import pytest
from httpx import AsyncClient
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker

from app.ids import uuid7
from app.models import UserRole
from app.work.gps import delete_old_tracks
from tests.conftest import AdminLogin, enrolled_device
from tests.test_spray_plans import refs as refs  # fixture
from tests.test_sync import pull_all, push
from tests.test_tasks import create_task
from tests.test_work_sessions import entry, mirror, record, work_types  # noqa: F401

GPS = "/api/v1/admin/settings/gps"
DAY = ("2026-05-05T07:10:00+02:00", "2026-05-05T08:00:00+02:00")


@pytest.fixture
async def staff(
    client: AsyncClient, admin: AdminLogin, sessionmaker: async_sessionmaker[AsyncSession]
) -> dict[str, Any]:
    return await enrolled_device(client, admin, sessionmaker, role=UserRole.staff)


def chunk(session_id: Any, times: list[str]) -> dict[str, Any]:
    return {
        "session_id": str(session_id),
        "started_at": times[0],
        "ended_at": times[-1],
        "points": [
            {"ts": t, "lat": 49.15, "lon": 8.05, "accuracy_m": 4.0, "speed_mps": 1.2} for t in times
        ],
    }


async def test_admin_sets_the_gps_parameters_and_devices_pull_them(
    client: AsyncClient,
    admin: AdminLogin,
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    current = (await client.get(GPS, headers=admin.headers)).json()
    params = {**current["params"], "enter_dwell_s": 20, "buffer_m": 4}
    stale = await client.put(GPS, json={"version": 999, "params": params}, headers=admin.headers)
    assert stale.status_code == 409
    bad = await client.put(
        GPS,
        json={"version": current["version"], "params": {**params, "exit_after_s": 1}},
        headers=admin.headers,
    )
    assert bad.status_code == 422
    saved = await client.put(
        GPS, json={"version": current["version"], "params": params}, headers=admin.headers
    )
    assert saved.status_code == 200, saved.text
    assert saved.json()["params"]["enter_dwell_s"] == 20

    seasonal = await enrolled_device(client, admin, sessionmaker, role=UserRole.seasonal)
    rows = await pull_all(client, seasonal["access_token"])
    [setting] = [r for r in rows if r["table"] == "farm_settings" and r["data"]["key"] == "gps"]
    assert setting["data"]["value"]["buffer_m"] == 4
    headers = {"Authorization": f"Bearer {seasonal['access_token']}"}
    assert (await client.get(GPS, headers=headers)).status_code == 403


async def test_track_chunks_belong_to_an_own_gps_session_and_only_admin_reads_them(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    work_types: dict[str, str],  # noqa: F811
    staff: dict[str, Any],
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    plot = refs["plots"][0]["id"]
    me = staff["user"]["id"]
    token = staff["access_token"]
    pruning = work_types["pruning"]
    gps = entry(pruning, [me], [(plot, DAY)], source="gps")
    gps["started_at"] = "2026-05-05T07:00:00+02:00"
    gps_id, status, _ = await record(client, token, gps)
    assert status == "accepted"
    manual_id, status, _ = await record(client, token, entry(pruning, [me], [(plot, DAY)]))
    assert status == "accepted"

    times = ["2026-05-05T07:00:00+02:00", "2026-05-05T07:00:05+02:00", "2026-05-05T07:00:10+02:00"]
    good = chunk(gps_id, times)
    chunk_id = uuid7()
    [result] = await push(client, token, ("track_chunks", chunk_id, good))
    assert result["status"] == "accepted", result
    [again] = await push(client, token, ("track_chunks", chunk_id, good))
    assert again["status"] == "duplicate"

    for payload, reason in (
        (chunk(manual_id, times), "session_not_gps"),
        (chunk(uuid7(), times), "session_unknown"),
        (chunk(gps_id, ["2026-05-05T06:59:00+02:00", times[0]]), "outside_session"),
        (chunk(gps_id, [times[1], times[0]]), "invalid_payload"),
    ):
        [r] = await push(client, token, ("track_chunks", uuid7(), payload))
        assert r["status"] == "rejected"
        assert r["reason"].startswith(reason)

    other = await enrolled_device(client, admin, sessionmaker, role=UserRole.staff)
    [r] = await push(client, other["access_token"], ("track_chunks", uuid7(), good))
    assert (r["status"], r["reason"]) == ("rejected", "session_unknown")

    assert not [r for r in await pull_all(client, token) if r["table"] == "track_chunks"]
    url = f"/api/v1/admin/work-sessions/{gps_id}/track"
    assert (await client.get(url, headers={"Authorization": f"Bearer {token}"})).status_code == 403
    track = (await client.get(url, headers=admin.headers)).json()
    assert [p["ts"] for p in track] == [
        "2026-05-05T05:00:00Z",
        "2026-05-05T05:00:05Z",
        "2026-05-05T05:00:10Z",
    ]

    # Kept for the retention period only (§12).
    async with sessionmaker() as session:
        ended = datetime(2026, 5, 5, 5, 0, 10, tzinfo=UTC)
        assert await delete_old_tracks(session, ended + timedelta(days=89), 90) == 0
        assert await delete_old_tracks(session, ended + timedelta(days=91), 90) >= 1
    assert (await client.get(url, headers=admin.headers)).json() == []


async def test_work_booked_to_a_task_afterwards_keeps_its_track(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    work_types: dict[str, str],  # noqa: F811
    staff: dict[str, Any],
) -> None:
    """Started without a task, the task created later (ADR-106)."""
    plot = refs["plots"][0]["id"]
    me = staff["user"]["id"]
    token = staff["access_token"]
    gps = entry(work_types["pruning"], [me], [(plot, DAY)], source="gps")
    gps_id, status, _ = await record(client, token, gps)
    assert status == "accepted"
    times = ["2026-05-05T07:10:00+02:00", "2026-05-05T07:10:05+02:00"]
    [result] = await push(client, token, ("track_chunks", uuid7(), chunk(gps_id, times)))
    assert result["status"] == "accepted", result

    task = await create_task(client, admin, work_type_id=work_types["pruning"], plot_ids=[plot])
    assert (await record(client, admin.access_token, mirror(gps, gps_id)))[1] == "accepted"
    booked = {
        **gps,
        "task_id": task["id"],
        "corrects_id": str(gps_id),
        "records": [{**r, "id": str(uuid7())} for r in gps["records"]],
    }
    booked_id, status, reason = await record(client, admin.access_token, booked)
    assert status == "accepted", reason

    url = f"/api/v1/admin/work-sessions/{booked_id}/track"
    track = (await client.get(url, headers=admin.headers)).json()
    assert [p["ts"] for p in track] == ["2026-05-05T05:10:00Z", "2026-05-05T05:10:05Z"]
