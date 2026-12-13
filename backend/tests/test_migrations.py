import asyncio
import uuid
from typing import Any

from alembic import command
from alembic.autogenerate import compare_metadata
from alembic.config import Config
from alembic.migration import MigrationContext
from sqlalchemy import text
from sqlalchemy.engine import Connection
from sqlalchemy.ext.asyncio import create_async_engine

from app.config import Settings
from app.db import alembic_include_object
from app.models import Base
from tests.conftest import BACKEND_DIR


async def test_initial_migration_creates_postgis_and_server_seq(database_url: str) -> None:
    engine = create_async_engine(database_url)
    try:
        async with engine.connect() as conn:
            postgis = await conn.scalar(text("SELECT postgis_lib_version()"))
            first = await conn.scalar(text("SELECT nextval('server_seq')"))
            second = await conn.scalar(text("SELECT nextval('server_seq')"))
    finally:
        await engine.dispose()

    assert postgis is not None
    assert second == first + 1


def _diff(connection: Connection) -> list[Any]:
    context = MigrationContext.configure(
        connection, opts={"include_object": alembic_include_object}
    )
    return compare_metadata(context, Base.metadata)


async def test_models_match_migrations(database_url: str) -> None:
    """Fails if a model was changed without writing an Alembic migration."""
    engine = create_async_engine(database_url)
    try:
        async with engine.connect() as conn:
            diff = await conn.run_sync(_diff)
    finally:
        await engine.dispose()

    assert diff == []


async def test_work_type_groups_keep_own_types_and_changed_names(
    settings: Settings,
) -> None:
    """0035 (ADR-097): an own "Kreiseln" becomes the fixed type, a renamed one stays."""
    name = f"m35_{uuid.uuid4().hex[:8]}"
    admin = create_async_engine(settings.database_url, isolation_level="AUTOCOMMIT")
    async with admin.connect() as conn:
        await conn.execute(text(f'CREATE DATABASE "{name}"'))
    url = settings.database_url.rsplit("/", 1)[0] + f"/{name}"
    cfg = Config(BACKEND_DIR / "alembic.ini")
    cfg.set_main_option("sqlalchemy.url", url)
    cfg.attributes["configure_logger"] = False
    engine = create_async_engine(url)
    try:
        await asyncio.to_thread(command.upgrade, cfg, "0034")
        own = uuid.uuid4()
        async with engine.begin() as conn:
            await conn.execute(
                text(
                    "INSERT INTO work_types (id, category, counts_area, name_l10n) "
                    "VALUES (:id, 'machine', true, '{\"de\": \"kreiseln\"}')"
                ),
                {"id": own},
            )
            await conn.execute(
                text(
                    'UPDATE work_types SET name_l10n = \'{"de": "Dreschen"}\' '
                    "WHERE key = 'arable_harvest'"
                )
            )
        await asyncio.to_thread(command.upgrade, cfg, "head")
        async with engine.connect() as conn:
            rows = (
                await conn.execute(
                    text("SELECT id, key, name_l10n, work_group, branch FROM work_types")
                )
            ).all()
            checks = set(
                (
                    await conn.execute(
                        text(
                            "SELECT conname FROM pg_constraint "
                            "WHERE conrelid = 'work_types'::regclass AND contype = 'c'"
                        )
                    )
                ).scalars()
            )
    finally:
        await engine.dispose()
        async with admin.connect() as conn:
            await conn.execute(text(f'DROP DATABASE "{name}" WITH (FORCE)'))
        await admin.dispose()

    by_key = {r.key: r for r in rows if r.key}
    assert by_key["rotary_harrowing"].id == own
    assert by_key["rotary_harrowing"].name_l10n == {"de": "kreiseln"}
    assert by_key["rotary_harrowing"].work_group == "soil"
    assert by_key["arable_harvest"].name_l10n == {"de": "Dreschen"}
    assert by_key["tillage"].name_l10n["de"] == "Bodenbearbeitung (sonstige)"
    assert all(r.work_group for r in by_key.values())
    assert by_key["pruning"].branch == "vineyard"
    assert by_key["ploughing"].branch == "arable"
    assert by_key["mulching"].branch is None
    assert len(rows) == 55
    assert {"ck_work_types_work_group", "ck_work_types_work_branch"} <= checks
