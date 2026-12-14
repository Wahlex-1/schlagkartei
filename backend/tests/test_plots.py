"""Cadastre import, plot management and plot sync (docs/SPEC.md §4, ADR-020/021)."""

from pathlib import Path
from typing import Any

import pytest
from fastapi import FastAPI
from httpx import AsyncClient
from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker

from app.config import Settings
from app.models import CadastralParcel, UserRole
from app.plots.service import normalise_parcel_number
from tests.cadastre_data import parcel, square, write_cadastre
from tests.conftest import DISTRICT, AdminLogin, bearer, enrolled_device, import_cadastre_dir
from tests.test_cadastre_wfs import fake_wfs, wfs_parcel
from tests.test_sync import pull_all

PARCEL_AREA = 8100.0


def parcel_ref(number: str, **extra: Any) -> dict[str, Any]:
    return {"district_number": DISTRICT, "parcel_number": number, **extra}


async def create_plot(
    client: AsyncClient, admin: AdminLogin, *numbers: str, **fields: Any
) -> dict[str, Any]:
    body = {"name": "Testschlag", "kind": "vineyard", **fields}
    body.setdefault("parcels", [parcel_ref(n) for n in numbers])
    response = await client.post("/api/v1/admin/plots", json=body, headers=admin.headers)
    assert response.status_code == 201, response.text
    result: dict[str, Any] = response.json()
    return result


def test_parcel_numbers_are_normalised() -> None:
    assert normalise_parcel_number(" 5400/0 ") == "5400"
    assert normalise_parcel_number("2323 / 2") == "2323/2"
    assert normalise_parcel_number("447") == "447"


async def test_reimport_updates_and_removes_parcels(
    settings: Settings, sessionmaker: async_sessionmaker[AsyncSession], tmp_path: Path
) -> None:
    district = "9002"
    first = write_cadastre(
        tmp_path / "a",
        district,
        "Altdorf",
        [parcel(district, 1, None, 0), parcel(district, 2, None, 1)],
    )
    second = write_cadastre(tmp_path / "b", district, "Altdorf", [parcel(district, 1, None, 0)])

    result = await import_cadastre_dir(settings, first, ("altdorf",))
    again = await import_cadastre_dir(settings, second, (district,))

    assert (result.districts, result.parcels, result.removed) == (1, 2, 0)
    assert (again.parcels, again.removed) == (1, 1)
    async with sessionmaker() as session:
        labels = await session.scalars(
            select(CadastralParcel.label).where(CadastralParcel.district_number == district)
        )
        assert list(labels) == ["1"]


async def test_unknown_district_in_import_filter_is_reported(
    settings: Settings, tmp_path: Path
) -> None:
    source = write_cadastre(tmp_path, "9003", "Neudorf", [])
    with pytest.raises(ValueError, match="unknown districts: gibtsnicht"):
        await import_cadastre_dir(settings, source, ("gibtsnicht",))


@pytest.mark.usefixtures("cadastre")
async def test_lookup_finds_parcels_and_reports_missing(
    client: AsyncClient, admin: AdminLogin
) -> None:
    response = await client.post(
        "/api/v1/admin/cadastral-parcels/lookup",
        json={"district_number": DISTRICT, "parcel_numbers": ["100", "101/0", "102/1", "999"]},
        headers=admin.headers,
    )

    assert response.status_code == 200, response.text
    body = response.json()
    assert [p["label"] for p in body["found"]] == ["100", "101", "102/1"]
    assert body["missing"] == ["999"]
    assert body["found"][0]["geometry"]["type"] == "MultiPolygon"


@pytest.mark.usefixtures("cadastre")
async def test_districts_can_be_searched(client: AsyncClient, admin: AdminLogin) -> None:
    response = await client.get(
        "/api/v1/admin/districts", params={"q": "testd"}, headers=admin.headers
    )

    assert response.json() == [
        {"number": DISTRICT, "name": "Testdorf", "county": "Südliche Weinstraße"}
    ]


async def test_district_search_offers_districts_not_loaded_yet(
    client: AsyncClient, admin: AdminLogin
) -> None:
    response = await client.get(
        "/api/v1/admin/districts", params={"q": "kapsweyer"}, headers=admin.headers
    )

    assert response.json() == [
        {"number": "5355", "name": "Kapsweyer", "county": "Südliche Weinstraße"}
    ]


