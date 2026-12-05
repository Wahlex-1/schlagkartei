"""Demo farm with made-up data (ADR-062), in its own database."""

import asyncio
import uuid
from collections.abc import AsyncIterator
from urllib.parse import parse_qs, urlparse

import pytest
from alembic import command
from alembic.config import Config
from httpx import ASGITransport, AsyncClient
from sqlalchemy import func, select, text
from sqlalchemy.ext.asyncio import create_async_engine

from app import demo
from app.config import Settings
from app.db import create_engine, create_sessionmaker
from app.main import create_app
from app.models import (
    MaintenanceItem,
    Plot,
    Product,
    SprayApplication,
    SprayApplicationItem,
    SprayPlan,
    StockMovement,
    WorkRecord,
)
from tests.conftest import BACKEND_DIR


@pytest.fixture
async def demo_settings(settings: Settings) -> AsyncIterator[Settings]:
    name = f"demo_{uuid.uuid4().hex[:8]}"
    admin = create_async_engine(settings.database_url, isolation_level="AUTOCOMMIT")
    async with admin.connect() as conn:
        await conn.execute(text(f'CREATE DATABASE "{name}"'))
    url = settings.database_url.rsplit("/", 1)[0] + f"/{name}"
    cfg = Config(BACKEND_DIR / "alembic.ini")
    cfg.set_main_option("sqlalchemy.url", url)
    cfg.attributes["configure_logger"] = False
    await asyncio.to_thread(command.upgrade, cfg, "head")
    yield settings.model_copy(update={"database_url": url, "demo_mode": True, "research_url": ""})
    async with admin.connect() as conn:
        await conn.execute(text(f'DROP DATABASE "{name}" WITH (FORCE)'))
    await admin.dispose()


async def test_demo_needs_demo_mode(settings: Settings) -> None:
    engine = create_engine(settings.database_url)
    async with create_sessionmaker(engine)() as session:
        with pytest.raises(demo.NotDemo):
            await demo.seed(session, settings, "x" * 12)
        with pytest.raises(demo.NotDemo):
            await demo.codes(session, settings, 1, 30)
    await engine.dispose()


async def test_seed_and_sign_in_with_a_demo_code(demo_settings: Settings) -> None:
    engine = create_engine(demo_settings.database_url)
    maker = create_sessionmaker(engine)
    async with maker() as session:
        summary = await demo.seed(session, demo_settings, "demo-passwort-123")
        assert "8 Schläge" in summary
        assert await session.scalar(select(func.count()).select_from(Plot)) == 8
        assert await session.scalar(select(func.count()).select_from(WorkRecord)) > 50
        with pytest.raises(demo.NotDemo):
            await demo.seed(session, demo_settings, "demo-passwort-123")
        [link] = await demo.codes(session, demo_settings, 1, 30)
    await engine.dispose()

    token = parse_qs(urlparse(link).query)["token"][0]
    app = create_app(demo_settings)
    async with (
        app.router.lifespan_context(app),
        AsyncClient(transport=ASGITransport(app=app), base_url="http://demo") as client,
    ):
        enrolled = await client.post(
            "/api/v1/auth/enroll",
            json={"token": token, "device_name": "Review", "platform": "ios"},
        )
        assert enrolled.status_code == 200, enrolled.text
        login = await client.post(
            "/api/v1/auth/login", json={"username": "demo", "password": "demo-passwort-123"}
        )
        assert login.status_code == 200
        farm = await client.get(
            "/api/v1/settings/farm-type",
            headers={"Authorization": f"Bearer {login.json()['access_token']}"},
        )
        assert farm.json()["chosen"] is True


async def test_seed_records_plant_protection_and_upkeep(demo_settings: Settings) -> None:
    engine = create_engine(demo_settings.database_url)
    async with create_sessionmaker(engine)() as session:
        summary = await demo.seed(session, demo_settings, "demo-passwort-123")
        assert "6 Mittel" in summary
        assert await session.scalar(select(func.count()).select_from(Product)) == 6
        # Two treatments per vineyard (June, July), one per arable plot (April/May).
        assert await session.scalar(select(func.count()).select_from(SprayApplication)) == 14
        doses = {
            (i.product_name, str(i.dose_per_ha.normalize()))
            for i in await session.scalars(select(SprayApplicationItem))
        }
        assert doses == {
            ("FOLPAN 500 SC", "1.2"), ("Vivando", "0.16"), ("Profiler", "2.25"),
            ("TALENDO", "0.3"), ("Ascra Xpro", "1.5"), ("Spectrum Plus", "4"),
        }  # fmt: skip
        stock = await session.execute(
            select(StockMovement.product_id, func.sum(StockMovement.quantity)).group_by(
                StockMovement.product_id
            )
        )
        assert all(1 <= left < 2 for _, left in stock.all())
        assert await session.scalar(select(func.count()).select_from(SprayPlan)) == 1
        assert await session.scalar(select(func.count()).select_from(MaintenanceItem)) == 4
        with pytest.raises(demo.NotDemo):
            await demo.protection(session, demo_settings)
    await engine.dispose()
