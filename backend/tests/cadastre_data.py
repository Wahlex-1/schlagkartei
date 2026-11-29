"""Small synthetic cadastre in the format of the Bonitur extract (ADR-020)."""

import json
from pathlib import Path
from typing import Any

# Squares of 0.001° (about 73 m x 111 m) in the test district.
ORIGIN_LON, ORIGIN_LAT = 8.08, 49.13
STEP = 0.001


def square(col: int, row: int = 0, cols: int = 1) -> dict[str, Any]:
    west, south = ORIGIN_LON + col * STEP, ORIGIN_LAT + row * STEP
    east, north = west + cols * STEP, south + STEP
    return {
        "type": "Polygon",
        "coordinates": [
            [[west, south], [east, south], [east, north], [west, north], [west, south]]
        ],
    }


def parcel(district: str, numerator: int, denominator: int | None, col: int) -> dict[str, Any]:
    label = f"{numerator}/{denominator}" if denominator else str(numerator)
    kennzeichen = f"07{district}000{numerator:05d}{denominator or 0:04d}__"
    if denominator is None:
        kennzeichen = f"07{district}000{numerator:05d}______"
    return {
        "type": "Feature",
        "properties": {
            "kennzeichen": kennzeichen,
            "gemarkung_nr": district,
            "flur": 0,
            "zaehler": str(numerator),
            "nenner": str(denominator) if denominator else None,
            "label": label,
            "flaeche_m2": 8100.0,
        },
        "geometry": square(col),
    }


def write_cadastre(target: Path, district: str, name: str, parcels: list[dict[str, Any]]) -> Path:
    target.mkdir(parents=True, exist_ok=True)
    filename = f"{district}_{name}.geojson"
    index = {
        "type": "FeatureCollection",
        "features": [
            {
                "type": "Feature",
                "properties": {
                    "gemarkung_nr": district,
                    "gemarkung": name,
                    "kreis": "Südliche Weinstraße",
                    "ars": "07337",
                    "flurstuecke": len(parcels),
                    "datei": filename,
                },
                "geometry": square(-1, -1, cols=10),
            }
        ],
    }
    (target / "gemarkungen.geojson").write_text(json.dumps(index), encoding="utf-8")
    (target / filename).write_text(
        json.dumps({"type": "FeatureCollection", "features": parcels}), encoding="utf-8"
    )
    return target
