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

# Real cadastral parcels in Landau-Nußdorf (Pfalz), about 5 ha, so map, areas and Gewann
# names look like a real farm. Several neighbouring parcels make one plot where a vineyard
# spans them. Only outlines and Gewann names of the official cadastre are used, no owners.
# Source: ALKIS RLP (WFS), © GeoBasis-DE / LVermGeoRP 2026, dl-de/by-2.0.


@dataclass(frozen=True)
class DemoPlot:
    name: str
    field: str
    kind: PlotKind
    outline: tuple[tuple[float, float], ...]  # lon, lat; open ring
    variety: str | None = None
    rootstock: str | None = None
    planted: int | None = None
    crop: tuple[str, str] | None = None  # EPPO code and name of the current season


PLOTS = [
    DemoPlot("Fünfzehn Morgen Riesling", "In den Fünfzehn Morgen", PlotKind.vineyard,
             ((8.102986, 49.228227), (8.104656, 49.228384), (8.104749, 49.227275),
              (8.103088, 49.227022)),
             "Riesling", "SO 4", 2008),  # Flurstück 1985, 1986, 1987, 1988
    DemoPlot("Krebsgewanne Spätburgunder", "In der Krebsgewanne", PlotKind.vineyard,
             ((8.100556, 49.227999), (8.101034, 49.228044), (8.101144, 49.226744),
              (8.100663, 49.226740)),
             "Spätburgunder", "5 BB", 2014),  # Flurstück 1972
    DemoPlot("Krummer Weg Riesling", "Am Krummen Weg", PlotKind.vineyard,
             ((8.100308, 49.229215), (8.100799, 49.229251), (8.100943, 49.228072),
              (8.100454, 49.228026)),
             "Riesling", "Binova", 2019),  # Flurstück 2023
    DemoPlot("Krummer Weg Dornfelder", "Am Krummen Weg", PlotKind.vineyard,
             ((8.098573, 49.229088), (8.099008, 49.229120), (8.099156, 49.227908),
              (8.098719, 49.227888)),
             "Dornfelder", "SO 4", 2003),  # Flurstück 2032
    DemoPlot("Böchinger Pfad Silvaner", "Am Böchinger Pfad obere Gewanne", PlotKind.vineyard,
             ((8.102038, 49.229341), (8.102685, 49.229389), (8.102824, 49.228248),
              (8.102179, 49.228188)),
             "Silvaner", "125 AA", 2011),  # Flurstück 2017
    DemoPlot("Kirchhohl Cabernet Blanc", "An der Kirchhohl", PlotKind.vineyard,
             ((8.103097, 49.226986), (8.103475, 49.227044), (8.103534, 49.225800),
              (8.103154, 49.225786)),
             "Cabernet Blanc", "SO 4", 2023),  # Flurstück 1943
    DemoPlot("Oberer Rans", "Im oberen Rans Südliche Gewanne", PlotKind.arable,
             ((8.094016, 49.228888), (8.094649, 49.228919), (8.094934, 49.227722),
              (8.094288, 49.227700)),
             crop=("TRZAW", "Winterweichweizen")),  # Flurstück 2440
    DemoPlot("Oberer Rans Ost", "Im oberen Rans Südliche Gewanne", PlotKind.arable,
             ((8.095416, 49.228956), (8.095852, 49.228977), (8.096164, 49.227762),
              (8.095718, 49.227748)),
             crop=("ZEAMX", "Mais")),  # Flurstück 2445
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


def _polygon(p: DemoPlot) -> dict[str, object]:
    ring = [list(point) for point in (*p.outline, p.outline[0])]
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
        geometry, area = await measure(session, from_geojson(_polygon(p)))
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
