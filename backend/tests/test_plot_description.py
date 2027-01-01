"""Plot description: estimated rows and yearly values per wine year (ADR-099)."""

import math
from collections.abc import AsyncIterator
from datetime import date
from typing import Any

import pytest
from httpx import AsyncClient
from shapely.geometry import Polygon
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker

from app.api.v1 import plot_description
from app.farm import Modules, load_modules, store_modules
from app.models import UserRole
from app.plots.shape import estimate, outline_azimuth, track_azimuth
from tests.conftest import AdminLogin, bearer, enrolled_device
from tests.test_sync import pull_all

LAT = 49.13
M_LAT = 1 / 111_200
M_LON = 1 / (111_320 * math.cos(math.radians(LAT)))


def rectangle_geojson(width_m: float, length_m: float, west: float = 8.2) -> dict[str, Any]:
    east, north = west + width_m * M_LON, LAT + length_m * M_LAT
    return {
        "type": "Polygon",
        "coordinates": [[[west, LAT], [east, LAT], [east, north], [west, north], [west, LAT]]],
    }


# --- pure estimate ---------------------------------------------------------------


def test_rectangle_rows_lose_the_headland() -> None:
    shape = Polygon([(0, 0), (40, 0), (40, 100), (0, 100)])

    e = estimate(
        shape,
        azimuth_deg=0,
        azimuth_source="entered",
        row_count=20,
        row_spacing_m=None,
        vine_spacing_m=1.2,
    )

    assert (e.width_m, e.extent_m, e.row_count) == (40.0, 100.0, 20)
    assert e.rows_m == [96.0] * 20
    assert e.row_metres == 1920.0
    assert e.vines == 1600
    assert e.tapers == []


def test_rows_from_spacing_without_count() -> None:
    shape = Polygon([(0, 0), (40, 0), (40, 100), (0, 100)])

    e = estimate(
        shape,
        azimuth_deg=0,
        azimuth_source="outline",
        row_count=None,
        row_spacing_m=2.0,
        vine_spacing_m=None,
    )

    assert (e.row_count, e.row_count_source, e.vines) == (20, "spacing", None)


def test_plot_running_to_a_point_in_the_east() -> None:
    # Rows north-south, 100 m long in the west and 30 m in the east.
    shape = Polygon([(0, 0), (40, 0), (40, 30), (0, 100)])

    e = estimate(
        shape,
        azimuth_deg=0,
        azimuth_source="entered",
        row_count=20,
        row_spacing_m=None,
        vine_spacing_m=None,
    )

    assert e.row_max_m is not None
    assert e.row_max_m > 90
    assert e.row_min_m is not None
    assert e.row_min_m < 35
    assert len(e.tapers) == 1
    taper = e.tapers[0]
    assert taper.side == "e"
    assert 8 <= taper.short_rows <= 16


def test_outline_and_tracks_give_the_direction() -> None:
    shape = Polygon([(0, 0), (40, 0), (40, 100), (0, 100)])
    assert outline_azimuth(shape) % 180 == pytest.approx(0, abs=0.5) or outline_azimuth(
        shape
    ) == pytest.approx(180, abs=0.5)

    # Driving up and down rows at 30°, with a few turns.
    a = math.radians(30)
    lines = []
    for i in range(10):
        x0, y0 = 5 + i * 2.0, 5
        line = [(x0 + math.sin(a) * d, y0 + math.cos(a) * d) for d in range(0, 60, 5)]
        lines.append(line if i % 2 else line[::-1])
    big = Polygon([(-100, -100), (200, -100), (200, 200), (-100, 200)])
    assert track_azimuth(big, lines) == pytest.approx(30, abs=1.5)
    assert track_azimuth(big, lines[:1]) is None


