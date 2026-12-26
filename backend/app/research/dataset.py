"""The pseudonymised research dataset of one quarter (ADR-058).

Only what the consent text lists goes in: work times by role, plot attributes and
the kind of machine. Never names, notes, parcels, geometries, GPS points, users,
devices or the farm's identity. Plots and crews appear under pseudonyms made with
a key that stays on the farm's server.
"""

import csv
import hashlib
import hmac
import io
import json
import uuid
import zipfile
from dataclasses import dataclass
from datetime import UTC, date, datetime, timedelta
from decimal import Decimal
from typing import Any

from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.fertilising.catalog import ARABLE_CATCH_CROP
from app.models import (
    District,
    Machine,
    Plot,
    PlotCrop,
    PlotKind,
    PlotParcel,
    PlotSeason,
    User,
    Variety,
    WorkSession,
    WorkSource,
    WorkType,
)
from app.models.plots import SOIL_KEYS, TILLAGE_KEYS, TRAINING_KEYS
from app.research.schedule import BERLIN, Quarter, first_day, label, next_quarter

SCHEMA_VERSION = 2
# 2026-12-12: farm comparison first, keeping for research second (ADR-094).
# 2026-12-14: soil care, tillage and catch crop per wine year (ADR-099).
CONSENT_VERSION = "2026-12-14"
# Farms that agreed to an earlier text send only what that text named.
SOIL_CONSENT = "2026-12-14"

PLOT_COLUMNS = [
    "plot", "kind", "valid_from", "valid_to", "status", "area_m2", "variety", "variety_color",
    "rootstock", "planting_year", "row_spacing_m", "vine_spacing_m", "row_count",
    "training_system", "crop_eppo_code",
]  # fmt: skip
CROP_COLUMNS = ["plot", "season", "crop_eppo_code", "crop_name"]
SEASON_COLUMNS = ["plot", "season", "training", "training_canes", "soil", "catch_crop"]
OWN = "own"
# The fixed answers about the catch crop; everything else is the farm's own text.
CATCH_CROPS = tuple(o.label for o in ARABLE_CATCH_CROP)
WORK_COLUMNS = [
    "session", "plot", "date", "start", "end", "work_type_key", "work_type", "category",
    "counts_area", "machine_kind", "implement_kind", "role", "crew_size", "helpers",
    "field_time_s", "transit_time_s", "worked_area_m2", "worked_rows", "worked_share_pct",
    "source", "correction",
]  # fmt: skip

README = """# Forschungsdatensatz der Schlagkartei (Schema 2)

Freiwillig gespendet, pseudonymisiert. Ein Datensatz je Betrieb und Quartal.

## meta.json
participant: Zufalls-ID des Betriebs · quarter: Quartal · period_from/period_to: erster
und letzter Tag · consent_version: Fassung der Einwilligung · farm.county: Landkreis mit
der größten Fläche · farm.vineyard_ha / farm.arable_ha: aktuelle Fläche, auf ganze ha
gerundet · farm.size_class: Größenklasse der Rebfläche.

## plots.csv - alle Schläge mit ihren Zeiträumen
plot: Pseudonym, bleibt über Neuanlagen und Quartale gleich · kind: vineyard/arable ·
valid_from/valid_to: Gültigkeit dieses Zeitraums · status: active/cleared · area_m2: auf
100 m² gerundet · variety, variety_color, rootstock, planting_year · row_spacing_m,
vine_spacing_m, row_count · training_system: Erziehung des letzten Weinjahrs aus
plot_seasons.csv, sonst die frühere feste Angabe · crop_eppo_code: feste Kultur (Rebe = VITVI).

## plot_crops.csv - Ackerkulturen je Erntejahr
plot · season · crop_eppo_code · crop_name.

## plot_seasons.csv - Schlagbeschreibung je Weinjahr (ab Schema 2)
plot · season: Weinjahr = Erntejahr · training: flat_bow (Flachbogen), half_bow
(Halbbogen), cordon, minimal (Minimalschnitt), reverse (Umkehrerziehung), own (eigene
Angabe des Betriebs) · training_canes: Ruten bei Flach- und Halbbogen (1 oder 2) ·
soil: Weinberg all_green, alternate_green (jede 2. Gasse), all_open; Acker plough,
mulch_till, direct_drill; own · catch_crop: Zwischenfrucht vor der
Kultur (Acker) mit den Bezeichnungen des N-Düngeplaners RLP, etwa „keine“ oder
„abgefrorene Nichtleguminose“; own. soil und catch_crop nur mit Einwilligung ab Fassung
2026-12-14.

## work.csv - ein Arbeitsgang je Person und Schlag im Quartal
session: Pseudonym des Eintrags, gemeinsam für alle Personen eines Trupps · plot ·
date, start, end: Ortszeit Europe/Berlin · work_type_key: fester Schlüssel der
Arbeitsart oder leer bei eigenen Arten · work_type: deutscher Name · category:
manual/machine/spray/harvest/other · counts_area · machine_kind, implement_kind: Art
von Schlepper und Anbaugerät · role: admin (Betriebsleitung), staff (fest), seasonal
(Saison) · crew_size: Personen mit Namen im Eintrag · helpers: Helfer ohne Namen im
Eintrag · field_time_s, transit_time_s: Feld- und Wegzeit in Sekunden ·
worked_area_m2 · worked_rows, worked_share_pct: Teilfläche, beide leer = ganzer Schlag ·
source: gps, live (Start/Stopp), manual (nachgetragen), check (nur abgehakt, ohne Zeiten),
hours (nur Stundenzahl, start und end leer) ·
correction: true, wenn der Eintrag einen früheren ersetzt.

Stornierte Einträge sind nicht enthalten. Personen erscheinen nur über ihre Rolle.
"""


