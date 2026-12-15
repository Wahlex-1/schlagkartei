"""Push and pull with the sync_probes test table (docs/SPEC.md §5, Phase 0 acceptance)."""

import asyncio
import uuid
from typing import Any

import pytest
from httpx import AsyncClient
from sqlalchemy import func, select, text
from sqlalchemy.exc import DBAPIError
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker

from app.ids import uuid7
from app.models import SyncConflict, SyncProbe, UserRole
from app.models.base import SERVER_SEQ_LOCK_KEY
from tests.conftest import AdminLogin, bearer, enrolled_device

RECORDED_AT = "2026-10-26T09:30:00+01:00"


def probe(note: str = "Testeintrag", **extra: Any) -> dict[str, Any]:
    return {"note": note, "recorded_at": RECORDED_AT, **extra}


async def push(
    client: AsyncClient, token: str, *changes: tuple[str, uuid.UUID, dict[str, Any]]
) -> list[dict[str, Any]]:
    response = await client.post(
        "/api/v1/sync/push",
        json={"changes": [{"table": t, "id": str(i), "payload": p} for t, i, p in changes]},
        headers=bearer(token),
    )
    assert response.status_code == 200, response.text
    results: list[dict[str, Any]] = response.json()["results"]
    return results


async def pull_all(client: AsyncClient, token: str, cursor: int = 0) -> list[dict[str, Any]]:
    changes: list[dict[str, Any]] = []
    while True:
        response = await client.get(
            "/api/v1/sync/pull", params={"cursor": cursor}, headers=bearer(token)
        )
        assert response.status_code == 200, response.text
        body = response.json()
        changes += body["changes"]
        cursor = body["cursor"]
        if not body["has_more"]:
            return changes


async def count_probes(sessionmaker: async_sessionmaker[AsyncSession], row_id: uuid.UUID) -> int:
    async with sessionmaker() as session:
        n = await session.scalar(select(func.count()).where(SyncProbe.id == row_id))
        return int(n or 0)


@pytest.fixture
async def device(
    client: AsyncClient, admin: AdminLogin, sessionmaker: async_sessionmaker[AsyncSession]
) -> dict[str, Any]:
    return await enrolled_device(client, admin, sessionmaker, role=UserRole.staff)


async def test_pushed_probe_is_stored_and_pulled(
    client: AsyncClient, device: dict[str, Any], sessionmaker: async_sessionmaker[AsyncSession]
) -> None:
    row_id = uuid7()

    results = await push(client, device["access_token"], ("sync_probes", row_id, probe()))

    assert results == [{"id": str(row_id), "status": "accepted", "reason": None}]
    pulled = [c for c in await pull_all(client, device["access_token"]) if c["id"] == str(row_id)]
    assert len(pulled) == 1
    data = pulled[0]["data"]
    assert data["note"] == "Testeintrag"
    assert data["recorded_at"] == "2026-10-26T08:30:00+00:00"  # stored in UTC
    assert data["created_by"] == device["user"]["id"]
    assert data["device_id"] == device["device_id"]


async def test_duplicate_upload_creates_no_second_row(
    client: AsyncClient, device: dict[str, Any], sessionmaker: async_sessionmaker[AsyncSession]
) -> None:
    row_id = uuid7()
    change = ("sync_probes", row_id, probe())

    first = await push(client, device["access_token"], change)
    # Same instant in another offset is the same content.
    again = await push(
        client,
        device["access_token"],
        ("sync_probes", row_id, probe(recorded_at="2026-10-26T08:30:00Z")),
    )

    assert first[0]["status"] == "accepted"
    assert again[0]["status"] == "duplicate"
    assert await count_probes(sessionmaker, row_id) == 1


async def test_same_id_with_other_content_is_conflict_and_logged(
    client: AsyncClient, device: dict[str, Any], sessionmaker: async_sessionmaker[AsyncSession]
) -> None:
    row_id = uuid7()
    await push(client, device["access_token"], ("sync_probes", row_id, probe("A")))

    result = await push(client, device["access_token"], ("sync_probes", row_id, probe("B")))

    assert result[0]["status"] == "conflict"
    async with sessionmaker() as session:
        stored = await session.get(SyncProbe, row_id)
        conflict = await session.scalar(select(SyncConflict).where(SyncConflict.row_id == row_id))
    assert stored is not None
    assert stored.note == "A"
    assert conflict is not None
    assert conflict.payload["note"] == "B"


