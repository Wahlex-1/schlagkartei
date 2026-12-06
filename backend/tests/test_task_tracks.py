"""Track lines of a task for everyone working on it (ADR-087)."""

from datetime import UTC, datetime, timedelta
from typing import Any

from httpx import AsyncClient
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker

from app.ids import uuid7
from app.models import LiveTrack
from app.work.task_tracks import delete_old_live_tracks
from tests.conftest import AdminLogin, bearer
from tests.test_gps import chunk
from tests.test_spray_plans import refs as refs  # fixture
from tests.test_sync import push
from tests.test_tasks import create_task, event
from tests.test_tasks import people as people  # fixture
from tests.test_work_sessions import entry, mirror, record
from tests.test_work_sessions import work_types as work_types  # fixture

DAY = ("2026-05-05T07:10:00+02:00", "2026-05-05T08:00:00+02:00")


def live(work_type: str, times: list[str], **extra: Any) -> dict[str, Any]:
    return {
        "work_type_id": work_type,
        "started_at": times[0] if times else DAY[0],
        "points": [{"ts": t, "lat": 49.15, "lon": 8.05 + i / 1e4} for i, t in enumerate(times)],
        **extra,
    }


def ts(second: int) -> str:
    return f"2026-05-05T07:10:{second:02d}+02:00"


async def lines(
    client: AsyncClient, token: str, task: str, have: dict[str, int] | None = None
) -> Any:
    response = await client.post(
        f"/api/v1/tasks/{task}/tracks", json={"have": have or {}}, headers=bearer(token)
    )
    assert response.status_code == 200, response.text
    return response.json()


async def test_live_lines_are_seen_by_everyone_on_the_task_until_it_is_closed(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    work_types: dict[str, str],
    people: dict[str, Any],
) -> None:
    plot = refs["plots"][0]["id"]
    staff, anna, bogdan = people["staff"], people["anna"], people["bogdan"]
    pruning = work_types["pruning"]
    task = (
        await create_task(
            client,
            admin,
            work_type_id=pruning,
            plot_ids=[plot],
            assigned_user_ids=[anna["user"]["id"]],
        )
    )["id"]
    live_id = uuid7()
    url = f"/api/v1/tasks/{task}/live/{live_id}"
    token = staff["access_token"]

    sent = await client.put(url, json=live(pruning, [ts(0), ts(5)]), headers=bearer(token))
    assert sent.json() == {"points": 2}, sent.text
    # Sent again with one more: only the new point is added.
    again = await client.put(url, json=live(pruning, [ts(0), ts(5), ts(10)]), headers=bearer(token))
    assert again.json() == {"points": 3}
    unordered = await client.put(url, json=live(pruning, [ts(9), ts(8)]), headers=bearer(token))
    assert unordered.status_code == 422

    # Anna is on the task and sees the line with the first name, Bogdan is not.
    seen = await lines(client, anna["access_token"], task)
    [line] = seen["lines"]
    assert line["key"] == f"l:{live_id}"
    assert line["live"] is True
    assert line["user_id"] == staff["user"]["id"]
    assert line["name"] == staff["user"]["display_name"].split()[0]
    assert (line["offset"], line["total"], len(line["points"])) == (0, 3, 3)
    forbidden = await client.post(
        f"/api/v1/tasks/{task}/tracks", json={}, headers=bearer(bogdan["access_token"])
    )
    assert forbidden.status_code == 403
    # Someone else may not write into the line.
    other = await client.put(
        url, json=live(pruning, [ts(20)]), headers=bearer(anna["access_token"])
    )
    assert other.status_code == 403

    # Only the points the device does not have yet.
    await client.put(url, json=live(pruning, [ts(15)], paused=True), headers=bearer(token))
    [line] = (await lines(client, anna["access_token"], task, {f"l:{live_id}": 3}))["lines"]
    assert (line["offset"], line["total"], len(line["points"]), line["paused"]) == (
        3,
        4,
        1,
        True,
    )
    # A count the server does not know starts the line again.
    [line] = (await lines(client, anna["access_token"], task, {f"l:{live_id}": 99}))["lines"]
    assert line["offset"] == 0

    # Closed: nobody sees lines and no more points are taken.
    status, _, done_id = await event(client, admin.access_token, task, "done")
    assert status == "accepted"
    assert await lines(client, anna["access_token"], task) == {"closed": True, "lines": []}
    late = await client.put(url, json=live(pruning, [ts(30)]), headers=bearer(token))
    assert late.status_code == 409
    # Taken back: open again.
    status, _, _ = await event(
        client, admin.access_token, task, "done", is_reversal=True, corrects_id=done_id
    )
    assert status == "accepted", _
    assert len((await lines(client, anna["access_token"], task))["lines"]) == 1

    # Discarded work: the line goes away.
    assert (await client.delete(url, headers=bearer(token))).status_code == 204
    assert (await lines(client, anna["access_token"], task))["lines"] == []


async def test_saved_gps_entries_replace_their_live_line(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    work_types: dict[str, str],
    people: dict[str, Any],
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    plot = refs["plots"][0]["id"]
    staff = people["staff"]
    me = staff["user"]["id"]
    token = staff["access_token"]
    pruning = work_types["pruning"]
    task = (await create_task(client, admin, work_type_id=pruning, plot_ids=[plot]))["id"]
    live_id = uuid7()
    times = [ts(0), ts(5), ts(10)]
    await client.put(
        f"/api/v1/tasks/{task}/live/{live_id}",
        json=live(pruning, times, ended=True),
        headers=bearer(token),
    )
    [line] = (await lines(client, token, task))["lines"]
    assert line["live"] is False

    gps = entry(pruning, [me], [(plot, DAY)], source="gps", task_id=task)
    gps["started_at"] = ts(0)
    _, status, reason = await record(client, token, gps, row_id=live_id)
    assert status == "accepted", reason
    [r] = await push(client, token, ("track_chunks", uuid7(), chunk(live_id, times)))
    assert r["status"] == "accepted", r
    [line] = (await lines(client, token, task))["lines"]
    assert line["key"] == f"s:{live_id}"
    assert line["total"] == 3

    # The live line is removed once the saved one has taken over.
    async with sessionmaker() as session:
        now = datetime.now(UTC)
        assert await delete_old_live_tracks(session, now) == 0
        assert await delete_old_live_tracks(session, now + timedelta(hours=2)) == 1
        assert (await session.scalars(select(LiveTrack))).all() == []

    # Deleted entries (reversed, nothing in their place) show no line.
    reversal = mirror(gps, live_id)
    _, status, reason = await record(client, token, reversal)
    assert status == "accepted", reason
    assert (await lines(client, token, task))["lines"] == []
