"""Geometry helpers. Stored in EPSG:4326, measured in EPSG:25832 (CLAUDE.md rule 7)."""

import json
from decimal import Decimal
from typing import Any

from geoalchemy2 import WKBElement, WKTElement
from geoalchemy2.shape import to_shape
from shapely.geometry import mapping
from sqlalchemy import ColumnElement, Numeric, cast, func, literal, select
from sqlalchemy.ext.asyncio import AsyncSession

STORAGE_SRID = 4326
METRIC_SRID = 25832


def geojson_of(geometry: WKBElement | WKTElement | None) -> dict[str, Any] | None:
    if geometry is None:
        return None
    # json round trip turns shapely's coordinate tuples into lists
    result: dict[str, Any] = json.loads(json.dumps(mapping(to_shape(geometry))))
    return result


def _repaired(geometry: ColumnElement[Any]) -> ColumnElement[Any]:
    """Polygonal part of a geometry as a valid MultiPolygon."""
    return func.ST_Multi(func.ST_CollectionExtract(func.ST_MakeValid(geometry), 3))


def from_geojson(geojson: dict[str, Any]) -> ColumnElement[Any]:
    g = func.ST_SetSRID(func.ST_GeomFromGeoJSON(literal(json.dumps(geojson))), STORAGE_SRID)
    return _repaired(g)


def area_m2(geometry: ColumnElement[Any]) -> ColumnElement[Any]:
    return func.round(cast(func.ST_Area(func.ST_Transform(geometry, METRIC_SRID)), Numeric), 1)


async def measure(
    session: AsyncSession, geometry: ColumnElement[Any]
) -> tuple[WKTElement | None, Decimal]:
    """Evaluate a geometry expression; returns it with its area, or None if it is empty."""
    ewkt, area = (await session.execute(select(func.ST_AsEWKT(geometry), area_m2(geometry)))).one()
    if ewkt is None or ewkt.endswith("EMPTY"):
        return None, Decimal(0)
    return WKTElement(ewkt, extended=True), area


def intersection(a: Any, b: Any) -> ColumnElement[Any]:
    return _repaired(func.ST_Intersection(a, b))


def union(geometries: Any) -> ColumnElement[Any]:
    return _repaired(func.ST_Union(geometries))
