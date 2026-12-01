#!/usr/bin/env python3
"""
Extrahiert Flurstücke aus dem INSPIRE-Flurstücksdatensatz des LVermGeo RLP
(dlkm_cp.gml, WFS-Export, CadastralParcels 4.0, EPSG:4258) für ausgewählte Kreise
und schreibt sie als GeoJSON (eine Datei pro Gemarkung).

Nur Python-Standardbibliothek (xml.etree, json, csv).

Ablauf (ein einziger Lesedurchgang durch die ~12-GB-Datei):
  1. Die Datei wird blockweise gelesen und an </wfs:member> zerlegt.
  2. Flurstücke: Vorfilter über den Referenzpunkt (Bounding Box der Kreise),
     nur Treffer werden mit xml.etree geparst und in eine Zwischendatei geschrieben.
  3. Gemarkungen (CadastralZoning, 2. Ebene) werden komplett gesammelt.
  4. Danach: Gemarkung -> Kreis per Punkt-in-Polygon (Referenzpunkt der Gemarkung
     gegen die Kreisgrenzen aus VG250), dann Flurstücke nach Gemarkung ausschreiben.

Flurstückskennzeichen (nationalCadastralReference), 20 Zeichen:
  LL GGGG FFF ZZZZZ NNNN __
  07 5355 000 04750 0004 __   -> Land 07, Gemarkung 5355, Flur 0, 4750/4
  "_" = nicht belegt (z. B. kein Nenner).

Aufruf (Kreisschlüssel siehe docs/INSTALLATION.md, Schritt 4):
  python3 tools/flurstuecke_extrahieren.py --gml ~/kataster/dlkm_cp.gml --ars 07337 --out ~/kataster/flurstuecke
  python3 tools/flurstuecke_extrahieren.py --gml ... --ars 07337 07313 --ohne 5355 --mit 1234   # Korrektur

Die Ausgabe liest `python -m app.cli import-cadastre --source <out>` (ADR-020).

Quellen / Lizenz:
  Flurstücke: © GeoBasis-DE / LVermGeoRP, dl-de/by-2.0
  Kreisgrenzen (VG250): © GeoBasis-DE / BKG, dl-de/by-2.0
"""

import argparse
import csv
import json
import os
import re
import resource
import sys
import time
import xml.etree.ElementTree as ET


NS = {
    "wfs": "http://www.opengis.net/wfs/2.0",
    "cp": "http://inspire.ec.europa.eu/schemas/cp/4.0",
    "gml": "http://www.opengis.net/gml/3.2",
    "gn": "http://inspire.ec.europa.eu/schemas/gn/4.0",
    "xlink": "http://www.w3.org/1999/xlink",
}
GML = "{%s}" % NS["gml"]

KREISE_URL = (
    "https://sgx.geodatenzentrum.de/wfs_vg250?service=WFS&version=2.0.0"
    "&request=GetFeature&typeNames=vg250:vg250_krs&outputFormat=application/json"
    "&srsName=EPSG:4326&CQL_FILTER=ars%20IN%20({ars})"
)

MEMBER_END = "</wfs:member>"
POS_RE = re.compile(r"<cp:referencePoint><gml:Point[^>]*><gml:pos>([^<]+)</gml:pos>")
CHUNK = 64 * 1024 * 1024
DECIMALS = 7  # ~1 cm


# ---------------------------------------------------------------- Geometrie

def point_in_ring(lon, lat, ring):
    inside = False
    j = len(ring) - 1
    for i in range(len(ring)):
        xi, yi = ring[i][0], ring[i][1]
        xj, yj = ring[j][0], ring[j][1]
        if (yi > lat) != (yj > lat) and lon < (xj - xi) * (lat - yi) / (yj - yi) + xi:
            inside = not inside
        j = i
    return inside


def point_in_multipolygon(lon, lat, mpoly):
    for poly in mpoly:
        if point_in_ring(lon, lat, poly[0]) and not any(
            point_in_ring(lon, lat, hole) for hole in poly[1:]
        ):
            return True
    return False


def poslist_to_ring(text):
    """GML-posList in EPSG:4258 ist 'lat lon lat lon ...' -> GeoJSON [lon, lat]."""
    v = text.split()
    return [
        [round(float(v[i + 1]), DECIMALS), round(float(v[i]), DECIMALS)]
        for i in range(0, len(v) - 1, 2)
    ]