def test_training_text_maps_to_choices() -> None:
    from importlib import import_module

    migration = import_module("migrations.versions.0037_plot_seasons")
    assert migration.training_of("Drahtrahmen, Flachbogen") == ("flat_bow", None)
    assert migration.training_of("2 Halbbögen") == ("half_bow", 2)
    assert migration.training_of("Minimalschnitt") == ("minimal", None)
    assert migration.training_of("Pergola") == ("Pergola", None)
    assert migration.last_wine_year(date(2027, 2, 28)) == 2026


# --- API -------------------------------------------------------------------------------


@pytest.fixture
async def module_on(sessionmaker: async_sessionmaker[AsyncSession]) -> AsyncIterator[None]:
    async with sessionmaker() as session:
        before, _ = await load_modules(session)
        await store_modules(session, before.model_copy(update={"plot_description": True}))
        await session.commit()
    yield
    async with sessionmaker() as session:
        await store_modules(session, before)
        await session.commit()


async def _plot(client: AsyncClient, admin: AdminLogin, name: str, **fields: Any) -> dict[str, Any]:
    body = {"name": name, "kind": "vineyard", "parcels": [], **fields}
    body.setdefault("geometry", rectangle_geojson(40, 100))
    response = await client.post("/api/v1/admin/plots", json=body, headers=admin.headers)
    assert response.status_code == 201, response.text
    result: dict[str, Any] = response.json()
    return result


async def test_module_off_answers_404(client: AsyncClient, admin: AdminLogin) -> None:
    response = await client.get("/api/v1/admin/plot-seasons", headers=admin.headers)
    if response.status_code == 200:  # another test left it on
        pytest.skip("module switched on")
    assert response.status_code == 404
    assert response.json()["code"] == "module_off"


@pytest.mark.usefixtures("module_on")
async def test_shape_of_a_drawn_plot(client: AsyncClient, admin: AdminLogin) -> None:
    plot = await _plot(client, admin, "Langer Weg", row_count=20, row_azimuth_deg=0)

    response = await client.get(f"/api/v1/admin/plots/{plot['id']}/shape", headers=admin.headers)

    assert response.status_code == 200, response.text
    shape = response.json()
    assert shape["azimuth_source"] == "entered"
    assert shape["width_m"] == pytest.approx(40, abs=1.5)
    assert shape["row_count"] == 20
    assert shape["row_mean_m"] == pytest.approx(96, abs=2.5)
    assert shape["tapers"] == []
    assert shape["headland_m"] == 2.0

    unknown = await _plot(client, admin, "Ohne Zeilen")
    guessed = (
        await client.get(f"/api/v1/admin/plots/{unknown['id']}/shape", headers=admin.headers)
    ).json()
    assert guessed["azimuth_source"] == "outline"
    assert guessed["row_count"] is None
    assert guessed["rows_m"] == []


