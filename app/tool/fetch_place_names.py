#!/usr/bin/env python3
"""Fetch place names (settlements incl. districts) from GN250 of the BKG (WFS, INSPIRE
NamedPlace) for Rhineland-Palatinate and write app/assets/place_names.json, which labels
the aerial image (ADR-023).

Standard library only. Source: © GeoBasis-DE / BKG (GN250), dl-de/by-2-0.
Run: python3 app/tool/fetch_place_names.py
"""

import json
import re
import urllib.request
from pathlib import Path

BBOX = (48.95, 6.10, 50.95, 8.52)  # Rhineland-Palatinate: south, west, north, east (WGS84)
URL = (
    "https://sgx.geodatenzentrum.de/wfs_gn250_inspire?service=WFS&version=2.0.0"
    "&request=GetFeature&typeNames=gn:NamedPlace&outputFormat=application/geo%2Bjson"
    "&count=10000&bbox={},{},{},{},urn:ogc:def:crs:EPSG::4326"
)
TARGET = Path(__file__).resolve().parent.parent / "assets" / "place_names.json"


def first(value):
    """A few places near the border carry several names or types; take the first."""
    return value[0] if isinstance(value, list) else value


def name(feature):
    names = first(feature["properties"]["name"])["GeographicalName"]
    return first(names["spelling"])["SpellingOfName"]["text"]


def kind(feature):
    return first(feature["properties"]["localType"])["LocalisedCharacterString"]["value"]


def short(value):
    """'Herxheim bei Landau/Pfalz' -> 'Herxheim', 'Berg (Pfalz)' -> 'Berg'."""
    return re.split(r" bei | in der | an der | am | im | \(", value)[0].strip()


def main():
    with urllib.request.urlopen(URL.format(*BBOX), timeout=180) as response:  # noqa: S310
        features = json.load(response)["features"]
    # Places that are also the seat of an administrative unit get a larger label.
    major = {
        short(name(f))
        for f in features
        if kind(f) in ("AX_KreisRegion", "AX_Verwaltungsgemeinschaft", "AX_Kreis")
    }
    places, seen = [], set()
    for f in features:
        if kind(f) != "AX_Ortslage":
            continue
        n = short(name(f))
        lon, lat = f["geometry"]["coordinates"][:2]
        key = (n, round(lon, 2), round(lat, 2))
        if key in seen:
            continue
        seen.add(key)
        places.append({"n": n, "lon": round(lon, 5), "lat": round(lat, 5), "g": int(n in major)})
    places.sort(key=lambda p: (-p["g"], p["n"]))
    TARGET.write_text(json.dumps(places, ensure_ascii=False, separators=(",", ":")), "utf-8")
    print(f"{len(places)} places -> {TARGET}")


if __name__ == "__main__":
    main()
