"""Arable plots of the demo farm (ADR-062, ADR-129).

Five more fields with a crop rotation over two harvest years, and everything the
modules can show for them: work from sowing to harvest, plant protection, needs and
fertiliser records, stock with prices, leases, alerts and the tasks for spring.

All plant protection was checked against the BVL authorisations (data of 01.12.2026):
authorised for the crop, the pest and the BBCH stage, with the authorised dose, water
volume and number of uses, and the waiting periods end before the harvest.
"""

import math
import random
from dataclasses import dataclass
from datetime import UTC, date, datetime, time, timedelta
from decimal import Decimal

from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.bvl import service as bvl_service
from app.demo import BERLIN, DEMO_ADMIN, DEMO_STAFF, PLOTS, DemoPlot, NotDemo, _polygon
from app.geo import from_geojson, measure
from app.models import (
    Alert,
    AlertCategory,
    AlertEvent,
    AlertEventKind,
    AlertSubtype,
    BvlProduct,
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
    WorkRecord,
    WorkSession,
    WorkSource,
    WorkType,
)
from app.plots.naming import refresh_field_labels
from app.reports.service import season_of
from app.stock.service import book_fertiliser
from app.tasks.materials import PlotCropIn, TaskTreatmentIn, material_row, treatment_row


@dataclass(frozen=True)
class Crop:
    code: str
    name: str
    purpose: str | None
    need: str  # option of the need sheet "Ackerbau"
    yield_dt: int
    soil: str


WHEAT = Crop("TRZAW", "Winterweichweizen", "quality_ab", "Winterweizen A,B", 80, "mulch_till")
BARLEY = Crop("HORVW", "Wintergerste", "feed", "Wintergerste", 70, "mulch_till")
SPRING_BARLEY = Crop("HORVS", "Sommergerste", "brewing", "Sommergerste", 55, "plough")
RAPE = Crop("BRSNW", "Winterraps", None, "Winterraps, 91 % TM", 40, "mulch_till")
BEET = Crop("BEAVA", "Zuckerrübe", None, "Zuckerrüben", 650, "mulch_till")
POTATO = Crop("SOLTU", "Kartoffel", "ware", "Kartoffel", 400, "plough")

GRAIN, OILSEED, ROOTS = "Getreide, Mais", "Raps, Körnerlegumin.", "Kartoffeln, Nicht-Kohl-Gemüse"
BEET_LEAVES_LEFT = "Z\u00b4Rüben ohne Blatternte"  # as in the sheet
FROZEN_CATCH_CROP = "abgefrorene Nichtleguminose"


@dataclass(frozen=True)
class Year:
    crop: Crop
    previous: str
    nmin: int
    catch_crop: str = "keine"


@dataclass(frozen=True)
class Field:
    plot: DemoPlot
    harvested: Year  # harvest year that is over
    growing: Year  # the running one


# Cadastral parcels next to the two older arable plots, joined where one field spans
# them. Source as in app/demo.py: ALKIS RLP, © GeoBasis-DE / LVermGeoRP 2026, dl-de/by-2.0.
_SOUTH, _NORTH = "Im oberen Rans Südliche Gewanne", "Im oberen Rans Nördliche Gewanne"
FIELDS = [
    Field(DemoPlot("Langer Acker", _NORTH, PlotKind.arable,
                   ((8.090110, 49.228681), (8.090123, 49.229123), (8.090195, 49.229097),
                    (8.092031, 49.229256), (8.092473, 49.229362), (8.092459, 49.228874),
                    (8.092417, 49.228844), (8.090151, 49.228654))),  # 2374, 2375, 2376
          Year(BEET, GRAIN, 45, FROZEN_CATCH_CROP), Year(SPRING_BARLEY, BEET_LEAVES_LEFT, 40)),
    Field(DemoPlot("Eckacker", _NORTH, PlotKind.arable,
                   ((8.096001, 49.229021), (8.094750, 49.228961), (8.094778, 49.229892),
                    (8.095250, 49.230008), (8.096012, 49.229380))),  # 2358, 2360, 2361
          Year(BARLEY, GRAIN, 30), Year(RAPE, GRAIN, 25)),
    Field(DemoPlot("Oberer Rans Mitte", _SOUTH, PlotKind.arable,
                   ((8.094649, 49.228919), (8.095416, 49.228956), (8.095718, 49.227748),
                    (8.094934, 49.227722))),  # 2441, 2442, 2443, 2444
          Year(WHEAT, OILSEED, 40), Year(BEET, GRAIN, 45, FROZEN_CATCH_CROP)),
    Field(DemoPlot("Spitzacker", _SOUTH, PlotKind.arable,
                   ((8.096460, 49.229007), (8.097562, 49.228081), (8.097645, 49.227802),
                    (8.096615, 49.227777), (8.096293, 49.228999))),  # 2448, 2449, 2450
          Year(RAPE, GRAIN, 25), Year(WHEAT, OILSEED, 45)),
    Field(DemoPlot("Oberer Rans West", _SOUTH, PlotKind.arable,
                   ((8.090189, 49.228619), (8.090945, 49.228680), (8.091147, 49.227570),
                    (8.090369, 49.227564), (8.090308, 49.227599), (8.090140, 49.228583))),
          # 2422, 2423, 2424, 2425, 2426
          Year(POTATO, GRAIN, 45), Year(BARLEY, ROOTS, 35)),
]  # fmt: skip

