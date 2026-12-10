"""Minimal ESRI shapefile writer for polygons in WGS84 (ADR-090).

Written by hand instead of pulling in a library: polygons and a few text and
number columns are all the steering terminals need. Outer rings run clockwise,
holes counter-clockwise, as the format requires.
"""

import struct
from dataclasses import dataclass
from decimal import Decimal

from shapely.geometry import MultiPolygon, Polygon
from shapely.geometry.polygon import orient

PRJ_WGS84 = (
    'GEOGCS["GCS_WGS_1984",DATUM["D_WGS_1984",SPHEROID["WGS_1984",6378137.0,298.257223563]],'
    'PRIMEM["Greenwich",0.0],UNIT["Degree",0.0174532925199433]]'
)
# Text columns in Windows-1252: old terminals ignore the .cpg file and read ANSI.
ENCODING = "cp1252"
POLYGON = 5


@dataclass(frozen=True)
class Column:
    name: str  # at most 10 characters
    kind: str  # "C" text or "N" number
    length: int
    decimals: int = 0


Value = str | int | float | Decimal | None


def _parts(geometry: Polygon | MultiPolygon) -> list[list[tuple[float, float]]]:
    polygons = geometry.geoms if isinstance(geometry, MultiPolygon) else [geometry]
    rings: list[list[tuple[float, float]]] = []
    for polygon in polygons:
        oriented = orient(polygon, sign=-1.0)
        rings.append([(x, y) for x, y, *_ in oriented.exterior.coords])
        rings.extend([(x, y) for x, y, *_ in hole.coords] for hole in oriented.interiors)
    return rings


def _header(file_length_bytes: int, bbox: tuple[float, float, float, float]) -> bytes:
    return (
        struct.pack(">i5i", 9994, 0, 0, 0, 0, 0)
        + struct.pack(">i", file_length_bytes // 2)
        + struct.pack("<ii", 1000, POLYGON)
        + struct.pack("<4d", *bbox)
        + struct.pack("<4d", 0, 0, 0, 0)
    )


def _cell(column: Column, value: Value) -> bytes:
    if column.kind == "N":
        text = "" if value is None else f"{float(value):.{column.decimals}f}"
        return text[: column.length].rjust(column.length).encode("ascii")
    raw = ("" if value is None else str(value)).encode(ENCODING, errors="replace")
    return raw[: column.length].ljust(column.length, b" ")


def _dbf(columns: list[Column], rows: list[list[Value]]) -> bytes:
    header_length = 32 + 32 * len(columns) + 1
    record_length = 1 + sum(c.length for c in columns)
    # Date of last update left at 1995-07-26 (any valid date will do); 0x57 = ANSI.
    out = bytearray(
        struct.pack("<BBBBIHH20x", 0x03, 95, 7, 26, len(rows), header_length, record_length)
    )
    out[29] = 0x57
    for column in columns:
        out += struct.pack(
            "<11sc4xBB14x",
            column.name.encode("ascii")[:10],
            column.kind.encode("ascii"),
            column.length,
            column.decimals,
        )
    out += b"\r"
    for row in rows:
        out += b" " + b"".join(_cell(c, v) for c, v in zip(columns, row, strict=True))
    out += b"\x1a"
    return bytes(out)


def write(
    shapes: list[Polygon | MultiPolygon], columns: list[Column], rows: list[list[Value]]
) -> dict[str, bytes]:
    """The .shp, .shx, .dbf, .prj and .cpg contents, keyed by extension."""
    if len(shapes) != len(rows):
        raise ValueError("one row per shape")
    records = bytearray()
    index = bytearray()
    minx = miny = float("inf")
    maxx = maxy = float("-inf")
    for number, shape in enumerate(shapes, start=1):
        rings = _parts(shape)
        points = [p for ring in rings for p in ring]
        bx = (
            min(p[0] for p in points),
            min(p[1] for p in points),
            max(p[0] for p in points),
            max(p[1] for p in points),
        )
        minx, miny = min(minx, bx[0]), min(miny, bx[1])
        maxx, maxy = max(maxx, bx[2]), max(maxy, bx[3])
        starts, start = [], 0
        for ring in rings:
            starts.append(start)
            start += len(ring)
        content = (
            struct.pack("<i4dii", POLYGON, *bx, len(rings), len(points))
            + struct.pack(f"<{len(starts)}i", *starts)
            + b"".join(struct.pack("<2d", x, y) for x, y in points)
        )
        index += struct.pack(">ii", (100 + len(records)) // 2, len(content) // 2)
        records += struct.pack(">ii", number, len(content) // 2) + content
    bbox = (minx, miny, maxx, maxy) if shapes else (0.0, 0.0, 0.0, 0.0)
    return {
        "shp": _header(100 + len(records), bbox) + bytes(records),
        "shx": _header(100 + len(index), bbox) + bytes(index),
        "dbf": _dbf(columns, rows),
        "prj": PRJ_WGS84.encode("ascii"),
        "cpg": b"1252",
    }
