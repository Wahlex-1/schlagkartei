"""Fetch districts and parcels from the free ALKIS WFS of LVermGeo RLP (ADR-071).

Instead of downloading the 12 GB INSPIRE file and extracting it (ADR-020), a farm
names the districts (Gemarkungen) it farms in, and the parcels of each come straight
from the WFS as GeoJSON. Parcel identifiers are the same 20-character Kennzeichen as
in the INSPIRE data, so plots keep matching their parcels. The WFS has no district
outlines; the outline is the union of the district's parcels.

Licence: © GeoBasis-DE / LVermGeoRP, dl-de/by-2.0.
"""

import asyncio
import logging
from dataclasses import dataclass
from typing import Any
from xml.sax.saxutils import escape

import httpx
from shapely.geometry import mapping, shape
from shapely.ops import unary_union

logger = logging.getLogger(__name__)

WFS_URL = "https://geo5.service24.rlp.de/wfs/alkis_rp.fcgi"
TYPE_NAME = "ave:Flurstueck"
PAGE_SIZE = 5000
RLP = "07"
# Enough to tell districts of the same name apart without loading their parcels.
_LOOKUP_FIELDS = "gemarkung,gemaschl,kreis,kreisschl"
_PARCEL_FIELDS = (
    "flstkennz,gemarkung,gemaschl,kreis,kreisschl,flurschl,flstnrzae,flstnrnen,flaeche,geometrie"
)


@dataclass(frozen=True)
class District:
    number: str  # four digits, e.g. 5355
    name: str
    county: str
    ars: str  # county key, e.g. 07337


def _equals(prop: str, value: str) -> str:
    return (
        '<Filter xmlns="http://www.opengis.net/fes/2.0"><PropertyIsEqualTo>'
        f"<ValueReference>{prop}</ValueReference><Literal>{escape(value)}</Literal>"
        "</PropertyIsEqualTo></Filter>"
    )


async def _get_features(
    client: httpx.AsyncClient, filter_xml: str, fields: str, count: int, start: int = 0
) -> list[dict[str, Any]]:
    params = {
        "service": "WFS",
        "version": "2.0.0",
        "request": "GetFeature",
        "typeNames": TYPE_NAME,
        "outputFormat": "application/json; subtype=geojson",
        "srsName": "EPSG:4326",
        "propertyName": fields,
        "count": str(count),
        "startIndex": str(start),
        "sortBy": "gid",
        "FILTER": filter_xml,
    }
    for attempt in range(3):
        try:
            response = await client.get(WFS_URL, params=params)
            response.raise_for_status()
            features: list[dict[str, Any]] = response.json()["features"]
            return features
        except (httpx.HTTPError, ValueError, KeyError):
            if attempt == 2:
                raise
            await asyncio.sleep(2 * (attempt + 1))
    raise AssertionError("unreachable")


def _district_of(props: dict[str, Any]) -> District:
    return District(
        number=props["gemaschl"][2:],
        name=props["gemarkung"],
        county=props["kreis"],
        ars=props["kreisschl"],
    )


async def find_district(client: httpx.AsyncClient, key: str) -> District:
    """The district for a number (e.g. 5355) or a name (e.g. Kapsweyer)."""
    key = key.strip()
    if key.isdigit():
        number = key.zfill(4)
        found = await _get_features(client, _equals("gemaschl", RLP + number), _LOOKUP_FIELDS, 1)
        if not found:
            raise ValueError(f"Gemarkung {number} gibt es in Rheinland-Pfalz nicht")
        return _district_of(found[0]["properties"])

    # A name may belong to several districts; only the key fields, no geometry.
    districts: dict[str, District] = {}
    query = _equals("gemarkung", key)
    start = 0
    while True:
        page = await _get_features(client, query, _LOOKUP_FIELDS, PAGE_SIZE, start)
        for ft in page:
            d = _district_of(ft["properties"])
            districts.setdefault(d.number, d)
        if len(page) < PAGE_SIZE:
            break
        start += PAGE_SIZE
    if not districts:
        raise ValueError(
            f"Gemarkung „{key}“ nicht gefunden. Schreibweise wie im Flächennachweis "
            "oder die vierstellige Gemarkungsnummer verwenden."
        )
    if len(districts) > 1:
        choices = ", ".join(f"{d.number} ({d.county})" for d in districts.values())
        raise ValueError(f"„{key}“ gibt es mehrmals, bitte die Nummer angeben: {choices}")
    return next(iter(districts.values()))


def to_parcel(feature: dict[str, Any]) -> dict[str, Any]:
    """A WFS parcel in the format of the INSPIRE extract (tools/flurstuecke_extrahieren.py)."""
    p = feature["properties"]
    numerator = str(int(p["flstnrzae"]))
    denominator = str(int(p["flstnrnen"])) if p.get("flstnrnen") else None
    return {
        "type": "Feature",
        "properties": {
            "kennzeichen": p["flstkennz"],
            "gemarkung_nr": p["gemaschl"][2:],
            "flur": int(p["flurschl"][6:9]),
            "zaehler": numerator,
            "nenner": denominator,
            "label": f"{numerator}/{denominator}" if denominator else numerator,
            "flaeche_m2": float(p["flaeche"]),
            "gemarkung": p["gemarkung"],
            "kreis": p["kreis"],
        },
        "geometry": feature["geometry"],
    }


async def fetch_parcels(client: httpx.AsyncClient, district: District) -> list[dict[str, Any]]:
    query = _equals("gemaschl", RLP + district.number)
    parcels: list[dict[str, Any]] = []
    start = 0
    while True:
        page = await _get_features(client, query, _PARCEL_FIELDS, PAGE_SIZE, start)
        parcels.extend(to_parcel(ft) for ft in page if ft.get("geometry"))
        logger.info("%s: %d Flurstücke geladen", district.name, len(parcels))
        if len(page) < PAGE_SIZE:
            return parcels
        start += PAGE_SIZE


def district_feature(district: District, parcels: list[dict[str, Any]]) -> dict[str, Any]:
    """The district as in `gemarkungen.geojson`, outlined by the union of its parcels."""
    outline = unary_union([shape(p["geometry"]) for p in parcels]) if parcels else None
    return {
        "type": "Feature",
        "properties": {
            "gemarkung_nr": district.number,
            "gemarkung": district.name,
            "kreis": district.county,
            "ars": district.ars,
            "flurstuecke": len(parcels),
        },
        "geometry": mapping(outline) if outline is not None else None,
    }


def client(transport: httpx.AsyncBaseTransport | None = None) -> httpx.AsyncClient:
    return httpx.AsyncClient(
        timeout=httpx.Timeout(180.0, connect=20.0),
        transport=transport,
        headers={"User-Agent": "Schlagkartei (+https://github.com/Wahlex-1/schlagkartei)"},
    )
