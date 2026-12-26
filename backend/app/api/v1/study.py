"""Raw points recorded for the study, for `admin`, online (ADR-108).

The study pairs the phones' points with tractor telemetry by time, so the export
keeps every point with its time in UTC. People appear only as a short code.
"""

import csv
import hashlib
import io
import uuid
import zipfile
from datetime import UTC, datetime
from typing import Any

from fastapi import APIRouter, Response
from pydantic import BaseModel
from sqlalchemy import func, select, update

from app.auth.deps import AdminDep, SessionDep
from app.models import Machine, Plot, TrackChunk, WorkRecord, WorkSession, WorkType

router = APIRouter(prefix="/admin/study", tags=["study"])

POINT_COLUMNS = (
    "session_id",
    "ts",
    "lat",
    "lon",
    "accuracy_m",
    "speed_mps",
    "heading_deg",
    "yaw_rate_dps",
    "vibration_mps2",
)

README = """Studienaufzeichnung der Open-Schlagkartei (ADR-108)

punkte.csv        ein GPS-Punkt je Zeile, nach Arbeitsgang und Zeit sortiert
  ts              Zeit in UTC (ISO 8601), vom GPS des Handys
  lat, lon        WGS84 in Grad
  accuracy_m      vom Handy gemeldete Genauigkeit in m
  speed_mps       Geschwindigkeit in m/s
  heading_deg     Fahrtrichtung vom GPS, 0 = Nord, im Uhrzeigersinn (leer im Stand)
  yaw_rate_dps    mittlere Drehrate um die senkrechte Achse seit dem vorigen Punkt
                  in Grad/s, positiv = Linkskurve (Kreiselsensor, lageunabhängig)
  vibration_mps2  Standardabweichung der Beschleunigung seit dem vorigen Punkt in m/s²
arbeitsgaenge.csv je Arbeitsgang: Zeiten (UTC), Arbeitsart, Maschine, Anbaugerät, Personen
schlaege.csv      von der App erkannte Schläge je Arbeitsgang mit Feld- und Wegzeit in s

Personen stehen nur als Kürzel da (immer dasselbe Kürzel je Person).
Dezimaltrenner ist der Punkt, Feldtrenner das Komma.
"""


class StudySummary(BaseModel):
    sessions: int
    points: int
    first: datetime | None
    last: datetime | None


def person_code(user_id: uuid.UUID) -> str:
    """Short and stable, without the name."""
    return "P" + hashlib.sha256(user_id.bytes).hexdigest()[:6]


def _csv(header: tuple[str, ...], rows: list[tuple[Any, ...]]) -> bytes:
    buffer = io.StringIO()
    writer = csv.writer(buffer, lineterminator="\n")
    writer.writerow(header)
    writer.writerows(rows)
    return buffer.getvalue().encode("utf-8")


def _utc(value: datetime) -> str:
    return value.astimezone(UTC).isoformat()


@router.get("")
async def study_summary(_: AdminDep, session: SessionDep) -> StudySummary:
    row = (
        await session.execute(
            select(
                func.count(func.distinct(TrackChunk.session_id)),
                func.coalesce(func.sum(func.jsonb_array_length(TrackChunk.points)), 0),
                func.min(TrackChunk.started_at),
                func.max(TrackChunk.ended_at),
            ).where(TrackChunk.study.is_(True))
        )
    ).one()
    return StudySummary(sessions=row[0], points=int(row[1]), first=row[2], last=row[3])


@router.get("/export")
async def export_study(_: AdminDep, session: SessionDep) -> Response:
    chunks = (
        await session.scalars(
            select(TrackChunk)
            .where(TrackChunk.study.is_(True))
            .order_by(TrackChunk.session_id, TrackChunk.started_at)
        )
    ).all()
    session_ids = sorted({c.session_id for c in chunks})
    works = (
        (await session.scalars(select(WorkSession).where(WorkSession.id.in_(session_ids)))).all()
        if session_ids
        else []
    )
    machines = {m.id: m.name for m in (await session.scalars(select(Machine))).all()}
    types = {
        t.id: t.name_l10n.get("de", "") for t in (await session.scalars(select(WorkType))).all()
    }
    plots = {p.id: p.name for p in (await session.scalars(select(Plot))).all()}

    points = [
        (
            str(c.session_id),
            p["ts"],
            *(p.get(name) for name in POINT_COLUMNS[2:]),
        )
        for c in chunks
        for p in c.points
    ]
    sessions = [
        (
            str(w.id),
            _utc(w.started_at),
            _utc(w.ended_at),
            types.get(w.work_type_id, ""),
            machines.get(w.machine_id, "") if w.machine_id else "",
            machines.get(w.implement_id, "") if w.implement_id else "",
            " ".join(person_code(u) for u in w.crew_user_ids),
        )
        for w in works
    ]
    records: list[WorkRecord] = [r for w in works for r in w.records]
    plot_rows = [
        (
            str(r.session_id),
            plots.get(r.plot_id, "") if r.plot_id else "",
            _utc(r.started_at),
            _utc(r.ended_at),
            r.field_time_s,
            r.transit_time_s,
            person_code(r.user_id),
        )
        for r in records
    ]

    buffer = io.BytesIO()
    with zipfile.ZipFile(buffer, "w", zipfile.ZIP_DEFLATED) as archive:
        archive.writestr("LIESMICH.txt", README)
        archive.writestr("punkte.csv", _csv(POINT_COLUMNS, points))
        archive.writestr(
            "arbeitsgaenge.csv",
            _csv(
                (
                    "session_id",
                    "started_at",
                    "ended_at",
                    "work_type",
                    "machine",
                    "implement",
                    "persons",
                ),
                sessions,
            ),
        )
        archive.writestr(
            "schlaege.csv",
            _csv(
                (
                    "session_id",
                    "plot",
                    "started_at",
                    "ended_at",
                    "field_time_s",
                    "transit_time_s",
                    "person",
                ),
                plot_rows,
            ),
        )
    day = datetime.now(UTC).date().isoformat()
    return Response(
        buffer.getvalue(),
        media_type="application/zip",
        headers={"Content-Disposition": f'attachment; filename="studie_gps_{day}.zip"'},
    )


@router.post("/release")
async def release_study(_: AdminDep, session: SessionDep) -> StudySummary:
    """Ends keeping the study points: from now on the normal retention period
    applies, so points older than it go in the next nightly run."""
    await session.execute(update(TrackChunk).where(TrackChunk.study.is_(True)).values(study=False))
    await session.commit()
    return StudySummary(sessions=0, points=0, first=None, last=None)
