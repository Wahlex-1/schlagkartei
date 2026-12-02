"""Districts and parcels straight from the ALKIS WFS of RLP (ADR-071), with a fake WFS."""

import re
from typing import Any
from urllib.parse import unquote

import httpx
import pytest
from sqlalchemy import text

from app.cadastre import directory, wfs
from app.cadastre.importer import import_districts
from app.config import Settings
from app.db import create_engine
from tests.cadastre_data import square


def wfs_parcel(
    gemaschl: str, name: str, numerator: str, denominator: str, col: int
) -> dict[str, Any]:
    district = gemaschl[2:]
    kennzeichen = (
        f"07{district}003{int(numerator):05d}{int(denominator):04d}__"
        if denominator
        else f"07{district}003{int(numerator):05d}______"
    )
    return {
        "type": "Feature",
        "properties": {
            "flstkennz": kennzeichen,
            "gemarkung": name,
            "gemaschl": gemaschl,
            "kreis": "Südliche Weinstraße",
            "kreisschl": "07337",
            "flurschl": f"{gemaschl}003",
            "flstnrzae": numerator,
            "flstnrnen": denominator,
            "flaeche": 8100.0,
        },
        "geometry": square(col),
    }


# Two districts share a name, as happens in RLP.
PARCELS = [
    wfs_parcel("079020", "Wfsdorf", "12", "3", 0),
    wfs_parcel("079020", "Wfsdorf", "13", "", 1),
    wfs_parcel("079021", "Doppelheim", "1", "", 3),
    wfs_parcel("079022", "Doppelheim", "1", "", 4),
]


def fake_wfs(parcels: list[dict[str, Any]] | None = None) -> httpx.MockTransport:
    served = PARCELS if parcels is None else parcels

    def handle(request: httpx.Request) -> httpx.Response:
        params = request.url.params
        prop, value = re.search(
            r"<ValueReference>(\w+)</ValueReference><Literal>([^<]*)</Literal>",
            unquote(params["FILTER"]),
        ).groups()  # type: ignore[union-attr]
        hits = [p for p in served if p["properties"][prop] == value]
        start, count = int(params["startIndex"]), int(params["count"])
        return httpx.Response(200, json={"features": hits[start : start + count]})

    return httpx.MockTransport(handle)


def test_parcel_matches_the_inspire_extract() -> None:
    parcel = wfs.to_parcel(PARCELS[0])

    assert parcel["properties"] == {
        "kennzeichen": "079020003000120003__",
        "gemarkung_nr": "9020",
        "flur": 3,
        "zaehler": "12",
        "nenner": "3",
        "label": "12/3",
        "flaeche_m2": 8100.0,
        "gemarkung": "Wfsdorf",
        "kreis": "Südliche Weinstraße",
    }
    assert wfs.to_parcel(PARCELS[1])["properties"]["nenner"] is None
    assert wfs.to_parcel(PARCELS[1])["properties"]["label"] == "13"


async def test_district_by_name_or_number() -> None:
    async with wfs.client(fake_wfs()) as http:
        by_name = await wfs.find_district(http, " Wfsdorf ")
        by_number = await wfs.find_district(http, "9021")

    assert by_name == wfs.District("9020", "Wfsdorf", "Südliche Weinstraße", "07337")
    assert by_number.name == "Doppelheim"


async def test_ambiguous_or_unknown_names_are_explained() -> None:
    async with wfs.client(fake_wfs()) as http:
        with pytest.raises(ValueError, match=r"mehrmals.*9021.*9022"):
            await wfs.find_district(http, "Doppelheim")
        with pytest.raises(ValueError, match="nicht gefunden"):
            await wfs.find_district(http, "Nirgendwo")
        with pytest.raises(ValueError, match="gibt es in Rheinland-Pfalz nicht"):
            await wfs.find_district(http, "1")


async def test_fetched_district_is_imported_with_its_outline(
    settings: Settings, monkeypatch: pytest.MonkeyPatch
) -> None:
    # One parcel per page makes the fetch page through the results.
    monkeypatch.setattr(wfs, "PAGE_SIZE", 1)
    async with wfs.client(fake_wfs()) as http:
        district = await wfs.find_district(http, "Wfsdorf")
        parcels = await wfs.fetch_parcels(http, district)
    feature = wfs.district_feature(district, parcels)

    engine = create_engine(settings.database_url)
    try:
        async with engine.begin() as conn:
            result = await import_districts(conn, [feature], lambda _: parcels)
        async with engine.connect() as conn:
            row = (
                await conn.execute(
                    text(
                        "SELECT name, ars, round(ST_Area(geometry::geography)) AS area "
                        "FROM districts WHERE number = '9020'"
                    )
                )
            ).one()
            labels = list(
                (
                    await conn.execute(
                        text(
                            "SELECT label FROM cadastral_parcels "
                            "WHERE district_number = '9020' ORDER BY label"
                        )
                    )
                ).scalars()
            )
    finally:
        await engine.dispose()

    assert (result.districts, result.parcels) == (1, 2)
    assert labels == ["12/3", "13"]
    # Outline = both squares side by side (about 2 x 73 m x 111 m)
    assert (row.name, row.ars) == ("Wfsdorf", "07337")
    assert 15_000 < row.area < 17_000


def test_district_directory_finds_names_municipalities_and_numbers() -> None:
    names = [d.name for d in directory.search("billig")]
    # Name prefix first, then names containing it, then districts of the municipality
    assert names[0] == "Billigheim"
    assert names.index("Oberbillig") < names.index("Appenhofen")
    assert {"Appenhofen", "Ingenheim", "Mühlhofen"} <= set(names)
    # Umlauts typed as ue, as plain u or as ü
    for spelling in ("muehlhofen", "Muhlhofen", "MÜHLHOFEN"):
        assert [d.number for d in directory.search(spelling)] == ["5385"]
    assert directory.search("bad berg")[0].name == "Bad Bergzabern"
    assert [d.name for d in directory.search("5355")] == ["Kapsweyer"]
    assert directory.search("xyz") == []
    assert directory.search("  ") == []
