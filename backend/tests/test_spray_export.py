"""Export of the plant protection record (docs/SPEC.md §8, ADR-029)."""

import csv
import io
import uuid
from datetime import date
from typing import Any

from httpx import AsyncClient
from sqlalchemy import update
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker

from app.models import ApprovalStatus, BvlProduct, Product, ProductUnit
from tests.conftest import AdminLogin
from tests.test_spray_applications import application, mirror, record
from tests.test_spray_applications import refs as refs  # fixture
from tests.test_spray_applications import staff as staff  # fixture

EXPORT = "/api/v1/admin/spray-applications/export"


async def export(
    client: AsyncClient, admin: AdminLogin, refs: dict[str, Any] | None = None, **params: Any
) -> Any:
    """Limited to the plots of [refs]: other tests share the database."""
    query = {"from": "2026-06-01", "to": "2026-06-30", **params}
    if refs is not None and "plot_ids" not in params:
        query["plot_ids"] = [p["id"] for p in refs["plots"]]
    return await client.get(EXPORT, params=query, headers=admin.headers)


def csv_rows(body: bytes) -> list[dict[str, str]]:
    text = body.decode("utf-8")
    assert text.startswith("﻿")
    return list(csv.DictReader(io.StringIO(text[1:]), delimiter=";"))


async def recorded(refs: dict[str, Any], client: AsyncClient, staff: dict[str, Any]) -> None:
    """One valid application on both plots, one reversed, one just after midnight."""
    token, me = staff["access_token"], staff["user"]["id"]
    valid = application(refs, me)
    for p in valid["plots"]:
        p["treated_area_m2"] = 2500
    assert (await record(client, token, valid))[1] == "accepted"
    gone = application(refs, me, plots=[0], started_at="2026-06-03T08:00:00+02:00", ended_at=None)
    gone_id, status, _ = await record(client, token, gone)
    assert status == "accepted"
    assert (await record(client, token, mirror(gone, gone_id)))[1] == "accepted"
    late = application(refs, me, plots=[1], started_at="2026-06-30T23:30:00+02:00", ended_at=None)
    assert (await record(client, token, late))[1] == "accepted"


async def test_csv_has_one_row_per_plot_and_product_without_reversed(
    client: AsyncClient, admin: AdminLogin, refs: dict[str, Any], staff: dict[str, Any]
) -> None:
    await recorded(refs, client, staff)

    response = await export(client, admin, refs)

    assert response.status_code == 200
    assert response.headers["content-type"].startswith("text/csv")
    assert "pflanzenschutz_2026-06-01_2026-06-30.csv" in response.headers["content-disposition"]
    rows = csv_rows(response.content)
    assert [(r["Beginn"], r["Schlag"]) for r in rows] == [
        ("02.06.2026 07:30", "Kirchberg"),
        ("02.06.2026 07:30", "Sonnenhang"),
        # Late evening in Berlin still belongs to the last day.
        ("30.06.2026 23:30", "Sonnenhang"),
    ]
    first = rows[0]
    assert first["Ende"] == "02.06.2026 09:00"
    assert first["Behandelte Fläche (ha)"] == "0,2500"
    assert first["Kultur (EPPO)"] == "VITVI"
    assert first["Kultur"] == "Weinrebe"
    assert first["BBCH"] == "61"
    assert first["Mittel"] == refs["products"][0]["name"]
    assert first["Aufwandmenge je ha"] == "3,2"
    # 1.6 for both plots of 0.25 ha each, half of it on this plot.
    assert first["Menge"] == "0,800"
    assert "Wasser (l/ha)" not in first
    assert first["Anwendungsbereich"] == "Freiland"
    assert first["Schaderreger"] == "Oidium"
    assert first["Anwender"]
    assert first["Flurstücke"]


async def test_filter_by_plot_and_period_and_order_by_plot(
    client: AsyncClient, admin: AdminLogin, refs: dict[str, Any], staff: dict[str, Any]
) -> None:
    await recorded(refs, client, staff)
    sonnenhang = refs["plots"][1]["id"]

    only = csv_rows((await export(client, admin, refs, plot_ids=[sonnenhang])).content)
    assert [r["Schlag"] for r in only] == ["Sonnenhang", "Sonnenhang"]
    june_second = csv_rows((await export(client, admin, refs, to="2026-06-02")).content)
    assert len(june_second) == 2
    july = csv_rows(
        (await export(client, admin, refs, **{"from": "2026-07-01", "to": "2026-07-31"})).content
    )
    assert july == []
    by_plot = csv_rows((await export(client, admin, refs, order="plot")).content)
    assert [r["Schlag"] for r in by_plot] == ["Kirchberg", "Sonnenhang", "Sonnenhang"]


