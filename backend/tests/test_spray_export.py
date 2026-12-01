"""Export of the plant protection record (docs/SPEC.md §8, ADR-029)."""

import csv
import io
from typing import Any

from httpx import AsyncClient
from sqlalchemy import update
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker

from app.models import Product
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


async def test_json_and_pdf(
    client: AsyncClient, admin: AdminLogin, refs: dict[str, Any], staff: dict[str, Any]
) -> None:
    await recorded(refs, client, staff)

    body = (await export(client, admin, refs, format="json")).json()
    assert body["from"] == "2026-06-01"
    assert len(body["rows"]) == 3
    row = body["rows"][0]
    assert row["started_at"] == "2026-06-02T05:30:00+00:00"
    assert row["treated_area_m2"] == 2500.0
    assert row["dose_per_ha"] == 3.2
    assert row["registration_number"] == refs["products"][0].get("registration_number")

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
    assert body["farm"] == farm
    assert body["rows"][0]["bee_hazard"] == "B4"
    again = await client.put(
        "/api/v1/admin/settings/farm",
        json={"version": None, "details": farm},
        headers=admin.headers,
    )
    assert again.status_code == 409
