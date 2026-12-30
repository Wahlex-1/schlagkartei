"""Demo farm with made-up data, e.g. for Apple's review and presentations (ADR-062).

Only on a server with `DEMO_MODE=true`, so it can never touch a real farm:

    python -m app.cli demo-seed --password <web password of "demo">
    python -m app.cli demo-codes --count 3 --days 30
"""

import contextlib
import math
import random
import uuid
from dataclasses import dataclass
from datetime import UTC, date, datetime, time, timedelta
from decimal import Decimal
from urllib.parse import urlencode
from zoneinfo import ZoneInfo

import httpx
from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.auth.security import hash_password, hash_token, new_secret
from app.bvl import service as bvl_service
from app.config import Settings
from app.farm import FARM_SETTINGS_KEY, FARM_TYPE_KEY, MODULES_KEY
from app.fertilising import zones
from app.geo import from_geojson, measure
from app.models import (
    Agreement,
    AgreementKind,
    Alert,
    AlertCategory,
    BvlProduct,
    CompensationPayer,
    CostRate,
    CostSubject,
    EnrollmentToken,
    FarmSetting,
    FertiliserNeed,
    FertiliserRecord,
    LandParcel,
    Lease,
    Lessor,
    Machine,
    MachineEvent,
    MachineEventKind,
    MachineKind,
    MaintenanceItem,
    NeedKindColumn,
    Plot,
    PlotCrop,
    PlotKind,
    PlotSeason,
    PloughSwap,
    Product,
    ProductKind,
    ProductPrice,
    ProductSource,
    ProductUnit,
    SprayApplication,
    SprayApplicationItem,
    SprayApplicationPlot,
    StockMovement,
    StockMovementKind,
    Task,
    TaskPriority,
    Tenure,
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
from app.reports.service import season_of
from app.tasks.materials import TaskTreatmentIn, material_row, treatment_row

BERLIN = ZoneInfo("Europe/Berlin")
DEMO_ADMIN = "demo"
# The demo shows every module a farm might use (ADR-093), except the private Weingut one.
DEMO_MODULES = {
    "leases": True,
    "fertilising": True,
    "costs": True,
    "plot_description": True,
    "harvest": True,
}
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

# A demo working day: 8 hours in the field plus the way there.
DEMO_DAY_S = 8 * 3600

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
# Silage maize is chopped in September, the soil is worked after that.
MAIZE_WORK = [
    *ARABLE_WORK[:2],
    ("chopping", 9, 3, 0.6, 1, "tractor"),
    ("tillage", 9, 14, 0.9, 1, "tractor"),
]


# Plant protection of the season, checked against the BVL authorisations (data of
# 01.12.2026): every product is authorised for the crop, the pest and the BBCH stage,
# the dose is the authorised one of that stage, the waiting periods end long before the
# harvest. Registration number, name as in the BVL, unit.
PRODUCTS = {
    "folpan": ("024256-00", "FOLPAN 500 SC", ProductUnit.l),  # Plasmopara, ES 61: 1,2 l/ha
    "vivando": ("025628-00", "Vivando", ProductUnit.l),  # Oidium, ES 61: 0,16 l/ha
    "profiler": ("026499-00", "Profiler", ProductUnit.kg),  # Plasmopara, BBCH 53-79, ES 71: 2,25
    "talendo": ("025678-60", "TALENDO", ProductUnit.l),  # Oidium, ES 71: 0,3 l/ha
    "ascra": ("008219-00", "Ascra Xpro", ProductUnit.l),  # Weizen BBCH 30-61, 1,5 l/ha
    "spectrum": ("006889-00", "Spectrum Plus", ProductUnit.l),  # Mais Vorauflauf BBCH 00-09
}


@dataclass(frozen=True)
class Treatment:
    bbch: str
    water_l_per_ha: int
    target: str
    doses: tuple[tuple[str, str], ...]  # product key, dose per ha


# Keyed by crop and month of the plant protection work in VINEYARD_WORK / ARABLE_WORK.
TREATMENTS = {
    ("VITVI", 6): Treatment("61", 400, "Peronospora, Oidium",
                            (("folpan", "1.2"), ("vivando", "0.16"))),
    ("VITVI", 7): Treatment("73", 400, "Peronospora, Oidium",
                            (("profiler", "2.25"), ("talendo", "0.3"))),
    ("TRZAW", 4): Treatment("32", 300, "Septoria-Blattdürre, Halmbruch", (("ascra", "1.5"),)),
    ("TRZAW", 5): Treatment("32", 300, "Septoria-Blattdürre, Halmbruch", (("ascra", "1.5"),)),
    ("ZEAMX", 4): Treatment("05", 300, "Unkräuter und Hirsen im Vorauflauf",
                            (("spectrum", "4"),)),
    ("ZEAMX", 5): Treatment("05", 300, "Unkräuter und Hirsen im Vorauflauf",
                            (("spectrum", "4"),)),
}  # fmt: skip
# First treatment of the next season: base doses (before ES 61).
NEXT_TREATMENT = (("folpan", "0.6"), ("vivando", "0.08"))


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
    from app import demo_fields, demo_harvest  # build on this module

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
        FarmSetting(key=MODULES_KEY, value=DEMO_MODULES),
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
                    season=season_of(today),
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
        if p.crop and p.crop[0] == "ZEAMX":
            work = MAIZE_WORK
        for key, month, day, hours_per_ha, crew_size, machine in work:
            if key not in types:
                continue
            day_of = _season_date(month, day, today) + timedelta(days=rng.randint(0, 6))
            crew = people[:crew_size] if crew_size <= len(people) else people
            helpers = max(0, crew_size - len(crew))
            size = float(plot.area_m2_calc)
            per_person = hours_per_ha * size / 10_000 / crew_size * rng.uniform(0.85, 1.2)
            seconds = max(600, int(per_person * 3600))
            # A long job is spread over days of at most a working day each, ending on
            # the drawn day; the plot's area is shared so each pass counts it once.
            days = math.ceil(seconds / DEMO_DAY_S)
            used = machines[machine] if machine else None
            area_left = plot.area_m2_calc
            for part in range(days):
                part_s = seconds // days + (seconds % days if part == days - 1 else 0)
                area = (
                    area_left
                    if part == days - 1
                    else (plot.area_m2_calc * part_s / seconds).quantize(Decimal("0.1"))
                )
                area_left -= area
                start = datetime.combine(
                    day_of - timedelta(days=days - 1 - part), time(7, 30), BERLIN
                ).astimezone(UTC)
                end = start + timedelta(seconds=part_s + 900)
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
                            field_time_s=part_s,
                            transit_time_s=900,
                            worked_area_m2=area,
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
    sprayed = await _protection(session, today)
    await _land(session, [plot for _, plot in plots], today)
    await _fertilising(session, today)
    await _descriptions(session, [plot for _, plot in plots], today)
    await _costs(session)
    await _fixed_prices(session)
    fields = await demo_fields.add(session, today)
    await demo_harvest.add(session, today, staff)
    await session.commit()
    return (
        f"{len(plots)} Schläge, {len(people) + 1} Personen, {entries} Arbeitseinträge, "
        f"{sprayed}, dazu {fields} angelegt."
    )


async def protection(session: AsyncSession, settings: Settings) -> str:
    """Adds plant protection, stock and machine upkeep to a demo farm seeded without them."""
    _check(settings)
    if not await session.scalar(select(func.count()).select_from(Plot)):
        raise NotDemo("Erst den Musterbetrieb anlegen (demo-seed).")
    if await session.scalar(select(func.count()).select_from(Product)):
        raise NotDemo("Es gibt schon Mittel; der Pflanzenschutz wird nur einmal angelegt.")
    summary = await _protection(session, datetime.now(BERLIN).date())
    await session.commit()
    return f"{summary} angelegt."


async def _protection(session: AsyncSession, today: date) -> str:
    """Spray records for the plant protection work already booked, the stock behind them,
    a task for the next season and the upkeep of the machines."""
    admin = await session.scalar(select(User).where(User.username == DEMO_ADMIN))
    staff = await session.scalar(select(User).where(User.display_name == DEMO_STAFF))
    if admin is None or staff is None:
        raise NotDemo("Erst den Musterbetrieb anlegen (demo-seed).")
    ctx = await bvl_service.farm_context(session)
    products: dict[str, Product] = {}
    for key, (number, name, unit) in PRODUCTS.items():
        bvl = await session.get(BvlProduct, number)
        product = Product(
            kind=ProductKind.ppp,
            name=bvl.name if bvl else name,
            registration_number=number,
            manufacturer=bvl.manufacturer if bvl else None,
            unit=unit,
            source=ProductSource.bvl,
        )
        # Without BVL data (yet) the nightly refresh fills in the uses later.
        bvl_service.apply_values(product, bvl_service.product_values(bvl, ctx))
        session.add(product)
        products[key] = product
    await session.flush()

    crops = {c.plot_id: c.crop_eppo_code for c in await session.scalars(select(PlotCrop))}
    plots = {p.id: p for p in await session.scalars(select(Plot))}
    spray_type = await session.scalar(select(WorkType).where(WorkType.key == "plant_protection"))
    # Only the work the demo seed booked: valid and not reversed since.
    reversed_ids = select(WorkSession.corrects_id).where(WorkSession.corrects_id.is_not(None))
    records = (
        list(
            await session.scalars(
                select(WorkRecord)
                .join(WorkSession, WorkSession.id == WorkRecord.session_id)
                .where(
                    WorkRecord.work_type_id == spray_type.id,
                    WorkRecord.plot_id.is_not(None),
                    WorkSession.is_reversal.is_(False),
                    WorkSession.id.not_in(reversed_ids),
                    WorkSession.created_by == staff.id,
                    WorkSession.source == WorkSource.manual,
                )
                .order_by(WorkRecord.started_at)
            )
        )
        if spray_type
        else []
    )
    sprayer = await session.scalar(
        select(Machine).where(Machine.kind == MachineKind.sprayer).order_by(Machine.id).limit(1)
    )
    used: dict[str, Decimal] = {}
    applications = 0
    first_use: datetime | None = None
    for record in records:
        if record.plot_id is None:
            continue
        plot = plots[record.plot_id]
        crop = "VITVI" if plot.kind == PlotKind.vineyard else crops.get(plot.id)
        local = record.started_at.astimezone(BERLIN)
        treatment = TREATMENTS.get((crop or "", local.month))
        if treatment is None:
            continue
        area = Decimal(plot.area_m2_calc)
        application = SprayApplication(
            applicator_user_id=record.user_id,
            implement_id=sprayer.id if sprayer else None,
            started_at=record.started_at,
            ended_at=record.ended_at,
            bbch_stage=treatment.bbch,
            water_l_per_ha=Decimal(treatment.water_l_per_ha),
            target=treatment.target,
            weather_note="trocken, kaum Wind",
            created_by=record.user_id,
        )
        session.add(application)
        await session.flush()
        session.add(
            SprayApplicationPlot(
                application_id=application.id,
                plot_id=plot.id,
                treated_area_m2=area,
                crop_eppo_code=crop,
            )
        )
        for key, dose in treatment.doses:
            product = products[key]
            total = (Decimal(dose) * area / 10_000).quantize(Decimal("0.001"))
            session.add(
                SprayApplicationItem(
                    application_id=application.id,
                    product_id=product.id,
                    dose_per_ha=Decimal(dose),
                    total_quantity=total,
                    product_name=product.name,
                    registration_number=product.registration_number,
                )
            )
            session.add(
                StockMovement(
                    product_id=product.id,
                    kind=StockMovementKind.consumption,
                    quantity=-total,
                    ts=record.ended_at or record.started_at,
                    spray_application_id=application.id,
                    created_by=record.user_id,
                )
            )
            used[key] = used.get(key, Decimal(0)) + total
        first_use = first_use or record.started_at
        applications += 1

    # Bought before the season: what was used, rounded up, and one unit more.
    bought = (first_use or datetime.now(UTC)).astimezone(BERLIN).replace(month=3, day=1)
    for key, product in products.items():
        quantity = math.ceil(used.get(key, Decimal(0))) + 1
        session.add(
            StockMovement(
                product_id=product.id,
                kind=StockMovementKind.purchase,
                quantity=Decimal(quantity),
                ts=bought.astimezone(UTC),
                created_by=admin.id,
            )
        )

    vineyards = [p for p in plots.values() if p.kind == PlotKind.vineyard and p.active]
    may = date(today.year, 5, 20)
    if spray_type is not None:
        coming = TaskTreatmentIn(water_l_per_ha=Decimal(400), tank_volume_l=Decimal(1000))
        session.add(
            Task(
                work_type_id=spray_type.id,
                plot_ids=[p.id for p in vineyards],
                due_date=may if may > today else date(today.year + 1, 5, 20),
                notes="Erste Behandlung nach dem Austrieb.",
                materials=[
                    material_row(products[key], Decimal(dose)) for key, dose in NEXT_TREATMENT
                ],
                treatment=treatment_row(coming),
            )
        )

    await _upkeep(session, today, admin, staff)
    return f"{len(products)} Mittel, {applications} Pflanzenschutz-Anwendungen"


async def extras(
    session: AsyncSession, settings: Settings, transport: httpx.AsyncBaseTransport | None = None
) -> str:
    """Brings a demo farm seeded earlier up to date: modules on, leases, fertilising
    and the arable plots added where missing. Safe to run again."""
    from app import demo_fields, demo_harvest  # build on this module

    _check(settings)
    by_name = {p.name: p for p in await session.scalars(select(Plot).where(Plot.active))}
    if not by_name:
        raise NotDemo("Erst den Musterbetrieb anlegen (demo-seed).")
    today = datetime.now(BERLIN).date()
    done = []
    setting = await session.scalar(select(FarmSetting).where(FarmSetting.key == MODULES_KEY))
    if setting is None:
        session.add(FarmSetting(key=MODULES_KEY, value=DEMO_MODULES))
    else:
        setting.value = {**setting.value, **DEMO_MODULES}
    done.append("Module an")
    if not await session.scalar(select(func.count()).select_from(LandParcel)):
        await _land(session, [by_name[p.name] for p in PLOTS if p.name in by_name], today)
        done.append("Pacht")
    if not await session.scalar(select(func.count()).select_from(FertiliserNeed)):
        await _fertilising(session, today)
        done.append("Düngung")
        # Red and yellow areas of the state; without its service the plots count as
        # outside until the fertilising page refreshes them.
        with contextlib.suppress(zones.ZonesUnavailable):
            await zones.refresh(session, transport)
    if not await session.scalar(select(func.count()).select_from(CostRate)):
        await _costs(session)
        done.append("Kosten")
    await _fixed_prices(session)
    if not await session.scalar(select(func.count()).select_from(PlotSeason)):
        await _descriptions(session, list(by_name.values()), today)
        done.append("Schlagbeschreibung")
    if not await demo_fields.present(session):
        done.append(await demo_fields.add(session, today))
        with contextlib.suppress(zones.ZonesUnavailable):
            await zones.refresh(session, transport)
    if not await demo_harvest.present(session):
        staff = await session.scalar(select(User).where(User.display_name == DEMO_STAFF))
        if staff is not None:
            done.append(await demo_harvest.add(session, today, staff))
    await session.commit()
    return ", ".join(done) + " angelegt."


# Yearly plot description (ADR-099): training with canes and soil, in turn.
DEMO_TRAININGS = [("flat_bow", 1), ("half_bow", 2), ("minimal", None), ("cordon", None)]
DEMO_SOILS = ["alternate_green", "all_green", "alternate_green", "all_open"]


async def _descriptions(session: AsyncSession, plots: list[Plot], today: date) -> None:
    """Last wine year for every plot, the running one for all but the last vineyard,
    so the yearly question on the overview has something to ask."""
    running = season_of(today)
    last = next((p for p in reversed(plots) if p.kind == PlotKind.vineyard), None)
    for i, plot in enumerate(plots):
        training, canes = DEMO_TRAININGS[i % len(DEMO_TRAININGS)]
        arable = plot.kind == PlotKind.arable
        years = [running - 1] if plot is last else [running - 1, running]
        for year in years:
            session.add(
                PlotSeason(
                    plot_id=plot.id,
                    season=year,
                    training=None if arable else training,
                    training_canes=None if arable else canes,
                    soil="mulch_till" if arable else DEMO_SOILS[i % len(DEMO_SOILS)],
                    catch_crop="keine" if arable else None,
                )
            )


# Machine values for the machine rate (ADR-077): price, years, hours a year, meter reading.
DEMO_MACHINE_COSTS = {
    MachineKind.tractor: (Decimal(68_000), 12, 450, Decimal("1640.0")),
    MachineKind.sprayer: (Decimal(29_000), 10, 160, Decimal("412.0")),
    MachineKind.implement: (Decimal(8_500), 10, 120, Decimal("230.0")),
}


async def _costs(session: AsyncSession) -> None:
    """Hourly rates for the roles and purchase values of the machines, so the reports
    show costs and not 0 € (module Kosten, ADR-077)."""
    start = date(2020, 1, 1)
    session.add_all([
        CostRate(subject_type=CostSubject.role, role=UserRole.admin,
                 rate_per_hour=Decimal("32.00"), valid_from=start),
        CostRate(subject_type=CostSubject.role, role=UserRole.staff,
                 rate_per_hour=Decimal("24.50"), valid_from=start),
        CostRate(subject_type=CostSubject.role, role=UserRole.seasonal,
                 rate_per_hour=Decimal("17.80"), valid_from=start),
        CostRate(subject_type=CostSubject.helper, rate_per_hour=Decimal("16.50"),
                 valid_from=start),
    ])  # fmt: skip
    await _prices(session)
    for machine in await session.scalars(select(Machine)):
        values = DEMO_MACHINE_COSTS.get(machine.kind) if machine.kind else None
        if values is None or machine.purchase_price is not None:
            continue
        price, years, hours, meter = values
        machine.purchase_price, machine.service_life_years = price, years
        machine.annual_hours, machine.purchase_date = hours, date(2019, 3, 1)
        if machine.hour_meter_start is None:
            machine.hour_meter_start = meter
    await session.flush()


# Purchase prices of the plant protection products, EUR per l or kg.
DEMO_PRICES = {
    "024256-00": "14.50", "025628-00": "95.00", "026499-00": "28.00",
    "025678-60": "120.00", "008219-00": "42.00", "006889-00": "31.00",
}  # fmt: skip


async def _prices(session: AsyncSession) -> None:
    """A small priced opening stock before the first use, so the reports value the
    products; the existing purchases stay as they are (rule 2)."""
    if await session.scalar(
        select(func.count()).select_from(StockMovement).where(StockMovement.unit_price.is_not(None))
    ):
        return
    admin = await session.scalar(select(User).where(User.username == DEMO_ADMIN))
    first = await session.scalar(select(func.min(StockMovement.ts)))
    if admin is None or first is None:
        return
    for product in await session.scalars(select(Product).where(Product.kind == ProductKind.ppp)):
        price = DEMO_PRICES.get(product.registration_number or "")
        if price is None:
            continue
        session.add(
            StockMovement(
                product_id=product.id,
                kind=StockMovementKind.purchase,
                quantity=Decimal(1),
                unit_price=Decimal(price),
                ts=first - timedelta(days=30),
                created_by=admin.id,
                notes="Anfangsbestand",
            )
        )
    await session.flush()


# Fertilisers of the RLP list used in the demo: name -> (N, N effect %, P2O5, K2O) per dt.
DEMO_FERTILISERS = {
    "KAS": ("27", "100", "0", "0"),
    "NPK 15+15+15": ("15", "100", "15", "15"),
    "Rindergülle 7,5% TM": ("0.36", "60", "0.15", "0.47"),
}
# Fixed prices of the fertilisers, EUR per kg (ADR-110).
DEMO_FERTILISER_PRICES = {
    "KAS": "0.36", "NPK 15+15+15": "0.52", "Rindergülle 7,5% TM": "0.004",
}  # fmt: skip


async def _fixed_prices(session: AsyncSession) -> None:
    """Nothing was bought into the demo stock, so the fertilisers get a fixed price;
    without one the reports would show them as missing in the costs."""
    if await session.scalar(select(func.count()).select_from(ProductPrice)):
        return
    for product in await session.scalars(
        select(Product).where(Product.name.in_(DEMO_FERTILISER_PRICES))
    ):
        session.add(
            ProductPrice(
                product_id=product.id,
                price=Decimal(DEMO_FERTILISER_PRICES[product.name]),
                valid_from=date(2000, 1, 1),
            )
        )
    await session.flush()


DEMO_VINE_NEED = {
    "yield_class": "bis 14 t/ha",
    "soil": "mittel-schwer, 1,8 bis 3 % Humus",
    "growth": "mittel",
    "soil_care": "etablierte Dauerbegrünung (Gräser, Nichtlegum.)",
    "alleys": "jede",
}


async def _fertilising(session: AsyncSession, today: date) -> None:
    """Needs, records of the past season and tasks for spring (ADR-091, ADR-124), so the
    fertilising pages, the evaluation and a task "Düngen" have something to show."""
    staff = await session.scalar(select(User).where(User.display_name == DEMO_STAFF))
    if staff is None:
        raise NotDemo("Erst den Musterbetrieb anlegen (demo-seed).")
    plots = {p.name: p for p in await session.scalars(select(Plot).where(Plot.active))}
    vines = [plots[p.name] for p in PLOTS if p.kind == PlotKind.vineyard and p.name in plots]
    wheat, maize = plots.get("Oberer Rans"), plots.get("Oberer Rans Ost")
    products = {}
    for name, (n, effect, p2o5, k2o) in DEMO_FERTILISERS.items():
        product = Product(
            kind=ProductKind.fertilizer, unit=ProductUnit.kg, source=ProductSource.manual,
            name=name, n_per_dt=Decimal(n), n_effect_pct=Decimal(effect),
            p2o5_per_dt=Decimal(p2o5), k2o_per_dt=Decimal(k2o),
            solid_organic=False,
        )  # fmt: skip
        session.add(product)
        products[name] = product
    await session.flush()

    # The season just harvested and the coming one, with the same sheet each.
    last = today.year if today.month >= 8 else today.year - 1
    coming = last + 1
    for season, determined in ((last, date(last, 2, 20)), (coming, today)):
        session.add(FertiliserNeed(
            season=season, name="Weinberge", kind=NeedKindColumn.vineyard,
            plot_ids=[p.id for p in vines], inputs=DEMO_VINE_NEED, determined_on=determined,
        ))  # fmt: skip
        if wheat is not None:
            session.add(FertiliserNeed(
                season=season, name=wheat.name, kind=NeedKindColumn.arable, plot_ids=[wheat.id],
                inputs={"crop": "Winterweizen A,B", "target_yield_dt": 80,
                        "previous_crop": "Getreide, Mais", "nmin": 35},
                determined_on=determined,
            ))  # fmt: skip
        if maize is not None:
            session.add(FertiliserNeed(
                season=season, name=maize.name, kind=NeedKindColumn.arable, plot_ids=[maize.id],
                inputs={"crop": "Silomais, 28-30 % TM", "target_yield_dt": 450,
                        "previous_crop": "Getreide, Mais", "nmin": 40},
                determined_on=determined,
            ))  # fmt: skip

    def record(plot: Plot, product: str, day: date, kg: int) -> FertiliserRecord:
        p = products[product]
        return FertiliserRecord(
            plot_id=plot.id, product_id=p.id, applied_on=day, season=last,
            amount_kg_per_ha=Decimal(kg), area_m2=plot.area_m2_calc,
            applicator_user_id=staff.id, created_by=staff.id,
            # Recorded the evening after, as the DüV asks (within two days).
            created_at=datetime.combine(day + timedelta(days=1), time(19), BERLIN),
            product_name=p.name, n_per_dt=p.n_per_dt, n_effect_pct=p.n_effect_pct,
            p2o5_per_dt=p.p2o5_per_dt, k2o_per_dt=p.k2o_per_dt,
        )  # fmt: skip

    rows = [record(p, "NPK 15+15+15", date(last, 4, 22), 200) for p in vines]
    if wheat is not None:
        rows += [record(wheat, "KAS", date(last, 3, 12), 220),
                 record(wheat, "KAS", date(last, 4, 18), 180),
                 record(wheat, "KAS", date(last, 5, 20), 110)]  # fmt: skip
    if maize is not None:
        rows.append(record(maize, "Rindergülle 7,5% TM", date(last, 4, 28), 25_000))
    session.add_all(rows)

    # Spring: the first dose on the wheat as a task on the phones, the one on the vines
    # still a draft.
    work_type = await session.scalar(select(WorkType).where(WorkType.key == "fertilising"))
    doses = [("NPK 15+15+15", vines, date(coming, 4, 20), "Nach dem Austrieb", False)]
    if wheat is not None:
        doses.append(("KAS", [wheat], date(coming, 3, 10), "Erste Gabe, vor der Bestockung", True))
    for name, treated, day, notes, released in doses:
        if work_type is None:
            break
        session.add(Task(
            work_type_id=work_type.id, plot_ids=[p.id for p in treated], due_date=day,
            notes=notes, released=released,
            materials=[material_row(products[name], Decimal(200), fertilising=True)],
        ))  # fmt: skip
    await session.flush()


async def _land(session: AsyncSession, plots: list[Plot], today: date) -> None:
    """Made-up leases and a two-step plough swap on the demo plots (ADR-089)."""
    tenures = [Tenure.owned, Tenure.leased, Tenure.leased, Tenure.leased, Tenure.owned,
               Tenure.swapped_in]  # fmt: skip
    parcels = [
        LandParcel(
            district_number="9999",
            district="Musterdorf",
            parcel_number=f"{1200 + 7 * i}",
            area_m2=plot.area_m2_calc,
            tenure=tenure,
            geometry=func.ST_Multi(plot.geometry),
            note="Musterdaten",
        )
        for i, (plot, tenure) in enumerate(zip(plots, tenures, strict=False))
    ]
    # The middle step of the swap chain is no plot of ours: given on at once.
    middle = LandParcel(district_number="9999", district="Musterdorf", parcel_number="1455/2",
                        area_m2=Decimal("1830.0"), tenure=Tenure.swapped_in)  # fmt: skip
    lessors = [
        Lessor(name="Beispiel Hildegard", address="Kirchgasse 4, 55555 Musterdorf"),
        Lessor(name="Muster Karl", phone="06341 000000"),
        Lessor(name="Erbengemeinschaft Probst", note="Zahlung an Frau Probst-Lang"),
    ]
    contract = Agreement(kind=AgreementKind.written, title="Pachtvertrag Beispiel 2015",
                         partner="Beispiel Hildegard", concluded_on=date(2015, 9, 1))  # fmt: skip
    oral = Agreement(kind=AgreementKind.oral, title="Pflugtausch Nachbar Hans",
                     partner="Nachbar Hans", concluded_on=date(2021, 10, 15),
                     note="Per Handschlag: wir zahlen 40 € im Jahr Ausgleich, "
                          "Pfähle bleiben stehen.")  # fmt: skip
    session.add_all([*parcels, middle, *lessors, contract, oral])
    await session.flush()
    year = today.year
    session.add_all([
        Lease(land_parcel_id=parcels[1].id, lessor_id=lessors[0].id, agreement_id=contract.id,
              starts_on=date(2015, 11, 11), ends_on=date(2024, 11, 11), renews_years=1,
              notice_months=12, rent_per_a=Decimal("6")),
        Lease(land_parcel_id=parcels[2].id, lessor_id=lessors[1].id,
              starts_on=date(2018, 11, 11), ends_on=date(year + 1, 11, 11),
              rent_per_year=Decimal("250"), note="Mündlich, Vertrag fehlt noch"),
        Lease(land_parcel_id=parcels[3].id, lessor_id=lessors[2].id,
              starts_on=date(2020, 11, 11), ends_on=date(2032, 11, 11),
              rent_per_a=Decimal("5.5")),
        PloughSwap(given_parcel_id=parcels[4].id, received_parcel_id=middle.id,
                   partner="Nachbar Hans", agreement_id=oral.id, starts_on=date(2021, 11, 11),
                   compensation_per_year=Decimal("40"),
                   compensation_payer=CompensationPayer.farm),
        PloughSwap(given_parcel_id=middle.id, received_parcel_id=parcels[5].id,
                   partner="Weingut Beispielhof", starts_on=date(2021, 11, 11),
                   note="Weitergetauscht, damit wir am Stück arbeiten können."),
    ])  # fmt: skip


async def _upkeep(session: AsyncSession, today: date, admin: User, staff: User) -> None:
    """Maintenance items with their last service, and one open defect."""
    machines = {m.kind: m for m in await session.scalars(select(Machine))}
    now = datetime.combine(today, time(9), BERLIN).astimezone(UTC)
    items = [
        # machine, title, interval hours, interval days, done days ago, hours at service
        (MachineKind.tractor, "Motoröl und Ölfilter wechseln", Decimal(250), None, 330,
         Decimal("1520.0")),
        (MachineKind.sprayer, "Düsen, Filter und Manometer prüfen", None, 365, 355, None),
        (MachineKind.sprayer, "Gerätekontrolle Pflanzenschutzgerät", None, 3 * 365, 600, None),
        (MachineKind.implement, "Schlegel und Lager prüfen", None, 365, 200, None),
    ]  # fmt: skip
    for kind, title, hours, days, ago, at in items:
        machine = machines.get(kind)
        if machine is None:
            continue
        item = MaintenanceItem(
            machine_id=machine.id, title=title, interval_hours=hours, interval_days=days
        )
        session.add(item)
        await session.flush()
        session.add(
            MachineEvent(
                machine_id=machine.id,
                kind=MachineEventKind.maintenance_done,
                ts=now - timedelta(days=ago),
                hours=at,
                maintenance_item_id=item.id,
                created_by=admin.id,
            )
        )
    mulcher = machines.get(MachineKind.implement)
    if mulcher is not None:
        session.add(
            MachineEvent(
                machine_id=mulcher.id,
                kind=MachineEventKind.defect,
                ts=now - timedelta(days=2),
                text="Ein Schlegel fehlt, Mulcher läuft unruhig.",
                created_by=staff.id,
            )
        )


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
