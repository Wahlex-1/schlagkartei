"""Plots from the FNN and the Weinbaukartei (ADR-057)."""

import base64
from decimal import Decimal
from pathlib import Path
from typing import Any

import pytest
from fastapi import FastAPI
from httpx import AsyncClient
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker

from app.api.v1 import plot_import
from app.config import Settings
from app.models import Plot, PlotCrop, Variety
from app.plots.importer import varieties
from app.plots.importer.fnn import is_fnn, parse_fnn
from app.plots.importer.pdf import Page, parse_bbox
from app.plots.importer.wip import is_wip, parse_wip
from tests.cadastre_data import parcel, write_cadastre
from tests.conftest import AdminLogin, import_cadastre_dir
from tests.plot_import_data import fnn_pages, wip_pages
from tests.test_cadastre_wfs import fake_wfs, wfs_parcel

DISTRICT = "9010"
FNN = b"%PDF-fnn"
WIP = b"%PDF-wip"


def test_fnn_plots_parcels_and_wrapped_site() -> None:
    pages = fnn_pages(DISTRICT)
    result = parse_fnn(pages)

    assert is_fnn(pages)
    assert not is_wip(pages)
    assert result.year == 2026
    assert [(p.number, p.crop_code_prev, p.crop_code) for p in result.plots] == [
        (1, "115", "171"),
        (2, "981", "981"),
        (3, "843", "843"),
    ]
    first, second = result.plots[0].parcels
    assert result.plots[0].crop_name == "Mais (ohne Silomais NC 411)"
    assert result.plots[0].area_m2 == Decimal(14000)
    assert (first.label, first.site, first.claimed_m2, first.owned) == (
        "106", "Am Test", Decimal(8100), False,
    )  # fmt: skip
    assert (second.site, second.claimed_m2, second.parcel_m2, second.owned) == (
        "Im langen Gewann auf dem Berg", Decimal(5900), Decimal(8100), True,
    )  # fmt: skip
    assert first.flik == "DEXXLI1110000001"


def test_wip_vines_columns_and_page_break() -> None:
    pages = wip_pages(DISTRICT)
    result = parse_wip(pages)

    assert is_wip(pages)
    assert not is_fnn(pages)
    assert result.year == 2026
    assert [p.label for p in result.parcels] == ["100", "101", "102/1", "103", "108"]
    split = result.parcels[3]
    assert [(v.variety, v.rootstock, v.planting_year, v.area_m2) for v in split.vines] == [
        ("Blauer Spätburgunder", "SO 4", 2012, 3000),
        ("Cabernet Blanc", "Binova", 2020, 5100),
    ]
    assert split.district == "Testdorf"
    assert split.site == "Sonnenberg"
    assert split.vineyard_m2 == 8100


def test_bbox_export_is_read_into_lines() -> None:
    doc = (
        '<doc><page width="10" height="10">'
        '<word xMin="50" yMin="10.2" xMax="60" yMax="12">Weißer</word>'
        '<word xMin="20" yMin="11" xMax="30" yMax="12">A&amp;B</word>'
        '<word xMin="20" yMin="30" xMax="30" yMax="32">next</word>'
        "</page></doc>"
    )
    [lines] = parse_bbox(doc)

    assert [line.text for line in lines] == ["A&B Weißer", "next"]


def test_variety_names_and_colours() -> None:
    assert varieties.match("Weißer Riesling", ["Kerner", "Riesling"]) == "Riesling"
    assert varieties.match("Ruländer", ["Grauburgunder"]) == "Grauburgunder"
    assert varieties.match("Kerner", ["Riesling"]) is None
    assert varieties.canonical("Riesling") == varieties.canonical("weißer  riesling")
    assert varieties.is_red("Dornfelder") is True
    assert varieties.is_red("Spätburgunder") is True
    assert varieties.is_red("Weißer Riesling") is False
    assert varieties.is_red("Kerner") is False
    assert varieties.is_red("Neue Sorte 123") is None


# --- preview and apply ---------------------------------------------------------


@pytest.fixture(scope="module")
async def import_cadastre(settings: Settings, tmp_path_factory: pytest.TempPathFactory) -> None:
    columns = {100: 0, 101: 1, 103: 3, 106: 5, 107: 6, 108: 9, 109: 7}
    parcels = [parcel(DISTRICT, n, None, col) for n, col in columns.items()]
    parcels.append(parcel(DISTRICT, 102, 1, 2))
    source = write_cadastre(tmp_path_factory.mktemp("import"), DISTRICT, "Importdorf", parcels)
    await import_cadastre_dir(settings, source)


