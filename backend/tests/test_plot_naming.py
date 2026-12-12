"""Plot names after the Gewanne (ADR-052)."""

import uuid
from typing import Any

import pytest
from httpx import AsyncClient
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker

from app.config import Settings
from app.models import Plot, WeingutLink
from app.plots.naming import LabelInput, field_labels, short_field_name, short_variety
from app.weingut.service import fill_field_names
from tests.conftest import AdminLogin, bearer, enrolled_device
from tests.test_plots import create_plot
from tests.test_spray_export import csv_rows, export, recorded
from tests.test_spray_export import refs as refs  # fixture
from tests.test_spray_export import staff as staff  # fixture
from tests.test_sync import pull_all
from tests.test_weingut_sync import (
    Weingut,
    hints,
    upload,
    weingut_module_on,  # noqa: F401
)
from tests.test_weingut_sync import weingut as weingut  # fixture


@pytest.mark.parametrize(
    ("field_name", "short"),
    [
        ("Beim Bierkeller", "Bierkeller"),
        ("Südlich vom Münsterlinger Weg III.Gewanne", "Münsterlinger Weg III"),
        ("Nördlich vom Münsterlinger Weg I.Gewanne", "Münsterlinger Weg I"),
        ("An der Volzenhohl südl.Gewanne", "Volzenhohl"),
        ("In der Kurzen Starkengewanne II.Gewanne", "Kurzen Starkengewanne II"),
        ("Im Brückenfeld untere Gewanne", "Brückenfeld untere"),
        ("Im oberen Bobloch", "Oberen Bobloch"),
        ("Oberer Hochwingert", "Oberer Hochwingert"),
        ("Ober dem Mittelbruchweg", "Mittelbruchweg"),
        ("Unter den Spießenäckern", "Spießenäckern"),
        ("Aufm Brett", "Brett"),
        ("Am Diebspfad links", "Diebspfad links"),
        ("Im Mitterwadenfeld auf dem Brett", "Mitterwadenfeld auf dem Brett"),
        ("Dreißig Morgen", "Dreißig Morgen"),
        ("  Am   Rad ", "Rad"),
        ("Im", "Im"),
    ],
)
def test_filler_words_are_dropped(field_name: str, short: str) -> None:
    assert short_field_name(field_name) == short


@pytest.mark.parametrize(
    ("variety", "short"),
    [
        ("Weißer Riesling", "Riesling"),
        ("Blauer Spätburgunder", "Spätburgunder"),
        ("Blauer Portugieser", "Portugieser"),
        ("Weißer Burgunder", "Weißburgunder"),
        ("Grauer Burgunder", "Grauburgunder"),
        ("Müller-Thurgau", "Müller-Thurgau"),
        ("Ruländer", "Ruländer"),
    ],
)
def test_varieties_are_shortened(variety: str, short: str) -> None:
    assert short_variety(variety) == short


def unit(
    key: str,
    field_name: str | None,
    variety: str | None = None,
    rows: int | None = None,
    year: int | None = None,
) -> LabelInput:
    return LabelInput(key, field_name, variety, rows, year, name=key)


def test_equal_names_get_variety_then_rows_then_a_number() -> None:
    labels = field_labels(
        [
            unit("kreuz-r", "Beim Bierkeller", "Weißer Riesling"),
            unit("kreuz-wb", "Beim Bierkeller", "Weißer Burgunder"),
            unit("lang-6", "Im Langenteich", "Weißer Riesling", 6),
            unit("lang-9", "Im Langenteich", "Weißer Riesling", 9),
            unit("lang-do", "Im Langenteich", "Dornfelder", 6),
            unit("stein-unten", "Steinlöchel", "Chardonnay", 6, 2022),
            unit("stein-oben", "Steinlöchel", "Chardonnay", 6, 2021),
            unit("morgen-alt", "Dreißig Morgen", "Müller-Thurgau", None, 1991),
            unit("morgen-jung", "Dreißig Morgen", "Müller-Thurgau", None, 2008),
            unit("rad", "Am Rad", "Weißer Riesling"),
            unit("acker", None),
        ]
    )
    assert labels == {
        "kreuz-r": "Bierkeller Riesling",
        "kreuz-wb": "Bierkeller Weißburgunder",
        "lang-6": "Langenteich Riesling 6Z",
        "lang-9": "Langenteich Riesling 9Z",
        # Alone with its variety: the rows are not needed.
        "lang-do": "Langenteich Dornfelder",
        # Still equal: numbered by planting year.
        "stein-oben": "Steinlöchel Chardonnay 6Z (1)",
        "stein-unten": "Steinlöchel Chardonnay 6Z (2)",
        "morgen-alt": "Dreißig Morgen Müller-Thurgau (1)",
        "morgen-jung": "Dreißig Morgen Müller-Thurgau (2)",
        "rad": "Rad",
        "acker": None,
    }


def test_different_field_names_with_the_same_short_name_count_as_equal() -> None:
    labels = field_labels(
        [unit("a", "Brett", "Ruländer", 7), unit("b", "Aufm Brett", "Ruländer", 8)]
    )
    assert labels == {"a": "Brett Ruländer 7Z", "b": "Brett Ruländer 8Z"}