# key -> registration number, name as in the BVL, unit, EUR per unit
PRODUCTS = {
    "boxer": ("043838-00", "Boxer", ProductUnit.l, "11.50"),
    "input": ("025625-00", "Input Classic", ProductUnit.l, "38.00"),
    "prosaro": ("025662-00", "Prosaro", ProductUnit.l, "45.00"),
    "moddus": ("024212-00", "Moddus", ProductUnit.l, "42.00"),
    "butisan": ("006790-00", "Butisan Gold", ProductUnit.l, "34.00"),
    "tilmor": ("006855-00", "Tilmor", ProductUnit.l, "29.00"),
    "propulse": ("027208-00", "Propulse", ProductUnit.l, "48.00"),
    "goltix": ("007529-00", "GOLTIX TITAN", ProductUnit.l, "37.00"),
    "betanal": ("00A542-00", "Betanal Tandem", ProductUnit.l, "33.00"),
    "infinito": ("025876-00", "Infinito", ProductUnit.l, "24.00"),
    "revus": ("026221-00", "REVUS", ProductUnit.l, "39.00"),
}
# From the RLP list, next to those of app/demo.py: N, N effect %, P2O5, K2O per dt, solid
# organic, EUR per kg.
ASS, TSP, COMPOST = "ASS", "Triplephosphat", "Grüngut-Kompost 59% TM"
FERTILISERS = {
    ASS: ("26", "100", "0", "0", False, "0.41"),
    TSP: ("0", "100", "46", "0", False, "0.58"),
    COMPOST: ("0.68", "3", "0.3", "0.51", True, "0.01"),
}
KAS_PRICE, NPK_PRICE = "0.36", "0.52"
KAS, NPK = "KAS", "NPK 15+15+15"


@dataclass(frozen=True)
class Spray:
    bbch: str
    water: int
    target: str
    doses: tuple[tuple[str, str], ...]


@dataclass(frozen=True)
class Step:
    """One job of a crop; `year` counts from its harvest year."""

    year: int
    month: int
    day: int
    work: str  # key of the work type
    hours_per_ha: float
    implement: str | None = None
    spray: Spray | None = None
    dose: tuple[str, int] | None = None  # fertiliser, kg per ha


def _spray(year: int, month: int, day: int, bbch: str, water: int, target: str,
           *doses: tuple[str, str]) -> Step:  # fmt: skip
    return Step(year, month, day, "plant_protection", 0.3, "sprayer",
                spray=Spray(bbch, water, target, doses))  # fmt: skip


def _dose(month: int, day: int, name: str, kg: int, year: int = 0) -> Step:
    return Step(year, month, day, "fertilising", 0.35, "spreader", dose=(name, kg))


