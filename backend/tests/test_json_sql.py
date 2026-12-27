"""JSON written by the database (ADR-123): same fields and values as the response models."""

import asyncio
import json
import uuid
from collections.abc import Iterator
from datetime import UTC, datetime
from typing import Any

import pytest
from alembic import command
from alembic.config import Config
from httpx import AsyncClient
from pydantic import TypeAdapter
from sqlalchemy import select, text
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker, create_async_engine

from app.api.v1.plots import CadastralParcelOut
from app.api.v1.spray_applications import SprayApplicationOut
from app.api.v1.sync import PullResponse
from app.api.v1.tasks import TaskEventOut, TaskOut
from app.api.v1.work_sessions import WorkSessionOut
from app.config import Settings
from app.db import create_engine, create_sessionmaker
from app.demo import seed
from app.json_sql import json_array, json_object
from app.models import (
    CadastralParcel,
    SprayApplication,
    Task,
    TaskEvent,
    TaskEventKind,
    User,
    WorkSession,
)
from app.sync.registry import SYNC_TABLES
from tests.conftest import BACKEND_DIR, AdminLogin


@pytest.fixture(scope="module")
def settings(settings: Settings) -> Iterator[Settings]:
    """The tests of this file run on a database of their own with the demo farm."""
    name = f"json_{uuid.uuid4().hex[:8]}"
    url = settings.database_url.rsplit("/", 1)[0] + f"/{name}"
    own = settings.model_copy(update={"database_url": url, "demo_mode": True, "research_url": ""})

    async def admin_sql(statement: str) -> None:
        engine = create_async_engine(settings.database_url, isolation_level="AUTOCOMMIT")
        async with engine.connect() as conn:
            await conn.execute(text(statement))
        await engine.dispose()

    async def fill() -> None:
        engine = create_engine(url)
        async with create_sessionmaker(engine)() as session:
            await seed(session, own, "demo-password-1")
            task = (await session.scalars(select(Task).limit(1))).one()
            user = (await session.scalars(select(User).limit(1))).one()
            session.add(
                TaskEvent(
                    task_id=task.id,
                    kind=TaskEventKind.comment,
                    ts=datetime(2026, 7, 1, 8, 30, 0, 250000, tzinfo=UTC),
                    text='Zeile 1\nmit "Zitat" und Ümlaut \\',
                    created_by=user.id,
                )
            )
            await session.commit()
        await engine.dispose()

    asyncio.run(admin_sql(f'CREATE DATABASE "{name}"'))
    cfg = Config(BACKEND_DIR / "alembic.ini")
    cfg.set_main_option("sqlalchemy.url", url)
    cfg.attributes["configure_logger"] = False
    command.upgrade(cfg, "head")
    asyncio.run(fill())
    yield own
    asyncio.run(admin_sql(f'DROP DATABASE "{name}" WITH (FORCE)'))


async def _pull(client: AsyncClient, admin: AdminLogin, limit: int) -> list[dict[str, Any]]:
    changes: list[dict[str, Any]] = []
    cursor = 0
    while True:
        response = await client.get(
            "/api/v1/sync/pull", params={"cursor": cursor, "limit": limit}, headers=admin.headers
        )
        assert response.status_code == 200, response.text
        page = response.json()
        PullResponse.model_validate(page)
        assert len(page["changes"]) <= limit
        changes += page["changes"]
        cursor = page["cursor"]
        if not page["has_more"]:
            return changes


async def test_small_pages_over_many_tables_miss_and_repeat_nothing(
    client: AsyncClient, admin: AdminLogin
) -> None:
    whole = await _pull(client, admin, 2000)
    small = await _pull(client, admin, 37)

    assert small == whole
    seqs = [c["server_seq"] for c in whole]
    assert seqs == sorted(set(seqs))
    assert len({c["table"] for c in whole}) > 10
    for change in whole:
        assert tuple(change["data"]) == SYNC_TABLES[change["table"]].pull_fields
    plot = next(c["data"] for c in whole if c["table"] == "plots")
    assert plot["geometry"]["type"] == "MultiPolygon"
    assert isinstance(plot["area_m2_calc"], float)
    assert plot["created_at"].endswith("+00:00")


async def test_pull_with_nothing_new_keeps_the_cursor(
    client: AsyncClient, admin: AdminLogin
) -> None:
    last = (await _pull(client, admin, 2000))[-1]["server_seq"]
    # At the newest number, and past a number that was handed out but never used.
    for cursor in (last, last + 1000):
        page = (
            await client.get("/api/v1/sync/pull", params={"cursor": cursor}, headers=admin.headers)
        ).json()
        assert (page["changes"], page["cursor"], page["has_more"]) == ([], cursor, False)
        assert page["features"]


@pytest.mark.parametrize(
    ("path", "out", "model"),
    [
        ("/work-sessions", WorkSessionOut, WorkSession),
        ("/admin/spray-applications", SprayApplicationOut, SprayApplication),
        ("/admin/tasks", TaskOut, Task),
        ("/tasks/events", TaskEventOut, TaskEvent),
    ],
)
async def test_lists_equal_what_the_response_model_reads_from_the_rows(
    client: AsyncClient,
    admin: AdminLogin,
    sessionmaker: async_sessionmaker[AsyncSession],
    path: str,
    out: Any,
    model: Any,
) -> None:
    response = await client.get(f"/api/v1{path}", headers=admin.headers)
    assert response.status_code == 200, response.text
    assert response.headers["content-type"] == "application/json"
    assert all(tuple(row) == tuple(out.model_fields) for row in response.json())
    got = {row.id: row for row in TypeAdapter(list[out]).validate_json(response.content)}

    async with sessionmaker() as session:
        for row_id, row in got.items():
            stored = await session.get(model, row_id)
            assert row == out.model_validate(stored, from_attributes=True)
        count = await session.scalar(text(f"SELECT count(*) FROM {model.__tablename__}"))  # noqa: S608
    assert len(got) == count > 0


async def test_parcels_of_the_map_equal_the_stored_ones(
    client: AsyncClient,
    admin: AdminLogin,
    cadastre: None,
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    async with sessionmaker() as session:
        west, south = (
            await session.execute(
                text(
                    "SELECT ST_XMin(g), ST_YMin(g) FROM (SELECT geometry g FROM"
                    " cadastral_parcels ORDER BY id LIMIT 1) x"
                )
            )
        ).one()
        bbox = f"{west - 0.01},{south - 0.01},{west + 0.02},{south + 0.02}"
        response = await client.get(
            "/api/v1/admin/cadastral-parcels", params={"bbox": bbox}, headers=admin.headers
        )
        rows = TypeAdapter(list[CadastralParcelOut]).validate_json(response.content)
        assert rows
        for row in rows:
            stored = await session.get(CadastralParcel, row.id)
            assert stored is not None
            assert row == CadastralParcelOut.of(stored)


def test_only_plain_names_get_into_the_statement() -> None:
    with pytest.raises(ValueError, match="field name"):
        json_object({"a', (SELECT 1), 'b": uuid.uuid4()})


def test_empty_list_is_valid_json() -> None:
    assert json.loads(json_array([])) == []
