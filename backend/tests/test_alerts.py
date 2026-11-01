"""Alerts, their events and photos (docs/SPEC.md §2, §4, ADR-038)."""

import hashlib
from typing import Any

import pytest
from httpx import AsyncClient
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker

from app.ids import uuid7
from app.models import UserRole
from tests.conftest import AdminLogin, enrolled_device
from tests.test_spray_plans import refs as refs  # fixture
from tests.test_sync import pull_all, push

SUBTYPES = "/api/v1/admin/alert-subtypes"
TS = "2026-06-10T09:30:00+02:00"
JPEG = b"\xff\xd8\xff\xe0" + b"photo" * 200


def bearer(device: dict[str, Any]) -> dict[str, str]:
    return {"Authorization": f"Bearer {device['access_token']}"}


@pytest.fixture
async def staff(
    client: AsyncClient, admin: AdminLogin, sessionmaker: async_sessionmaker[AsyncSession]
) -> dict[str, Any]:
    return await enrolled_device(client, admin, sessionmaker, role=UserRole.staff)


@pytest.fixture
async def seasonal(
    client: AsyncClient, admin: AdminLogin, sessionmaker: async_sessionmaker[AsyncSession]
) -> dict[str, Any]:
    return await enrolled_device(client, admin, sessionmaker, role=UserRole.seasonal)


async def subtype(client: AsyncClient, admin: AdminLogin, category: str, de: str) -> str:
    rows = (await client.get(SUBTYPES, headers=admin.headers)).json()
    return next(r["id"] for r in rows if r["category"] == category and r["name_l10n"]["de"] == de)


def alert(**fields: Any) -> dict[str, Any]:
    return {"ts": TS, "category": "disease", "severity": 2, **fields}


async def test_subtypes_start_with_a_list_admin_keeps(
    client: AsyncClient, admin: AdminLogin, seasonal: dict[str, Any]
) -> None:
    rows = (await client.get(SUBTYPES, headers=admin.headers)).json()
    assert {"Peronospora", "Hagel", "Pfahl"} <= {r["name_l10n"]["de"] for r in rows}
    assert (await client.get(SUBTYPES, headers=bearer(seasonal))).status_code == 403

    created = await client.post(
        SUBTYPES,
        json={"category": "pest", "name_l10n": {"de": "Reblaus"}, "sort_order": 99},
        headers=admin.headers,
    )
    assert created.status_code == 201, created.text
    row = created.json()
    no_german = await client.post(
        SUBTYPES, json={"category": "pest", "name_l10n": {"en": "x"}}, headers=admin.headers
    )
    assert no_german.status_code == 422
    off = await client.patch(
        f"{SUBTYPES}/{row['id']}",
        json={"version": row["version"], "active": False},
        headers=admin.headers,
    )
    assert off.json()["active"] is False

    pulled = [r for r in await pull_all(client, seasonal["access_token"])]
    names = {r["data"]["name_l10n"]["de"] for r in pulled if r["table"] == "alert_subtypes"}
    assert {"Peronospora", "Reblaus"} <= names


