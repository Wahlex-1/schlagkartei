"""Removing the test phase before live operation (ADR-041)."""

from pathlib import Path
from typing import Any

from httpx import AsyncClient
from sqlalchemy import func, select, text
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker

from app.models import Device, Plot, Product, SprayApplication, User, UserRole
from app.purge import purge_test_data, remove_photo_files
from tests.conftest import AdminLogin, bearer
from tests.test_spray_applications import application, record
from tests.test_spray_applications import refs as refs  # fixture
from tests.test_spray_applications import staff as staff  # fixture


async def test_purge_keeps_master_data_and_admins_and_locks_out_devices(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    staff: dict[str, Any],
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    assert (await record(client, staff["access_token"], application(refs, staff["user"]["id"])))[
        1
    ] == "accepted"

    async with sessionmaker() as session:
        counts, admins = await purge_test_data(session)
        await session.commit()

    assert counts["spray_applications"] >= 1
    assert admins
    async with sessionmaker() as session:
        assert await session.scalar(select(func.count()).select_from(SprayApplication)) == 0
        assert await session.scalar(select(func.count()).select_from(Device)) == 0
        roles = set(await session.scalars(select(User.role)))
        assert roles == {UserRole.admin}
        assert await session.scalar(select(func.count()).select_from(Plot)) >= 2
        assert await session.scalar(select(func.count()).select_from(Product)) >= 3
    async with sessionmaker() as session:
        # The guard against deleting entries is back.
        enabled = await session.scalar(
            text("SELECT tgenabled FROM pg_trigger WHERE tgname = 'work_records_append_only'")
        )
        assert enabled == b"O"
    me = await client.get("/api/v1/auth/me", headers=bearer(staff["access_token"]))
    assert me.status_code == 401


def test_all_photo_files_go(tmp_path: Path) -> None:
    (tmp_path / "ab").mkdir()
    (tmp_path / "ab" / "abc.jpg").write_bytes(b"x")
    assert remove_photo_files(str(tmp_path)) == 1
    assert list(tmp_path.iterdir()) == []
