"""Boundary files for steering terminals, packed as a ZIP for a USB stick (ADR-090).

- ISO-XML: ISOBUS task data (ISO 11783-10, version 4.3, as FendtONE asks for version 4),
  folder TASKDATA; read by Fendt, Claas, Müller-Elektronik, Topcon and most ISOBUS terminals.
- Shapefile: one file with every field, WGS84; e.g. for the John Deere
  Operations Center or FendtONE.
- Trimble: one Boundary.shp per field under AgGPS/Data/<client>/<farm>/<field>.
- Case IH / New Holland: one shapefile per field in the folder "Shapefile".
- KML: Google Earth format, read by some terminals and most apps.
"""

import io
import re
import unicodedata
import xml.etree.ElementTree as ET
import zipfile
from dataclasses import dataclass
from decimal import Decimal
from enum import StrEnum

from shapely.geometry import MultiPolygon, Polygon
from shapely.geometry.polygon import orient

from app.guidance import shapefile
from app.guidance.shapefile import Column


class GuidanceFormat(StrEnum):
    isoxml = "isoxml"
    shapefile = "shapefile"
    trimble = "trimble"
    cnh = "cnh"
    kml = "kml"


@dataclass(frozen=True)
class Field:
    name: str
    field_name: str | None
    parcels: str
    area_m2: Decimal
    geometry: Polygon | MultiPolygon


SOFTWARE = "Open-Schlagkartei"
# ISO 11783-10 limits designators to 32 characters.
ISO_TEXT = 32


def _polygons(geometry: Polygon | MultiPolygon) -> list[Polygon]:
    return list(geometry.geoms) if isinstance(geometry, MultiPolygon) else [geometry]


def safe_name(text: str, fallback: str = "Feld") -> str:
    """A file or folder name every terminal can read: ASCII, no separators."""
    text = text.replace("ß", "ss")
    for umlaut, plain in (("ä", "ae"), ("ö", "oe"), ("ü", "ue")):
        text = text.replace(umlaut, plain).replace(umlaut.upper(), plain.capitalize())
    text = unicodedata.normalize("NFKD", text).encode("ascii", "ignore").decode("ascii")
    text = re.sub(r"[^A-Za-z0-9 _.-]+", "_", text).strip(" ._")
    return text[:60] or fallback


def _unique(names: list[str]) -> list[str]:
    seen: dict[str, int] = {}
    out = []
    for name in names:
        key = name.lower()
        seen[key] = seen.get(key, 0) + 1
        out.append(name if seen[key] == 1 else f"{name}_{seen[key]}")
    return out


def _xml(root: ET.Element) -> bytes:
    """With the declaration in the usual spelling; some terminals parse it strictly."""
    ET.indent(root)
    body: bytes = ET.tostring(root, encoding="utf-8")
    return b'<?xml version="1.0" encoding="UTF-8"?>\n' + body


def _coordinate(value: float) -> str:
    return f"{value:.9f}"


def isoxml(fields: list[Field], farm: str) -> dict[str, bytes]:
    root = ET.Element(
        "ISO11783_TaskData",
        {
            "VersionMajor": "4",
            "VersionMinor": "3",
            "ManagementSoftwareManufacturer": SOFTWARE,
            "ManagementSoftwareVersion": "1",
            "DataTransferOrigin": "1",
        },
    )
    farm_name = (farm or SOFTWARE)[:ISO_TEXT]
    ET.SubElement(root, "CTR", {"A": "CTR1", "B": farm_name})
    ET.SubElement(root, "FRM", {"A": "FRM1", "B": farm_name, "I": "CTR1"})
    for number, item in enumerate(fields, start=1):
        pfd = ET.SubElement(
            root,
            "PFD",
            {
                "A": f"PFD{number}",
                "C": item.name[:ISO_TEXT],
                "D": str(int(item.area_m2.to_integral_value())),
                "E": "CTR1",
                "F": "FRM1",
            },
        )
        for polygon in _polygons(item.geometry):
            # PolygonType 1 = field boundary
            pln = ET.SubElement(pfd, "PLN", {"A": "1"})
            rings = [(1, polygon.exterior)] + [(2, ring) for ring in polygon.interiors]
            for kind, ring in rings:
                lsg = ET.SubElement(pln, "LSG", {"A": str(kind)})
                for x, y, *_ in ring.coords:
                    # PointType 2 = other; C = north, D = east
                    ET.SubElement(lsg, "PNT", {"A": "2", "C": _coordinate(y), "D": _coordinate(x)})
    return {"TASKDATA/TASKDATA.XML": _xml(root)}


