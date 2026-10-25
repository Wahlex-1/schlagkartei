from sqlalchemy import text
from sqlalchemy.ext.asyncio import create_async_engine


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