async def test_seasonal_workers_see_their_own_alerts_and_only_staff_sets_the_status(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    staff: dict[str, Any],
    seasonal: dict[str, Any],
) -> None:
    plot = refs["plots"][0]["id"]
    downy = await subtype(client, admin, "disease", "Peronospora")
    hail = await subtype(client, admin, "damage", "Hagel")

    mine = uuid7()
    payload = alert(plot_id=plot, subtype_id=downy, incidence_pct=12.5, description="Unterseite")
    [r] = await push(client, seasonal["access_token"], ("alerts", mine, payload))
    assert r["status"] == "accepted", r
    [again] = await push(client, seasonal["access_token"], ("alerts", mine, payload))
    assert again["status"] == "duplicate"
    theirs = uuid7()
    on_map = alert(category="infrastructure", lat=49.15, lon=8.05, subtype_text="Rankdraht")
    [r] = await push(client, staff["access_token"], ("alerts", theirs, on_map))
    assert r["status"] == "accepted", r

    for bad, reason in (
        (alert(), "invalid_payload"),
        (alert(lat=49.1, plot_id=plot), "invalid_payload"),
        (alert(plot_id=plot, severity=6), "invalid_payload"),
        (alert(plot_id=plot, subtype_id=downy, subtype_text="x"), "invalid_payload"),
        (alert(plot_id=plot, subtype_id=hail), "subtype_category"),
        (alert(plot_id=str(uuid7())), "plot_unknown"),
    ):
        [r] = await push(client, seasonal["access_token"], ("alerts", uuid7(), bad))
        assert r["status"] == "rejected"
        assert r["reason"].startswith(reason), (bad, r)

    seen = {"alert_id": str(mine), "kind": "seen", "ts": TS}
    [r] = await push(client, seasonal["access_token"], ("alert_events", uuid7(), seen))
    assert (r["status"], r["reason"]) == ("rejected", "forbidden")
    [r] = await push(client, staff["access_token"], ("alert_events", uuid7(), seen))
    assert r["status"] == "accepted", r
    comment = {"alert_id": str(mine), "kind": "comment", "ts": TS, "text": "Behandelt?"}
    [r] = await push(client, seasonal["access_token"], ("alert_events", uuid7(), comment))
    assert r["status"] == "accepted", r
    foreign = {**comment, "alert_id": str(theirs)}
    [r] = await push(client, seasonal["access_token"], ("alert_events", uuid7(), foreign))
    assert (r["status"], r["reason"]) == ("rejected", "alert_unknown")

    # Corrections by reversal (rule 2), only by the recording person or admin.
    reversal = {**on_map, "is_reversal": True, "corrects_id": str(theirs)}
    [r] = await push(client, seasonal["access_token"], ("alerts", uuid7(), reversal))
    assert (r["status"], r["reason"]) == ("rejected", "reversal_forbidden")
    [r] = await push(client, staff["access_token"], ("alerts", uuid7(), reversal))
    assert r["status"] == "accepted", r

    def ids(rows: list[dict[str, Any]], table: str) -> set[str]:
        return {c["id"] for c in rows if c["table"] == table}

    seasonal_rows = await pull_all(client, seasonal["access_token"])
    assert ids(seasonal_rows, "alerts") == {str(mine)}
    assert len(ids(seasonal_rows, "alert_events")) == 2
    staff_rows = await pull_all(client, staff["access_token"])
    assert {str(mine), str(theirs)} <= ids(staff_rows, "alerts")

    listed = (await client.get("/api/v1/alerts", headers=admin.headers)).json()
    [row] = [a for a in listed if a["id"] == str(mine)]
    assert [e["kind"] for e in row["events"]] == ["seen", "comment"]
    assert row["incidence_pct"] == "12.50"
    own = (await client.get("/api/v1/alerts", headers=bearer(seasonal))).json()
    assert [a["id"] for a in own] == [str(mine)]


async def test_photos_follow_their_description_and_are_stored_once(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    staff: dict[str, Any],
    seasonal: dict[str, Any],
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    alert_id = uuid7()
    [r] = await push(
        client,
        seasonal["access_token"],
        ("alerts", alert_id, alert(plot_id=refs["plots"][0]["id"])),
    )
    assert r["status"] == "accepted", r
    photo_id = uuid7()
    meta = {
        "alert_id": str(alert_id),
        "sha256": hashlib.sha256(JPEG).hexdigest(),
        "content_type": "image/jpeg",
        "size_bytes": len(JPEG),
        "width": 1600,
        "height": 1200,
    }
    [r] = await push(client, staff["access_token"], ("alert_photos", uuid7(), meta))
    assert (r["status"], r["reason"]) == ("rejected", "forbidden")
    [r] = await push(client, seasonal["access_token"], ("alert_photos", photo_id, meta))
    assert r["status"] == "accepted", r

    url = f"/api/v1/alert-photos/{photo_id}/content"
    assert (await client.get(url, headers=bearer(staff))).json()["code"] == "photo_missing"
    upload = {**bearer(seasonal), "Content-Type": "image/jpeg"}
    wrong = await client.put(url, content=JPEG[:-1] + b"x", headers=upload)
    assert wrong.json()["code"] == "photo_mismatch"
    assert (await client.put(url, content=JPEG, headers=bearer(staff))).status_code == 403
    assert (await client.put(url, content=JPEG, headers=upload)).status_code == 204
    assert (await client.put(url, content=JPEG, headers=upload)).status_code == 204

    got = await client.get(url, headers=bearer(staff))
    assert got.status_code == 200
    assert got.content == JPEG
    assert got.headers["content-type"] == "image/jpeg"
    other = await enrolled_device(client, admin, sessionmaker, role=UserRole.seasonal)
    assert (await client.get(url, headers=bearer(other))).status_code == 404
