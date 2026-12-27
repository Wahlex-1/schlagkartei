import asyncio
import json
import uuid
from datetime import date
from decimal import Decimal
from typing import Any

from alembic import command
from alembic.autogenerate import compare_metadata
from alembic.config import Config
from alembic.migration import MigrationContext
from sqlalchemy import text
from sqlalchemy.engine import Connection
from sqlalchemy.ext.asyncio import create_async_engine
from sqlalchemy.pool import NullPool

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


async def test_plans_become_tasks_with_their_products(settings: Settings) -> None:
    """0045 (ADR-124): released plans fill their task, drafts become draft tasks, also
    where an inactive task is left from an earlier release; inactive plans stay as is."""
    name = f"m45_{uuid.uuid4().hex[:8]}"
    admin = create_async_engine(settings.database_url, isolation_level="AUTOCOMMIT")
    async with admin.connect() as conn:
        await conn.execute(text(f'CREATE DATABASE "{name}"'))
    url = settings.database_url.rsplit("/", 1)[0] + f"/{name}"
    cfg = Config(BACKEND_DIR / "alembic.ini")
    cfg.set_main_option("sqlalchemy.url", url)
    cfg.attributes["configure_logger"] = False
    # A new connection each time: the columns of `tasks` change in between.
    engine = create_async_engine(url, poolclass=NullPool)
    plots = [uuid.uuid4(), uuid.uuid4()]
    sulphur, copper, npk = uuid.uuid4(), uuid.uuid4(), uuid.uuid4()
    crop = {"plot_id": str(plots[0]), "season": 2027, "crop_eppo_code": "TRZAW"}
    try:
        await asyncio.to_thread(command.upgrade, cfg, "0044")
        async with engine.begin() as conn:

            async def add(table: str, **values: Any) -> uuid.UUID:
                row = {"id": uuid.uuid4(), **values}
                casts = {"plot_crops": "CAST(:plot_crops AS jsonb)"}
                await conn.execute(
                    text(
                        f"INSERT INTO {table} ({', '.join(row)}) "  # noqa: S608
                        f"VALUES ({', '.join(casts.get(k, f':{k}') for k in row)})"
                    ),
                    row,
                )
                return uuid.UUID(str(row["id"]))

            for product, title, kind, unit in (
                (sulphur, "Netzschwefel", "ppp", "kg"),
                (copper, "Kupfer", "ppp", "l"),
                (npk, "NPK", "fertilizer", "l"),
            ):
                await add("products", id=product, name=title, kind=kind, unit=unit, source="manual")
            types = {
                r.key: r.id for r in await conn.execute(text("SELECT id, key FROM work_types"))
            }

            async def spray(status: str, **extra: Any) -> uuid.UUID:
                plan = await add(
                    "spray_plans",
                    planned_date=date(2026, 6, 2),
                    plot_ids=plots,
                    treated_share_pct=Decimal(33),
                    water_l_per_ha=Decimal(400),
                    tank_volume_l=Decimal(1000),
                    status=status,
                    **extra,
                )
                # Not in the order of position, and one that was taken out again.
                for product, dose, position, active in (
                    (copper, "0.4", 1, True),
                    (sulphur, "3.2", 0, True),
                    (npk, "9", 2, False),
                ):
                    await add(
                        "spray_plan_items",
                        plan_id=plan,
                        product_id=product,
                        dose_per_ha=Decimal(dose),
                        position=position,
                        active=active,
                        use_ids=["024613-00/00-001"] if product == sulphur else [],
                    )
                return plan

            async def task(**values: Any) -> uuid.UUID:
                fields = {
                    "work_type_id": types["plant_protection"],
                    "plot_ids": plots,
                    "due_date": date(2026, 6, 2),
                }
                return await add("tasks", **{**fields, **values})

            async def fertiliser(status: str, **extra: Any) -> uuid.UUID:
                return await add(
                    "fertiliser_plans",
                    planned_date=date(2026, 4, 1),
                    plot_ids=plots[:1],
                    product_id=npk,
                    amount_kg_per_ha=Decimal("312.50"),
                    status=status,
                    **extra,
                )

            released = await spray(
                "released", notes="Oidium", bbch_stage="61", plot_crops=json.dumps([crop])
            )
            released_task = await task(spray_plan_id=released, title="Erste", notes="Wind!")
            draft = await spray("draft", notes="Vorblüte")
            again = await spray("draft", notes="Nachblüte")
            # From an earlier release; the plan went on changing as a draft.
            again_task = await task(
                spray_plan_id=again, active=False, plot_ids=plots[:1], due_date=date(2026, 5, 1)
            )
            # An application on every plot finished this plan while it was a draft.
            finished = await spray("done")
            gone = await spray("released", active=False)
            gone_task = await task(spray_plan_id=gone, active=False)
            fert = await fertiliser("done")
            fert_task = await task(
                fertiliser_plan_id=fert, work_type_id=types["fertilising"], plot_ids=plots[:1]
            )
            fert_draft = await fertiliser("draft", notes="Vor dem Regen")
            await fertiliser("draft", active=False)
            plain = await task(notes="ohne Plan")
            before = {
                r.id: r
                for r in await conn.execute(text("SELECT id, version, server_seq FROM tasks"))
            }
            top = await conn.scalar(text("SELECT last_value FROM server_seq"))

        await asyncio.to_thread(command.upgrade, cfg, "head")
        async with engine.connect() as conn:
            rows = (await conn.execute(text("SELECT * FROM tasks"))).all()
        await asyncio.to_thread(command.downgrade, cfg, "0044")
        async with engine.connect() as conn:
            back = (await conn.execute(text("SELECT * FROM tasks"))).all()
        # There and back again gives the same drafts once more, no second ones.
        await asyncio.to_thread(command.upgrade, cfg, "head")
        async with engine.connect() as conn:
            repeated = (await conn.execute(text("SELECT * FROM tasks"))).all()
    finally:
        await engine.dispose()
        async with admin.connect() as conn:
            await conn.execute(text(f'DROP DATABASE "{name}" WITH (FORCE)'))
        await admin.dispose()

    by_id = {r.id: r for r in rows}
    by_plan = {r.spray_plan_id or r.fertiliser_plan_id: r for r in rows}
    assert len(rows) == 8
    products = [
        {
            "product_id": str(sulphur),
            "amount_per_ha": 3.2,
            "use_ids": ["024613-00/00-001"],
            "product_name": "Netzschwefel",
            "unit": "kg",
        },
        {
            "product_id": str(copper),
            "amount_per_ha": 0.4,
            "use_ids": [],
            "product_name": "Kupfer",
            "unit": "l",
        },
    ]
    treatment = {
        "treated_share_pct": 33,
        "water_l_per_ha": 400,
        "tank_volume_l": 1000,
        "bbch_stage": None,
        "plot_crops": [],
    }

    row = by_id[released_task]
    assert (row.title, row.notes, row.released, row.active) == ("Erste", "Wind!", True, True)
    assert row.materials == products
    assert row.treatment == {**treatment, "bbch_stage": "61", "plot_crops": [crop]}

    row = by_plan[draft]
    assert (row.work_type_id, row.plot_ids) == (types["plant_protection"], plots)
    assert (row.due_date, row.notes) == (date(2026, 6, 2), "Vorblüte")
    assert (row.released, row.active, row.needs_record) == (False, True, False)
    assert (row.materials, row.treatment) == (products, treatment)

    row = by_plan[again]
    assert row.id == again_task
    assert (row.released, row.active, row.notes) == (False, True, "Nachblüte")
    assert (row.plot_ids, row.due_date) == (plots, date(2026, 6, 2))
    assert row.materials == products

    assert (by_plan[finished].released, by_plan[finished].materials) == (True, products)

    fertilisers = [
        {
            "product_id": str(npk),
            "amount_per_ha": 312.5,
            "use_ids": [],
            "product_name": "NPK",
            "unit": "kg",
        }
    ]
    row = by_id[fert_task]
    assert (row.materials, row.treatment, row.released) == (fertilisers, None, True)
    row = by_plan[fert_draft]
    assert (row.work_type_id, row.released) == (types["fertilising"], False)
    assert (row.materials, row.notes) == (fertilisers, "Vor dem Regen")

    # Untouched: the task of a removed plan and one without a plan.
    for task_id in (gone_task, plain):
        row = by_id[task_id]
        assert (row.materials, row.treatment, row.released) == ([], None, True)
        assert (row.version, row.server_seq) == (before[task_id][1], before[task_id][2])
    assert by_id[gone_task].active is False
    # Every changed one is pulled again by the devices.
    changed = [r for r in rows if r.id not in (gone_task, plain)]
    assert all(r.server_seq > top for r in changed)
    for task_id in (released_task, again_task, fert_task):
        assert by_id[task_id].version == before[task_id][1] + 1

    # Back: nobody but `admin` saw the drafts, so they are inactive again.
    assert {r.id: r.active for r in back} == {r.id: r.active and r.released for r in rows}
    fields = ("id", "materials", "treatment", "released", "active", "plot_ids", "notes")
    assert {tuple(repr(getattr(r, f)) for f in fields) for r in repeated} == {
        tuple(repr(getattr(r, f)) for f in fields) for r in rows
    }