COLUMNS = [
    Column("NAME", "C", 80),
    Column("GEWANN", "C", 80),
    Column("FLURST", "C", 254),
    Column("FLAECHE_HA", "N", 12, 4),
]


def _row(item: Field) -> list[shapefile.Value]:
    return [item.name, item.field_name, item.parcels, item.area_m2 / 10_000]


def _shapes(prefix: str, fields: list[Field]) -> dict[str, bytes]:
    files = shapefile.write([f.geometry for f in fields], COLUMNS, [_row(f) for f in fields])
    return {f"{prefix}.{ext}": data for ext, data in files.items()}


def shape_all(fields: list[Field], farm: str) -> dict[str, bytes]:
    return _shapes(safe_name(farm, "Schlaege"), fields)


def trimble(fields: list[Field], farm: str) -> dict[str, bytes]:
    client = safe_name(farm, "Betrieb")
    out: dict[str, bytes] = {}
    for name, item in zip(_unique([safe_name(f.name) for f in fields]), fields, strict=True):
        out |= _shapes(f"AgGPS/Data/{client}/{client}/{name}/Boundary", [item])
    return out


def cnh(fields: list[Field], farm: str) -> dict[str, bytes]:
    out: dict[str, bytes] = {}
    for name, item in zip(_unique([safe_name(f.name) for f in fields]), fields, strict=True):
        out |= _shapes(f"Shapefile/{name}", [item])
    return out


def _kml_ring(parent: ET.Element, tag: str, coords: list[tuple[float, ...]]) -> None:
    ring = ET.SubElement(ET.SubElement(parent, tag), "LinearRing")
    ET.SubElement(ring, "coordinates").text = " ".join(
        f"{_coordinate(c[0])},{_coordinate(c[1])}" for c in coords
    )


def kml(fields: list[Field], farm: str) -> dict[str, bytes]:
    root = ET.Element("kml", {"xmlns": "http://www.opengis.net/kml/2.2"})
    document = ET.SubElement(root, "Document")
    ET.SubElement(document, "name").text = farm or SOFTWARE
    for item in fields:
        placemark = ET.SubElement(document, "Placemark")
        ET.SubElement(placemark, "name").text = item.name
        ET.SubElement(placemark, "description").text = item.parcels
        multi = ET.SubElement(placemark, "MultiGeometry")
        for polygon in _polygons(item.geometry):
            # KML wants outer rings counter-clockwise
            oriented = orient(polygon, sign=1.0)
            element = ET.SubElement(multi, "Polygon")
            _kml_ring(element, "outerBoundaryIs", list(oriented.exterior.coords))
            for hole in oriented.interiors:
                _kml_ring(element, "innerBoundaryIs", list(hole.coords))
    return {f"{safe_name(farm, 'Schlaege')}.kml": _xml(root)}


WRITERS = {
    GuidanceFormat.isoxml: isoxml,
    GuidanceFormat.shapefile: shape_all,
    GuidanceFormat.trimble: trimble,
    GuidanceFormat.cnh: cnh,
    GuidanceFormat.kml: kml,
}


def build_zip(fmt: GuidanceFormat, fields: list[Field], farm: str) -> bytes:
    buffer = io.BytesIO()
    with zipfile.ZipFile(buffer, "w", zipfile.ZIP_DEFLATED) as archive:
        for path, data in WRITERS[fmt](fields, farm).items():
            archive.writestr(path, data)
    return buffer.getvalue()