def pseudonym(key: str, kind: str, value: uuid.UUID) -> str:
    return hmac.new(key.encode(), f"{kind}:{value}".encode(), hashlib.sha256).hexdigest()[:16]


@dataclass
class Dataset:
    quarter: str
    files: dict[str, bytes]
    rows: dict[str, int]

    def zip(self) -> bytes:
        buffer = io.BytesIO()
        with zipfile.ZipFile(buffer, "w", zipfile.ZIP_DEFLATED) as archive:
            for name, data in self.files.items():
                archive.writestr(name, data)
        return buffer.getvalue()


def _csv(columns: list[str], rows: list[dict[str, Any]]) -> bytes:
    out = io.StringIO()
    writer = csv.DictWriter(out, fieldnames=columns, lineterminator="\n")
    writer.writeheader()
    for row in rows:
        writer.writerow({k: _cell(v) for k, v in row.items()})
    return out.getvalue().encode()


def _cell(value: Any) -> Any:
    if value is None:
        return ""
    if isinstance(value, bool):
        return "true" if value else "false"
    if isinstance(value, Decimal):
        return format(value.normalize(), "f")
    return value


def _round(value: Decimal | float | None, step: int) -> int | None:
    return None if value is None else int(round(float(value) / step) * step)


def size_class(hectares: float) -> str:
    for upper, name in ((5, "<5 ha"), (10, "5-10 ha"), (20, "10-20 ha"), (50, "20-50 ha")):
        if hectares < upper:
            return name
    return ">=50 ha"


def _start(day: date) -> datetime:
    return datetime.combine(day, datetime.min.time(), tzinfo=BERLIN).astimezone(UTC)


async def _plot_roots(session: AsyncSession) -> tuple[list[Plot], dict[uuid.UUID, uuid.UUID]]:
    plots = list(await session.scalars(select(Plot).order_by(Plot.valid_from)))
    parent = {p.id: p.predecessor_id for p in plots}
    roots: dict[uuid.UUID, uuid.UUID] = {}
    for p in plots:
        root = p.id
        seen = {root}
        while (up := parent.get(root)) is not None and up not in seen:
            seen.add(up)
            root = up
        roots[p.id] = root
    return plots, roots


async def _farm(session: AsyncSession, plots: list[Plot]) -> dict[str, Any]:
    current = [p for p in plots if p.active and p.valid_to is None and p.status == "active"]

    def area(p: Plot) -> float:
        return float(p.area_m2_official if p.area_m2_official is not None else p.area_m2_calc)

    vineyard = sum(area(p) for p in current if p.kind == PlotKind.vineyard) / 10_000
    arable = sum(area(p) for p in current if p.kind == PlotKind.arable) / 10_000
    by_county = await session.execute(
        select(District.county, func.sum(PlotParcel.share_m2))
        .join(District, District.number == PlotParcel.district_number)
        .where(PlotParcel.active, PlotParcel.plot_id.in_([p.id for p in current] or [None]))
        .group_by(District.county)
        .order_by(func.sum(PlotParcel.share_m2).desc())
    )
    county = next((c for c, _ in by_county), None)
    return {
        "county": county,
        "vineyard_ha": round(vineyard),
        "arable_ha": round(arable),
        "size_class": size_class(vineyard),
    }