GRASSES_AND_WEEDS = "Windhalm, Einjährige Rispe, zweikeimblättrige Unkräuter"
STEPS: dict[Crop, list[Step]] = {
    WHEAT: [
        _dose(10, 13, TSP, 100, year=-1),
        Step(-1, 10, 14, "cultivating", 0.7, "cultivator"),
        Step(-1, 10, 16, "sowing", 0.8, "drill"),
        _spray(-1, 11, 6, "11", 300, GRASSES_AND_WEEDS, ("boxer", "3")),
        _dose(3, 9, KAS, 220),
        _dose(4, 14, KAS, 180),
        _spray(0, 4, 24, "32", 300, "Septoria-Blattdürre, Halmbruch", ("input", "1.25")),
        _dose(5, 18, KAS, 130),
        _spray(0, 6, 3, "63", 300, "Ährenfusarium", ("prosaro", "1")),
        Step(0, 7, 22, "arable_harvest", 0.6),
        Step(0, 7, 24, "baling", 0.5),
        Step(0, 8, 3, "stubble_cultivation", 0.6, "cultivator"),
    ],
    BARLEY: [
        _dose(9, 23, TSP, 100, year=-1),
        Step(-1, 9, 24, "cultivating", 0.7, "cultivator"),
        Step(-1, 9, 28, "sowing", 0.8, "drill"),
        _spray(-1, 10, 14, "11", 300, GRASSES_AND_WEEDS, ("boxer", "3")),
        _dose(3, 4, KAS, 250),
        _dose(4, 7, KAS, 200),
        _spray(0, 4, 16, "32", 300, "Netzflecken, Rhynchosporium; Halmfestigung",
               ("input", "1.25"), ("moddus", "0.8")),
        Step(0, 6, 29, "arable_harvest", 0.6),
        Step(0, 7, 1, "baling", 0.5),
        Step(0, 7, 8, "stubble_cultivation", 0.6, "cultivator"),
    ],
    RAPE: [
        Step(-1, 8, 20, "cultivating", 0.7, "cultivator"),
        # Rape after cereals may get up to 60 kg N/ha in autumn, 30 of it ammonium (DüV).
        _dose(8, 26, NPK, 200, year=-1),
        Step(-1, 8, 27, "sowing", 0.8, "drill"),
        _spray(-1, 8, 31, "03", 300, "Einjährige ein- und zweikeimblättrige Unkräuter",
               ("butisan", "2.5")),
        _spray(-1, 10, 6, "15", 300, "Phoma, Winterfestigkeit", ("tilmor", "1.2")),
        _dose(2, 24, ASS, 250),
        _dose(3, 20, ASS, 240),
        _spray(0, 4, 29, "65", 300, "Weißstängeligkeit", ("propulse", "1")),
        Step(0, 7, 14, "arable_harvest", 0.7),
        Step(0, 7, 27, "stubble_cultivation", 0.6, "cultivator"),
    ],
    BEET: [
        Step(-1, 8, 18, "catch_crop_sowing", 0.6, "drill"),
        Step(0, 3, 24, "seedbed_preparation", 0.7, "cultivator"),
        _dose(3, 25, KAS, 220),
        Step(0, 3, 28, "sowing", 0.9, "drill"),
        _spray(0, 4, 22, "10", 250, "Zweikeimblättrige Unkräuter (1. NAK)",
               ("goltix", "2"), ("betanal", "1")),
        _spray(0, 5, 4, "14", 250, "Zweikeimblättrige Unkräuter (2. NAK)",
               ("goltix", "2"), ("betanal", "1.5")),
        _spray(0, 5, 18, "18", 250, "Zweikeimblättrige Unkräuter (3. NAK)",
               ("goltix", "2"), ("betanal", "1.5")),
        _dose(5, 22, KAS, 150),
        Step(0, 6, 2, "hoeing", 0.9),
        _spray(0, 7, 23, "39", 300, "Cercospora", ("propulse", "1.2")),
        Step(0, 10, 12, "root_crop_lifting", 1.6),
    ],
    POTATO: [
        Step(-1, 11, 12, "ploughing", 1.4, "plough"),
        Step(0, 4, 2, "seedbed_preparation", 0.7, "cultivator"),
        _dose(4, 3, NPK, 600),
        Step(0, 4, 9, "potato_planting", 2.5),
        _spray(0, 4, 28, "05", 300, "Zweikeimblättrige Unkräuter", ("boxer", "3")),
        Step(0, 5, 8, "hoeing", 0.9),
        _dose(5, 20, KAS, 120),
        _spray(0, 6, 12, "40", 300, "Kraut- und Knollenfäule", ("infinito", "1.6")),
        _spray(0, 6, 25, "60", 300, "Kraut- und Knollenfäule", ("revus", "0.6")),
        _spray(0, 7, 9, "70", 300, "Kraut- und Knollenfäule", ("infinito", "1.6")),
        Step(0, 9, 8, "root_crop_lifting", 6.0),
    ],
    SPRING_BARLEY: [_dose(11, 10, COMPOST, 15_000, year=-1),
                    Step(-1, 11, 12, "ploughing", 1.4, "plough")],
}  # fmt: skip

