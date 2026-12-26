"""Intended use of a crop: plots, survey, records and export (ADR-113)."""

import csv
import io
import json
from typing import Any

import pytest
from httpx import AsyncClient

from app.plots.purposes import crop_text, purpose_of_name
from tests.conftest import AdminLogin
from tests.test_plot_description import (
    _plot,
    _survey_plot,
    module_on,  # noqa: F401 - fixture
)
from tests.test_spray_applications import application, mirror, record
from tests.test_spray_plans import refs as refs  # fixture
from tests.test_sync import pull_all

WARE = {"crop_eppo_code": "SOLTU", "crop_name": "Kartoffel", "purpose": "ware"}


@pytest.mark.parametrize(
    ("code", "name", "purpose", "text"),
    [
        ("ZEAMX", "Körnermais", None, "Körnermais"),
        ("ZEAMX", "Körnermais", "grain", "Körnermais"),
        ("ZEAMX", "Mais", "grain", "Mais, Körnermais"),
        # The plot has another crop by now than when the record was made.
        ("ZEAMX", "Silomais", "grain", "Mais, Körnermais"),
        ("TRZAW", "Winterweichweizen", "quality_e", "Winterweichweizen, E-Weizen"),
        ("SOLTU", "Kartoffel", "seed", "Kartoffel, Pflanzkartoffel"),
        # A key of a newer app.
        ("SOLTU", "Kartoffel", "crisps", "Kartoffel, crisps"),
    ],
)
def test_crop_text_names_the_purpose_once(
    code: str, name: str, purpose: str | None, text: str
) -> None:
    assert crop_text(code, name, purpose) == text


def test_names_say_the_purpose() -> None:
    assert purpose_of_name("ZEAMX", " Körnermais ") == "grain"
    assert purpose_of_name("ZEAMX", "Silomais") == "silage"
    assert purpose_of_name("ZEAMX", "Mais") is None
    assert purpose_of_name("SOLTU", "Frühkartoffel") is None


@pytest.mark.usefixtures("module_on", "cadastre")
async def test_purpose_of_a_crop_is_kept_until_the_crop_changes(
    client: AsyncClient, admin: AdminLogin
) -> None:
    plot = await _plot(client, admin, "Zweck", kind="arable")
    h = admin.headers
    created = await client.post(
        f"/api/v1/admin/plots/{plot['id']}/crops", json={"season": 2038, **WARE}, headers=h
    )
    assert created.status_code == 201, created.text
    crop = created.json()
    assert crop["purpose"] == "ware"

    async def patch(**values: Any) -> Any:
        nonlocal crop
        response = await client.patch(
            f"/api/v1/admin/plot-crops/{crop['id']}",
            json={"version": crop["version"], **values},
            headers=h,
        )
        assert response.status_code == 200, response.text
        crop = response.json()
        return crop["purpose"]

    assert await patch(notes="x") == "ware"
    assert await patch(purpose="starch") == "starch"
    # As an app from before ADR-113 sends it: same crop, then another one.
    assert await patch(crop_eppo_code="SOLTU", crop_name="Kartoffel") == "starch"
    assert await patch(crop_eppo_code="BEAVA", crop_name="Zuckerrübe") is None
    assert await patch(**WARE) == "ware"
    assert await patch(purpose=None) is None


@pytest.mark.usefixtures("module_on", "cadastre")
async def test_purpose_in_the_yearly_question(client: AsyncClient, admin: AdminLogin) -> None:
    plot = await _plot(client, admin, "Zweck Abfrage", kind="arable")
    bulk = "/api/v1/admin/plot-seasons/bulk"
    body = {"season": 2039, "plot_ids": [plot["id"]]}
    set_all = await client.post(bulk, json={**body, "crop": WARE}, headers=admin.headers)
    assert set_all.status_code == 200, set_all.text
    row = await _survey_plot(client, admin, 2039, plot["id"])
    assert row["crop"]["purpose"] == "ware"

    saved = await client.put(
        f"/api/v1/admin/plots/{plot['id']}/seasons/2039",
        json={
            "catch_crop": "keine",
            "crop": {**WARE, "purpose": "seed"},
            "crop_version": row["crop"]["version"],
        },
        headers=admin.headers,
    )
    assert saved.status_code == 200, saved.text
    assert (await _survey_plot(client, admin, 2039, plot["id"]))["crop"]["purpose"] == "seed"

    changes = await pull_all(client, admin.access_token)
    pulled = [
        c["data"]
        for c in changes
        if c["table"] == "plot_crops" and c["data"]["plot_id"] == plot["id"]
    ]
    assert [c["purpose"] for c in pulled] == ["seed"]

    bad = await client.post(
        bulk, json={**body, "crop": {**WARE, "purpose": "A B"}}, headers=admin.headers
    )
    assert bad.status_code == 422


async def test_record_keeps_the_purpose_and_exports_it(
    client: AsyncClient, admin: AdminLogin, refs: dict[str, Any]
) -> None:
    payload = application(refs, str(admin.user_id), started_at="2031-06-02T07:30:00+02:00")
    payload["ended_at"] = None
    payload["plots"][0] |= {"crop_eppo_code": "ZEAMX", "crop_purpose": "silage"}
    payload["plots"][1] |= {"crop_eppo_code": "ZEAMX"}
    row_id, status, reason = await record(client, admin.access_token, payload)
    assert (status, reason) == ("accepted", None)

    changes = await pull_all(client, admin.access_token)
    pulled = {
        c["data"]["plot_id"]: c["data"]["crop_purpose"]
        for c in changes
        if c["table"] == "spray_application_plots" and c["data"]["application_id"] == str(row_id)
    }
    assert pulled == {p["plot_id"]: p.get("crop_purpose") for p in payload["plots"]}

    async def export(kind: str) -> bytes:
        response = await client.get(
            "/api/v1/admin/spray-applications/export",
            params={"from": "2031-06-02", "to": "2031-06-02", "format": kind},
            headers=admin.headers,
        )
        assert response.status_code == 200, response.text
        return response.content

    table = list(
        csv.DictReader(io.StringIO((await export("csv")).decode("utf-8-sig")), delimiter=";")
    )
    assert sorted(r["Verwendungszweck"] for r in table) == ["", "Silomais"]
    # The columns known so far keep their places.
    assert list(table[0])[-2:] == ["Anwendungs-ID", "Verwendungszweck"]

    [doc] = json.loads(await export("json"))["anwendungen"]
    assert [k.get("verwendungszweck") for k in doc["kulturen"]].count("Silomais") == 1
    assert len(doc["kulturen"]) == 2
    assert sum("verwendungszweck" in o for o in doc["einsatzorte"]) == 1
    assert (await export("pdf")).startswith(b"%PDF")

    # An app from before ADR-113 mirrors the record without the purpose.
    reversal = mirror(payload, row_id)
    for p in reversal["plots"]:
        p.pop("crop_purpose", None)
    assert (await record(client, admin.access_token, reversal))[1] == "accepted"