async def build_dataset(
    session: AsyncSession,
    participant_id: uuid.UUID,
    key: str,
    quarter: Quarter,
    *,
    now: datetime | None = None,
    consent_version: str = CONSENT_VERSION,
) -> Dataset:
    plots, roots = await _plot_roots(session)
    varieties = {v.id: v for v in await session.scalars(select(Variety))}

    def plot_name(plot_id: uuid.UUID | None) -> str | None:
        return None if plot_id is None else pseudonym(key, "plot", roots.get(plot_id, plot_id))

    seasons = list(
        await session.scalars(
            select(PlotSeason).where(PlotSeason.active).order_by(PlotSeason.season)
        )
    )
    latest_training = {s.plot_id: s.training for s in seasons if s.training}
    with_soil = consent_version >= SOIL_CONSENT

    def key_or_own(value: str | None, keys: tuple[str, ...]) -> str | None:
        # Own wording stays on the farm: it may name people or places.
        return None if value is None else value if value in keys else OWN

    plot_rows = []
    for p in plots:
        if not p.active:
            continue
        variety = varieties.get(p.variety_id) if p.variety_id else None
        plot_rows.append({
            "plot": plot_name(p.id),
            "kind": p.kind.value,
            "valid_from": p.valid_from.isoformat(),
            "valid_to": p.valid_to.isoformat() if p.valid_to else None,
            "status": p.status.value,
            "area_m2": _round(
                p.area_m2_official if p.area_m2_official is not None else p.area_m2_calc, 100
            ),
            "variety": variety.name if variety else None,
            "variety_color": variety.color.value if variety else None,
            "rootstock": p.rootstock,
            "planting_year": p.planting_year,
            "row_spacing_m": p.row_spacing_m,
            "vine_spacing_m": p.vine_spacing_m,
            "row_count": p.row_count,
            "training_system": (
                key_or_own(latest_training[p.id], TRAINING_KEYS)
                if p.id in latest_training
                else p.training_system
            ),
            "crop_eppo_code": p.crop_eppo_code,
        })  # fmt: skip

    crop_rows = [
        {"plot": plot_name(c.plot_id), "season": c.season,
         "crop_eppo_code": c.crop_eppo_code, "crop_name": c.crop_name}
        for c in await session.scalars(
            select(PlotCrop).where(PlotCrop.active).order_by(PlotCrop.season)
        )
    ]  # fmt: skip

    season_rows = [
        {"plot": plot_name(s.plot_id), "season": s.season,
         "training": key_or_own(s.training, TRAINING_KEYS), "training_canes": s.training_canes,
         "soil": key_or_own(s.soil, SOIL_KEYS + TILLAGE_KEYS) if with_soil else None,
         "catch_crop": key_or_own(s.catch_crop, CATCH_CROPS) if with_soil else None}
        for s in seasons
    ]  # fmt: skip

    roles = {u.id: u.role.value for u in await session.scalars(select(User))}
    machines = {
        m.id: m.kind.value if m.kind else "unknown" for m in await session.scalars(select(Machine))
    }
    work_types = {t.id: t for t in await session.scalars(select(WorkType))}
    start, end = first_day(quarter), first_day(next_quarter(quarter))
    reversed_sessions = select(WorkSession.corrects_id).where(WorkSession.is_reversal)
    sessions = await session.scalars(
        select(WorkSession)
        .where(
            WorkSession.started_at >= _start(start),
            WorkSession.started_at < _start(end),
            WorkSession.is_reversal.is_(False),
            WorkSession.id.not_in(reversed_sessions),
        )
        .order_by(WorkSession.started_at)
    )
    work_rows = []
    for s in sessions:
        work_type = work_types[s.work_type_id]
        for r in s.records:
            begin, finish = r.started_at.astimezone(BERLIN), r.ended_at.astimezone(BERLIN)
            work_rows.append({
                "session": pseudonym(key, "session", s.id),
                "plot": plot_name(r.plot_id),
                "date": begin.date().isoformat(),
                # Hours without clock times: noon is only a place in the day (ADR-112).
                "start": None if r.source == WorkSource.hours else begin.strftime("%H:%M"),
                "end": None if r.source == WorkSource.hours else finish.strftime("%H:%M"),
                "work_type_key": work_type.key,
                "work_type": work_type.name_l10n.get("de"),
                "category": work_type.category.value,
                "counts_area": work_type.counts_area,
                "machine_kind": machines.get(r.machine_id) if r.machine_id else None,
                "implement_kind": machines.get(r.implement_id) if r.implement_id else None,
                "role": roles.get(r.user_id),
                "crew_size": len(s.crew_user_ids),
                "helpers": s.helpers,
                "field_time_s": r.field_time_s,
                "transit_time_s": r.transit_time_s,
                "worked_area_m2": _round(r.worked_area_m2, 1),
                "worked_rows": r.worked_rows,
                "worked_share_pct": r.worked_share_pct,
                "source": r.source.value,
                "correction": s.corrects_id is not None,
            })  # fmt: skip

    meta = {
        "schema_version": SCHEMA_VERSION,
        "participant": str(participant_id),
        "quarter": label(quarter),
        "period_from": start.isoformat(),
        "period_to": (end - timedelta(days=1)).isoformat(),
        "created_at": (now or datetime.now(UTC)).isoformat(timespec="seconds"),
        # The text the farm agreed to; earlier participants keep theirs.
        "consent_version": consent_version,
        "farm": await _farm(session, plots),
    }
    files = {
        "meta.json": json.dumps(meta, ensure_ascii=False, indent=2).encode(),
        "README.md": README.encode(),
        "plots.csv": _csv(PLOT_COLUMNS, plot_rows),
        "plot_crops.csv": _csv(CROP_COLUMNS, crop_rows),
        "plot_seasons.csv": _csv(SEASON_COLUMNS, season_rows),
        "work.csv": _csv(WORK_COLUMNS, work_rows),
    }
    rows = {
        "plots.csv": len(plot_rows),
        "plot_crops.csv": len(crop_rows),
        "plot_seasons.csv": len(season_rows),
        "work.csv": len(work_rows),
    }
    return Dataset(label(quarter), files, rows)
