"""Track lines in the demo farm (ADR-062, ADR-087).

A task "Gassen mulchen" with GPS work from yesterday and two tractors driving
right now, so the track lines show on the website pictures and in the demo.
Live lines count as running for two minutes only (ADR-087); the CLI keeps them
fresh with `--hold` while the pictures are taken.
"""

import math
from datetime import UTC, datetime, timedelta
from decimal import Decimal
from itertools import pairwise
from typing import Any

from shapely.geometry import LineString, Polygon
from sqlalchemy import Select, delete, func, select, update
from sqlalchemy.ext.asyncio import AsyncSession

from app.auth.security import hash_token, new_secret
from app.config import Settings
from app.demo import DEMO_STAFF, PLOTS, NotDemo, _check
from app.ids import uuid7
from app.models import (
    Device,
    LiveTrack,
    Machine,
    MachineKind,
    Platform,
    Plot,
    Task,
    TaskEvent,
    TaskEventKind,
    TaskPriority,
    TrackChunk,
    User,
    WorkRecord,
    WorkSession,
    WorkSource,
    WorkType,
)

TASK_TITLE = "Gassen mulchen"
FINISHING = (TaskEventKind.plot_done, TaskEventKind.done, TaskEventKind.cancelled)
# Plot, person, share of the plot driven; yesterday saved, today live.
YESTERDAY = (
    ("Krebsgewanne Spätburgunder", DEMO_STAFF, 1.0),
    ("Krummer Weg Riesling", "Jonas Beispiel", 1.0),
)
NOW = (
    ("Fünfzehn Morgen Riesling", "Piotr Nowak", 0.6),
    ("Böchinger Pfad Silvaner", "Ana Popescu", 0.35),
)
TASK_PLOTS = (
    "Fünfzehn Morgen Riesling",
    "Krebsgewanne Spätburgunder",
    "Krummer Weg Riesling",
    "Böchinger Pfad Silvaner",
)
# Every second lane of 2 m rows, 3 m headland, a point every 5 s at 1.5 m/s.
SPACING_M = 4.0
HEADLAND_M = 3.0
SPEED_MPS = 1.5
INTERVAL_S = 5


def _first(kind: MachineKind) -> Select[Machine]:
    """The vineyard machines were seeded before those for the arable plots."""
    return select(Machine).where(Machine.kind == kind).order_by(Machine.id).limit(1)


