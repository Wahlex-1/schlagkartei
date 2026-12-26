"""Fertilising after the DüV (ADR-091): need, areas, plans with task, records, export."""

import io
import uuid
from datetime import date
from typing import Any

import httpx
import pytest
from fastapi import FastAPI
from httpx import AsyncClient
from openpyxl import load_workbook
from sqlalchemy import delete
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker

from app.fertilising import catalog, from_plots
from app.fertilising import rules as r
from app.fertilising.need import InvalidInputs, NeedKind, compute
from app.ids import uuid7
from app.models import FarmSetting, PlotCrop, PlotSeason, UserRole
from tests.conftest import AdminLogin, bearer, enrolled_device
from tests.test_plots import create_plot
from tests.test_sync import pull_all, push

BASE = "/api/v1/admin/fertilising"
MODULES = "/api/v1/admin/settings/modules"

VINE_2026 = {
    "yield_class": "über 14 t/ha",
    "soil": "mittel-schwer, 1,8 bis 3 % Humus",
    "growth": "mittel",
    "soil_care": "etablierte Dauerbegrünung (Gräser, Nichtlegum.)",
    "alleys": "jede",
}
WHEAT_2026 = {
    "crop": "Winterweizen A,B",
    "target_yield_dt": 110,
    "previous_crop": "Z´Rüben ohne Blatternte",  # noqa: RUF001 - as in the sheet
    "nmin": 43,
}


# need: the user's sheet of 2026 as reference


@pytest.mark.parametrize(
    ("kind", "inputs", "n_limit", "p2o5"),
    [
        (NeedKind.vineyard, VINE_2026, 50, 10),
        (
            NeedKind.vineyard,
            {"soil_care": "Offenhalten über Sommer", "alleys": "jede"},
            20,
            10,
        ),
        (NeedKind.arable, WHEAT_2026, 207, 88),
        (
            NeedKind.arable,
            {
                "crop": "Körnermais, 86 % TM",
                "target_yield_dt": 110,
                "catch_crop": "Frühjahr-eingearb. Nichtlegumin.",
                "nmin": 36,
            },
            164,
            88,
        ),
        (NeedKind.arable, {"crop": "Winterweizen A,B", "target_yield_dt": 85, "nmin": 40}, 195, 68),
        (NeedKind.catch_crop, {"crop": "Zweitfrucht-Ackergras"}, 106.2, None),
    ],
)
def test_need_matches_the_rlp_sheet(
    kind: NeedKind, inputs: dict[str, Any], n_limit: float, p2o5: float | None
) -> None:
    result = compute(kind, inputs)
    assert result.n_limit == pytest.approx(n_limit)
    if p2o5 is not None:
        assert result.p2o5 == pytest.approx(p2o5)


def test_need_limits_and_grassland() -> None:
    # The vineyard cap is a rule; lowered, it caps the limit.
    assert compute(NeedKind.vineyard, VINE_2026, vine_cap=30).n_limit == 30
    # Nothing below 0.
    assert compute(NeedKind.arable, {**WHEAT_2026, "nmin": 400}).n_limit == 0
    grass = compute(
        NeedKind.grassland,
        {"yield_dt_dm": 100, "crude_protein_pct": 17, "pasture_24h_pct": 50},
    )
    # half the yield grazed counts half: 100 * 0.75 * 17 / 6.25 - 10
    assert grass.n_limit == pytest.approx(194.0)
    with pytest.raises(InvalidInputs):
        compute(NeedKind.vineyard, {"soil": "Sand"})
    with pytest.raises(InvalidInputs):
        compute(NeedKind.grassland, {"pasture_24h_pct": 80, "pasture_12h_pct": 30})


def test_closed_periods_run_over_new_year() -> None:
    winter = r.ClosedPeriod(start="10-01", end="01-31")
    assert r.in_period(date(2026, 10, 1), winter)
    assert r.in_period(date(2027, 1, 31), winter)
    assert not r.in_period(date(2026, 2, 1), winter)
    assert not r.in_period(date(2026, 9, 30), winter)


# API


def _areas_service(request: httpx.Request) -> httpx.Response:
    # Layer 137 (nitrate) covers the whole test area, layer 138 (phosphate) nothing.
    if "/137/" in request.url.path:
        geometry = {
            "type": "Polygon",
            "coordinates": [[[0, 40], [20, 40], [20, 60], [0, 60], [0, 40]]],
        }
        return httpx.Response(
            200, json={"type": "FeatureCollection", "features": [{"geometry": geometry}]}
        )
    return httpx.Response(200, json={"type": "FeatureCollection", "features": []})