def geometry_of(elem):
    """Alle gml:Polygon unterhalb von cp:geometry -> GeoJSON Polygon/MultiPolygon."""
    geom = elem.find("cp:geometry", NS)
    polys = []
    for p in geom.iter(GML + "Polygon"):
        rings = []
        ext = p.find("gml:exterior/gml:LinearRing/gml:posList", NS)
        if ext is None:
            continue
        rings.append(poslist_to_ring(ext.text))
        for hole in p.findall("gml:interior/gml:LinearRing/gml:posList", NS):
            rings.append(poslist_to_ring(hole.text))
        polys.append(rings)
    if len(polys) == 1:
        return {"type": "Polygon", "coordinates": polys[0]}
    return {"type": "MultiPolygon", "coordinates": polys}


def reference_point(elem):
    lat, lon = map(float, elem.find("cp:referencePoint/gml:Point/gml:pos", NS).text.split())
    return lon, lat


# ---------------------------------------------------------------- Kennzeichen

def strip_num(s):
    s = s.replace("_", "").lstrip("0")
    return s or None


def parse_kennzeichen(fsk):
    return {
        "land": fsk[0:2],
        "gemarkung_nr": fsk[2:6],
        "flur": int(fsk[6:9].replace("_", "0") or 0),
        "zaehler": strip_num(fsk[9:14]),
        "nenner": strip_num(fsk[14:18]),
    }


# ---------------------------------------------------------------- Kreise

def load_kreise(path, ars_list):
    if not os.path.exists(path):
        import urllib.request
        url = KREISE_URL.format(ars=",".join("'%s'" % a for a in ars_list))
        print("Lade Kreisgrenzen (VG250) vom BKG ...", file=sys.stderr)
        with urllib.request.urlopen(url) as r, open(path, "wb") as f:
            f.write(r.read())
    with open(path, encoding="utf-8") as f:
        data = json.load(f)
    kreise = []
    for feat in data["features"]:
        p = feat["properties"]
        if p["ars"] not in ars_list:
            continue
        g = feat["geometry"]
        mpoly = g["coordinates"] if g["type"] == "MultiPolygon" else [g["coordinates"]]
        xs = [x for poly in mpoly for x, _ in poly[0]]
        ys = [y for poly in mpoly for _, y in poly[0]]
        kreise.append({"ars": p["ars"], "name": p["gen"], "bez": p["bez"], "mpoly": mpoly,
                       "bbox": (min(xs), min(ys), max(xs), max(ys))})
    missing = set(ars_list) - {k["ars"] for k in kreise}
    if missing:
        sys.exit("Kreise nicht in %s gefunden: %s" % (path, ", ".join(sorted(missing))))
    return kreise


def bbox_of(kreise, margin):
    xs, ys = [], []
    for k in kreise:
        for poly in k["mpoly"]:
            for x, y in poly[0]:
                xs.append(x)
                ys.append(y)
    return min(xs) - margin, min(ys) - margin, max(xs) + margin, max(ys) + margin


def kreis_of(lon, lat, kreise):
    for k in kreise:
        x0, y0, x1, y1 = k["bbox"]
        if x0 <= lon <= x1 and y0 <= lat <= y1 and point_in_multipolygon(lon, lat, k["mpoly"]):
            return k
    return None


# ---------------------------------------------------------------- Lesen

def iter_members(path):
    """Liefert (Kopf-Starttag, Member-String) für jedes <wfs:member> der Datei."""
    with open(path, "r", encoding="utf-8") as f:
        buf = f.read(CHUNK)
        start = buf.index("<wfs:member>")
        root_tag = buf[buf.index("<wfs:FeatureCollection"):start]
        buf = buf[start:]
        while True:
            pos = 0
            while True:
                end = buf.find(MEMBER_END, pos)
                if end < 0:
                    break
                end += len(MEMBER_END)
                yield root_tag, buf[pos:end]
                pos = end
            buf = buf[pos:]
            more = f.read(CHUNK)
            if not more:
                break
            buf += more


def parse_member(root_tag, member):
    root = ET.fromstring(root_tag + member + "</wfs:FeatureCollection>")
    return root[0][0]  # wfs:member -> Feature


def zoning_name(elem):
    t = elem.find("cp:name/gn:GeographicalName/gn:spelling/gn:SpellingOfName/gn:text", NS)
    return t.text if t is not None else None


# ---------------------------------------------------------------- Hauptprogramm