def serpentine(outline: tuple[tuple[float, float], ...]) -> list[tuple[float, float]]:
    """A tractor driving the lanes of the plot back and forth; (lon, lat)."""
    lon0, lat0 = outline[0]
    kx = 111_320 * math.cos(math.radians(lat0))
    ky = 111_200.0

    def to_m(lon: float, lat: float) -> tuple[float, float]:
        return ((lon - lon0) * kx, (lat - lat0) * ky)

    def to_deg(x: float, y: float) -> tuple[float, float]:
        return (lon0 + x / kx, lat0 + y / ky)

    shape = Polygon([to_m(*p) for p in outline])
    inner = shape.buffer(-HEADLAND_M)
    # Rows along the longest side of the plot.
    corners = list(shape.minimum_rotated_rectangle.exterior.coords)[:4]
    edges = [(corners[i], corners[(i + 1) % 4]) for i in range(4)]
    (ax, ay), (bx, by) = max(edges, key=lambda e: math.dist(*e))
    length = math.dist((ax, ay), (bx, by))
    ux, uy = (bx - ax) / length, (by - ay) / length
    nx, ny = -uy, ux
    cx, cy = shape.centroid.x, shape.centroid.y
    reach = max(math.dist((cx, cy), c) for c in corners) + 10
    path: list[tuple[float, float]] = []
    offset = -reach
    forward = True
    while offset <= reach:
        ox, oy = cx + nx * offset, cy + ny * offset
        line = LineString([(ox - ux * reach, oy - uy * reach), (ox + ux * reach, oy + uy * reach)])
        cut = line.intersection(inner)
        if not cut.is_empty and cut.geom_type == "LineString" and cut.length > 5:
            coords = list(cut.coords)
            path += coords if forward else coords[::-1]
            forward = not forward
        offset += SPACING_M
    # Points along the path every INTERVAL_S seconds.
    points: list[tuple[float, float]] = []
    step = SPEED_MPS * INTERVAL_S
    for (x1, y1), (x2, y2) in pairwise(path):
        n = max(1, int(math.dist((x1, y1), (x2, y2)) // step))
        points += [to_deg(x1 + (x2 - x1) * i / n, y1 + (y2 - y1) * i / n) for i in range(n)]
    if path:
        points.append(to_deg(*path[-1]))
    return points


def _timed(points: list[tuple[float, float]], end: datetime) -> list[dict[str, Any]]:
    start = end - timedelta(seconds=INTERVAL_S * (len(points) - 1))
    return [
        {
            "ts": (start + timedelta(seconds=INTERVAL_S * i)).isoformat(),
            "lat": round(lat, 7),
            "lon": round(lon, 7),
            "accuracy_m": 4.0,
            "speed_mps": SPEED_MPS,
        }
        for i, (lon, lat) in enumerate(points)
    ]


def _share(points: list[tuple[float, float]], share: float) -> list[tuple[float, float]]:
    return points[: max(2, int(len(points) * share))]


async def _device(session: AsyncSession, user: User) -> Device:
    """A revoked device of the person, only so the live line has one."""
    device = await session.scalar(
        select(Device).where(Device.user_id == user.id, Device.name == "Demo-Fahrlinien")
    )
    if device is None:
        device = Device(
            user_id=user.id,
            name="Demo-Fahrlinien",
            platform=Platform.android,
            refresh_token_hash=hash_token(new_secret()),
            revoked_at=datetime.now(UTC),
        )
        session.add(device)
        await session.flush()
    return device


async def tracks(session: AsyncSession, settings: Settings) -> str:
    """Adds the task with its lines once; the live lines start again on every call."""
    _check(settings)
    outlines = {p.name: p.outline for p in PLOTS}
    plots = {
        p.name: p for p in await session.scalars(select(Plot).where(Plot.name.in_(list(outlines))))
    }
    people = {u.display_name: u for u in await session.scalars(select(User))}
    mulching = await session.scalar(select(WorkType).where(WorkType.key == "mulching"))
    tractor = await session.scalar(_first(MachineKind.tractor))
    mulcher = await session.scalar(_first(MachineKind.implement))
    if mulching is None or len(plots) < len(TASK_PLOTS) or DEMO_STAFF not in people:
        raise NotDemo("Erst den Musterbetrieb anlegen (demo-seed).")
    now = datetime.now(UTC).replace(microsecond=0)

    task = await session.scalar(
        select(Task).where(Task.title == TASK_TITLE).order_by(Task.created_at.desc()).limit(1)
    )
    if task is not None and await session.scalar(
        select(func.count())
        .select_from(TaskEvent)
        .where(TaskEvent.task_id == task.id, TaskEvent.kind.in_(FINISHING))
    ):
        # Visitors tick plots off; a finished task shows no live lines, so start a
        # fresh one and leave the old one as it is (rule 2).
        task = None
    if task is None:
        task = Task(
            title=TASK_TITLE,
            work_type_id=mulching.id,
            plot_ids=[plots[n].id for n in TASK_PLOTS],
            due_date=now.date() + timedelta(days=3),
            priority=TaskPriority.normal,
            assigned_user_ids=[u.id for u in people.values() if u.username != "demo"],
            notes="Jede zweite Gasse, Mulcher auf 6 cm.",
        )
        session.add(task)
        await session.flush()

    saved = await session.scalar(
        select(func.count())
        .select_from(WorkSession)
        .where(WorkSession.task_id == task.id, WorkSession.source == WorkSource.gps)
    )
    if not saved:
        for i, (name, person, share) in enumerate(YESTERDAY):
            user, plot = people[person], plots[name]
            points = _timed(
                _share(serpentine(outlines[name]), share),
                now - timedelta(days=1, hours=4 - 2 * i),
            )
            start = datetime.fromisoformat(points[0]["ts"])
            end = datetime.fromisoformat(points[-1]["ts"])
            entry = WorkSession(
                crew_user_ids=[user.id],
                work_type_id=mulching.id,
                machine_id=tractor.id if tractor else None,
                implement_id=mulcher.id if mulcher else None,
                task_id=task.id,
                started_at=start,
                ended_at=end,
                source=WorkSource.gps,
                created_by=user.id,
            )
            session.add(entry)
            await session.flush()
            session.add(
                WorkRecord(
                    session_id=entry.id,
                    user_id=user.id,
                    plot_id=plot.id,
                    work_type_id=mulching.id,
                    machine_id=entry.machine_id,
                    implement_id=entry.implement_id,
                    task_id=task.id,
                    started_at=start,
                    ended_at=end,
                    field_time_s=int((end - start).total_seconds()),
                    worked_area_m2=Decimal(str(plot.area_m2_calc)),
                    source=WorkSource.gps,
                )
            )
            session.add(
                TrackChunk(
                    session_id=entry.id,
                    started_at=start,
                    ended_at=end,
                    points=points,
                    created_by=user.id,
                )
            )

    await session.execute(delete(LiveTrack).where(LiveTrack.task_id == task.id))
    for name, person, share in NOW:
        user = people[person]
        points = [
            {"ts": p["ts"], "lat": p["lat"], "lon": p["lon"]}
            for p in _timed(_share(serpentine(outlines[name]), share), now - timedelta(seconds=5))
        ]
        session.add(
            LiveTrack(
                id=uuid7(),
                task_id=task.id,
                user_id=user.id,
                device_id=(await _device(session, user)).id,
                work_type_id=mulching.id,
                machine_id=tractor.id if tractor else None,
                implement_id=mulcher.id if mulcher else None,
                started_at=datetime.fromisoformat(points[0]["ts"]),
                updated_at=now,
                points=points,
            )
        )
    await session.commit()
    return (
        f"Aufgabe „{TASK_TITLE}“: {len(YESTERDAY)} gespeicherte und {len(NOW)} laufende Fahrlinien."
    )


async def keep_live(session: AsyncSession, task_title: str = TASK_TITLE) -> None:
    """The live lines of the demo task count as running for two more minutes."""
    await session.execute(
        update(LiveTrack)
        .where(LiveTrack.task_id.in_(select(Task.id).where(Task.title == task_title)))
        .values(updated_at=datetime.now(UTC))
    )
    await session.commit()
