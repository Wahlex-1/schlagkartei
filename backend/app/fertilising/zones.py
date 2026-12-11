"""Which plots lie in the nitrate (rot) and phosphate (gelb) areas (ADR-091).

The Landesamt für Umwelt RLP publishes both as an ArcGIS map service (the same
one the app shows as a map layer, ADR-073). One query per layer fetches every
area polygon around the farm's plots; the share of each plot is then measured
here. A plot counts as inside from half of its area on; the farm manager can
override that per plot.
"""

import logging
import uuid
from dataclasses import dataclass
from datetime import UTC, datetime
from decimal import Decimal
from typing import Any

import httpx
from geoalchemy2.shape import to_shape
from shapely import unary_union
from shapely.geometry import shape
from shapely.geometry.base import BaseGeometry
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models import FertiliserZone, Plot

logger = logging.getLogger(__name__)

SERVICE = (
    "https://geoservice.rlp.de/server/rest/services/"
    "MIL_RLP_Belastete_Gebiete_nach_D%C3%BCV/MapServer"
)
NITRATE_LAYER = 137
PHOSPHATE_LAYER = 138
INSIDE_FROM = 0.5


class ZonesUnavailable(Exception):
    pass


@dataclass(frozen=True)
class ZoneStatus:
    nitrate_share: float | None
    phosphate_share: float | None
    nitrate_override: bool | None
    phosphate_override: bool | None
    checked_at: datetime | None

    @property
    def nitrate(self) -> bool:
        if self.nitrate_override is not None:
            return self.nitrate_override
        return (self.nitrate_share or 0) >= INSIDE_FROM

    @property
    def phosphate(self) -> bool:
        if self.phosphate_override is not None:
            return self.phosphate_override
        return (self.phosphate_share or 0) >= INSIDE_FROM


UNKNOWN = ZoneStatus(None, None, None, None, None)


def client(transport: httpx.AsyncBaseTransport | None = None) -> httpx.AsyncClient:
    return httpx.AsyncClient(timeout=httpx.Timeout(120.0, connect=20.0), transport=transport)


async def _areas(
    http: httpx.AsyncClient, layer: int, bbox: tuple[float, float, float, float]
) -> BaseGeometry | None:
    params = {
        "geometry": ",".join(f"{v:.6f}" for v in bbox),
        "geometryType": "esriGeometryEnvelope",
        "inSR": "4326",
        "outSR": "4326",
        "spatialRel": "esriSpatialRelIntersects",
        "outFields": "OBJECTID",
        "returnGeometry": "true",
        "geometryPrecision": "6",
        "maxAllowableOffset": "0.00001",
        "f": "geojson",
    }
    try:
        response = await http.get(f"{SERVICE}/{layer}/query", params=params)
        response.raise_for_status()
        features = response.json()["features"]
        shapes = [shape(f["geometry"]) for f in features if f.get("geometry")]
    except (httpx.HTTPError, ValueError, KeyError, TypeError) as exc:
        logger.warning("fertiliser areas: layer %s failed: %s", layer, exc)
        raise ZonesUnavailable from exc
    if not shapes:
        return None
    return unary_union([s.buffer(0) for s in shapes])


def _share(plot: BaseGeometry, areas: BaseGeometry | None) -> float:
    if areas is None or plot.area == 0:
        return 0.0
    # Shares of areas in degrees are good enough at the size of a plot.
    share: float = plot.intersection(areas).area / plot.area
    return min(share, 1.0)


async def refresh(session: AsyncSession, transport: httpx.AsyncBaseTransport | None = None) -> int:
    """Measures every current plot; returns how many. Overrides are kept."""
    plots = list(await session.scalars(select(Plot).where(Plot.active, Plot.valid_to.is_(None))))
    if not plots:
        return 0
    shapes = {p.id: to_shape(p.geometry).buffer(0) for p in plots}
    minx = min(s.bounds[0] for s in shapes.values())
    miny = min(s.bounds[1] for s in shapes.values())
    maxx = max(s.bounds[2] for s in shapes.values())
    maxy = max(s.bounds[3] for s in shapes.values())
    bbox = (minx - 0.001, miny - 0.001, maxx + 0.001, maxy + 0.001)
    async with client(transport) as http:
        nitrate = await _areas(http, NITRATE_LAYER, bbox)
        phosphate = await _areas(http, PHOSPHATE_LAYER, bbox)
    now = datetime.now(UTC)
    existing = {
        z.plot_id: z
        for z in await session.scalars(
            select(FertiliserZone).where(FertiliserZone.plot_id.in_(shapes))
        )
    }
    for plot_id, geometry in shapes.items():
        zone = existing.get(plot_id)
        if zone is None:
            zone = FertiliserZone(plot_id=plot_id)
            session.add(zone)
        zone.nitrate_share = Decimal(f"{_share(geometry, nitrate):.3f}")
        zone.phosphate_share = Decimal(f"{_share(geometry, phosphate):.3f}")
        zone.checked_at = now
    await session.flush()
    return len(shapes)


async def load(session: AsyncSession, plot_ids: Any = None) -> dict[uuid.UUID, ZoneStatus]:
    query = select(FertiliserZone)
    if plot_ids is not None:
        query = query.where(FertiliserZone.plot_id.in_(list(plot_ids)))
    return {
        z.plot_id: ZoneStatus(
            None if z.nitrate_share is None else float(z.nitrate_share),
            None if z.phosphate_share is None else float(z.phosphate_share),
            z.nitrate_override,
            z.phosphate_override,
            z.checked_at,
        )
        for z in await session.scalars(query)
    }