# key -> name, kind, meter, EUR, years, hours a year, bought in
MACHINES = {
    "tractor": ("Ackerschlepper 120 PS", MachineKind.tractor, "2380.0", 92_000, 12, 420, 2018),
    "sprayer": ("Feldspritze 15 m", MachineKind.sprayer, "310.0", 24_000, 12, 60, 2017),
    "spreader": ("Düngerstreuer", MachineKind.implement, "95.0", 7_800, 12, 30, 2016),
    "cultivator": ("Grubber 3 m", MachineKind.implement, "260.0", 9_500, 15, 60, 2015),
    "plough": ("Drehpflug 4-Schar", MachineKind.implement, "180.0", 14_500, 15, 40, 2014),
    "drill": ("Drillmaschine 3 m", MachineKind.implement, "140.0", 16_000, 15, 40, 2016),
    "combine": ("Mähdrescher", MachineKind.harvester, "2950.0", 58_000, 15, 90, 2012),
}
COMBINED = "arable_harvest"
DAY_S = 8 * 3600


def _by_day(day: date, hour: int) -> datetime:
    return datetime.combine(day, time(hour), BERLIN).astimezone(UTC)


async def present(session: AsyncSession) -> bool:
    names = [f.plot.name for f in FIELDS]
    found = select(func.count()).select_from(Plot).where(Plot.name.in_(names))
    return bool(await session.scalar(found))


async def add(session: AsyncSession, today: date) -> str:
    """Adds the fields to a seeded demo farm, once; the caller commits."""
    if await present(session):
        raise NotDemo("Die Ackerschläge gibt es schon.")
    admin = await session.scalar(select(User).where(User.username == DEMO_ADMIN))
    staff = await session.scalar(select(User).where(User.display_name == DEMO_STAFF))
    if admin is None or staff is None:
        raise NotDemo("Erst den Musterbetrieb anlegen (demo-seed).")
    running = season_of(today)
    over = running - 1

    plots: list[tuple[Field, Plot]] = []
    for f in FIELDS:
        geometry, area = await measure(session, from_geojson(_polygon(f.plot)))
        plot = Plot(
            name=f.plot.name, field_name=f.plot.field, kind=PlotKind.arable, geometry=geometry,
            area_m2_calc=area, valid_from=date(2020, 1, 1), notes="Musterdaten",
        )  # fmt: skip
        session.add(plot)
        plots.append((f, plot))
    await session.flush()
    for f, plot in plots:
        for season, year in ((over, f.harvested), (running, f.growing)):
            session.add(PlotCrop(
                plot_id=plot.id, season=season, crop_eppo_code=year.crop.code,
                crop_name=year.crop.name, purpose=year.crop.purpose,
            ))  # fmt: skip
            session.add(PlotSeason(
                plot_id=plot.id, season=season, soil=year.crop.soil, catch_crop=year.catch_crop,
            ))  # fmt: skip
    await _older_plots(session, over)
    await _maize_harvest(session, staff)
    await refresh_field_labels(session)

    machines = await _machines(session, today, admin)
    products = await _products(session)
    # What was done so far, in the order of the days.
    done: list[tuple[date, Step, Crop, Plot, int]] = []
    for f, plot in plots:
        for season, year in ((over, f.harvested), (running, f.growing)):
            for step in STEPS[year.crop]:
                day = date(season + step.year, step.month, step.day)
                if day < today:
                    done.append((day, step, year.crop, plot, season))
    done.sort(key=lambda x: x[0])
    await _purchases(session, admin, products, done)
    sprays, doses = await _book(session, staff, machines, products, done)

    for season, attribute in ((over, "harvested"), (running, "growing")):
        for f, plot in plots:
            year = getattr(f, attribute)
            session.add(FertiliserNeed(
                season=season, name=plot.name, kind=NeedKindColumn.arable, plot_ids=[plot.id],
                inputs={"crop": year.crop.need, "target_yield_dt": year.crop.yield_dt,
                        "previous_crop": year.previous, "catch_crop": year.catch_crop,
                        "nmin": year.nmin},
                determined_on=min(_determined(year.crop, season), today),
            ))  # fmt: skip
    await _land(session, over)
    by_name = {plot.name: plot for _, plot in plots}
    await _alerts(session, today, admin, staff, by_name)
    await _tasks(session, running, today, staff, by_name, products)
    await session.flush()
    return (
        f"{len(plots)} Ackerschläge mit {len(done)} Arbeiten, {sprays} Anwendungen "
        f"und {doses} Düngungen"
    )


