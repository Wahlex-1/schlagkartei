"""Demo farm with made-up data, e.g. for Apple's review and presentations (ADR-062).

Only on a server with `DEMO_MODE=true`, so it can never touch a real farm:

    python -m app.cli demo-seed --password <web password of "demo">
    python -m app.cli demo-codes --count 3 --days 30
"""

import random
import uuid
from dataclasses import dataclass
from datetime import UTC, date, datetime, time, timedelta
from decimal import Decimal
from urllib.parse import urlencode
from zoneinfo import ZoneInfo

from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.auth.security import hash_password, hash_token, new_secret
from app.config import Settings
from app.farm import FARM_SETTINGS_KEY, FARM_TYPE_KEY
from app.geo import from_geojson, measure
from app.models import (
    Alert,
    AlertCategory,
    EnrollmentToken,
    FarmSetting,
    Machine,
    MachineKind,
    Plot,
    PlotCrop,
    PlotKind,
    Task,
    TaskPriority,
    User,
    UserRole,
    Variety,
    VarietyColor,
    WorkRecord,
    WorkSession,
    WorkSource,
    WorkType,
)
from app.plots.naming import refresh_field_labels

BERLIN = ZoneInfo("Europe/Berlin")
DEMO_ADMIN = "demo"
# The person the demo codes sign in; staff sees work, plant protection and alerts.
DEMO_STAFF = "Max Muster"

# A made-up corner of Rheinhessen; the outlines are rectangles, not real parcels.
ORIGIN = (8.0500, 49.8500)  # lon, lat
M_LON = 1 / 71_700  # degrees per metre at this latitude
M_LAT = 1 / 111_200


@dataclass(frozen=True)
class DemoPlot:
    name: str
    field: str
    kind: PlotKind
    x: float  # metres east of ORIGIN
    y: float  # metres north of ORIGIN
    width: float
    height: float
    variety: str | None = None
    rootstock: str | None = None
    planted: int | None = None
    crop: tuple[str, str] | None = None  # EPPO code and name of the current season


PLOTS = [
    DemoPlot("Sonnenhang Riesling", "Am Sonnenhang", PlotKind.vineyard, 0, 0, 120, 60,
             "Riesling", "SO 4", 2008),
    DemoPlot("Sonnenhang Spätburgunder", "Am Sonnenhang", PlotKind.vineyard, 0, 70, 90, 55,
             "Spätburgunder", "5 BB", 2014),
    DemoPlot("Kirchberg Riesling", "Am Kirchberg", PlotKind.vineyard, 160, 20, 140, 45,
             "Riesling", "Binova", 2019),
    DemoPlot("Kirchberg Dornfelder", "Am Kirchberg", PlotKind.vineyard, 160, 75, 80, 50,
             "Dornfelder", "SO 4", 2003),
    DemoPlot("Steinweg Silvaner", "Im Steinweg", PlotKind.vineyard, 320, 0, 100, 70,
             "Silvaner", "125 AA", 2011),
    DemoPlot("Steinweg Cabernet Blanc", "Im Steinweg", PlotKind.vineyard, 320, 80, 70, 45,
             "Cabernet Blanc", "SO 4", 2023),
    DemoPlot("Langgewann", "Im Langgewann", PlotKind.arable, 0, 160, 260, 110,
             crop=("TRZAW", "Winterweichweizen")),
    DemoPlot("Hinterm Hof", "Hinterm Hof", PlotKind.arable, 290, 160, 140, 90,
             crop=("ZEAMX", "Mais")),
]  # fmt: skip

VARIETIES = {
    "Riesling": VarietyColor.white,
    "Spätburgunder": VarietyColor.red,
    "Dornfelder": VarietyColor.red,
    "Silvaner": VarietyColor.white,
    "Cabernet Blanc": VarietyColor.white,
}

