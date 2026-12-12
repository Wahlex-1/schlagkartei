"""Switchable modules (ADR-093)."""

import uuid
from datetime import UTC, datetime

from httpx import AsyncClient
from sqlalchemy import delete
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker

from app.farm import Modules, store_modules
from app.models import FarmSetting, ResearchParticipation
from app.models.research import ResearchStatus
from app.research.service import run_due
from tests.conftest import AdminLogin


class _NoInbox:
    """Fails the test if anything is sent."""

    def __getattr__(self, name: str) -> object:
        raise AssertionError(f"inbox.{name} called while research is off")


async def test_weingut_reconciliation_needs_its_module(
    client: AsyncClient, admin: AdminLogin
) -> None:
    off = await client.get("/api/v1/admin/weingut/status", headers=admin.headers)
    assert off.status_code == 404
    assert off.json()["code"] == "module_off"
    anonymous = await client.get("/api/v1/admin/weingut/status")
    assert anonymous.status_code == 401


async def test_research_off_sends_nothing(
    admin: AdminLogin, sessionmaker: async_sessionmaker[AsyncSession]
) -> None:
    # All in one transaction that is rolled back; other tests keep their rows.
    async with sessionmaker() as session:
        await session.execute(delete(ResearchParticipation))
        await store_modules(session, Modules(research=False))
        session.add(
            ResearchParticipation(
                id=1,
                status=ResearchStatus.joined,
                decided_at=datetime.now(UTC),
                decided_by=admin.user_id,
                consent_version="1",
                participant_id=uuid.uuid4(),
                secret="s" * 40,
                pseudonym_key="k" * 40,
                registered=True,
            )
        )
        await session.flush()
        result = await run_due(session, _NoInbox(), force=True)  # type: ignore[arg-type]
        assert result.sent == []
        assert result.error is None
        await session.rollback()


async def test_migration_keeps_what_an_existing_farm_uses(
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    """The SQL of migration 0033, run in a transaction that is rolled back."""
    import importlib

    from sqlalchemy import select, text

    from app.models import Plot, WeingutUpload

    migration = importlib.import_module("migrations.versions.0033_more_modules")
    async with sessionmaker() as session:
        await session.execute(delete(FarmSetting).where(FarmSetting.key == "modules"))
        if await session.scalar(select(Plot.id).limit(1)) is None:
            return  # needs a plot from another test; the order of tests decides
        has_upload = await session.scalar(select(WeingutUpload.id).limit(1)) is not None
        await session.execute(
            text(
                "INSERT INTO farm_settings (id, key, value) "
                f"SELECT :id, 'modules', {migration.OFF} || {migration.USED}"
            ),
            {"id": uuid.uuid4()},
        )
        row = await session.scalar(select(FarmSetting).where(FarmSetting.key == "modules"))
        assert row is not None
        modules = Modules.model_validate(row.value)
        assert modules.spray is True
        assert modules.weingut is has_upload
        await session.rollback()
