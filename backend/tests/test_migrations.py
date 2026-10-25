from typing import Any

from alembic.autogenerate import compare_metadata
from alembic.migration import MigrationContext
from sqlalchemy import text
from sqlalchemy.engine import Connection
from sqlalchemy.ext.asyncio import create_async_engine

from app.db import alembic_include_object
from app.models import Base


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