# (work type key, month, day, hours per ha per person, crew size, machine)
VINEYARD_WORK = [
    ("pruning", 1, 12, 38.0, 3, None),
    ("wood_removal", 2, 9, 22.0, 2, None),
    ("tying", 3, 16, 18.0, 3, None),
    ("shoot_thinning", 5, 11, 16.0, 3, None),
    ("mulching", 5, 25, 1.1, 1, "tractor"),
    ("plant_protection", 6, 2, 0.5, 1, "sprayer"),
    ("tucking", 6, 14, 7.0, 3, None),
    ("hedging", 6, 28, 0.8, 1, "tractor"),
    ("plant_protection", 7, 1, 0.5, 1, "sprayer"),
    ("leaf_removal_hand", 7, 20, 12.0, 2, None),
    ("hand_harvest", 9, 22, 55.0, 6, None),
    ("pruning", 11, 20, 38.0, 3, None),
]
ARABLE_WORK = [
    ("fertilising", 3, 10, 0.4, 1, "tractor"),
    ("plant_protection", 4, 28, 0.3, 1, "sprayer"),
    ("arable_harvest", 7, 24, 0.6, 1, "tractor"),
    ("tillage", 9, 5, 0.9, 1, "tractor"),
]


class NotDemo(RuntimeError):
    pass


def _check(settings: Settings) -> None:
    if not settings.demo_mode:
        raise NotDemo("Nur auf einem Demo-Server mit DEMO_MODE=true.")


def _rectangle(p: DemoPlot) -> dict[str, object]:
    lon0, lat0 = ORIGIN
    x0, y0 = lon0 + p.x * M_LON, lat0 + p.y * M_LAT
    x1, y1 = x0 + p.width * M_LON, y0 + p.height * M_LAT
    ring = [[x0, y0], [x1, y0], [x1, y1], [x0, y1], [x0, y0]]
    return {"type": "Polygon", "coordinates": [ring]}


def _season_date(month: int, day: int, today: date) -> date:
    """The last time this day of the year lay in the past."""
    d = date(today.year, month, day)
    return d if d < today else date(today.year - 1, month, day)