async def _older_plots(session: AsyncSession, over: int) -> None:
    """Crops of both harvest years for the two older arable plots, and the yearly values
    of the running one for them and the vineyards; one vineyard stays open, so the
    yearly question on the overview has something to ask (as in app/demo.py)."""
    crops = {p.name: p.crop for p in PLOTS if p.crop}
    purposes = {"TRZAW": "quality_ab", "ZEAMX": "silage"}
    open_plot = [p.name for p in PLOTS if p.kind == PlotKind.vineyard][-1]
    for plot in await session.scalars(
        select(Plot).where(Plot.name.in_([p.name for p in PLOTS]), Plot.active)
    ):
        crop = crops.get(plot.name)
        if crop is not None:
            rows = {
                c.season: c
                for c in await session.scalars(
                    select(PlotCrop).where(PlotCrop.plot_id == plot.id, PlotCrop.active)
                )
            }
            for season in (over, over + 1):
                if season not in rows:
                    session.add(PlotCrop(
                        plot_id=plot.id, season=season, crop_eppo_code=crop[0],
                        crop_name=crop[1], purpose=purposes[crop[0]],
                    ))  # fmt: skip
                elif rows[season].purpose is None and rows[season].crop_eppo_code == crop[0]:
                    rows[season].purpose = purposes[crop[0]]
        years = {
            s.season: s
            for s in await session.scalars(
                select(PlotSeason).where(PlotSeason.plot_id == plot.id, PlotSeason.active)
            )
        }
        last = years.get(over)
        if last is not None and over + 1 not in years and plot.name != open_plot:
            session.add(PlotSeason(
                plot_id=plot.id, season=over + 1, training=last.training,
                training_canes=last.training_canes, soil=last.soil,
                catch_crop=last.catch_crop or ("keine" if crop else None),
            ))  # fmt: skip
    await session.flush()


async def _maize_harvest(session: AsyncSession, staff: User) -> None:
    """Older demo farms combined the silage maize in July. Corrected as in the app, by
    a reversal and a new entry (rule 2): chopped in early September."""
    types = {t.key: t for t in await session.scalars(select(WorkType))}
    maize = [p.name for p in PLOTS if p.crop and p.crop[0] == "ZEAMX"]
    reversed_ids = select(WorkSession.corrects_id).where(WorkSession.corrects_id.is_not(None))
    for old in list(
        await session.scalars(
            select(WorkSession)
            .join(WorkRecord, WorkRecord.session_id == WorkSession.id)
            .join(Plot, Plot.id == WorkRecord.plot_id)
            .where(
                Plot.name.in_(maize),
                WorkSession.work_type_id == types[COMBINED].id,
                WorkSession.created_by == staff.id,
                WorkSession.source == WorkSource.manual,
                WorkSession.is_reversal.is_(False),
                WorkSession.id.not_in(reversed_ids),
            )
            .distinct()
        )
    ):
        local = old.started_at.astimezone(BERLIN)
        moved = local.replace(month=9, day=3).astimezone(UTC) - old.started_at
        for reversal in (True, False):
            shift = timedelta(0) if reversal else moved
            work_type = types[COMBINED if reversal else "chopping"]
            used = {
                "work_type_id": work_type.id,
                "machine_id": old.machine_id,
                "implement_id": old.implement_id,
                "started_at": old.started_at + shift,
                "ended_at": old.ended_at + shift,
                "source": old.source,
            }
            work = WorkSession(
                crew_user_ids=old.crew_user_ids, helpers=old.helpers, created_by=staff.id,
                corrects_id=old.id, is_reversal=reversal, **used,
            )  # fmt: skip
            session.add(work)
            await session.flush()
            for r in old.records:
                session.add(WorkRecord(
                    session_id=work.id, user_id=r.user_id, plot_id=r.plot_id,
                    field_time_s=r.field_time_s, transit_time_s=r.transit_time_s,
                    worked_area_m2=r.worked_area_m2, **used,
                ))  # fmt: skip
    await session.flush()