def tagged(text: str) -> str:
    """The database is shared between tests; a tag keeps their Gewannen apart."""
    return f"{text} {uuid.uuid4().hex[:6]}"


@pytest.mark.usefixtures("cadastre")
async def test_labels_follow_changes_and_are_pulled(
    client: AsyncClient, admin: AdminLogin, sessionmaker: async_sessionmaker[AsyncSession]
) -> None:
    gewann = tagged("Beim Bierkeller")
    short = gewann.removeprefix("Beim ")
    first = await create_plot(client, admin, "100", name="Kreuz", field_name=gewann, row_count=7)
    assert first["field_name"] == gewann
    assert first["field_label"] == short

    second = await create_plot(client, admin, "101", name="Kreuz", field_name=gewann, row_count=9)
    assert second["field_label"] == f"{short} 9Z"
    again = (await client.get(f"/api/v1/admin/plots/{first['id']}", headers=admin.headers)).json()
    assert again["field_label"] == f"{short} 7Z"

    # The other one moves away: both get their short name back.
    response = await client.patch(
        f"/api/v1/admin/plots/{second['id']}",
        json={"version": second["version"], "field_name": tagged("Am Rad")},
        headers=admin.headers,
    )
    assert response.status_code == 200, response.text
    again = (await client.get(f"/api/v1/admin/plots/{first['id']}", headers=admin.headers)).json()
    assert again["field_label"] == short

    device = await enrolled_device(client, admin, sessionmaker)
    rows = await pull_all(client, device["access_token"])
    pulled = next(r["data"] for r in rows if r["id"] == first["id"])
    assert pulled["field_label"] == short
    assert pulled["field_name"] == gewann


async def test_everyone_chooses_their_own_plot_naming(
    client: AsyncClient, admin: AdminLogin, sessionmaker: async_sessionmaker[AsyncSession]
) -> None:
    device = await enrolled_device(client, admin, sessionmaker)
    headers = bearer(device["access_token"])
    assert (await client.get("/api/v1/auth/me", headers=headers)).json()["plot_naming"] == "unit"

    response = await client.put(
        "/api/v1/auth/me/plot-naming", json={"plot_naming": "field"}, headers=headers
    )

    assert response.status_code == 200
    assert response.json()["plot_naming"] == "field"
    assert (await client.get("/api/v1/auth/me", headers=headers)).json()["plot_naming"] == "field"
    unknown = await client.put(
        "/api/v1/auth/me/plot-naming", json={"plot_naming": "x"}, headers=headers
    )
    assert unknown.status_code == 422


async def test_export_uses_the_naming_of_the_person(
    client: AsyncClient, admin: AdminLogin, refs: dict[str, Any], staff: dict[str, Any]
) -> None:
    await recorded(refs, client, staff)
    plot = refs["plots"][0]
    current = (await client.get(f"/api/v1/admin/plots/{plot['id']}", headers=admin.headers)).json()
    gewann = tagged("Im Langenteich")
    response = await client.patch(
        f"/api/v1/admin/plots/{plot['id']}",
        json={"version": current["version"], "field_name": gewann},
        headers=admin.headers,
    )
    assert response.status_code == 200, response.text

    before = {r["Schlag"] for r in csv_rows((await export(client, admin, refs)).content)}
    await client.put(
        "/api/v1/auth/me/plot-naming", json={"plot_naming": "field"}, headers=admin.headers
    )
    after = {r["Schlag"] for r in csv_rows((await export(client, admin, refs)).content)}

    assert current["name"] in before
    assert gewann.removeprefix("Im ") in after
    assert current["name"] not in after


@pytest.mark.usefixtures("cadastre")
async def test_gewann_of_weingut_is_filled_once_then_compared(
    client: AsyncClient,
    admin: AdminLogin,
    weingut: Weingut,
    settings: Settings,
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    await upload(client, admin, weingut)
    gewann = weingut.name("Beim Bierkeller")
    weingut.sql("ALTER TABLE einheit ADD COLUMN gewann TEXT")
    weingut.sql("UPDATE einheit SET gewann = ? WHERE id = 1", gewann)
    await upload(client, admin, weingut)
    # Without filling, every unit with a Gewanne would ask to be taken over.
    [hint] = [h for h in await hints(client, admin, weingut) if h["kind"] == "plot"]
    assert (hint["field"], hint["direction"]) == ("field_name", "to_app")

    async with sessionmaker() as session:
        assert await fill_field_names(session, settings.weingut_dir) >= 1
        await session.commit()
        link = await session.scalar(
            select(WeingutLink).where(WeingutLink.kind == "plot", WeingutLink.weingut_id == 1)
        )
        assert link is not None
        filled = await session.get(Plot, link.app_id)
        assert filled is not None
        assert filled.field_name == gewann
        assert filled.field_label == gewann.removeprefix("Beim ")

    # Agreed now; a later change in Weingut.db is a normal hint.
    await upload(client, admin, weingut)
    assert [h for h in await hints(client, admin, weingut) if h["kind"] == "plot"] == []
    weingut.sql("UPDATE einheit SET gewann = ? WHERE id = 1", weingut.name("Am Rad"))
    await upload(client, admin, weingut)
    [hint] = [h for h in await hints(client, admin, weingut) if h["kind"] == "plot"]
    assert (hint["field"], hint["direction"]) == ("field_name", "to_app")