async def test_lookup_loads_a_missing_district_from_the_wfs(
    app: FastAPI, client: AsyncClient, admin: AdminLogin
) -> None:
    served = [wfs_parcel("079033", "Handdorf", str(n), "", col) for col, n in enumerate((5, 6))]
    app.state.settings = app.state.settings.model_copy(update={"cadastre_auto_fetch": True})
    app.state.cadastre_transport = fake_wfs(served)

    response = await client.post(
        "/api/v1/admin/cadastral-parcels/lookup",
        json={"district_number": "9033", "parcel_numbers": ["5", "7"]},
        headers=admin.headers,
    )

    body = response.json()
    assert [p["label"] for p in body["found"]] == ["5"]
    assert body["missing"] == ["7"]


@pytest.mark.usefixtures("cadastre")
async def test_plot_from_parcels_covers_them_and_measures_in_utm(
    client: AsyncClient, admin: AdminLogin
) -> None:
    plot = await create_plot(client, admin, "100", "101")

    # 2 squares of 0.001° at 49.13° N: 2 x 72.9 m x 111.2 m (EPSG:25832)
    assert plot["area_m2_calc"] == pytest.approx(16_220, rel=0.01)
    assert plot["area_m2_official"] == 2 * PARCEL_AREA
    assert plot["crop_eppo_code"] == "VITVI"
    assert plot["geometry_needs_review"] is False
    assert plot["geometry"]["type"] == "MultiPolygon"
    assert [p["parcel_number"] for p in plot["parcels"]] == ["100", "101"]
    assert all(p["district"] == "Testdorf" for p in plot["parcels"])
    assert all(p["geometry"] is not None for p in plot["parcels"])


@pytest.mark.usefixtures("cadastre")
async def test_vine_layout_is_returned_as_numbers(client: AsyncClient, admin: AdminLogin) -> None:
    plot = await create_plot(
        client, admin, "100", row_spacing_m="1.80", vine_spacing_m=1.2, row_azimuth_deg=12.5
    )

    assert plot["row_spacing_m"] == 1.8
    assert plot["vine_spacing_m"] == 1.2
    assert plot["row_azimuth_deg"] == 12.5


@pytest.mark.usefixtures("cadastre")
async def test_partial_parcel_needs_review_until_redrawn(
    client: AsyncClient, admin: AdminLogin
) -> None:
    plot = await create_plot(client, admin, parcels=[parcel_ref("103", share_m2=4000, owned=False)])
    assert plot["geometry_needs_review"] is True
    assert plot["area_m2_official"] == 4000

    # Western half of parcel 103, drawn on the map
    west_half = square(3)
    west_half["coordinates"][0][1][0] -= 0.0005
    west_half["coordinates"][0][2][0] -= 0.0005
    response = await client.put(
        f"/api/v1/admin/plots/{plot['id']}/geometry",
        json={"version": plot["version"], "geometry": west_half},
        headers=admin.headers,
    )

    assert response.status_code == 200, response.text
    redrawn = response.json()
    assert redrawn["geometry_needs_review"] is False
    assert redrawn["area_m2_calc"] == pytest.approx(plot["area_m2_calc"] / 2, rel=0.01)
    assert redrawn["parcels"][0]["owned"] is False
    assert redrawn["version"] == plot["version"] + 1


@pytest.mark.usefixtures("cadastre")
async def test_geometry_change_needs_current_version(
    client: AsyncClient, admin: AdminLogin
) -> None:
    plot = await create_plot(client, admin, "100")

    response = await client.put(
        f"/api/v1/admin/plots/{plot['id']}/geometry",
        json={"version": plot["version"] - 1, "geometry": None},
        headers=admin.headers,
    )

    assert response.status_code == 409
    assert response.json() == {"code": "version_conflict"}


@pytest.mark.usefixtures("cadastre")
async def test_removed_parcel_is_deactivated_and_area_updated(
    client: AsyncClient, admin: AdminLogin, sessionmaker: async_sessionmaker[AsyncSession]
) -> None:
    plot = await create_plot(client, admin, "100", "101")

    response = await client.put(
        f"/api/v1/admin/plots/{plot['id']}/parcels",
        json={"version": plot["version"], "parcels": [parcel_ref("100")]},
        headers=admin.headers,
    )

    assert response.status_code == 200, response.text
    updated = response.json()
    assert [p["parcel_number"] for p in updated["parcels"]] == ["100"]
    assert updated["area_m2_official"] == PARCEL_AREA
    # The outline stays as drawn; only the parcel part inside it is kept.
    assert updated["area_m2_calc"] == plot["area_m2_calc"]


