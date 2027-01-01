"""Whoever sees the plots by Gewann sees them so everywhere (ADR-052).

Walks every GET endpoint and every tool of the assistant on the demo farm, which has
data in all modules. A new endpoint is included by itself: it either respects the
choice, or it is listed below with the reason why it may send the unit name.
"""

import io
import zipfile
from datetime import datetime, timedelta
from typing import Any

from httpx import ASGITransport, AsyncClient
from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker

from app import demo
from app.assistant.people import People
from app.assistant.tools import ToolContext, call_tool, tools_for
from app.config import Settings
from app.db import create_engine, create_sessionmaker
from app.farm import Modules
from app.main import create_app
from app.models import (
    CadastralParcel,
    District,
    FertiliserNeed,
    LandParcel,
    Plot,
    PlotParcel,
    User,
    WorkSession,
    WorkType,
)
from app.models.auth import PlotNaming
from app.plots.naming import refresh_field_labels
from app.reports.service import season_of
from tests.test_demo import demo_settings as demo_settings  # fixture

UNIT, GEWANN = "Stammname", "Gewannmarke"
PASSWORD = "demo-passwort-123"

# These send both names, or the data behind them; the app or the reader chooses.
BOTH_NAMES = {
    "/api/v1/admin/plots",
    "/api/v1/admin/plots/{plot_id}",
    "/api/v1/sync/pull",
}
UNIT_NAME_ON_PURPOSE = {
    # Raw data of the study, joined with other files by a name that never changes.
    "/api/v1/admin/study/export",
}
# Must show at least one plot, or the walk would prove nothing for them.
NAMES_PLOTS = {
    "/api/v1/admin/plot-seasons",
    "/api/v1/admin/land",
    "/api/v1/admin/guidance/plots",
    "/api/v1/admin/guidance/export",
    "/api/v1/admin/fertilising/zones",
    "/api/v1/admin/fertilising/records",
    "/api/v1/admin/fertilising/evaluation",
    "/api/v1/admin/fertilising/export",
    "/api/v1/admin/spray-applications/export",
    "/api/v1/admin/reports",
}
# Nothing to read on the demo farm: a file or photo by id, or a part that is off.
NOT_IN_DEMO = {
    "/api/v1/alert-photos/{photo_id}/content",
    "/api/v1/machine-event-photos/{photo_id}/content",
    "/api/v1/admin/land/files/{row_id}",
    "/api/v1/admin/bvl/products/{registration_number}",
    "/api/v1/admin/server/emergency.pdf",
    "/api/v1/admin/assistant",
    "/api/v1/assistant/people",
    # Compares with Weingut.db, where the unit name is the key to tell plots apart.
    "/api/v1/admin/weingut/status",
    "/api/v1/admin/weingut/hints",
    "/api/v1/admin/weingut/ops",
}


async def _on_its_parcel(session: AsyncSession) -> None:
    """Puts one plot on its leased parcel and that into the cadastre, which the demo
    farm leaves out: land and guidance name plots only by their parcels."""
    land = await session.scalar(select(LandParcel).where(LandParcel.geometry.is_not(None)))
    assert land is not None
    plot = await session.scalar(select(Plot).where(func.ST_Multi(Plot.geometry) == land.geometry))
    assert plot is not None
    key = "07999900001200______"
    session.add(
        District(
            number=land.district_number,
            name=land.district,
            county="Musterkreis",
            ars="07999",
            geometry=land.geometry,
        )
    )
    await session.flush()
    session.add(
        CadastralParcel(
            id=key,
            district_number=land.district_number,
            flur=land.flur,
            numerator=int(land.parcel_number),
            label=land.parcel_number,
            area_m2_official=land.area_m2,
            geometry=land.geometry,
        )
    )
    session.add(
        PlotParcel(
            plot_id=plot.id,
            cadastral_parcel_id=key,
            district_number=land.district_number,
            district=land.district,
            parcel_number=land.parcel_number,
            share_m2=land.area_m2,
        )
    )


async def _marked_farm(maker: async_sessionmaker[AsyncSession], settings: Settings) -> None:
    """The demo farm with names that cannot be mistaken, its manager sees the Gewann."""
    async with maker() as session:
        await demo.seed(session, settings, PASSWORD)
        for n, plot in enumerate(await session.scalars(select(Plot).order_by(Plot.id))):
            plot.name = f"{UNIT}{n}"
            plot.field_name = f"Im {GEWANN}{n}"
        await session.flush()
        await refresh_field_labels(session)
        await _on_its_parcel(session)
        # Fertilised without a need: the evaluation then names the plots.
        need = await session.scalar(select(FertiliserNeed).order_by(FertiliserNeed.season))
        assert need is not None
        need.active = False
        for user in await session.scalars(select(User)):
            user.plot_naming = PlotNaming.field
        await session.commit()


