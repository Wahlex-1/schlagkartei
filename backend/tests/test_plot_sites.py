"""Gewann names from the ALKIS WFS (ADR-084)."""

import re
from typing import Any
from urllib.parse import unquote

import httpx
import pytest
from fastapi import FastAPI
from httpx import AsyncClient

from app.cadastre.sites import parcel_id
from tests.conftest import DISTRICT, AdminLogin
from tests.test_plots import create_plot

# The parcels of the `cadastre` fixture: 100, 101, 102/1, 103 in Flur 0.
SITES = {
    f"07{DISTRICT}00000100______": "In der Lautergewanne",
    f"07{DISTRICT}00000101______": "Am Bästelspfad Erste Gewanne",
    f"07{DISTRICT}000001020001__": "In der Lautergewanne",
}


def fake_sites(sites: dict[str, str], fail: bool = False) -> httpx.MockTransport:
    def handle(request: httpx.Request) -> httpx.Response:
        if fail:
            return httpx.Response(503)
        wanted = re.findall(r"<Literal>([^<]*)</Literal>", unquote(request.url.params["FILTER"]))
        features = [
            {"properties": {"flstkennz": k, "lagebeztxt": sites[k]}} for k in wanted if k in sites
        ]
        return httpx.Response(200, json={"features": features})

    return httpx.MockTransport(handle)


def test_kennzeichen_of_a_parcel() -> None:
    assert parcel_id("5355", 0, "4750/4") == "075355000047500004__"
    assert parcel_id("5355", 0, "184") == "07535500000184______"
    assert parcel_id("5355", 2, "184/0") == "07535500200184______"
    assert parcel_id("5355", 0, "12a") is None


async def _plots(client: AsyncClient, admin: AdminLogin) -> dict[str, Any]:
    response = await client.get("/api/v1/admin/plots", headers=admin.headers)
    return {p["name"]: p for p in response.json()}


@pytest.mark.usefixtures("cadastre")
async def test_plots_without_a_gewann_get_the_official_one(
    app: FastAPI, client: AsyncClient, admin: AdminLogin
) -> None:
    # Largest share wins: 100 and 102/1 against 101.
    await create_plot(client, admin, "100", "101", "102/1", name="Gewann Ohne")
    await create_plot(client, admin, "103", name="Gewann Unbekannt")
    await create_plot(client, admin, "101", name="Gewann Mit", field_name="Kreuz")
    app.state.cadastre_transport = fake_sites(SITES)

    response = await client.post("/api/v1/admin/plots/fill-field-names", headers=admin.headers)

    # Other tests leave plots on these parcels too.
    assert response.json()["filled"] >= 1
    assert response.json()["failed"] is False
    plots = await _plots(client, admin)
    assert plots["Gewann Ohne"]["field_name"] == "In der Lautergewanne"
    assert plots["Gewann Ohne"]["field_label"].startswith("Lautergewanne")
    assert plots["Gewann Unbekannt"]["field_name"] is None
    assert plots["Gewann Mit"]["field_name"] == "Kreuz"


@pytest.mark.usefixtures("cadastre")
async def test_a_new_plot_gets_its_gewann_and_a_failing_wfs_changes_nothing(
    app: FastAPI, client: AsyncClient, admin: AdminLogin
) -> None:
    app.state.settings = app.state.settings.model_copy(update={"cadastre_auto_fetch": True})
    app.state.cadastre_transport = fake_sites(SITES)
    plot = await create_plot(client, admin, "101", name="Neu")
    assert plot["field_name"] == "Am Bästelspfad Erste Gewanne"

    app.state.cadastre_transport = fake_sites(SITES, fail=True)
    plot = await create_plot(client, admin, "100", name="Offline")
    assert plot["field_name"] is None
    response = await client.post("/api/v1/admin/plots/fill-field-names", headers=admin.headers)
    assert response.json()["failed"] is True
