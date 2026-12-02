#!/usr/bin/env python3
"""Liste aller Gemarkungen in Rheinland-Pfalz aus dem ALKIS-WFS (ADR-071).

Fragt für jede Gemarkungsnummer 0001 bis 9999 ein einziges Flurstück ab und schreibt
Nummer, Name, Gemeinde und Kreis nach backend/app/cadastre/gemarkungen_rlp.csv, die
Grundlage der Gemarkungssuche. Nur nötig, wenn eine neue Gemarkung fehlt. Dauert mit
6 gleichzeitigen Abfragen etwa eine Viertelstunde.

  cd backend && uv run python ../tools/gemarkungen_rlp.py app/cadastre/gemarkungen_rlp.csv

Quelle: © GeoBasis-DE / LVermGeoRP, dl-de/by-2.0
"""
import asyncio, csv, sys
import httpx

URL = "https://geo5.service24.rlp.de/wfs/alkis_rp.fcgi"
OUT = sys.argv[1]

def flt(v):
    return ('<Filter xmlns="http://www.opengis.net/fes/2.0"><PropertyIsEqualTo>'
            f'<ValueReference>gemaschl</ValueReference><Literal>07{v:04d}</Literal>'
            '</PropertyIsEqualTo></Filter>')

async def one(client, sem, n, rows):
    async with sem:
        for attempt in range(4):
            try:
                r = await client.get(URL, params={
                    "service": "WFS", "version": "2.0.0", "request": "GetFeature",
                    "typeNames": "ave:Flurstueck", "count": "1",
                    "outputFormat": "application/json; subtype=geojson",
                    "propertyName": "gemarkung,gemaschl,gemeinde,gmdschl,kreis,kreisschl",
                    "FILTER": flt(n)})
                r.raise_for_status()
                f = r.json()["features"]
                if f:
                    p = f[0]["properties"]
                    rows.append((p["gemaschl"][2:], p["gemarkung"], p["gemeinde"], p["kreis"], p["kreisschl"]))
                return
            except Exception as e:
                await asyncio.sleep(3 * (attempt + 1))
        print("fehlgeschlagen", n, file=sys.stderr)

async def main():
    rows = []
    sem = asyncio.Semaphore(6)
    async with httpx.AsyncClient(timeout=60, headers={"User-Agent": "Schlagkartei (+https://github.com/Wahlex-1/schlagkartei)"}) as c:
        await asyncio.gather(*(one(c, sem, n, rows) for n in range(1, 10000)))
    rows.sort()
    with open(OUT, "w", newline="", encoding="utf-8") as fh:
        w = csv.writer(fh)
        w.writerow(["nummer", "gemarkung", "gemeinde", "kreis", "kreisschluessel"])
        w.writerows(rows)
    print(len(rows), "Gemarkungen")

asyncio.run(main())