async def test_same_id_from_other_user_is_conflict(
    client: AsyncClient,
    admin: AdminLogin,
    device: dict[str, Any],
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    other = await enrolled_device(client, admin, sessionmaker, role=UserRole.staff)
    row_id = uuid7()
    await push(client, device["access_token"], ("sync_probes", row_id, probe()))

    result = await push(client, other["access_token"], ("sync_probes", row_id, probe()))

    assert result[0]["status"] == "conflict"


async def test_push_waits_for_server_seq_lock(
    client: AsyncClient, device: dict[str, Any], sessionmaker: async_sessionmaker[AsyncSession]
) -> None:
    """Pushes are serialised (ADR-016): seq order equals commit order, and two
    devices pushing the same id cannot both pass the existence check."""
    row_id = uuid7()
    async with sessionmaker() as holder:
        await holder.execute(
            text("SELECT pg_advisory_xact_lock(:key)"), {"key": SERVER_SEQ_LOCK_KEY}
        )
        task = asyncio.create_task(
            push(client, device["access_token"], ("sync_probes", row_id, probe()))
        )
        await asyncio.sleep(0.5)
        assert not task.done()
        assert await count_probes(sessionmaker, row_id) == 0
        await holder.rollback()  # releases the lock

    results = await asyncio.wait_for(task, timeout=5)
    assert results[0]["status"] == "accepted"


async def test_invalid_changes_are_rejected_individually(
    client: AsyncClient, device: dict[str, Any], sessionmaker: async_sessionmaker[AsyncSession]
) -> None:
    good = uuid7()

    results = await push(
        client,
        device["access_token"],
        ("sync_probes", uuid.uuid4(), probe()),
        ("sync_probes", uuid7(), {"note": "x", "recorded_at": "2026-10-26T09:30:00"}),
        ("sync_probes", uuid7(), probe(color="red")),
        ("users", uuid7(), {"display_name": "Hacker"}),
        ("nope", uuid7(), {}),
        ("sync_probes", good, probe()),
    )

    assert [(r["status"], r["reason"]) for r in results] == [
        ("rejected", "invalid_id"),
        ("rejected", "invalid_payload:recorded_at"),
        ("rejected", "invalid_payload:color"),
        ("rejected", "read_only"),
        ("rejected", "unknown_table"),
        ("accepted", None),
    ]
    assert await count_probes(sessionmaker, good) == 1


async def test_values_the_database_refuses_reject_only_their_change(
    client: AsyncClient, device: dict[str, Any], sessionmaker: async_sessionmaker[AsyncSession]
) -> None:
    # A NUL character or a value beyond the column used to fail the whole batch
    # with 500; the device then resent it forever and never pulled again.
    good = uuid7()

    results = await push(
        client,
        device["access_token"],
        ("sync_probes", uuid7(), probe("aus PDF kopiert\u0000")),
        ("sync_probes", uuid7(), probe(recorded_at="0001-01-01T00:30:00+01:00")),
        ("sync_probes", good, probe()),
    )

    assert [(r["status"], r["reason"]) for r in results] == [
        ("rejected", "invalid_payload:nul_character"),
        ("rejected", "invalid_value"),
        ("accepted", None),
    ]
    assert await count_probes(sessionmaker, good) == 1


async def test_correction_as_reversal_plus_new_record(
    client: AsyncClient, device: dict[str, Any]
) -> None:
    token = device["access_token"]
    original, reversal, replacement = uuid7(), uuid7(), uuid7()
    await push(client, token, ("sync_probes", original, probe("falsch")))

    results = await push(
        client,
        token,
        ("sync_probes", reversal, probe("falsch", is_reversal=True, corrects_id=str(original))),
        ("sync_probes", replacement, probe("richtig", corrects_id=str(original))),
        ("sync_probes", uuid7(), probe(corrects_id=str(uuid7()))),
        ("sync_probes", uuid7(), probe(is_reversal=True)),
    )

    assert [(r["status"], r["reason"]) for r in results] == [
        ("accepted", None),
        ("accepted", None),
        ("rejected", "corrects_unknown"),
        ("rejected", "invalid_payload:payload"),
    ]


async def test_movement_rows_cannot_be_changed_in_database(
    client: AsyncClient, device: dict[str, Any], sessionmaker: async_sessionmaker[AsyncSession]
) -> None:
    row_id = uuid7()
    await push(client, device["access_token"], ("sync_probes", row_id, probe()))

    async with sessionmaker() as session:
        with pytest.raises(DBAPIError, match="append-only"):
            await session.execute(
                text("UPDATE sync_probes SET note = 'x' WHERE id = :id"), {"id": row_id}
            )
        await session.rollback()
        with pytest.raises(DBAPIError, match="append-only"):
            await session.execute(text("DELETE FROM sync_probes WHERE id = :id"), {"id": row_id})


async def test_pull_pages_with_cursor(client: AsyncClient, device: dict[str, Any]) -> None:
    token = device["access_token"]
    start = (await client.get("/api/v1/sync/pull", headers=bearer(token))).json()
    cursor = (await pull_all(client, token))[-1]["server_seq"] if start["changes"] else 0
    ids = [uuid7() for _ in range(3)]
    await push(client, token, *[("sync_probes", i, probe()) for i in ids])

    page1 = (
        await client.get(
            "/api/v1/sync/pull", params={"cursor": cursor, "limit": 2}, headers=bearer(token)
        )
    ).json()
    page2 = (
        await client.get(
            "/api/v1/sync/pull",
            params={"cursor": page1["cursor"], "limit": 2},
            headers=bearer(token),
        )
    ).json()

    assert page1["has_more"] is True
    assert page2["has_more"] is False
    pulled = [c["id"] for c in page1["changes"] + page2["changes"]]
    assert pulled == [str(i) for i in ids]
    seqs = [c["server_seq"] for c in page1["changes"] + page2["changes"]]
    assert seqs == sorted(seqs)


async def test_seasonal_pulls_only_own_data(
    client: AsyncClient,
    admin: AdminLogin,
    device: dict[str, Any],
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    seasonal = await enrolled_device(client, admin, sessionmaker, role=UserRole.seasonal)
    staff_row, own_row = uuid7(), uuid7()
    await push(client, device["access_token"], ("sync_probes", staff_row, probe()))
    await push(client, seasonal["access_token"], ("sync_probes", own_row, probe()))

    seasonal_view = await pull_all(client, seasonal["access_token"])
    staff_view = await pull_all(client, device["access_token"])

    seasonal_ids = {(c["table"], c["id"]) for c in seasonal_view}
    assert ("sync_probes", str(own_row)) in seasonal_ids
    assert ("sync_probes", str(staff_row)) not in seasonal_ids
    assert {c["id"] for c in seasonal_view if c["table"] == "users"} == {seasonal["user"]["id"]}

    staff_ids = {c["id"] for c in staff_view}
    assert {str(own_row), str(staff_row)} <= staff_ids
    users = [c["data"] for c in staff_view if c["table"] == "users"]
    assert users
    assert all("password_hash" not in u and "username" not in u for u in users)


async def test_changed_master_data_is_pulled_again(
    client: AsyncClient, admin: AdminLogin, device: dict[str, Any]
) -> None:
    token = device["access_token"]
    cursor = (await pull_all(client, token))[-1]["server_seq"]
    users = (await client.get("/api/v1/admin/users", headers=admin.headers)).json()
    user = next(u for u in users if u["id"] == device["user"]["id"])

    await client.patch(
        f"/api/v1/admin/users/{user['id']}",
        json={"version": user["version"], "display_name": "Neuer Name"},
        headers=admin.headers,
    )

    changes = await pull_all(client, token, cursor)
    updated = [c for c in changes if c["id"] == user["id"]]
    assert len(updated) == 1
    assert updated[0]["data"]["display_name"] == "Neuer Name"
    assert updated[0]["data"]["version"] == user["version"] + 1


async def test_sync_requires_authentication(client: AsyncClient) -> None:
    assert (await client.get("/api/v1/sync/pull")).status_code == 401
    assert (await client.post("/api/v1/sync/push", json={"changes": []})).status_code == 401
