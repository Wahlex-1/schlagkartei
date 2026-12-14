"""Estimated rows of a vineyard from its outline (ADR-099).

Everything here is an estimate for the plot description: the outline from the
cadastre or the drawing, the row direction (entered, from GPS tracks or the long side
of the outline) and the entered number of rows give width, row lengths, the total
row metres and whether the plot runs to a point. Measured in EPSG:25832 (rule 7).
"""

import itertools
import math
import uuid
from collections.abc import Iterable, Sequence
from dataclasses import dataclass
from typing import Any

from shapely import wkt
from shapely.geometry import LineString, MultiLineString
from shapely.geometry.base import BaseGeometry
from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.geo import METRIC_SRID
from app.models import Plot, TrackChunk, WorkRecord

# Headland at each end of a row, cut off the outline's length (2 m, ADR-099).
HEADLAND_M = 2.0
# A row this much shorter than the full rows counts as short.
SHORT_SHARE = 0.8
# The plot runs to a point when its outer row is at most this share of a full row.
POINT_SHARE = 0.6
# GPS: at least this share of the driven metres in one direction (±5°).
TRACK_SHARE = 0.4
TRACK_MIN_M = 100.0
COMPASS = ("n", "ne", "e", "se", "s", "sw", "w", "nw")


@dataclass(frozen=True)
class Taper:
    """Where the rows get shorter: the side as a compass point and how many rows."""

    side: str
    short_rows: int
    shortest_m: float


@dataclass(frozen=True)
class ShapeEstimate:
    azimuth_deg: float
    # entered, tracks or outline
    azimuth_source: str
    width_m: float
    extent_m: float
    row_count: int | None
    # entered or spacing (width / row spacing); None without rows
    row_count_source: str | None
    rows_m: list[float]
    row_metres: float | None
    vines: int | None
    tapers: list[Taper]
    headland_m: float = HEADLAND_M

    @property
    def row_min_m(self) -> float | None:
        return min(self.rows_m) if self.rows_m else None

    @property
    def row_max_m(self) -> float | None:
        return max(self.rows_m) if self.rows_m else None

    @property
    def row_mean_m(self) -> float | None:
        return sum(self.rows_m) / len(self.rows_m) if self.rows_m else None


def _unit(azimuth_deg: float) -> tuple[tuple[float, float], tuple[float, float]]:
    """Along the rows and across them (90° clockwise), as (east, north) vectors."""
    a = math.radians(azimuth_deg)
    return (math.sin(a), math.cos(a)), (math.cos(a), -math.sin(a))


def _coords(shape: BaseGeometry) -> list[tuple[float, float]]:
    geoms = getattr(shape, "geoms", [shape])
    out: list[tuple[float, float]] = []
    for g in geoms:
        out.extend((x, y) for x, y, *_ in g.exterior.coords)
    return out


def compass(dx: float, dy: float) -> str:
    bearing = math.degrees(math.atan2(dx, dy)) % 360
    return COMPASS[round(bearing / 45) % 8]


def outline_azimuth(shape: BaseGeometry) -> float:
    """Direction of the long side of the smallest rectangle around the outline, 0-180°."""
    rect = list(shape.minimum_rotated_rectangle.exterior.coords)
    (x0, y0), (x1, y1), (x2, y2) = rect[0][:2], rect[1][:2], rect[2][:2]
    a, b = (x1 - x0, y1 - y0), (x2 - x1, y2 - y1)
    long = a if math.hypot(*a) >= math.hypot(*b) else b
    return math.degrees(math.atan2(long[0], long[1])) % 180


def track_azimuth(
    shape: BaseGeometry, lines: Iterable[Sequence[tuple[float, float]]]
) -> float | None:
    """The direction most driven inside the outline, 0-180°, if one clearly dominates."""
    bins = [0.0] * 180
    for line in lines:
        for (x0, y0), (x1, y1) in itertools.pairwise(line):
            d = math.hypot(x1 - x0, y1 - y0)
            if not 1.0 <= d <= 40.0:
                continue
            seg = LineString([(x0, y0), (x1, y1)])
            inside = seg.intersection(shape).length
            if inside <= 0:
                continue
            bins[int(math.degrees(math.atan2(x1 - x0, y1 - y0)) % 180) % 180] += inside
    total = sum(bins)
    if total < TRACK_MIN_M:
        return None
    best, weight = 0, -1.0
    for i in range(180):
        w = sum(bins[(i + k) % 180] for k in range(-5, 6))
        if w > weight:
            best, weight = i, w
    if weight < TRACK_SHARE * total:
        return None
    # Weighted mean inside the window, wrapping round 180°.
    acc = sum(bins[(best + k) % 180] * (best + k) for k in range(-5, 6))
    return (acc / weight) % 180