async def _machines(session: AsyncSession, today: date, admin: User) -> dict[str, Machine]:
    machines = {
        key: Machine(
            name=name, kind=kind, hour_meter_start=Decimal(meter), purchase_price=Decimal(price),
            service_life_years=years, annual_hours=hours, purchase_date=date(bought, 3, 1),
        )
        for key, (name, kind, meter, price, years, hours, bought) in MACHINES.items()
    }  # fmt: skip
    session.add_all(machines.values())
    await session.flush()
    for key, title, hours, days, ago in (
        ("tractor", "Motoröl und Ölfilter wechseln", Decimal(500), 365, 210),
        ("sprayer", "Gerätekontrolle Pflanzenschutzgerät", None, 3 * 365, 420),
        ("combine", "Riemen, Ketten und Messer prüfen", None, 365, 190),
    ):
        machine = machines[key]
        item = MaintenanceItem(
            machine_id=machine.id, title=title, interval_hours=hours, interval_days=days
        )
        session.add(item)
        await session.flush()
        session.add(MachineEvent(
            machine_id=machine.id, kind=MachineEventKind.maintenance_done,
            ts=_by_day(today - timedelta(days=ago), 9), hours=machine.hour_meter_start,
            maintenance_item_id=item.id, created_by=admin.id,
        ))  # fmt: skip
    return machines


async def _products(session: AsyncSession) -> dict[str, Product]:
    ctx = await bvl_service.farm_context(session)
    products: dict[str, Product] = {}
    for key, (number, name, unit, _) in PRODUCTS.items():
        bvl = await session.get(BvlProduct, number)
        product = Product(
            kind=ProductKind.ppp, name=bvl.name if bvl else name, registration_number=number,
            manufacturer=bvl.manufacturer if bvl else None, unit=unit, source=ProductSource.bvl,
        )  # fmt: skip
        bvl_service.apply_values(product, bvl_service.product_values(bvl, ctx))
        session.add(product)
        products[key] = product
    for name, (n, effect, p2o5, k2o, solid, price) in FERTILISERS.items():
        product = Product(
            kind=ProductKind.fertilizer, unit=ProductUnit.kg, source=ProductSource.manual,
            name=name, n_per_dt=Decimal(n), n_effect_pct=Decimal(effect),
            p2o5_per_dt=Decimal(p2o5), k2o_per_dt=Decimal(k2o), solid_organic=solid,
        )  # fmt: skip
        session.add(product)
        await session.flush()
        session.add(ProductPrice(
            product_id=product.id, price=Decimal(price), valid_from=date(2000, 1, 1)
        ))  # fmt: skip
        products[name] = product
    for fertiliser in (KAS, NPK):
        found = await session.scalar(
            select(Product)
            .where(Product.kind == ProductKind.fertilizer, Product.name == fertiliser)
            .order_by(Product.id)
            .limit(1)
        )
        if found is None:
            raise NotDemo("Erst die Düngung anlegen (demo-extras).")
        products[fertiliser] = found
    return products


def _determined(crop: Crop, season: int) -> date:
    """The need is determined in February, or before the first dose of the autumn."""
    doses = [date(season + s.year, s.month, s.day) for s in STEPS[crop] if s.dose]
    return min([date(season, 2, 15), *(d - timedelta(days=5) for d in doses)])


Done = list[tuple[date, Step, Crop, Plot, int]]


def _total(dose: str, plot: Plot) -> Decimal:
    return (Decimal(dose) * plot.area_m2_calc / 10_000).quantize(Decimal("0.001"))


async def _purchases(
    session: AsyncSession, admin: User, products: dict[str, Product], done: Done
) -> None:
    """Bought two weeks before the first use: what was used, rounded up, and some more."""
    used: dict[str, Decimal] = {}
    first: dict[str, date] = {}
    for day, step, _, plot, _ in done:
        doses = [(k, _total(d, plot)) for k, d in step.spray.doses] if step.spray else []
        if step.dose:
            doses.append((step.dose[0], _total(str(step.dose[1]), plot)))
        for key, total in doses:
            used[key] = used.get(key, Decimal(0)) + total
            first.setdefault(key, day)
    prices = {key: values[3] for key, values in PRODUCTS.items()}
    prices |= {name: values[-1] for name, values in FERTILISERS.items()}
    prices |= {KAS: KAS_PRICE, NPK: NPK_PRICE}
    for key, total in used.items():
        # Canisters of 5 l, fertiliser by the 500 kg bag.
        pack = 5 if key in PRODUCTS else 500
        session.add(StockMovement(
            product_id=products[key].id, kind=StockMovementKind.purchase,
            quantity=Decimal((math.floor(total / pack) + 1) * pack),
            unit_price=Decimal(prices[key]), ts=_by_day(first[key] - timedelta(days=14), 10),
            created_by=admin.id, notes="Landhandel",
        ))  # fmt: skip
    await session.flush()