def _text(content: bytes) -> str:
    """The answer as text; the parts of a ZIP or Excel file one after the other."""
    if not content.startswith(b"PK"):
        return content.decode("utf-8", errors="replace")
    with zipfile.ZipFile(io.BytesIO(content)) as archive:
        return "\n".join(f"{name}\n{_text(archive.read(name))}" for name in archive.namelist())


async def test_every_endpoint_shows_the_chosen_plot_names(demo_settings: Settings) -> None:
    engine = create_engine(demo_settings.database_url)
    maker = create_sessionmaker(engine)
    await _marked_farm(maker, demo_settings)
    async with maker() as session:
        with_parcels = select(PlotParcel.plot_id).where(PlotParcel.active)
        plot = await session.scalar(select(Plot).where(Plot.id.in_(with_parcels)))
        work = await session.scalar(select(WorkSession))
    await engine.dispose()
    assert plot is not None
    assert work is not None
    today = datetime.now(demo.BERLIN).date()
    values: dict[str, Any] = {
        "plot_id": plot.id,
        "plot_ids": [str(plot.id)],
        "session_id": work.id,
        "from": (today - timedelta(days=700)).isoformat(),
        "to": today.isoformat(),
        "bbox": "8.10,49.20,8.11,49.21",
        "q": "Wein",
    }
    wrong: dict[str, str] = {}
    shown: set[str] = set()

    app = create_app(demo_settings)
    async with (
        app.router.lifespan_context(app),
        AsyncClient(transport=ASGITransport(app=app), base_url="http://demo") as client,
    ):
        login = await client.post(
            "/api/v1/auth/login", json={"username": "demo", "password": PASSWORD}
        )
        headers = {"Authorization": f"Bearer {login.json()['access_token']}"}
        products = (await client.get("/api/v1/admin/products", headers=headers)).json()
        values["product_id"] = products[0]["id"]

        for path, methods in app.openapi()["paths"].items():
            if "get" not in methods or path in NOT_IN_DEMO:
                continue
            given = methods["get"].get("parameters", [])
            names = {p["name"] for p in given if p["in"] in ("path", "query")}
            needed = {p["name"] for p in given if p["required"] and p["in"] != "header"}
            unknown = needed - values.keys() - {"season"}
            assert not unknown, f"{path}: give this test a value for {unknown}"
            query = {k: values[k] for k in needed if k in values and f"{{{k}}}" not in path}
            if path.endswith("fertilising/export"):
                query["format"] = "xlsx"  # the PDF is made of the same rows
            seasons = [season_of(today) - 1, season_of(today)] if "season" in names else [None]
            for season in seasons:
                response = await client.get(
                    path.format(**values),
                    params=query if season is None else {**query, "season": season},
                    headers=headers,
                )
                if response.status_code != 200:
                    wrong[path] = f"{response.status_code} {response.text[:200]}"
                    continue
                text = _text(response.content)
                if GEWANN in text:
                    shown.add(path)
                if UNIT in text and path not in BOTH_NAMES | UNIT_NAME_ON_PURPOSE:
                    at = text.index(UNIT)
                    wrong[path] = f"unit name: …{text[max(0, at - 80) : at + 40]}…"

    assert not wrong, "\n".join(f"{path}: {what}" for path, what in wrong.items())
    assert shown >= NAMES_PLOTS | BOTH_NAMES


async def test_assistant_uses_the_chosen_plot_names(demo_settings: Settings) -> None:
    engine = create_engine(demo_settings.database_url)
    maker = create_sessionmaker(engine)
    await _marked_farm(maker, demo_settings)
    async with maker() as session:
        users = list(await session.scalars(select(User)))
        me = next(u for u in users if u.username == "demo")
        plot = await session.scalar(select(Plot).where(Plot.valid_to.is_(None)))
        work_type = await session.scalar(select(WorkType).where(WorkType.active))
        assert plot is not None
        assert work_type is not None
        modules = Modules(**{name: True for name in Modules.model_fields})
        ctx = ToolContext(session, me, modules, People(users, me.id), "de")
        today = datetime.now(demo.BERLIN).date()
        entry = {"work_type_id": str(work_type.id), "plot_ids": [str(plot.id)]}
        args: dict[str, dict[str, Any]] = {
            "propose_work_entry": {**entry, "date": today.isoformat()},
            "propose_task": entry,
            "propose_alert": {"category": "other", "plot_id": str(plot.id)},
        }
        span = {"from": (today - timedelta(days=300)).isoformat(), "to": today.isoformat()}

        tools = tools_for(ctx)
        answers = {
            tool.name: str(await call_tool(ctx, tools, tool.name, args.get(tool.name, span)))
            for tool in tools
        }
        proposals = {p.kind: str(p.data) for p in ctx.proposals}
    await engine.dispose()

    assert [name for name, text in {**answers, **proposals}.items() if UNIT in text] == []
    assert proposals.keys() == {"work_entry", "task", "alert"}
    assert [kind for kind, text in proposals.items() if GEWANN not in text] == []
    assert GEWANN in answers["list_plots"]