def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--gml", required=True, help="dlkm_cp.gml des LVermGeo RLP")
    ap.add_argument("--ars", nargs="+", required=True,
                    help="Kreisschlüssel, z. B. 07337 (Südliche Weinstraße) 07313 (Landau)")
    ap.add_argument("--out", required=True, help="Ordner für die GeoJSON-Dateien je Gemarkung")
    ap.add_argument("--kreise", default=None,
                    help="GeoJSON mit Kreisgrenzen (VG250); Standard: kreise_vg250.geojson im "
                         "Ausgabeordner, wird bei Fehlen vom BKG geladen")
    ap.add_argument("--mit", nargs="*", default=[], help="Gemarkungsnummern zusätzlich aufnehmen")
    ap.add_argument("--ohne", nargs="*", default=[], help="Gemarkungsnummern ausschließen")
    ap.add_argument("--rand", type=float, default=0.03,
                    help="Rand der Bounding Box in Grad für den Vorfilter (Standard 0.03 ≈ 3 km)")
    args = ap.parse_args()

    os.makedirs(args.out, exist_ok=True)
    kreise = load_kreise(args.kreise or os.path.join(args.out, "kreise_vg250.geojson"), args.ars)
    minx, miny, maxx, maxy = bbox_of(kreise, args.rand)
    os.makedirs(args.out, exist_ok=True)
    tmp_path = os.path.join(args.out, "_kandidaten.jsonl")

    total = os.path.getsize(args.gml)
    gemarkungen = {}  # "5355" -> {...}
    n_parcels = n_cand = 0
    done = 0
    t0 = time.time()
    next_report = 0

    with open(tmp_path, "w", encoding="utf-8") as tmp:
        for root_tag, member in iter_members(args.gml):
            done += len(member)
            if done >= next_report:
                el = time.time() - t0
                print("\r%5.1f %%  %d Flurstücke gelesen, %d im Gebiet, %d Gemarkungen  (%.0f s)"
                      % (100.0 * done / total, n_parcels, n_cand, len(gemarkungen), el),
                      end="", file=sys.stderr, flush=True)
                next_report += 256 * 1024 * 1024

            if member.startswith("<wfs:member><cp:CadastralParcel"):
                n_parcels += 1
                m = POS_RE.search(member)
                if not m:
                    continue
                lat, lon = map(float, m.group(1).split())
                if not (minx <= lon <= maxx and miny <= lat <= maxy):
                    continue
                elem = parse_member(root_tag, member)
                ref = elem.find("cp:nationalCadastralReference", NS)
                if ref is None or not ref.text:
                    continue
                fsk = ref.text
                props = {"kennzeichen": fsk}
                props.update(parse_kennzeichen(fsk))
                label = elem.find("cp:label", NS)
                props["label"] = label.text if label is not None else None
                area = elem.find("cp:areaValue", NS)
                props["flaeche_m2"] = float(area.text) if area is not None and area.text else None
                tmp.write(json.dumps({"type": "Feature", "properties": props,
                                      "geometry": geometry_of(elem)},
                                     ensure_ascii=False, separators=(",", ":")) + "\n")
                n_cand += 1

            elif member.startswith("<wfs:member><cp:CadastralZoning"):
                elem = parse_member(root_tag, member)
                zid = elem.find("cp:nationalCadastalZoningReference", NS).text
                if len(zid) != 6:  # nur Gemarkungsebene (07 + 4 Ziffern)
                    continue
                lon, lat = reference_point(elem)
                level = elem.find("cp:levelName/*", NS)
                gemarkungen[zid[2:]] = {
                    "nr": zid[2:],
                    "name": zoning_name(elem),
                    "ebene": level.text if level is not None else None,
                    "ref": (lon, lat),
                    "geometry": geometry_of(elem),
                }
    print(file=sys.stderr)

    # --- Gemarkung -> Kreis
    auswahl = {}
    for nr, g in gemarkungen.items():
        k = kreis_of(g["ref"][0], g["ref"][1], kreise)
        if k:
            auswahl[nr] = k
    for nr in args.mit:
        if nr in gemarkungen and nr not in auswahl:
            auswahl[nr] = {"ars": None, "name": "manuell"}
    for nr in args.ohne:
        auswahl.pop(nr, None)

    # Prüfhinweis: Gemarkungen, die nur teilweise im Gebiet liegen (Grenzfälle)
    grenzfaelle = []
    for nr, g in gemarkungen.items():
        coords = [c for poly in (g["geometry"]["coordinates"] if g["geometry"]["type"] == "MultiPolygon"
                                 else [g["geometry"]["coordinates"]]) for c in poly[0]]
        if not any(x0 <= x <= x1 and y0 <= y <= y1 for x, y in coords
                   for x0, y0, x1, y1 in [(minx, miny, maxx, maxy)]):
            continue
        sample = coords[:: max(1, len(coords) // 200)]
        inside = sum(1 for x, y in sample if kreis_of(x, y, kreise))
        share = inside / len(sample) if sample else 0
        if 0.3 < share < 0.7:
            grenzfaelle.append((nr, g["name"], share, nr in auswahl))

    # --- Flurstücke nach Gemarkung ausschreiben
    soft, hard = resource.getrlimit(resource.RLIMIT_NOFILE)
    want = min(hard, max(soft, len(auswahl) + 64))
    if want > soft:
        resource.setrlimit(resource.RLIMIT_NOFILE, (want, hard))

    def fname(nr):
        name = gemarkungen[nr]["name"] or "unbekannt"
        safe = re.sub(r"[^A-Za-z0-9ÄÖÜäöüß_-]+", "_", name).strip("_")
        return "%s_%s.geojson" % (nr, safe)

    handles, counts = {}, {}
    with open(tmp_path, encoding="utf-8") as tmp:
        for line in tmp:
            feat = json.loads(line)
            nr = feat["properties"]["gemarkung_nr"]
            if nr not in auswahl:
                continue
            props = feat["properties"]
            props["gemarkung"] = gemarkungen[nr]["name"]
            props["kreis"] = auswahl[nr]["name"]
            fh = handles.get(nr)
            if fh is None:
                fh = open(os.path.join(args.out, fname(nr)), "w", encoding="utf-8")
                fh.write('{"type":"FeatureCollection","features":[\n')
                handles[nr] = fh
                counts[nr] = 0
            else:
                fh.write(",\n")
            fh.write(json.dumps(feat, ensure_ascii=False, separators=(",", ":")))
            counts[nr] += 1
    for fh in handles.values():
        fh.write("\n]}\n")
        fh.close()
    os.remove(tmp_path)

    # --- Gemarkungsübersicht
    feats = []
    with open(os.path.join(args.out, "gemarkungen.csv"), "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f, delimiter=";")
        w.writerow(["gemarkung_nr", "gemarkung", "kreis", "ars", "flurstuecke", "datei"])
        for nr in sorted(auswahl, key=lambda n: (auswahl[n]["name"], gemarkungen[n]["name"] or "")):
            g, k = gemarkungen[nr], auswahl[nr]
            datei = fname(nr) if nr in counts else ""
            w.writerow([nr, g["name"], k["name"], k["ars"], counts.get(nr, 0), datei])
            feats.append({"type": "Feature",
                          "properties": {"gemarkung_nr": nr, "gemarkung": g["name"],
                                         "kreis": k["name"], "ars": k["ars"],
                                         "flurstuecke": counts.get(nr, 0), "datei": datei},
                          "geometry": g["geometry"]})
    with open(os.path.join(args.out, "gemarkungen.geojson"), "w", encoding="utf-8") as f:
        json.dump({"type": "FeatureCollection", "features": feats}, f,
                  ensure_ascii=False, separators=(",", ":"))
    with open(os.path.join(args.out, "QUELLEN.txt"), "w", encoding="utf-8") as f:
        f.write("Flurstücke und Gemarkungen: © GeoBasis-DE / LVermGeoRP %s, dl-de/by-2.0 "
                "(www.govdata.de/dl-de/by-2-0), Datensatz dlkm_cp.gml (INSPIRE CadastralParcels)\n"
                "Kreisgrenzen: © GeoBasis-DE / BKG, VG250, dl-de/by-2.0\n"
                "Koordinaten: EPSG:4258 (ETRS89), GeoJSON-Reihenfolge Länge/Breite\n" % time.strftime("%Y"))

    # --- Bericht
    print("Kreise: %s" % ", ".join("%s (%s)" % (k["name"], k["ars"]) for k in kreise))
    print("Flurstücke in RLP gesamt: %d, im Vorfilter: %d" % (n_parcels, n_cand))
    print("Gemarkungen ausgewählt: %d, Flurstücke ausgeschrieben: %d"
          % (len(auswahl), sum(counts.values())))
    for k in kreise:
        nrs = [n for n in auswahl if auswahl[n]["ars"] == k["ars"]]
        print("  %-28s %3d Gemarkungen  %7d Flurstücke"
              % (k["name"], len(nrs), sum(counts.get(n, 0) for n in nrs)))
    leer = [n for n in auswahl if n not in counts]
    if leer:
        print("Achtung, Gemarkungen ohne Flurstücke (Vorfilter-Rand zu klein?): %s" % ", ".join(leer))
    if grenzfaelle:
        print("Grenzfälle (Gemarkung liegt nur teilweise im Gebiet, ggf. mit --mit/--ohne korrigieren):")
        for nr, name, share, sel in sorted(grenzfaelle):
            print("  %s %-30s %3.0f %% im Gebiet  -> %s"
                  % (nr, name, share * 100, "aufgenommen" if sel else "nicht aufgenommen"))
    size = sum(os.path.getsize(os.path.join(args.out, fn)) for fn in os.listdir(args.out))
    print("Ausgabe: %s/ (%.1f MB)" % (args.out, size / 1e6))


if __name__ == "__main__":
    main()