@pytest.mark.usefixtures("cadastre")
async def test_parcel_outside_cadastre_needs_share(client: AsyncClient, admin: AdminLogin) -> None:
    response = await client.post(
        "/api/v1/admin/plots",
        json={
            "name": "Ohne Kataster",
            "kind": "vineyard",
            "parcels": [parcel_ref("100"), parcel_ref("555")],
        },
        headers=admin.headers,
    )

    assert response.status_code == 422
    assert response.json() == {"code": "share_required"}


@pytest.mark.usefixtures("cadastre")
@pytest.mark.usefixtures("cadastre")
async def test_fallow_plot_is_marked_and_its_successor_planted_again(
    client: AsyncClient, admin: AdminLogin, sessionmaker: async_sessionmaker[AsyncSession]
) -> None:
    """Cleared but not yet replanted (ADR-054); the new period starts planted."""
    plot = await create_plot(client, admin, "100", valid_from="2010-01-01", planting_year=2010)
    staff = await enrolled_device(client, admin, sessionmaker, role=UserRole.staff)
    cursor = max(r["server_seq"] for r in await pull_all(client, staff["access_token"]))

    response = await client.patch(
        f"/api/v1/admin/plots/{plot['id']}",
        json={"version": plot["version"], "status": "cleared"},
        headers=admin.headers,
    )
    assert response.status_code == 200, response.text
    fallow = response.json()
    assert fallow["status"] == "cleared"
    changed = await pull_all(client, staff["access_token"], cursor)
    assert [r["data"]["status"] for r in changed if r["id"] == plot["id"]] == ["cleared"]

    successor = await client.post(
        f"/api/v1/admin/plots/{plot['id']}/successor",
        json={
            "version": fallow["version"],
            "valid_from": "2027-04-01",
            "name": "Testschlag neu",
            "kind": "vineyard",
            "planting_year": 2027,
        },
        headers=admin.headers,
    )
    assert successor.status_code == 201, successor.text
    assert successor.json()["status"] == "active"


async def test_successor_closes_previous_period(client: AsyncClient, admin: AdminLogin) -> None:
    plot = await create_plot(client, admin, "100", valid_from="2010-01-01", planting_year=2010)

    response = await client.post(
        f"/api/v1/admin/plots/{plot['id']}/successor",
        json={
            "version": plot["version"],
            "valid_from": "2026-03-01",
            "name": "Testschlag neu",
            "kind": "vineyard",
            "planting_year": 2026,
        },
        headers=admin.headers,
    )

    assert response.status_code == 201, response.text
    successor = response.json()
    assert successor["predecessor_id"] == plot["id"]
    assert successor["valid_from"] == "2026-03-01"
    assert [p["parcel_number"] for p in successor["parcels"]] == ["100"]
    old = (await client.get(f"/api/v1/admin/plots/{plot['id']}", headers=admin.headers)).json()
    assert old["valid_to"] == "2026-02-28"
    current = (await client.get("/api/v1/admin/plots", headers=admin.headers)).json()
    assert plot["id"] not in {p["id"] for p in current}


@pytest.mark.usefixtures("cadastre")
async def test_crops_per_season_only_for_arable(client: AsyncClient, admin: AdminLogin) -> None:
    vineyard = await create_plot(client, admin, "100")
    field = await create_plot(client, admin, "101", kind="arable", name="Acker")
    crop = {"season": 2026, "crop_eppo_code": "TRZAW", "crop_name": "Winterweizen"}

    on_vineyard = await client.post(
        f"/api/v1/admin/plots/{vineyard['id']}/crops", json=crop, headers=admin.headers
    )
    first = await client.post(
        f"/api/v1/admin/plots/{field['id']}/crops", json=crop, headers=admin.headers
    )
    second = await client.post(
        f"/api/v1/admin/plots/{field['id']}/crops", json=crop, headers=admin.headers
    )

    assert on_vineyard.json() == {"code": "crops_only_for_arable"}
    assert first.status_code == 201, first.text
    assert second.json() == {"code": "season_taken"}
    assert field["crop_eppo_code"] is None


async def test_plot_admin_needs_admin_role(
    client: AsyncClient, admin: AdminLogin, sessionmaker: async_sessionmaker[AsyncSession]
) -> None:
    device = await enrolled_device(client, admin, sessionmaker, role=UserRole.staff)

    response = await client.get("/api/v1/admin/plots", headers=bearer(device["access_token"]))

    assert response.status_code == 403