def _tapers(rows: list[float], across: tuple[float, float]) -> list[Taper]:
    if len(rows) < 3:
        return []
    full = sorted(rows)[int(0.9 * (len(rows) - 1))]
    if full <= 0:
        return []
    short = [r < SHORT_SHARE * full for r in rows]
    found = []
    for side, ordered, sign in (("start", rows, -1), ("end", rows[::-1], 1)):
        flags = short if side == "start" else short[::-1]
        count = 0
        while count < len(flags) and flags[count]:
            count += 1
        # Shorter towards the edge: the outer row is clearly the shortest of the block.
        if 0 < count < len(rows) and ordered[0] <= POINT_SHARE * full:
            block = ordered[:count]
            if ordered[0] <= min(block) + 1.0:
                found.append(
                    Taper(
                        side=compass(sign * across[0], sign * across[1]),
                        short_rows=count,
                        shortest_m=round(ordered[0], 1),
                    )
                )
    return found


def estimate(
    shape: BaseGeometry,
    *,
    azimuth_deg: float,
    azimuth_source: str,
    row_count: int | None,
    row_spacing_m: float | None,
    vine_spacing_m: float | None,
    headland_m: float = HEADLAND_M,
) -> ShapeEstimate:
    """Rows across the outline in metres; [shape] in EPSG:25832."""
    along, across = _unit(azimuth_deg)
    pts = _coords(shape)
    a = [x * along[0] + y * along[1] for x, y in pts]
    c = [x * across[0] + y * across[1] for x, y in pts]
    width, extent = max(c) - min(c), max(a) - min(a)
    count, count_source = row_count, "entered" if row_count else None
    if count is None and row_spacing_m and width >= row_spacing_m:
        count, count_source = max(1, round(width / row_spacing_m)), "spacing"
    rows: list[float] = []
    if count:
        step = width / count
        lo, hi = min(a) - 1, max(a) + 1
        for i in range(count):
            t = min(c) + (i + 0.5) * step
            line = LineString(
                [
                    (t * across[0] + lo * along[0], t * across[1] + lo * along[1]),
                    (t * across[0] + hi * along[0], t * across[1] + hi * along[1]),
                ]
            )
            cut = line.intersection(shape)
            parts = cut.geoms if isinstance(cut, MultiLineString) else [cut]
            rows.append(
                round(sum(max(0.0, p.length - 2 * headland_m) for p in parts if p.length), 1)
            )
    metres = round(sum(rows), 1) if rows else None
    vines = int(metres / vine_spacing_m) if metres and vine_spacing_m else None
    return ShapeEstimate(
        azimuth_deg=round(azimuth_deg % 180, 1),
        azimuth_source=azimuth_source,
        width_m=round(width, 1),
        extent_m=round(extent, 1),
        row_count=count,
        row_count_source=count_source,
        rows_m=rows,
        row_metres=metres,
        vines=vines,
        tapers=_tapers(rows, across),
        headland_m=headland_m,
    )


async def _metric(session: AsyncSession, geometry: Any) -> BaseGeometry:
    text = await session.scalar(select(func.ST_AsText(func.ST_Transform(geometry, METRIC_SRID))))
    return wkt.loads(text)


async def _track_lines(
    session: AsyncSession, plot_id: uuid.UUID
) -> list[list[tuple[float, float]]]:
    """GPS points of the work sessions booked on the plot, in EPSG:25832."""
    sessions = select(WorkRecord.session_id).where(WorkRecord.plot_id == plot_id)
    chunks = await session.scalars(
        select(TrackChunk.points)
        .where(TrackChunk.session_id.in_(sessions))
        .order_by(TrackChunk.ended_at.desc())
        .limit(200)
    )
    lines = []
    for points in chunks:
        coords = [(p["lon"], p["lat"]) for p in points if "lon" in p and "lat" in p]
        if len(coords) < 2:
            continue
        line = LineString(coords)
        projected = await session.scalar(
            select(
                func.ST_AsText(func.ST_Transform(func.ST_GeomFromText(line.wkt, 4326), METRIC_SRID))
            )
        )
        lines.append([(x, y) for x, y, *_ in wkt.loads(projected).coords])
    return lines


async def plot_shape(session: AsyncSession, plot: Plot) -> ShapeEstimate:
    shape = await _metric(session, plot.geometry)
    if plot.row_azimuth_deg is not None:
        azimuth, source = float(plot.row_azimuth_deg), "entered"
    else:
        tracked = track_azimuth(shape, await _track_lines(session, plot.id))
        if tracked is not None:
            azimuth, source = tracked, "tracks"
        else:
            azimuth, source = outline_azimuth(shape), "outline"
    return estimate(
        shape,
        azimuth_deg=azimuth,
        azimuth_source=source,
        row_count=plot.row_count,
        row_spacing_m=float(plot.row_spacing_m) if plot.row_spacing_m else None,
        vine_spacing_m=float(plot.vine_spacing_m) if plot.vine_spacing_m else None,
    )
