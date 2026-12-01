"""Import districts and parcels from GeoJSON (ADR-020).

Input is the per-district GeoJSON produced from the INSPIRE parcel data set of
LVermGeo RLP (`dlkm_cp.gml`): `gemarkungen.geojson` lists the districts, one file
per district holds its parcels. Coordinates are ETRS89 (EPSG:4258), which matches
WGS84 within the accuracy needed here, so they are stored as EPSG:4326.

The import is repeatable. Parcels that vanished from an imported district (e.g. after
a split) are deleted; plots keep their own copy of the parcel data.
"""

import json
import logging
from collections.abc import Callable, Iterable, Iterator
from dataclasses import dataclass
from pathlib import Path
from typing import Any

from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncConnection

logger = logging.getLogger(__name__)

DISTRICT_INDEX = "gemarkungen.geojson"


@dataclass(frozen=True)
class ImportResult:
    districts: int
    parcels: int
    removed: int


def _multipolygon(geometry: dict[str, Any]) -> str:
    if geometry["type"] == "Polygon":
        geometry = {"type": "MultiPolygon", "coordinates": [geometry["coordinates"]]}
    return json.dumps(geometry, separators=(",", ":"))


def _int_or_none(value: Any) -> int | None:
    return None if value in (None, "") else int(value)


def select_districts(source: Path, wanted: Iterable[str] = ()) -> list[dict[str, Any]]:
    """Districts from the index, optionally filtered by number or name (case-insensitive)."""
    with (source / DISTRICT_INDEX).open(encoding="utf-8") as f:
        features: list[dict[str, Any]] = json.load(f)["features"]
    wanted = {w.lower() for w in wanted}
    if not wanted:
        return features
    chosen = [
        ft
        for ft in features
        if ft["properties"]["gemarkung_nr"] in wanted
        or ft["properties"]["gemarkung"].lower() in wanted
    ]
    found = {ft["properties"]["gemarkung_nr"] for ft in chosen} | {
        ft["properties"]["gemarkung"].lower() for ft in chosen
    }
    missing = wanted - found
    if missing:
        raise ValueError(f"unknown districts: {', '.join(sorted(missing))}")
    return chosen


def _parcels_from_files(source: Path) -> Callable[[dict[str, Any]], list[dict[str, Any]]]:
    def parcels(district: dict[str, Any]) -> list[dict[str, Any]]:
        filename = district["properties"].get("datei")
        if not filename:
            return []
        with (source / filename).open(encoding="utf-8") as f:
            features: list[dict[str, Any]] = json.load(f)["features"]
        return features

    return parcels


def _parcel_records(features: Iterable[dict[str, Any]]) -> Iterator[tuple[Any, ...]]:
    for ft in features:
        p = ft["properties"]
        yield (
            p["kennzeichen"],
            p["gemarkung_nr"],
            int(p["flur"] or 0),
            int(p["zaehler"]),
            _int_or_none(p["nenner"]),
            p["label"],
            float(p["flaeche_m2"]),
            _multipolygon(ft["geometry"]),
        )


async def import_cadastre(
    conn: AsyncConnection, source: Path, wanted: Iterable[str] = ()
) -> ImportResult:
    """Upsert the chosen districts from a folder of GeoJSON files (caller commits)."""
    return await import_districts(
        conn, select_districts(source, wanted), _parcels_from_files(source)
    )


async def import_districts(
    conn: AsyncConnection,
    districts: list[dict[str, Any]],
    parcels_of: Callable[[dict[str, Any]], list[dict[str, Any]]],
) -> ImportResult:
    """Upsert districts and their parcels in one transaction (caller commits).

    `districts` are features as in `gemarkungen.geojson`, `parcels_of` returns the
    parcel features of one of them. Some source geometries intersect themselves;
    they are repaired, not rejected.
    """
    raw = (await conn.get_raw_connection()).driver_connection
    if raw is None:
        raise RuntimeError("no asyncpg connection")

    await conn.execute(
        text(
            "CREATE TEMP TABLE imp_districts (number text, name text, county text, ars text, "
            "geometry text) ON COMMIT DROP"
        )
    )
    await conn.execute(
        text(
            "CREATE TEMP TABLE imp_parcels (id text, district_number text, flur int, "
            "numerator int, denominator int, label text, area_m2_official numeric, "
            "geometry text) ON COMMIT DROP"
        )
    )
    await raw.copy_records_to_table(
        "imp_districts",
        records=[
            (
                d["properties"]["gemarkung_nr"],
                d["properties"]["gemarkung"],
                d["properties"]["kreis"],
                d["properties"]["ars"],
                _multipolygon(d["geometry"]),
            )
            for d in districts
        ],
    )
    parcels = 0
    for district in districts:
        records = list(_parcel_records(parcels_of(district)))
        await raw.copy_records_to_table("imp_parcels", records=records)
        parcels += len(records)
        logger.info("%s: %d parcels", district["properties"]["gemarkung"], len(records))

    await conn.execute(
        text(
            """
            INSERT INTO districts (number, name, county, ars, geometry)
            SELECT number, name, county, ars,
                   CASE WHEN ST_IsValid(g) THEN g
                        ELSE ST_Multi(ST_CollectionExtract(ST_MakeValid(g), 3)) END
              FROM (SELECT *, ST_SetSRID(ST_GeomFromGeoJSON(geometry), 4326) AS g
                      FROM imp_districts) d
            ON CONFLICT (number) DO UPDATE SET
                name = excluded.name, county = excluded.county, ars = excluded.ars,
                geometry = excluded.geometry, imported_at = now()
            """
        )
    )
    await conn.execute(
        text(
            """
            INSERT INTO cadastral_parcels
                (id, district_number, flur, numerator, denominator, label,
                 area_m2_official, geometry)
            SELECT id, district_number, flur, numerator, denominator, label,
                   area_m2_official,
                   CASE WHEN ST_IsValid(g) THEN g
                        ELSE ST_Multi(ST_CollectionExtract(ST_MakeValid(g), 3)) END
              FROM (SELECT *, ST_SetSRID(ST_GeomFromGeoJSON(geometry), 4326) AS g
                      FROM imp_parcels) p
            ON CONFLICT (id) DO UPDATE SET
                district_number = excluded.district_number, flur = excluded.flur,
                numerator = excluded.numerator, denominator = excluded.denominator,
                label = excluded.label, area_m2_official = excluded.area_m2_official,
                geometry = excluded.geometry, imported_at = now()
            """
        )
    )
    removed = await conn.execute(
        text(
            """
            DELETE FROM cadastral_parcels c
             WHERE c.district_number IN (SELECT number FROM imp_districts)
               AND NOT EXISTS (SELECT 1 FROM imp_parcels i WHERE i.id = c.id)
            """
        )
    )
    return ImportResult(len(districts), parcels, removed.rowcount)
