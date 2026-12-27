"""Demo farm with made-up data (ADR-062), in its own database."""

import asyncio
import uuid
from collections.abc import AsyncIterator
from datetime import UTC, datetime
from urllib.parse import parse_qs, urlparse

import httpx
import pytest
from alembic import command
from alembic.config import Config
from httpx import ASGITransport, AsyncClient
from sqlalchemy import func, select, text
from sqlalchemy.ext.asyncio import create_async_engine

from app import demo, demo_tracks
from app.config import Settings
from app.db import create_engine, create_sessionmaker
from app.main import create_app
from app.models import (
    CostRate,
    FarmSetting,
    FertiliserNeed,
    FertiliserRecord,
    LandParcel,
    MaintenanceItem,
    Plot,
    Product,
    ProductKind,
    ProductPrice,
    SprayApplication,
    SprayApplicationItem,
    StockMovement,
    Task,
    TaskEvent,
    TaskEventKind,
    User,
    WorkRecord,
    WorkSession,
)
from app.work.task_tracks import task_lines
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
        land = await client.get(
            "/api/v1/admin/land",
            headers={"Authorization": f"Bearer {login.json()['access_token']}"},
        )
        assert land.status_code == 200, land.text
        body = land.json()
        assert len(body["parcels"]) == 7
        assert {lease["status"] for lease in body["leases"]} >= {"renewed", "running"}
        assert len(body["swaps"]) == 2


async def test_seed_records_plant_protection_and_upkeep(demo_settings: Settings) -> None:
    engine = create_engine(demo_settings.database_url)
    async with create_sessionmaker(engine)() as session:
        summary = await demo.seed(session, demo_settings, "demo-passwort-123")
        assert "6 Mittel" in summary
        ppp = select(func.count()).select_from(Product).where(Product.kind == ProductKind.ppp)
        assert await session.scalar(ppp) == 6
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
        # Bought what was used plus one, and one more as priced opening stock.
        assert all(2 <= left < 3 for _, left in stock.all())
        # The next treatment is a task with products, there are no plans (ADR-124).
        [spraying] = [t for t in await session.scalars(select(Task)) if t.treatment]
        assert [(m["product_name"], m["amount_per_ha"], m["unit"]) for m in spraying.materials] == [
            ("FOLPAN 500 SC", 0.6, "l"),
            ("Vivando", 0.08, "l"),
        ]
        assert spraying.treatment["water_l_per_ha"] == 400
        assert spraying.released is True
        assert len(spraying.plot_ids) == 6
        for table in ("spray_plans", "fertiliser_plans"):
            assert await session.scalar(text(f"SELECT count(*) FROM {table}")) == 0  # noqa: S608
        assert await session.scalar(select(func.count()).select_from(MaintenanceItem)) == 4
        with pytest.raises(demo.NotDemo):
            await demo.protection(session, demo_settings)
        # Long jobs are spread over working days, never one day past midnight.
        longest = await session.scalar(
            select(func.max(WorkSession.ended_at - WorkSession.started_at))
        )
        assert longest is not None
        assert longest.total_seconds() <= demo.DEMO_DAY_S + 900
    await engine.dispose()


async def test_demo_task_shows_saved_and_live_track_lines(demo_settings: Settings) -> None:
    engine = create_engine(demo_settings.database_url)
    async with create_sessionmaker(engine)() as session:
        await demo.seed(session, demo_settings, "demo-passwort-123")
        assert "2 gespeicherte und 2 laufende" in await demo_tracks.tracks(session, demo_settings)
        # Again: the saved lines stay, the live ones start anew.
        await demo_tracks.tracks(session, demo_settings)
        await demo_tracks.keep_live(session)
        task = await session.scalar(select(Task).where(Task.title == demo_tracks.TASK_TITLE))
        assert task is not None
        lines = await task_lines(session, task.id, datetime.now(UTC))
    await engine.dispose()
    assert sorted(line.live for line in lines) == [False, False, True, True]
    # The lanes are driven back and forth: many points, all near the plots.
    for line in lines:
        assert len(line.points) > 20
        assert all(49.22 < p["lat"] < 49.23 and 8.09 < p["lon"] < 8.11 for p in line.points)