@pytest.fixture
def fake_pdfs(monkeypatch: pytest.MonkeyPatch) -> None:
    def read(data: bytes) -> list[Page]:
        return fnn_pages(DISTRICT) if data == FNN else wip_pages(DISTRICT)

    monkeypatch.setattr(plot_import, "read_pdf", read)


def _b64(data: bytes) -> str:
    return base64.b64encode(data).decode()


async def _preview(client: AsyncClient, admin: AdminLogin, **pdfs: bytes) -> Any:
    response = await client.post(
        "/api/v1/admin/plot-import/preview",
        json={k: _b64(v) for k, v in pdfs.items()},
        headers=admin.headers,
    )
    assert response.status_code == 200, response.text
    return response.json()


def _parcels(proposal: dict[str, Any]) -> list[str]:
    return [p["parcel_number"] for p in proposal["parcels"]]


@pytest.mark.usefixtures("import_cadastre", "fake_pdfs")
async def test_preview_proposes_and_apply_creates_plots(
    client: AsyncClient,
    admin: AdminLogin,
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    body = await _preview(client, admin, fnn_pdf=FNN, wip_pdf=WIP)

    assert body["fnn_year"] == 2026
    assert body["wip_year"] == 2026
    assert body["skipped_uses"] == ["981 Hof-, Wege- und Gebäudefläche"]
    by_parcels = {tuple(_parcels(p)): p for p in body["proposals"]}
    assert set(by_parcels) == {("106", "107"), ("100", "101"), ("102/1",), ("103",), ("108",)}

    arable = by_parcels[("106", "107")]
    assert arable["kind"] == "arable"
    assert arable["name"] == "Am Test"
    assert [(c["season"], c["crop_eppo_code"]) for c in arable["crops"]] == [
        (2025, "TRZAW"),
        (2026, "ZEAMX"),
    ]
    assert [p["owned"] for p in arable["parcels"]] == [False, True]
    assert "partial_parcel" in arable["warnings"]  # 107: 5900 of 8100 m²

    joined = by_parcels[("100", "101")]
    assert (joined["kind"], joined["variety"], joined["rootstock"], joined["planting_year"]) == (
        "vineyard", "Weißer Riesling", "SO 4", 2015,
    )  # fmt: skip
    # Gewann from the FNN for 100, Lage of the Weinbaukartei for 101; the larger share wins.
    assert joined["field_name"] in ("Am Hang", "Sonnenberg")
    assert joined["parcels"][0]["owned"] is True
    assert joined["parcels"][0]["site_name"] == "Sonnenberg"
    assert "variety_new" in joined["warnings"]
    assert joined["variety_red"] is False

    split = [p for p in body["proposals"] if _parcels(p) == ["103"]]
    assert sorted(p["variety"] for p in split) == ["Blauer Spätburgunder", "Cabernet Blanc"]
    assert next(p for p in split if p["variety"] == "Blauer Spätburgunder")["variety_red"] is True
    assert all("partial_parcel" in p["warnings"] for p in split)
    assert len({p["name"] for p in body["proposals"]}) == len(body["proposals"])

    response = await client.post(
        "/api/v1/admin/plot-import/apply",
        json={"proposals": body["proposals"]},
        headers=admin.headers,
    )
    assert response.status_code == 201, response.text
    assert response.json() == {"created": 6}

    async with sessionmaker() as session:
        plots = {
            p.name: p
            for p in await session.scalars(
                select(Plot).where(Plot.notes.like("Aus %"), Plot.valid_to.is_(None))
            )
        }
        assert len(plots) == 6
        names = set(await session.scalars(select(Variety.name)))
        # "Riesling" of 108 is the same variety as "Weißer Riesling".
        assert {"Weißer Riesling", "Blauer Spätburgunder", "Cabernet Blanc"} <= names
        assert "Riesling" not in names
        crops = list(
            await session.scalars(
                select(PlotCrop.season).where(PlotCrop.plot_id == plots["Am Test"].id)
            )
        )
        assert sorted(crops) == [2025, 2026]
        assert plots["Am Test"].geometry_needs_review

    again = await _preview(client, admin, fnn_pdf=FNN, wip_pdf=WIP)
    assert not any(p["creatable"] for p in again["proposals"])
    assert all("parcel_taken" in p["warnings"] for p in again["proposals"])

    twice = await client.post(
        "/api/v1/admin/plot-import/apply",
        json={"proposals": body["proposals"]},
        headers=admin.headers,
    )
    assert twice.status_code == 409


async def test_preview_rejects_wrong_or_missing_documents(
    client: AsyncClient, admin: AdminLogin, monkeypatch: pytest.MonkeyPatch, tmp_path: Path
) -> None:
    monkeypatch.setattr(plot_import, "read_pdf", lambda _: wip_pages(DISTRICT))
    wrong = await client.post(
        "/api/v1/admin/plot-import/preview",
        json={"fnn_pdf": _b64(FNN)},
        headers=admin.headers,
    )
    missing = await client.post("/api/v1/admin/plot-import/preview", json={}, headers=admin.headers)

    assert wrong.status_code == 422
    assert wrong.json()["code"] == "not_fnn"
    assert missing.status_code == 422
    assert missing.json()["code"] == "pdf_missing"


async def test_real_pdf_reader_rejects_non_pdf() -> None:
    from app.errors import ApiError
    from app.plots.importer.pdf import read_pdf

    with pytest.raises(ApiError) as error:
        read_pdf(b"not a pdf")
    assert error.value.code == "pdf_unreadable"


# --- districts loaded from the WFS (ADR-071) ------------------------------------

AUTO_DISTRICT = "9031"


async def test_preview_loads_missing_districts_from_the_wfs(
    app: FastAPI, client: AsyncClient, admin: AdminLogin, monkeypatch: pytest.MonkeyPatch
) -> None:
    # The FNN names parcels 100, 106, 107 and 109 in a district the server does not have yet.
    monkeypatch.setattr(plot_import, "read_pdf", lambda _: fnn_pages(AUTO_DISTRICT))
    served = [
        wfs_parcel("07" + AUTO_DISTRICT, "Autodorf", str(n), "", col)
        for col, n in enumerate((100, 106, 107, 109))
    ]
    app.state.settings = app.state.settings.model_copy(update={"cadastre_auto_fetch": True})
    app.state.cadastre_transport = fake_wfs(served)

    body = await _preview(client, admin, fnn_pdf=FNN)
    again = await _preview(client, admin, fnn_pdf=FNN)

    assert body["loaded_districts"] == ["Autodorf"]
    assert body["failed_districts"] == []
    warnings = {w for p in body["proposals"] for w in p["warnings"]}
    assert "parcel_not_in_cadastre" not in warnings
    # Known now, so not fetched again
    assert again["loaded_districts"] == []


async def test_preview_reports_districts_the_wfs_does_not_know(
    app: FastAPI, client: AsyncClient, admin: AdminLogin, monkeypatch: pytest.MonkeyPatch
) -> None:
    monkeypatch.setattr(plot_import, "read_pdf", lambda _: fnn_pages("9032"))
    app.state.settings = app.state.settings.model_copy(update={"cadastre_auto_fetch": True})
    app.state.cadastre_transport = fake_wfs([])

    body = await _preview(client, admin, fnn_pdf=FNN)

    assert body["loaded_districts"] == []
    assert body["failed_districts"] == ["9032"]


async def test_catalogue_offers_known_varieties_and_marks_the_farms(
    client: AsyncClient, admin: AdminLogin
) -> None:
    url = "/api/v1/admin/varieties"
    own = (await client.get(url, headers=admin.headers)).json()
    grau = next((v for v in own if varieties.same_variety(v["name"], "Ruländer")), None)
    if grau is None:
        body = {"name": "Grauburgunder", "color": "white"}
        grau = (await client.post(url, json=body, headers=admin.headers)).json()

    response = await client.get(f"{url}/catalogue", headers=admin.headers)
    assert response.status_code == 200
    entries = {e["name"]: e for e in response.json()}
    assert entries["Ruländer"]["variety_id"] == grau["id"]
    assert "Grauburgunder" in entries["Ruländer"]["other_names"]
    assert entries["Dornfelder"]["color"] == "red"
    assert entries["Gelber Orleans"]["color"] == "white"
    assert entries["Souvignier Gris"]["other_names"] == []
    names = [e["name"] for e in response.json()]
    assert names == sorted(names, key=varieties.normalise)