@pytest.mark.usefixtures("module_on")
async def test_yearly_values_survey_and_copy(
    client: AsyncClient,
    admin: AdminLogin,
    sessionmaker: async_sessionmaker[AsyncSession],
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setattr(plot_description, "_today", lambda: date(2031, 3, 2))
    a = await _plot(client, admin, "Jahr A")
    b = await _plot(client, admin, "Jahr B")
    acre = await _plot(client, admin, "Jahr Acker", kind="arable", crop_eppo_code=None)
    h = admin.headers

    # Last year: a flat bow with two canes, every second alley green.
    put = await client.put(
        f"/api/v1/admin/plots/{a['id']}/seasons/2030",
        json={"training": "flat_bow", "training_canes": 2, "soil": "alternate_green"},
        headers=h,
    )
    assert put.status_code == 200, put.text
    assert put.json()["training_canes"] == 2
    # Canes only for bows; own wording for soil.
    other = await client.put(
        f"/api/v1/admin/plots/{b['id']}/seasons/2030",
        json={"training": "minimal", "training_canes": 2, "soil": "Jede 3. Gasse begrünt"},
        headers=h,
    )
    assert other.json()["training_canes"] is None
    tillage = await client.put(
        f"/api/v1/admin/plots/{acre['id']}/seasons/2030",
        json={"training": "flat_bow", "soil": "plough", "catch_crop": "Senf"},
        headers=h,
    )
    assert tillage.json()["training"] is None
    assert tillage.json()["catch_crop"] == "Senf"
    # A second create of the same year is a conflict.
    again = await client.put(
        f"/api/v1/admin/plots/{a['id']}/seasons/2030", json={"training": "cordon"}, headers=h
    )
    assert again.status_code == 409

    due = (await client.get("/api/v1/admin/plot-seasons/due", headers=h)).json()
    assert due["season"] == 2031
    assert due["due"] is True
    survey = (await client.get("/api/v1/admin/plot-seasons", headers=h)).json()
    assert survey["season"] == 2031
    mine = {p["plot_id"]: p for p in survey["plots"]}
    assert mine[a["id"]]["entry"] is None
    assert mine[a["id"]]["previous"]["training"] == "flat_bow"
    assert "Jede 3. Gasse begrünt" in survey["own_soil"]

    # "As last year" for both vineyards; then cordon for B only.
    copied = await client.post(
        "/api/v1/admin/plot-seasons/bulk",
        json={"season": 2031, "plot_ids": [a["id"], b["id"]], "copy_previous": True},
        headers=h,
    )
    assert copied.status_code == 200, copied.text
    rows = {p["plot_id"]: p for p in copied.json()["plots"]}
    assert rows[a["id"]]["entry"]["training"] == "flat_bow"
    assert rows[a["id"]]["entry"]["training_canes"] == 2
    assert rows[a["id"]]["entry"]["soil"] == "alternate_green"
    set_b = await client.post(
        "/api/v1/admin/plot-seasons/bulk",
        json={"season": 2031, "plot_ids": [b["id"]], "values": {"training": "cordon"}},
        headers=h,
    )
    entry_b = {p["plot_id"]: p for p in set_b.json()["plots"]}[b["id"]]["entry"]
    assert (entry_b["training"], entry_b["soil"]) == ("cordon", "Jede 3. Gasse begrünt")

    # Change with the stored version; a stale version is refused.
    entry_a = rows[a["id"]]["entry"]
    changed = await client.put(
        f"/api/v1/admin/plots/{a['id']}/seasons/2031",
        json={"version": entry_a["version"], "training": "half_bow", "training_canes": 1},
        headers=h,
    )
    assert changed.status_code == 200
    stale = await client.put(
        f"/api/v1/admin/plots/{a['id']}/seasons/2031",
        json={"version": entry_a["version"], "training": "cordon"},
        headers=h,
    )
    assert stale.status_code == 409

    # The plot API and the pull carry the yearly values to devices.
    plot = (await client.get(f"/api/v1/admin/plots/{a['id']}", headers=h)).json()
    assert [s["season"] for s in plot["seasons"]] == [2031, 2030]
    staff = await enrolled_device(client, admin, sessionmaker, role=UserRole.staff)
    pulled = [
        r for r in await pull_all(client, staff["access_token"]) if r["table"] == "plot_seasons"
    ]
    assert any(r["data"]["training"] == "half_bow" for r in pulled)
    # Only the farm management edits them.
    refused = await client.get("/api/v1/admin/plot-seasons", headers=bearer(staff["access_token"]))
    assert refused.status_code == 403


async def _crop(
    client: AsyncClient, admin: AdminLogin, plot_id: str, season: int, code: str, name: str
) -> None:
    response = await client.post(
        f"/api/v1/admin/plots/{plot_id}/crops",
        json={"season": season, "crop_eppo_code": code, "crop_name": name},
        headers=admin.headers,
    )
    assert response.status_code == 201, response.text


async def _survey_plot(
    client: AsyncClient, admin: AdminLogin, season: int, plot_id: str
) -> dict[str, Any]:
    response = await client.get(
        f"/api/v1/admin/plot-seasons?season={season}", headers=admin.headers
    )
    row: dict[str, Any] = next(p for p in response.json()["plots"] if p["plot_id"] == plot_id)
    return row


@pytest.mark.usefixtures("module_on")
async def test_due_from_the_first_day_of_the_season(
    client: AsyncClient, admin: AdminLogin, monkeypatch: pytest.MonkeyPatch
) -> None:
    await _plot(client, admin, "Winter")
    url = "/api/v1/admin/plot-seasons/due"

    # The season runs November to October and is asked for all year (ADR-109).
    for today, season in (
        (date(2031, 10, 31), 2031),
        (date(2031, 11, 1), 2032),
        (date(2032, 2, 20), 2032),
    ):
        monkeypatch.setattr(plot_description, "_today", lambda today=today: today)
        due = (await client.get(url, headers=admin.headers)).json()
        assert (due["season"], due["due"]) == (season, True), today
        assert due["open"] >= 1


@pytest.mark.usefixtures("module_on")
async def test_an_arable_plot_needs_its_crop_and_the_catch_crop(
    client: AsyncClient, admin: AdminLogin
) -> None:
    acre = await _plot(client, admin, "Offen Acker", kind="arable")
    h = admin.headers
    url = f"/api/v1/admin/plots/{acre['id']}/seasons/2033"

    # An entry from before with the tillage only is no answer about the catch crop.
    first = await client.put(url, json={"soil": "plough"}, headers=h)
    assert first.status_code == 200, first.text
    await _crop(client, admin, acre["id"], 2033, "TRZAW", "Winterweichweizen")
    row = await _survey_plot(client, admin, 2033, acre["id"])
    assert row["open"] is True
    assert row["entry"]["catch_crop"] is None
    assert row["crop"]["crop_eppo_code"] == "TRZAW"

    done = await client.put(
        url,
        json={"version": first.json()["version"], "soil": "plough", "catch_crop": "keine"},
        headers=h,
    )
    assert done.status_code == 200, done.text
    assert (await _survey_plot(client, admin, 2033, acre["id"]))["open"] is False
    # The catch crop alone is not enough either.
    survey = await client.post(
        "/api/v1/admin/plot-seasons/bulk",
        json={"season": 2034, "plot_ids": [acre["id"]], "values": {"catch_crop": "keine"}},
        headers=h,
    )
    row = next(p for p in survey.json()["plots"] if p["plot_id"] == acre["id"])
    assert row["open"] is True
    assert row["crop"] is None
    assert row["previous_crop"]["crop_name"] == "Winterweichweizen"
    body = survey.json()
    assert body["open"] == body["open_vineyard"] + body["open_arable"]
    assert body["open_arable"] == sum(p["open"] for p in body["plots"] if p["kind"] == "arable")


@pytest.mark.usefixtures("module_on")
async def test_as_last_year_takes_only_the_tillage_of_arable_plots(
    client: AsyncClient, admin: AdminLogin
) -> None:
    a = await _plot(client, admin, "Folge A", kind="arable")
    b = await _plot(client, admin, "Folge B", kind="arable")
    h = admin.headers
    for plot in (a, b):
        await _crop(client, admin, plot["id"], 2035, "BEAVA", "Zuckerrübe")
        put = await client.put(
            f"/api/v1/admin/plots/{plot['id']}/seasons/2035",
            json={"soil": "mulch_till", "catch_crop": "abgefrorene Nichtleguminose"},
            headers=h,
        )
        assert put.status_code == 200, put.text
    # B already has its catch crop for the new season.
    put = await client.put(
        f"/api/v1/admin/plots/{b['id']}/seasons/2036", json={"catch_crop": "keine"}, headers=h
    )
    assert put.status_code == 200, put.text

    copied = await client.post(
        "/api/v1/admin/plot-seasons/bulk",
        json={"season": 2036, "plot_ids": [a["id"], b["id"]], "copy_previous": True},
        headers=h,
    )
    rows = {p["plot_id"]: p for p in copied.json()["plots"]}
    assert rows[a["id"]]["entry"]["soil"] == "mulch_till"
    assert rows[a["id"]]["entry"]["catch_crop"] is None
    assert rows[b["id"]]["entry"]["soil"] == "mulch_till"
    assert rows[b["id"]]["entry"]["catch_crop"] == "keine"
    for plot in (a, b):
        assert rows[plot["id"]]["crop"] is None
        assert rows[plot["id"]]["previous_crop"]["crop_eppo_code"] == "BEAVA"
        assert rows[plot["id"]]["open"] is True


@pytest.mark.usefixtures("module_on")
async def test_crops_are_set_in_the_question_and_stay_in_plot_crops(
    client: AsyncClient, admin: AdminLogin
) -> None:
    a = await _plot(client, admin, "Kultur A", kind="arable")
    b = await _plot(client, admin, "Kultur B", kind="arable")
    vines = await _plot(client, admin, "Kultur Reben")
    h = admin.headers
    wheat = {"crop_eppo_code": "TRZAW", "crop_name": "Winterweichweizen"}
    beet = {"crop_eppo_code": "BEAVA", "crop_name": "Zuckerrübe"}
    bulk = "/api/v1/admin/plot-seasons/bulk"

    both = await client.post(
        bulk, json={"season": 2037, "plot_ids": [a["id"], b["id"]], "crop": wheat}, headers=h
    )
    assert both.status_code == 200, both.text
    rows = {p["plot_id"]: p for p in both.json()["plots"]}
    assert [rows[p["id"]]["crop_name"] for p in (a, b)] == ["Winterweichweizen"] * 2
    # No empty yearly entry appears next to the crop.
    assert rows[a["id"]]["entry"] is None

    # One plot: crop and catch crop together; a stale crop version is refused.
    url = f"/api/v1/admin/plots/{a['id']}/seasons/2037"
    stale = await client.put(url, json={"catch_crop": "keine", "crop": beet}, headers=h)
    assert stale.status_code == 409
    version = rows[a["id"]]["crop"]["version"]
    saved = await client.put(
        url, json={"catch_crop": "keine", "crop": beet, "crop_version": version}, headers=h
    )
    assert saved.status_code == 200, saved.text
    plot = (await client.get(f"/api/v1/admin/plots/{a['id']}", headers=h)).json()
    crops = [(c["season"], c["crop_eppo_code"]) for c in plot["crops"]]
    assert crops == [(2037, "BEAVA")]
    assert (await _survey_plot(client, admin, 2037, a["id"]))["open"] is False

    refused = await client.post(
        bulk, json={"season": 2037, "plot_ids": [b["id"], vines["id"]], "crop": beet}, headers=h
    )
    assert refused.status_code == 422
    assert refused.json()["code"] == "crops_only_for_arable"
    # Nothing of the refused call stays.
    assert (await _survey_plot(client, admin, 2037, b["id"]))["crop_name"] == "Winterweichweizen"


def test_modules_default_off() -> None:
    assert Modules().plot_description is False


@pytest.mark.usefixtures("module_on")
async def test_survey_shows_the_names_the_person_chose(
    client: AsyncClient, admin: AdminLogin
) -> None:
    plot = await _plot(client, admin, "Abfrage Name", field_name="Im Abfragegrund")
    h = admin.headers

    async def names() -> list[str]:
        survey = (await client.get("/api/v1/admin/plot-seasons", headers=h)).json()
        return [p["name"] for p in survey["plots"]]

    assert "Abfrage Name" in await names()
    await client.put("/api/v1/auth/me/plot-naming", json={"plot_naming": "field"}, headers=h)
    by_field = await names()
    bulk = await client.post(
        "/api/v1/admin/plot-seasons/bulk",
        json={"season": 2029, "plot_ids": [plot["id"]], "values": {"soil": "alternate_green"}},
        headers=h,
    )

    assert "Abfragegrund" in by_field
    assert "Abfrage Name" not in by_field
    assert by_field == sorted(by_field, key=str.lower)
    answered = {p["plot_id"]: p["name"] for p in bulk.json()["plots"]}
    assert answered[plot["id"]] == "Abfragegrund"