@pytest.mark.usefixtures("cadastre")
async def test_plots_are_pulled_parcels_not_by_seasonal(
    client: AsyncClient, admin: AdminLogin, sessionmaker: async_sessionmaker[AsyncSession]
) -> None:
    plot = await create_plot(client, admin, "100")
    staff = await enrolled_device(client, admin, sessionmaker, role=UserRole.staff)
    seasonal = await enrolled_device(client, admin, sessionmaker, role=UserRole.seasonal)

    staff_rows = await pull_all(client, staff["access_token"])
    seasonal_rows = await pull_all(client, seasonal["access_token"])

    pulled = next(r for r in staff_rows if r["id"] == plot["id"])
    assert pulled["table"] == "plots"
    assert pulled["data"]["geometry"]["type"] == "MultiPolygon"
    assert pulled["data"]["area_m2_calc"] == plot["area_m2_calc"]
    assert pulled["data"]["valid_from"] == plot["valid_from"]
    assert any(r["table"] == "plot_parcels" for r in staff_rows)
    assert any(r["id"] == plot["id"] for r in seasonal_rows)
    assert not any(r["table"] == "plot_parcels" for r in seasonal_rows)


@pytest.mark.usefixtures("cadastre")
async def test_changed_plot_is_pulled_again(
    client: AsyncClient, admin: AdminLogin, sessionmaker: async_sessionmaker[AsyncSession]
) -> None:
    plot = await create_plot(client, admin, "100")
    staff = await enrolled_device(client, admin, sessionmaker, role=UserRole.staff)
    rows = await pull_all(client, staff["access_token"])
    cursor = max(r["server_seq"] for r in rows)

    await client.patch(
        f"/api/v1/admin/plots/{plot['id']}",
        json={"version": plot["version"], "notes": "Neue Drahtrahmen"},
        headers=admin.headers,
    )
    changed = await pull_all(client, staff["access_token"], cursor)

    assert [r["data"]["notes"] for r in changed if r["id"] == plot["id"]] == ["Neue Drahtrahmen"]


async def test_cadastre_bbox_is_limited(client: AsyncClient, admin: AdminLogin) -> None:
    response = await client.get(
        "/api/v1/admin/cadastral-parcels", params={"bbox": "8,49,8.2,49.2"}, headers=admin.headers
    )

    assert response.json() == {"code": "bbox_too_large"}


@pytest.mark.usefixtures("cadastre")
async def test_cadastre_bbox_returns_parcels(
    client: AsyncClient, admin: AdminLogin, sessionmaker: async_sessionmaker[AsyncSession]
) -> None:
    response = await client.get(
        "/api/v1/admin/cadastral-parcels",
        params={"bbox": "8.0795,49.1295,8.0815,49.1305"},
        headers=admin.headers,
    )

    labels = {p["label"] for p in response.json()}
    assert {"100", "101"} <= labels
    async with sessionmaker() as session:
        assert await session.scalar(select(func.count()).select_from(CadastralParcel)) >= 4


async def test_farm_manager_reloads_a_district_in_the_browser(
    app: FastAPI, client: AsyncClient, admin: AdminLogin
) -> None:
    first = [wfs_parcel("079034", "Neudorf", str(n), "", col) for col, n in enumerate((5, 6))]
    app.state.cadastre_transport = fake_wfs(first)
    url = "/api/v1/admin/cadastre/districts"

    loaded = await client.post(f"{url}/9034", headers=admin.headers)
    # Parcel 6 was split into 6/1 and 6/2 since.
    app.state.cadastre_transport = fake_wfs(
        [
            first[0],
            wfs_parcel("079034", "Neudorf", "6", "1", 1),
            wfs_parcel("079034", "Neudorf", "6", "2", 2),
        ]
    )
    reloaded = await client.post(f"{url}/9034", headers=admin.headers)
    stored = await client.get(url, headers=admin.headers)
    unknown = await client.post(f"{url}/9099", headers=admin.headers)

    assert loaded.json() == {"number": "9034", "name": "Neudorf", "parcels": 2, "removed": 0}
    assert reloaded.json()["parcels"] == 3
    assert reloaded.json()["removed"] == 1
    assert [(d["name"], d["parcels"]) for d in stored.json() if d["number"] == "9034"] == [
        ("Neudorf", 3)
    ]
    assert unknown.status_code == 404
    assert unknown.json()["code"] == "district_not_found"


async def test_only_the_farm_manager_reloads_districts(client: AsyncClient) -> None:
    response = await client.post("/api/v1/admin/cadastre/districts/9034")
    assert response.status_code == 401