async def test_dispensers_are_exported_by_the_piece(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    staff: dict[str, Any],
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    async with sessionmaker() as session:
        await session.execute(
            update(Product)
            .where(Product.id == uuid.UUID(refs["products"][0]["id"]))
            .values(unit=ProductUnit.pcs)
        )
        await session.commit()
    await recorded(refs, client, staff)
    rows = csv_rows((await export(client, admin, refs)).content)
    assert {r["Einheit"] for r in rows} == {"Stück"}
    body = (await export(client, admin, refs, format="json")).json()
    assert "Stück/ha" in str(body)


async def test_json_and_pdf(
    client: AsyncClient, admin: AdminLogin, refs: dict[str, Any], staff: dict[str, Any]
) -> None:
    await recorded(refs, client, staff)

    body = (await export(client, admin, refs, format="json")).json()
    assert (body["format"], body["version"]) == ("schlagkartei-pflanzenschutz", 2)
    assert body["zeitraum"] == {"von": "2026-06-01", "bis": "2026-06-30"}
    # One entry per application, not per row
    assert len(body["anwendungen"]) == 2
    first = body["anwendungen"][0]
    assert (first["datum"], first["uhrzeit"]) == ("2026-06-02", "07:30")
    assert first["beginn"] == "2026-06-02T05:30:00+00:00"
    assert first["artVerwendung"] == "Behandlung von Freilandflächen"
    assert [o["name"] for o in first["einsatzorte"]] == ["Kirchberg", "Sonnenhang"]
    place = first["einsatzorte"][0]
    assert (place["flaeche"], place["einheit"], place["anwendungsbereich"]) == (
        0.25,
        "ha",
        "Freiland",
    )
    # A point inside the plot, latitude around 49 degrees north in the test cadastre
    assert 49 < place["breitengrad"] < 50
    assert 8 < place["laengengrad"] < 9
    assert place["flurstuecke"][0]["nummer"] == "101"
    assert first["kulturen"] == [
        {"name": "Weinrebe", "eppoCode": "VITVI", "bbchCode": "61", "pflanzenhoeheCm": None}
    ]
    product = first["pflanzenschutzmittel"][0]
    assert (product["aufwandMenge"], product["aufwandEinheit"]) == (3.2, "l/ha")
    # Both plots together
    assert product["mengeGesamt"] == 1.6
    assert first["zusatzstoffe"] == []

    for order in ("date", "plot"):
        pdf = await export(client, admin, refs, format="pdf", order=order)
        assert pdf.status_code == 200
        assert pdf.headers["content-type"] == "application/pdf"
        assert pdf.content.startswith(b"%PDF")
    empty = await export(
        client, admin, refs, format="pdf", **{"from": "2025-01-01", "to": "2025-01-31"}
    )
    assert empty.content.startswith(b"%PDF")


async def test_export_is_admin_only_and_checks_the_period(
    client: AsyncClient, admin: AdminLogin, staff: dict[str, Any]
) -> None:
    headers = {"Authorization": f"Bearer {staff['access_token']}"}
    query = {"from": "2026-06-01", "to": "2026-06-30"}
    assert (await client.get(EXPORT, params=query, headers=headers)).status_code == 403
    wrong = await export(client, admin, None, **{"from": "2026-06-30", "to": "2026-06-01"})
    assert wrong.status_code == 422


async def test_substances_bee_class_and_farm_details(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    staff: dict[str, Any],
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    async with sessionmaker() as session:
        await session.execute(
            update(Product)
            .where(Product.id == refs["products"][0]["id"])
            .values(
                active_substances=[{"name": "Schwefel", "content": 800.0, "unit": "g/kg"}],
                restrictions=[{"code": "NB6641", "text": "… als nicht bienengefährlich (B4)."}],
            )
        )
        await session.commit()
    farm = {
        "name": "Musterweingut GbR",
        "address": "Hauptstraße 1\n12345 Musterdorf",
    }
    saved = await client.put(
        "/api/v1/admin/settings/farm",
        # An older app still sends a Betriebsnummer; it is not kept (ADR-070).
        json={"version": None, "details": {**farm, "farm_number": "07 337 1234"}},
        headers=admin.headers,
    )
    assert saved.status_code == 200
    await recorded(refs, client, staff)

    row = csv_rows((await export(client, admin, refs)).content)[0]

    assert row["Wirkstoffe"] == "Schwefel 800 g/kg"
    assert row["Bienengefährdung"] == "B4"
    assert row["Betrieb"] == "Musterweingut GbR"
    assert row["Anschrift"] == "Hauptstraße 1, 12345 Musterdorf"
    assert "Betriebsnummer" not in row
    body = (await export(client, admin, refs, format="json")).json()
    assert body["betrieb"] == {
        "name": "Musterweingut GbR",
        "anschrift": "Hauptstraße 1, 12345 Musterdorf",
        "verantwortlich": None,
    }
    assert body["anwendungen"][0]["pflanzenschutzmittel"][0]["bienen"] == (
        "(B4) Nicht bienengefährlich"
    )
    again = await client.put(
        "/api/v1/admin/settings/farm",
        json={"version": None, "details": farm},
        headers=admin.headers,
    )
    assert again.status_code == 409


async def test_responsible_person_plant_height_and_adjuvants(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    staff: dict[str, Any],
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    """Fields modelled on PSM-DOK (ADR-076)."""
    # Own number: other tests share the database and may hold MERO already.
    number = f"9{uuid.uuid4().hex[:5]}-00"
    async with sessionmaker() as session:
        await session.merge(
            BvlProduct(
                registration_number=number,
                name="MERO",
                status=ApprovalStatus.authorized,
                authorized_until=date(2031, 10, 3),
                adjuvant=True,
                active_substances=[],
                restrictions=[],
                uses=[],
            )
        )
        await session.execute(
            update(Product)
            .where(Product.id == refs["products"][2]["id"])
            .values(registration_number=number)
        )
        await session.commit()
    current = (await client.get("/api/v1/admin/settings/farm", headers=admin.headers)).json()
    saved = await client.put(
        "/api/v1/admin/settings/farm",
        json={
            "version": current["version"],
            "details": {"name": "Musterhof", "manager": " Erika Muster "},
        },
        headers=admin.headers,
    )
    assert saved.status_code == 200, saved.text
    # An app before ADR-076 sends no manager and must not erase it.
    kept = await client.put(
        "/api/v1/admin/settings/farm",
        json={"version": saved.json()["version"], "details": {"name": "Musterhof", "address": ""}},
        headers=admin.headers,
    )
    assert kept.json()["details"]["manager"] == "Erika Muster"
    body = application(refs, staff["user"]["id"], plots=[0], plant_height_cm=35)
    body["items"].append(
        {
            "id": body["items"][0]["id"][:-4] + "beef",
            "product_id": refs["products"][2]["id"],
            "dose_per_ha": 1,
            "total_quantity": 0.25,
        }
    )
    assert (await record(client, staff["access_token"], body))[1] == "accepted"

    data = (await export(client, admin, refs, format="json")).json()
    entry = data["anwendungen"][0]
    assert data["betrieb"]["verantwortlich"] == "Erika Muster"
    assert entry["verantwortlich"] == "Erika Muster"
    assert entry["kulturen"][0]["pflanzenhoeheCm"] == 35.0
    assert [p["name"] for p in entry["pflanzenschutzmittel"]] == [refs["products"][0]["name"]]
    assert entry["zusatzstoffe"] == [
        {
            "name": refs["products"][2]["name"],
            "zulassungsnr": number,
            "genehmigungsende": "2031-10-03",
            "aufwandMenge": 1.0,
            "aufwandEinheit": "l/ha",
            "mengeGesamt": 0.25,
            "einheit": "l",
        }
    ]
    rows = csv_rows((await export(client, admin, refs)).content)
    assert {r["Art"] for r in rows} == {"Pflanzenschutzmittel", "Zusatzstoff"}
    assert rows[0]["Verantwortlich"] == "Erika Muster"
    assert rows[0]["Pflanzenhöhe (cm)"] == "35"
    pdf = await export(client, admin, refs, format="pdf")
    assert pdf.content.startswith(b"%PDF")


async def test_export_of_chosen_applications(
    client: AsyncClient, admin: AdminLogin, refs: dict[str, Any], staff: dict[str, Any]
) -> None:
    """For an inspection: only the applications asked for."""
    await recorded(refs, client, staff)
    all_of_june = (await export(client, admin, refs, format="json")).json()["anwendungen"]
    late = all_of_june[-1]["id"]

    chosen = (await export(client, admin, refs, format="json", application_ids=[late])).json()[
        "anwendungen"
    ]

    assert [a["id"] for a in chosen] == [late]
    rows = csv_rows((await export(client, admin, refs, application_ids=[late])).content)
    assert [r["Beginn"] for r in rows] == ["30.06.2026 23:30"]