async def _book(
    session: AsyncSession,
    staff: User,
    machines: dict[str, Machine],
    products: dict[str, Product],
    done: Done,
) -> tuple[int, int]:
    """Work, applications and fertiliser records, each written down the same evening."""
    types = {
        t.key: t for t in await session.scalars(select(WorkType).where(WorkType.key.is_not(None)))
    }
    rng = random.Random(129)  # noqa: S311 - made-up numbers, nothing secret
    sprays = doses = 0
    for day, step, crop, plot, season in done:
        hours = step.hours_per_ha * float(plot.area_m2_calc) / 10_000
        seconds = min(DAY_S, max(900, int(hours * 3600 * rng.uniform(0.9, 1.2))))
        start = _by_day(day, 8) + timedelta(minutes=5 * rng.randint(0, 12))
        end = start + timedelta(seconds=seconds + 600)
        evening = _by_day(day, 19)
        machine = machines["combine" if step.work == COMBINED else "tractor"]
        implement = machines[step.implement] if step.implement else None
        work_type = types[step.work]
        used = {
            "work_type_id": work_type.id,
            "machine_id": machine.id,
            "implement_id": implement.id if implement else None,
            "started_at": start,
            "ended_at": end,
            "source": WorkSource.manual,
            "created_at": evening,
        }
        work = WorkSession(crew_user_ids=[staff.id], helpers=0, created_by=staff.id, **used)
        session.add(work)
        await session.flush()
        session.add(WorkRecord(
            session_id=work.id, user_id=staff.id, plot_id=plot.id, field_time_s=seconds,
            transit_time_s=600, worked_area_m2=plot.area_m2_calc, **used,
        ))  # fmt: skip
        if step.spray:
            application = SprayApplication(
                applicator_user_id=staff.id, machine_id=machine.id, implement_id=work.implement_id,
                started_at=start, ended_at=end, bbch_stage=step.spray.bbch,
                water_l_per_ha=Decimal(step.spray.water), target=step.spray.target,
                weather_note="trocken, Wind unter 3 m/s", created_by=staff.id, created_at=evening,
            )  # fmt: skip
            session.add(application)
            await session.flush()
            session.add(SprayApplicationPlot(
                application_id=application.id, plot_id=plot.id, treated_area_m2=plot.area_m2_calc,
                crop_eppo_code=crop.code, crop_purpose=crop.purpose,
            ))  # fmt: skip
            for key, dose in step.spray.doses:
                product, total = products[key], _total(dose, plot)
                session.add(SprayApplicationItem(
                    application_id=application.id, product_id=product.id,
                    dose_per_ha=Decimal(dose), total_quantity=total, product_name=product.name,
                    registration_number=product.registration_number,
                ))  # fmt: skip
                session.add(StockMovement(
                    product_id=product.id, kind=StockMovementKind.consumption, quantity=-total,
                    ts=end, spray_application_id=application.id, created_by=staff.id,
                    created_at=evening,
                ))  # fmt: skip
            sprays += 1
        if step.dose:
            product = products[step.dose[0]]
            record = FertiliserRecord(
                plot_id=plot.id, product_id=product.id, applied_on=day, season=season,
                amount_kg_per_ha=Decimal(step.dose[1]), area_m2=plot.area_m2_calc,
                applicator_user_id=staff.id, created_by=staff.id, created_at=evening,
                product_name=product.name, n_per_dt=product.n_per_dt,
                n_effect_pct=product.n_effect_pct, p2o5_per_dt=product.p2o5_per_dt,
                k2o_per_dt=product.k2o_per_dt, books_stock=True,
            )  # fmt: skip
            session.add(record)
            await session.flush()
            await book_fertiliser(session, record, product)
            doses += 1
    await session.flush()
    return sprays, doses


async def _land(session: AsyncSession, over: int) -> None:
    """One made-up parcel per arable plot: owned, or leased from the lessors of the demo."""
    names = [p.name for p in PLOTS if p.kind == PlotKind.arable] + [f.plot.name for f in FIELDS]
    plots = {p.name: p for p in await session.scalars(select(Plot).where(Plot.name.in_(names)))}
    lessors = list(await session.scalars(select(Lessor).order_by(Lessor.id)))
    for i, name in enumerate(names):
        plot = plots.get(name)
        if plot is None:
            continue
        leased = bool(lessors) and i % 3 != 0
        parcel = LandParcel(
            district_number="9999", district="Musterdorf", parcel_number=f"{2300 + 11 * i}",
            area_m2=plot.area_m2_calc, tenure=Tenure.leased if leased else Tenure.owned,
            geometry=func.ST_Multi(plot.geometry), note="Musterdaten",
        )  # fmt: skip
        session.add(parcel)
        await session.flush()
        if leased:
            session.add(Lease(
                land_parcel_id=parcel.id, lessor_id=lessors[i % len(lessors)].id,
                starts_on=date(over - 5, 11, 11), ends_on=date(over + 4 + i % 3, 11, 11),
                renews_years=1, notice_months=12, rent_per_a=Decimal("3.5"),
            ))  # fmt: skip


