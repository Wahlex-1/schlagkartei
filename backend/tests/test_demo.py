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

from app import demo, demo_fields, demo_harvest, demo_tracks
from app.config import Settings
from app.db import create_engine, create_sessionmaker
from app.fertilising.evaluation import evaluate
from app.main import create_app
from app.models import (
    CostRate,
    FarmSetting,
    FertiliserNeed,
    FertiliserRecord,
    HarvestLoad,
    LandParcel,
    MaintenanceItem,
    Plot,
    PlotCrop,
    PlotSeason,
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
    WorkType,
)
from app.reports.service import season_of
from app.sync.registry import HarvestLoadPayload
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


@pytest.fixture
def older_demo(monkeypatch: pytest.MonkeyPatch) -> None:
    """The demo farm before it got more arable plots (ADR-129)."""

    async def nothing(*_: object) -> str:
        return ""

    monkeypatch.setattr(demo_fields, "add", nothing)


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
        assert await session.scalar(select(func.count()).select_from(Plot)) == 13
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
        assert len(body["parcels"]) == 14
        assert {lease["status"] for lease in body["leases"]} >= {"renewed", "running"}
        assert len(body["swaps"]) == 2


@pytest.mark.usefixtures("older_demo")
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


@pytest.mark.usefixtures("older_demo")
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
            m.setattr(demo_fields, "add", nothing)
            m.setattr(demo_harvest, "add", nothing)
            # Silage maize was combined in July.
            m.setattr(demo, "MAIZE_WORK", demo.ARABLE_WORK)
            await demo.seed(session, demo_settings, "demo-passwort-123")
        assert not await session.scalar(select(func.count()).select_from(LandParcel))

        summary = await demo.extras(session, demo_settings, httpx.MockTransport(offline))
        assert summary.startswith("Module an, Pacht, Düngung, Kosten, Schlagbeschreibung, 5 Acker")
        assert summary.endswith("Fuhren angelegt.")
        assert await session.scalar(select(func.count()).select_from(LandParcel)) == 14
        assert await session.scalar(select(func.count()).select_from(FertiliserNeed)) == 16
        maize = await session.scalars(
            select(WorkSession)
            .join(WorkRecord, WorkRecord.session_id == WorkSession.id)
            .join(Plot, Plot.id == WorkRecord.plot_id)
            .join(WorkType, WorkType.id == WorkSession.work_type_id)
            .where(Plot.name == "Oberer Rans Ost", WorkType.key.in_(["arable_harvest", "chopping"]))
            .order_by(WorkSession.id)
        )
        july, reversal, september = maize.all()
        assert reversal.is_reversal
        assert reversal.corrects_id == july.id
        assert september.corrects_id == july.id
        assert september.started_at.month == 9
        setting = await session.scalar(select(FarmSetting).where(FarmSetting.key == "modules"))
        assert setting is not None
        await session.refresh(setting)
        assert setting.value == demo.DEMO_MODULES
        # Again: nothing doubled.
        assert await demo.extras(session, demo_settings) == "Module an angelegt."
        assert await session.scalar(select(func.count()).select_from(FertiliserNeed)) == 16
    await engine.dispose()


async def test_arable_plots_show_every_module(demo_settings: Settings) -> None:
    """ADR-129: crops of two years, work, plant protection, fertilising and stock."""
    today = datetime.now(demo.BERLIN).date()
    engine = create_engine(demo_settings.database_url)
    async with create_sessionmaker(engine)() as session:
        summary = await demo.seed(session, demo_settings, "demo-passwort-123")
        assert "5 Ackerschläge" in summary
        for field in demo_fields.FIELDS:
            plot = await session.scalar(select(Plot).where(Plot.name == field.plot.name))
            assert plot is not None
            for model in (PlotCrop, PlotSeason):
                rows = await session.scalars(select(model).where(model.plot_id == plot.id))
                assert {r.season for r in rows} == {season_of(today) - 1, season_of(today)}
            applied = select(func.count()).select_from(FertiliserRecord)
            assert await session.scalar(applied.where(FertiliserRecord.plot_id == plot.id))
        # Needs fit their crops, no limit is exceeded and everything was written down in time.
        over = await evaluate(session, season_of(today) - 1, today)
        assert len([u for u in over.units if u.need.name != "Weinberge"]) == 7
        for unit in over.units:
            codes = {w.code for w in unit.warnings}
            assert not codes & {"n_limit_exceeded", "inputs_invalid", "need_after_first_dose"}
        assert not over.record_warnings
        # The running year is what the fertilising page opens with.
        if today.month in (11, 12):
            running = await evaluate(session, season_of(today), today)
            assert len(running.records) == 4
            assert not running.record_warnings
        # Nothing was used that had not been bought before.
        for key, (number, *_) in demo_fields.PRODUCTS.items():
            product = await session.scalar(
                select(Product).where(Product.registration_number == number)
            )
            assert product is not None, key
            balance = 0
            for m in await session.scalars(
                select(StockMovement)
                .where(StockMovement.product_id == product.id)
                .order_by(StockMovement.ts)
            ):
                balance += m.quantity
                assert balance >= 0, key
        with pytest.raises(demo.NotDemo):
            await demo_fields.add(session, today)
    await engine.dispose()


async def test_harvest_of_the_demo_is_what_the_app_could_have_sent(
    demo_settings: Settings,
) -> None:
    """ADR-131: every load passes the check of a pushed one, all plots gave something."""
    engine = create_engine(demo_settings.database_url)
    async with create_sessionmaker(engine)() as session:
        await demo.seed(session, demo_settings, "demo-passwort-123")
        last = season_of(datetime.now(demo.BERLIN).date()) - 1
        harvested = set()
        loads = (await session.scalars(select(HarvestLoad))).all()
        for load in loads:
            HarvestLoadPayload.model_validate(load, from_attributes=True)
            if load.season == last:
                harvested |= {p["plot_id"] for p in load.parts}
        plots = (await session.scalars(select(Plot).where(Plot.active))).all()
        assert harvested == {str(p.id) for p in plots}
        assert any(len(x.parts) > 1 for x in loads)
        assert any(p["rows"] for x in loads for p in x.parts)
    await engine.dispose()


def test_steps_of_a_year_never_overlap() -> None:
    """On one plot the next crop is only sown after the last one is harvested."""
    for field in demo_fields.FIELDS:
        old, new = field.harvested.crop, field.growing.crop
        last = max((s.year - 1, s.month, s.day) for s in demo_fields.STEPS[old])
        first = min((s.year, s.month, s.day) for s in demo_fields.STEPS[new])
        assert last < first, field.plot.name