@pytest.fixture
async def module(
    client: AsyncClient,
    admin: AdminLogin,
    sessionmaker: async_sessionmaker[AsyncSession],
    app: FastAPI,
) -> None:
    async with sessionmaker() as session:
        await session.execute(
            delete(FarmSetting).where(FarmSetting.key.in_(["modules", r.RULES_KEY]))
        )
        await session.commit()
    off = await client.get(f"{BASE}/catalog", headers=admin.headers)
    assert off.status_code == 404
    response = await client.put(
        MODULES, json={"version": None, "fertilising": True}, headers=admin.headers
    )
    assert response.status_code == 200, response.text
    assert response.json()["fertilising"] is True
    app.state.zones_transport = httpx.MockTransport(_areas_service)


async def _post(
    client: AsyncClient, admin: AdminLogin, path: str, body: Any, code: int = 201
) -> Any:
    response = await client.post(f"{BASE}/{path}", json=body, headers=admin.headers)
    assert response.status_code == code, response.text
    return response.json()


async def _get(client: AsyncClient, admin: AdminLogin, path: str, **params: Any) -> Any:
    response = await client.get(f"{BASE}/{path}", params=params, headers=admin.headers)
    assert response.status_code == 200, response.text
    return response.json()


@pytest.mark.usefixtures("cadastre", "module")
async def test_need_plan_task_record_and_export(
    client: AsyncClient,
    admin: AdminLogin,
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    season = 2026
    hill = await create_plot(client, admin, "101", name=f"Berg {uuid.uuid4().hex[:4]}")
    field = await create_plot(
        client, admin, "100", name=f"Acker {uuid.uuid4().hex[:4]}", kind="arable"
    )

    # Areas: both in the nitrate area by the service; the field set outside by hand.
    zones = (await client.post(f"{BASE}/zones/refresh", headers=admin.headers)).json()
    by_id = {z["plot_id"]: z for z in zones}
    assert by_id[hill["id"]]["nitrate_share"] == pytest.approx(1.0)
    assert by_id[hill["id"]]["phosphate"] is False
    response = await client.put(
        f"{BASE}/zones/{field['id']}",
        json={"nitrate_override": False, "phosphate_override": None},
        headers=admin.headers,
    )
    assert {z["plot_id"]: z["nitrate"] for z in response.json()}[field["id"]] is False

    # Fertilisers: one of the RLP list and one of our own.
    [kas] = await _post(client, admin, "fertilisers/from-catalog", {"names": ["KAS"]})
    assert float(kas["n_per_dt"]) == 27
    npk = await _post(
        client,
        admin,
        "fertilisers",
        {
            "name": f"NPK 24/9/13 {uuid.uuid4().hex[:4]}",
            "n_per_dt": 24,
            "p2o5_per_dt": 9,
            "k2o_per_dt": 13,
        },
    )

    # Need.
    vine = await _post(
        client,
        admin,
        "needs",
        {
            "season": season,
            "name": "Weinberge 1",
            "kind": "vineyard",
            "plot_ids": [hill["id"]],
            "inputs": VINE_2026,
            "determined_on": "2026-03-01",
        },
    )
    assert vine["n_limit"] == 50
    wheat = await _post(
        client,
        admin,
        "needs",
        {
            "season": season,
            "name": "Im Niederwadenfeld",
            "kind": "arable",
            "plot_ids": [field["id"]],
            "inputs": WHEAT_2026,
            "determined_on": "2026-02-20",
        },
    )
    assert wheat["n_limit"] == 207
    assert wheat["nmin_depth_cm"] == 90
    bad = await client.post(
        f"{BASE}/needs",
        json={
            **{k: v for k, v in vine.items() if k in ("season", "kind", "plot_ids")},
            "name": "x",
            "inputs": {"soil": "Sand"},
        },
        headers=admin.headers,
    )
    assert bad.status_code == 422

    # Plan: 300 kg/ha of the NPK on the vineyard is 72 kg N/ha, above the 50.
    plan = await _post(
        client,
        admin,
        "plans",
        {
            "planned_date": "2026-04-10",
            "plot_ids": [hill["id"]],
            "product_id": npk["id"],
            "amount_kg_per_ha": 300,
        },
    )
    [row] = plan["plots"]
    assert row["planned"]["n_available"] == pytest.approx(72)
    assert row["remaining_n"] == pytest.approx(-22)
    assert [w["code"] for w in row["warnings"]] == ["n_limit_exceeded"]
    assert plan["total_kg"] == pytest.approx(300 * row["area_m2"] / 10_000, abs=0.1)

    tasks = (await client.get("/api/v1/admin/tasks", headers=admin.headers)).json()
    assert not [t for t in tasks if t["fertiliser_plan_id"] == plan["id"]]
    response = await client.patch(
        f"{BASE}/plans/{plan['id']}",
        json={"version": plan["version"], "status": "released"},
        headers=admin.headers,
    )
    assert response.status_code == 200, response.text
    tasks = (await client.get("/api/v1/admin/tasks", headers=admin.headers)).json()
    [task] = [t for t in tasks if t["fertiliser_plan_id"] == plan["id"]]
    assert task["plot_ids"] == [hill["id"]]
    assert task["due_date"] == "2026-04-10"

    # Staff record on the device; seasonal workers do not.
    staff = await enrolled_device(client, admin, sessionmaker, UserRole.staff)
    seasonal = await enrolled_device(client, admin, sessionmaker, UserRole.seasonal)
    record_id = uuid7()
    payload = {
        "plot_id": hill["id"],
        "product_id": npk["id"],
        "applied_on": "2026-04-10",
        "season": season,
        "amount_kg_per_ha": "200",
        "area_m2": str(row["area_m2"]),
        "plan_id": plan["id"],
        "task_id": task["id"],
        "applicator_user_id": staff["user"]["id"],
    }
    [denied] = await push(
        client,
        seasonal["access_token"],
        ("fertiliser_records", uuid7(), {**payload, "applicator_user_id": seasonal["user"]["id"]}),
    )
    assert denied["status"] == "rejected"
    [ok] = await push(client, staff["access_token"], ("fertiliser_records", record_id, payload))
    assert ok["status"] == "accepted", ok
    [again] = await push(client, staff["access_token"], ("fertiliser_records", record_id, payload))
    assert again["status"] in ("accepted", "duplicate")
    pulled = [
        x
        for x in await pull_all(client, staff["access_token"])
        if x["table"] in ("fertiliser_records", "fertiliser_plans")
    ]
    assert {x["table"] for x in pulled} == {"fertiliser_records", "fertiliser_plans"}
    assert not [
        x
        for x in await pull_all(client, seasonal["access_token"])
        if x["table"] == "fertiliser_records"
    ]
    plans = await _get(client, admin, "plans")
    assert next(p for p in plans if p["id"] == plan["id"])["status"] == "done"

    # Change the record afterwards by hand: reversal plus new row.
    [record] = await _get(client, admin, "records", season=season)
    assert record["nutrients"]["n_available"] == pytest.approx(48)
    response = await client.post(
        f"{BASE}/records/{record['id']}/correct",
        params={"reversal_id": str(uuid7())},
        json={
            **payload,
            "id": str(uuid7()),
            "amount_kg_per_ha": "250",
            "applicator_user_id": staff["user"]["id"],
        },
        headers=admin.headers,
    )
    assert response.status_code == 200, response.text
    [record] = await _get(client, admin, "records", season=season)
    assert record["amount_kg_per_ha"] == "250.00"
    assert record["nutrients"]["n_available"] == pytest.approx(60)

    ev = await _get(client, admin, "evaluation", season=season)
    unit = next(u for u in ev["units"] if u["name"] == "Weinberge 1")
    assert unit["applied"]["n_available"] == pytest.approx(60, abs=0.5)
    assert [w["code"] for w in unit["warnings"]] == ["n_limit_exceeded"]
    assert ev["red"]["area_ha"] == pytest.approx(unit["area_m2"] / 10_000, abs=0.001)
    # 50 kg limit minus 20 % = 40 kg/ha allowed; 60 applied, but on average only
    # 60 kg mineral N and 60 kg total N per ha: the alternative rule holds.
    assert ev["red"]["ok_reduction"] is False
    assert ev["red"]["ok_alternative"] is True

    # Rules overridden for the year apply at once, also to what was recorded.
    current = await _get(client, admin, "rules", season=season)
    response = await client.put(
        f"{BASE}/rules",
        params={"season": season},
        json={
            "version": current["version"],
            "overrides": {"vine_n_cap": 70, "red_alt_mineral_max": 50},
        },
        headers=admin.headers,
    )
    assert response.status_code == 200, response.text
    assert response.json()["overrides"] == {"vine_n_cap": 70, "red_alt_mineral_max": 50}
    ev = await _get(client, admin, "evaluation", season=season)
    assert ev["red"]["ok"] is False
    assert "red_exceeded" in [w["code"] for w in ev["warnings"]]

    # The fertiliser's content corrected: records of the year follow, as reversal + new row.
    response = await client.patch(
        f"{BASE}/fertilisers/{npk['id']}",
        json={
            "version": npk["version"],
            "name": npk["name"],
            "n_per_dt": 20,
            "p2o5_per_dt": 9,
            "k2o_per_dt": 13,
            "apply_to_season": season,
        },
        headers=admin.headers,
    )
    assert response.status_code == 200, response.text
    assert response.json()["corrected"] == 1
    [record] = await _get(client, admin, "records", season=season)
    assert record["nutrients"]["n_available"] == pytest.approx(50)

    # Export.
    pdf = await client.get(
        f"{BASE}/export", params={"season": season, "format": "pdf"}, headers=admin.headers
    )
    assert pdf.status_code == 200
    assert pdf.content.startswith(b"%PDF")
    xlsx = await client.get(
        f"{BASE}/export", params={"season": season, "format": "xlsx"}, headers=admin.headers
    )
    assert xlsx.status_code == 200
    book = load_workbook(io.BytesIO(xlsx.content))
    assert book.sheetnames == ["Bedarfsermittlung", "Aufzeichnung", "Auswertung"]
    records = list(book["Aufzeichnung"].iter_rows(min_row=4, values_only=True))
    assert len(records) == 1
    assert records[0][5] == npk["name"]

    # A new year starts from this one without Nmin.
    copied = await _post(
        client, admin, "needs/copy", {"from_season": season, "to_season": season + 1}, 200
    )
    wheat_next = next(n for n in copied if n["name"] == "Im Niederwadenfeld")
    assert "nmin" not in wheat_next["inputs"]
    assert wheat_next["determined_on"] is None


@pytest.mark.usefixtures("cadastre", "module")
async def test_only_admin_and_without_module_nothing(
    client: AsyncClient,
    admin: AdminLogin,
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    staff = await enrolled_device(client, admin, sessionmaker, UserRole.staff)
    response = await client.get(f"{BASE}/catalog", headers=bearer(staff["access_token"]))
    assert response.status_code == 403
    catalog = await _get(client, admin, "catalog")
    assert {"vineyard", "arable", "grassland", "field_forage", "catch_crop"} <= set(
        catalog["needs"]
    )
    assert len(catalog["fertilisers"]) > 40


def test_a_fertilising_season_runs_november_to_october() -> None:
    # Named after its October (ADR-105): November and December lie the year before.
    assert r.day(2027, "11-01") == date(2026, 11, 1)
    assert r.day(2027, "03-31") == date(2027, 3, 31)
    assert r.day(2027, "10-31") == date(2027, 10, 31)


# suggestions from the plots (ADR-109)


def test_suggestions_use_the_texts_of_the_sheet() -> None:
    arable = {x.label for x in catalog.ARABLE_CROPS}
    forage = {x.label for x in catalog.FORAGE_CROPS}
    previous = {x.label for x in catalog.ARABLE_PREVIOUS_CROP}
    assert {o for options in from_plots.ARABLE_OPTIONS.values() for o in options} <= arable
    assert set(from_plots.ARABLE_BY_NAME.values()) <= arable
    assert {o for options in from_plots.FORAGE_OPTIONS.values() for o in options} <= forage
    assert {o for options in from_plots.PREVIOUS_OPTIONS.values() for o in options} <= previous
    assert "keine" in {x.label for x in catalog.ARABLE_CATCH_CROP}
    assert "jede zweite" in {x.label for x in catalog.VINE_ALLEYS}


class Fields:
    """Plots with crops and yearly values, and what is suggested for them."""

    def __init__(
        self,
        client: AsyncClient,
        admin: AdminLogin,
        sessionmaker: async_sessionmaker[AsyncSession],
    ) -> None:
        self.client, self.admin, self.sessionmaker = client, admin, sessionmaker

    async def add(
        self,
        crops: dict[int, tuple[str, str]] | None = None,
        catch_crop: str | None = None,
        **plot: Any,
    ) -> str:
        created = await create_plot(
            self.client, self.admin, "103", **{"kind": "arable", "name": "Vorschlag", **plot}
        )
        plot_id = uuid.UUID(created["id"])
        async with self.sessionmaker() as session:
            for season, (code, name) in (crops or {}).items():
                session.add(
                    PlotCrop(plot_id=plot_id, season=season, crop_eppo_code=code, crop_name=name)
                )
            if catch_crop is not None:
                session.add(PlotSeason(plot_id=plot_id, season=2052, catch_crop=catch_crop))
            await session.commit()
        return str(plot_id)

    async def suggest(self, *plot_ids: str) -> dict[str, Any]:
        response = await self.client.post(
            f"{BASE}/needs/suggest",
            json={"season": 2052, "plot_ids": list(plot_ids)},
            headers=self.admin.headers,
        )
        assert response.status_code == 200, response.text
        result: dict[str, Any] = response.json()
        return result


@pytest.fixture
def fields(
    client: AsyncClient,
    admin: AdminLogin,
    sessionmaker: async_sessionmaker[AsyncSession],
    module: None,
    cadastre: None,
) -> Fields:
    return Fields(client, admin, sessionmaker)


async def test_need_suggestion_from_the_plot(fields: Fields) -> None:
    barley = await fields.add(
        {2051: ("TRZAW", "Winterweichweizen"), 2052: ("HORVW", "Wintergerste")}, "Keine"
    )
    result = await fields.suggest(barley)
    assert result["kind"] == "arable"
    assert {k: (f["status"], f["value"]) for k, f in result["fields"].items()} == {
        "crop": ("value", "Wintergerste"),
        "previous_crop": ("value", "Getreide, Mais"),
        "catch_crop": ("value", "keine"),
    }


async def test_need_suggestion_asks_where_several_options_fit(fields: Fields) -> None:
    wheat = await fields.add(
        {2051: ("BEAVA", "Zuckerrübe"), 2052: ("TRZAW", "Winterweichweizen")}, "Senf"
    )
    result = (await fields.suggest(wheat))["fields"]
    assert (result["crop"]["status"], result["crop"]["value"]) == ("choose", None)
    assert result["crop"]["candidates"][:3] == [
        "Winterweizen A,B",
        "Winterweizen C",
        "Winterweizen E",
    ]
    assert result["previous_crop"]["status"] == "choose"
    assert len(result["previous_crop"]["candidates"]) == 2
    # The time of incorporation is not known from own wording.
    assert result["catch_crop"] == {
        "status": "choose",
        "value": None,
        "candidates": [],
        "found": ["Senf"],
    }
    # The name tells grain from silage maize, "Mais" alone does not.
    for name, value in (("Silomais", "Silomais, 28-30 % TM"), ("Mais", None)):
        maize = await fields.add({2052: ("ZEAMX", name)})
        assert (await fields.suggest(maize))["fields"]["crop"]["value"] == value


async def test_need_suggestion_for_several_plots(fields: Fields) -> None:
    pea = await fields.add({2051: ("PIBST", "Erbse"), 2052: ("HORVW", "Wintergerste")}, "keine")
    rape = await fields.add({2051: ("BRSNW", "Winterraps"), 2052: ("BEAVA", "Zuckerrübe")})
    empty = await fields.add()

    result = (await fields.suggest(pea, rape))["fields"]
    assert result["crop"]["status"] == "different"
    assert result["crop"]["value"] is None
    assert sorted(result["crop"]["found"]) == ["Wintergerste", "Zuckerrübe"]
    # Peas and rape count the same as previous crops.
    assert result["previous_crop"]["value"] == "Raps, Körnerlegumin."
    assert result["catch_crop"]["status"] == "incomplete"

    assert (await fields.suggest(pea, empty))["fields"]["crop"]["status"] == "incomplete"
    nothing = await fields.suggest(empty)
    assert nothing["kind"] == "arable"
    assert {f["status"] for f in nothing["fields"].values()} == {"missing"}


async def test_need_suggestion_picks_the_sheet(fields: Fields) -> None:
    clover = await fields.add({2052: ("NNKGS", "Kleegras")})
    result = await fields.suggest(clover)
    assert result["kind"] == "field_forage"
    assert result["fields"]["crop"]["value"] == "Klee-/Luz.gras, 3-4 Schn."
    meadow = await fields.add({2052: ("NNNFW", "Wiesen, Weiden")})
    assert await fields.suggest(meadow) == {"kind": "grassland", "fields": {}}

    vines = await fields.add(kind="vineyard")
    assert await fields.suggest(vines) == {"kind": "vineyard", "fields": {}}
    async with fields.sessionmaker() as session:
        session.add(PlotSeason(plot_id=uuid.UUID(vines), season=2052, soil="alternate_green"))
        await session.commit()
    result = await fields.suggest(vines)
    assert result["fields"]["alleys"]["value"] == "jede zweite"
    # Vines and arable land have no common sheet.
    assert await fields.suggest(vines, clover) == {"kind": None, "fields": {}}