async def _alerts(
    session: AsyncSession, today: date, admin: User, staff: User, plots: dict[str, Plot]
) -> None:
    game = await session.scalar(
        select(AlertSubtype).where(AlertSubtype.name_l10n["de"].astext == "Wildschaden")
    )
    session.add(Alert(
        ts=_by_day(today - timedelta(days=4), 15), plot_id=plots["Spitzacker"].id,
        lat=49.2284, lon=8.0969, category=AlertCategory.damage,
        subtype_id=game.id if game else None, subtype_text=None if game else "Wildschaden",
        severity=2, incidence_pct=Decimal(5), created_by=staff.id,
        description="Wildschweine haben am Westrand etwa 3 a umgebrochen.",
    ))  # fmt: skip
    beetle = Alert(
        ts=_by_day(today - timedelta(days=60), 10), plot_id=plots["Eckacker"].id,
        category=AlertCategory.pest, subtype_text="Rapserdfloh", severity=1,
        description="Gelbschale: 12 Käfer in drei Wochen, unter der Schwelle.",
        created_by=staff.id,
    )  # fmt: skip
    session.add(beetle)
    await session.flush()
    session.add(AlertEvent(
        alert_id=beetle.id, kind=AlertEventKind.resolved, ts=_by_day(today - timedelta(days=45), 9),
        text="Kein weiterer Zuflug, keine Behandlung nötig.", created_by=admin.id,
    ))  # fmt: skip


async def _tasks(
    session: AsyncSession,
    running: int,
    today: date,
    staff: User,
    plots: dict[str, Plot],
    products: dict[str, Product],
) -> None:
    """The next jobs: fertilising, sowing and one treatment still as a draft."""
    types = {t.key: t for t in await session.scalars(select(WorkType))}

    def due(month: int, day: int) -> date:
        wanted = date(running, month, day)
        return wanted if wanted > today else today + timedelta(days=7)

    def fertiliser(key: str, kg: int) -> list[dict[str, object]]:
        return [material_row(products[key], Decimal(kg), fertilising=True)]

    wheat = plots["Spitzacker"]
    treatment = TaskTreatmentIn(
        water_l_per_ha=Decimal(300), tank_volume_l=Decimal(1000), bbch_stage="32",
        plot_crops=[PlotCropIn(plot_id=wheat.id, season=running, crop_eppo_code=WHEAT.code)],
    )  # fmt: skip
    session.add_all([
        Task(work_type_id=types["fertilising"].id, plot_ids=[plots["Eckacker"].id],
             due_date=due(2, 24), priority=TaskPriority.high, assigned_user_ids=[staff.id],
             notes="Raps, erste Gabe zu Vegetationsbeginn.", materials=fertiliser(ASS, 250)),
        Task(work_type_id=types["fertilising"].id,
             plot_ids=[plots["Oberer Rans West"].id, wheat.id], due_date=due(3, 5),
             assigned_user_ids=[staff.id], notes="Gerste und Weizen, erste Gabe.",
             materials=fertiliser(KAS, 220)),
        Task(title="Braugerste säen", work_type_id=types["sowing"].id,
             plot_ids=[plots["Langer Acker"].id], due_date=due(3, 12),
             notes="350 Körner/m², Boden muss abgetrocknet sein."),
        Task(title="Rüben säen", work_type_id=types["sowing"].id,
             plot_ids=[plots["Oberer Rans Mitte"].id], due_date=due(3, 28),
             notes="In die abgefrorene Zwischenfrucht, vorher flach grubbern."),
        Task(work_type_id=types["plant_protection"].id, plot_ids=[wheat.id], due_date=due(4, 24),
             notes="Nur bei Befall, vorher Bestand ansehen.", released=False,
             materials=[material_row(products["input"], Decimal("1.25"))],
             treatment=treatment_row(treatment)),
    ])  # fmt: skip