async def test_demo_task_starts_anew_once_visitors_tick_it_off(demo_settings: Settings) -> None:
    engine = create_engine(demo_settings.database_url)
    async with create_sessionmaker(engine)() as session:
        await demo.seed(session, demo_settings, "demo-passwort-123")
        await demo_tracks.tracks(session, demo_settings)
        first = await session.scalar(select(Task).where(Task.title == demo_tracks.TASK_TITLE))
        assert first is not None
        admin = await session.scalar(select(User).where(User.username == demo.DEMO_ADMIN))
        assert admin is not None
        session.add(
            TaskEvent(
                task_id=first.id,
                kind=TaskEventKind.plot_done,
                plot_id=first.plot_ids[0],
                ts=datetime.now(UTC),
                created_by=admin.id,
            )
        )
        await session.flush()
        assert "2 gespeicherte und 2 laufende" in await demo_tracks.tracks(session, demo_settings)
        tasks = (
            await session.scalars(select(Task).where(Task.title == demo_tracks.TASK_TITLE))
        ).all()
        fresh = next(t for t in tasks if t.id != first.id)
        lines = await task_lines(session, fresh.id, datetime.now(UTC))
    await engine.dispose()
    assert len(tasks) == 2
    assert sorted(line.live for line in lines) == [False, False, True, True]


async def test_seed_shows_fertilising_with_a_task(demo_settings: Settings) -> None:
    engine = create_engine(demo_settings.database_url)
    async with create_sessionmaker(engine)() as session:
        await demo.seed(session, demo_settings, "demo-passwort-123")
        assert await session.scalar(select(func.count()).select_from(FertiliserNeed)) == 6
        assert await session.scalar(select(func.count()).select_from(FertiliserRecord)) == 10
        tasks = [
            t
            for t in await session.scalars(select(Task).order_by(Task.due_date))
            if t.materials and not t.treatment
        ]
        assert [
            (m["product_name"], m["amount_per_ha"], m["unit"], t.released)
            for t in tasks
            for m in t.materials
        ] == [("KAS", 200, "kg", True), ("NPK 15+15+15", 200, "kg", False)]
        setting = await session.scalar(select(FarmSetting).where(FarmSetting.key == "modules"))
        assert setting is not None
        assert setting.value == demo.DEMO_MODULES
        assert await session.scalar(select(func.count()).select_from(CostRate)) == 4
        priced = select(func.count()).select_from(StockMovement)
        assert await session.scalar(priced.where(StockMovement.unit_price.is_not(None))) == 6
        assert await session.scalar(select(func.count()).select_from(ProductPrice)) == 3
    await engine.dispose()


async def test_extras_bring_an_older_demo_up_to_date(
    demo_settings: Settings, monkeypatch: pytest.MonkeyPatch
) -> None:
    """ADR-093: demo-extras adds modules, leases and fertilising, and only once."""

    async def nothing(*_: object) -> None:
        return None

    def offline(request: httpx.Request) -> httpx.Response:
        raise httpx.ConnectError("offline", request=request)

    engine = create_engine(demo_settings.database_url)
    async with create_sessionmaker(engine)() as session:
        # An older demo: seeded without leases and fertilising, modules off.
        with monkeypatch.context() as m:
            m.setattr(demo, "_land", nothing)
            m.setattr(demo, "_fertilising", nothing)
            m.setattr(demo, "_costs", nothing)
            m.setattr(demo, "_descriptions", nothing)
            m.setattr(demo, "DEMO_MODULES", {})
            await demo.seed(session, demo_settings, "demo-passwort-123")
        assert not await session.scalar(select(func.count()).select_from(LandParcel))

        summary = await demo.extras(session, demo_settings, httpx.MockTransport(offline))
        assert summary == "Module an, Pacht, Düngung, Kosten, Schlagbeschreibung angelegt."
        assert await session.scalar(select(func.count()).select_from(LandParcel)) == 7
        assert await session.scalar(select(func.count()).select_from(FertiliserNeed)) == 6
        setting = await session.scalar(select(FarmSetting).where(FarmSetting.key == "modules"))
        assert setting is not None
        await session.refresh(setting)
        assert setting.value == demo.DEMO_MODULES
        # Again: nothing doubled.
        assert await demo.extras(session, demo_settings) == "Module an angelegt."
        assert await session.scalar(select(func.count()).select_from(FertiliserNeed)) == 6
    await engine.dispose()