async def seed(session: AsyncSession, settings: Settings, password: str) -> str:
    """Fills an empty demo database; returns a summary."""
    _check(settings)
    if await session.scalar(select(func.count()).select_from(Plot)):
        raise NotDemo("Es gibt schon Schläge; der Musterbetrieb wird nur einmal angelegt.")
    rng = random.Random(2026)  # noqa: S311 - made-up numbers, nothing secret
    today = datetime.now(BERLIN).date()

    session.add_all([
        FarmSetting(key=FARM_SETTINGS_KEY, value={
            "name": "Musterweingut GbR (Demo)",
            "address": "Musterstraße 1, 55555 Musterdorf",
            "farm_number": "00 000 0000",
        }),
        FarmSetting(key=FARM_TYPE_KEY, value={"vineyard": True, "arable": True}),
    ])  # fmt: skip
    admin = User(
        username=DEMO_ADMIN,
        display_name="Erika Muster",
        role=UserRole.admin,
        password_hash=hash_password(password),
        can_lead_crew=True,
    )
    staff = User(display_name=DEMO_STAFF, role=UserRole.staff, can_lead_crew=True)
    seasonal = [
        User(display_name=name, role=UserRole.seasonal, language=lang)
        for name, lang in (("Ana Popescu", "ro"), ("Piotr Nowak", "pl"), ("Jonas Beispiel", "de"))
    ]
    session.add_all([admin, staff, *seasonal])

    varieties = {name: Variety(name=name, color=color) for name, color in VARIETIES.items()}
    session.add_all(varieties.values())
    machines = {
        "tractor": Machine(name="Schmalspurschlepper", kind=MachineKind.tractor,
                           hour_meter_start=Decimal("1520.0")),
        "sprayer": Machine(name="Tunnelsprühgerät", kind=MachineKind.sprayer),
        "mulcher": Machine(name="Mulcher", kind=MachineKind.implement),
    }  # fmt: skip
    session.add_all(machines.values())
    await session.flush()

    plots: list[tuple[DemoPlot, Plot]] = []
    for p in PLOTS:
        geometry, area = await measure(session, from_geojson(_rectangle(p)))
        plot = Plot(
            name=p.name,
            field_name=p.field,
            kind=p.kind,
            geometry=geometry,
            area_m2_calc=area,
            variety_id=varieties[p.variety].id if p.variety else None,
            rootstock=p.rootstock,
            planting_year=p.planted,
            row_spacing_m=Decimal("2.00") if p.kind == PlotKind.vineyard else None,
            vine_spacing_m=Decimal("1.10") if p.kind == PlotKind.vineyard else None,
            training_system="Drahtrahmen, Flachbogen" if p.kind == PlotKind.vineyard else None,
            valid_from=date(2020, 1, 1),
            notes="Musterdaten",
        )
        session.add(plot)
        plots.append((p, plot))
    await session.flush()
    for p, plot in plots:
        if p.crop:
            session.add(
                PlotCrop(
                    plot_id=plot.id,
                    season=today.year,
                    crop_eppo_code=p.crop[0],
                    crop_name=p.crop[1],
                )
            )
    await refresh_field_labels(session)

    types = {
        t.key: t for t in await session.scalars(select(WorkType).where(WorkType.key.is_not(None)))
    }
    people = [staff, *seasonal]
    entries = 0
    for p, plot in plots:
        work = VINEYARD_WORK if p.kind == PlotKind.vineyard else ARABLE_WORK
        for key, month, day, hours_per_ha, crew_size, machine in work:
            if key not in types:
                continue
            day_of = _season_date(month, day, today) + timedelta(days=rng.randint(0, 6))
            crew = people[:crew_size] if crew_size <= len(people) else people
            helpers = max(0, crew_size - len(crew))
            size = float(plot.area_m2_calc)
            per_person = hours_per_ha * size / 10_000 / crew_size * rng.uniform(0.85, 1.2)
            seconds = max(600, int(per_person * 3600))
            start = datetime.combine(day_of, time(7, 30), BERLIN).astimezone(UTC)
            end = start + timedelta(seconds=seconds + 900)
            used = machines[machine] if machine else None
            work_session = WorkSession(
                crew_user_ids=[u.id for u in crew],
                helpers=helpers,
                work_type_id=types[key].id,
                machine_id=used.id if used and used.kind == MachineKind.tractor else None,
                implement_id=machines["mulcher"].id if key == "mulching" else None,
                started_at=start,
                ended_at=end,
                source=WorkSource.manual,
                created_by=staff.id,
            )
            session.add(work_session)
            await session.flush()
            for person in crew:
                session.add(
                    WorkRecord(
                        session_id=work_session.id,
                        user_id=person.id,
                        plot_id=plot.id,
                        work_type_id=types[key].id,
                        machine_id=work_session.machine_id,
                        implement_id=work_session.implement_id,
                        started_at=start,
                        ended_at=end,
                        field_time_s=seconds,
                        transit_time_s=900,
                        worked_area_m2=plot.area_m2_calc,
                        source=WorkSource.manual,
                    )
                )
            entries += 1

    vineyards = [plot for p, plot in plots if p.kind == PlotKind.vineyard]
    session.add(
        Task(
            title="Rebschnitt fertigstellen",
            work_type_id=types["pruning"].id,
            plot_ids=[plot.id for plot in vineyards[2:5]],
            due_date=today + timedelta(days=21),
            priority=TaskPriority.high,
            assigned_user_ids=[u.id for u in people],
            notes="Bitte zuerst die jungen Anlagen.",
        )
    )
    first = vineyards[0]
    session.add(
        Alert(
            ts=datetime.now(UTC) - timedelta(days=3),
            plot_id=first.id,
            category=AlertCategory.infrastructure,
            subtype_text="Pfahl gebrochen",
            severity=2,
            description="Zeile 12, dritter Pfahl von oben.",
            created_by=staff.id,
        )
    )
    await session.commit()
    return f"{len(plots)} Schläge, {len(people) + 1} Personen, {entries} Arbeitseinträge angelegt."


async def codes(session: AsyncSession, settings: Settings, count: int, days: int) -> list[str]:
    """Sign-in links for the demo staff member, valid for [days] (single use each)."""
    _check(settings)
    staff = await session.scalar(select(User).where(User.display_name == DEMO_STAFF))
    admin = await session.scalar(select(User).where(User.username == DEMO_ADMIN))
    if staff is None or admin is None:
        raise NotDemo("Erst den Musterbetrieb anlegen (demo-seed).")
    links = []
    for _ in range(count):
        token = new_secret()
        session.add(
            EnrollmentToken(
                id=uuid.uuid4(),
                user_id=staff.id,
                token_hash=hash_token(token),
                expires_at=datetime.now(UTC) + timedelta(days=days),
                created_by=admin.id,
            )
        )
        query = urlencode({"server": settings.public_base_url, "token": token})
        links.append(f"schlagkartei://enroll?{query}")
    await session.commit()
    return links
