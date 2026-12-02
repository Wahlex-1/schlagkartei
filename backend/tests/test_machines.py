"""Machine upkeep: maintenance items, readings, defects and their photos (ADR-039)."""

import hashlib
from typing import Any

from httpx import AsyncClient

from app.ids import uuid7
from tests.conftest import AdminLogin
from tests.test_alerts import bearer
from tests.test_alerts import seasonal as seasonal  # fixture
from tests.test_alerts import staff as staff  # fixture
from tests.test_sync import pull_all, push

ITEMS = "/api/v1/admin/maintenance-items"
TS = "2026-06-10T09:30:00+02:00"
# Not the alert test photo: files are stored once per hash.
JPEG = b"\xff\xd8\xff\xe0" + b"defect" * 200


async def machine(client: AsyncClient, admin: AdminLogin, name: str = "Fendt 209") -> str:
    body = {"name": name, "kind": "tractor", "hour_meter_start": 1200}
    response = await client.post("/api/v1/admin/machines", json=body, headers=admin.headers)
    assert response.status_code == 201, response.text
    machine_id: str = response.json()["id"]
    return machine_id


def event(machine_id: str, kind: str, **fields: Any) -> dict[str, Any]:
    return {"machine_id": machine_id, "kind": kind, "ts": TS, **fields}


async def test_admin_plans_maintenance_only_staff_sees_it(
    client: AsyncClient, admin: AdminLogin, staff: dict[str, Any], seasonal: dict[str, Any]
) -> None:
    tractor = await machine(client, admin)
    body = {"machine_id": tractor, "title": "Ölwechsel", "interval_hours": 250}
    created = await client.post(ITEMS, json=body, headers=admin.headers)
    assert created.status_code == 201, created.text
    item = created.json()
    no_interval = await client.post(
        ITEMS, json={"machine_id": tractor, "title": "x"}, headers=admin.headers
    )
    assert no_interval.status_code == 422
    assert (await client.post(ITEMS, json=body, headers=bearer(staff))).status_code == 403

    # Switching from hours to days in one step; removing both is refused.
    url = f"{ITEMS}/{item['id']}"
    both_gone = await client.patch(
        url, json={"version": item["version"], "interval_hours": None}, headers=admin.headers
    )
    assert both_gone.json()["code"] == "interval_required"
    changed = await client.patch(
        url,
        json={"version": item["version"], "interval_hours": None, "interval_days": 365},
        headers=admin.headers,
    )
    assert changed.status_code == 200, changed.text
    assert (changed.json()["interval_hours"], changed.json()["interval_days"]) == (None, 365)
    assert changed.json()["title"] == "Ölwechsel"

    def items(rows: list[dict[str, Any]]) -> list[str]:
        return [r["id"] for r in rows if r["table"] == "maintenance_items"]

    assert items(await pull_all(client, staff["access_token"])) == [item["id"]]
    assert items(await pull_all(client, seasonal["access_token"])) == []


async def test_anyone_reports_readings_and_defects_staff_closes_them(
    client: AsyncClient, admin: AdminLogin, staff: dict[str, Any], seasonal: dict[str, Any]
) -> None:
    tractor = await machine(client, admin)
    other = await machine(client, admin, "Holder")
    created = await client.post(
        ITEMS,
        json={"machine_id": tractor, "title": "Ölwechsel", "interval_hours": 250},
        headers=admin.headers,
    )
    item = created.json()["id"]

    reading = uuid7()
    defect = uuid7()
    [r1, r2] = await push(
        client,
        seasonal["access_token"],
        ("machine_events", reading, event(tractor, "hour_meter_reading", hours=1234.5)),
        ("machine_events", defect, event(tractor, "defect", text="Hydraulik leckt")),
    )
    assert (r1["status"], r2["status"]) == ("accepted", "accepted"), (r1, r2)

    for bad, reason in (
        (event(tractor, "hour_meter_reading"), "invalid_payload"),
        (event(tractor, "defect", text=" "), "invalid_payload"),
        (event(tractor, "defect", text="x", hours=3), "invalid_payload"),
        (event(tractor, "maintenance_done"), "invalid_payload"),
        (event(str(uuid7()), "defect", text="x"), "machine_unknown"),
        (event(tractor, "maintenance_done", maintenance_item_id=item), "forbidden"),
        (event(tractor, "defect_resolved", defect_id=str(defect)), "forbidden"),
    ):
        [r] = await push(client, seasonal["access_token"], ("machine_events", uuid7(), bad))
        assert r["status"] == "rejected"
        assert r["reason"].startswith(reason), (bad, r)

    for bad, reason in (
        (event(other, "maintenance_done", maintenance_item_id=item), "maintenance_item_unknown"),
        (event(other, "defect_resolved", defect_id=str(defect)), "defect_unknown"),
        (event(tractor, "defect_resolved", defect_id=str(reading)), "defect_unknown"),
    ):
        [r] = await push(client, staff["access_token"], ("machine_events", uuid7(), bad))
        assert (r["status"], r["reason"]) == ("rejected", reason), (bad, r)

    done = event(tractor, "maintenance_done", maintenance_item_id=item, hours=1250)
    fixed = event(tractor, "defect_resolved", defect_id=str(defect), text="Schlauch neu")
    [r1, r2] = await push(
        client,
        staff["access_token"],
        ("machine_events", uuid7(), done),
        ("machine_events", fixed_id := uuid7(), fixed),
    )
    assert (r1["status"], r2["status"]) == ("accepted", "accepted"), (r1, r2)
    [r] = await push(client, staff["access_token"], ("machine_events", uuid7(), fixed))
    assert (r["status"], r["reason"]) == ("rejected", "defect_already_resolved")

    # Resolved by mistake: the reversal opens the defect again (rule 2).
    undo = {**fixed, "is_reversal": True, "corrects_id": str(fixed_id)}
    [r] = await push(client, staff["access_token"], ("machine_events", uuid7(), undo))
    assert r["status"] == "accepted", r
    [r] = await push(client, staff["access_token"], ("machine_events", uuid7(), fixed))
    assert r["status"] == "accepted", r

    # Machine state is no personal data: seasonal workers see all of it.
    pulled = await pull_all(client, seasonal["access_token"])
    kinds = sorted(
        r["data"]["kind"]
        for r in pulled
        if r["table"] == "machine_events" and r["data"]["machine_id"] in (tractor, other)
    )
    assert kinds == sorted(
        ["hour_meter_reading", "defect", "maintenance_done"] + ["defect_resolved"] * 3
    )
    listed = (await client.get("/api/v1/machine-events", headers=admin.headers)).json()
    [read] = [e for e in listed if e["id"] == str(reading)]
    assert read["hours"] == "1234.5"


async def test_defect_photos_are_stored_like_alert_photos(
    client: AsyncClient, admin: AdminLogin, staff: dict[str, Any], seasonal: dict[str, Any]
) -> None:
    tractor = await machine(client, admin)
    defect = uuid7()
    reading = uuid7()
    [r1, r2] = await push(
        client,
        seasonal["access_token"],
        ("machine_events", defect, event(tractor, "defect", text="Reifen platt")),
        ("machine_events", reading, event(tractor, "hour_meter_reading", hours=1300)),
    )
    assert (r1["status"], r2["status"]) == ("accepted", "accepted")
    meta = {
        "machine_event_id": str(defect),
        "sha256": hashlib.sha256(JPEG).hexdigest(),
        "content_type": "image/jpeg",
        "size_bytes": len(JPEG),
        "width": 1600,
        "height": 1200,
    }
    [r] = await push(client, staff["access_token"], ("machine_event_photos", uuid7(), meta))
    assert (r["status"], r["reason"]) == ("rejected", "forbidden")
    on_reading = {**meta, "machine_event_id": str(reading)}
    [r] = await push(
        client, seasonal["access_token"], ("machine_event_photos", uuid7(), on_reading)
    )
    assert (r["status"], r["reason"]) == ("rejected", "defect_unknown")
    photo = uuid7()
    [r] = await push(client, seasonal["access_token"], ("machine_event_photos", photo, meta))
    assert r["status"] == "accepted", r

    url = f"/api/v1/machine-event-photos/{photo}/content"
    assert (await client.get(url, headers=bearer(staff))).json()["code"] == "photo_missing"
    upload = {**bearer(seasonal), "Content-Type": "image/jpeg"}
    assert (await client.put(url, content=JPEG, headers=bearer(staff))).status_code == 403
    assert (await client.put(url, content=JPEG, headers=upload)).status_code == 204
    got = await client.get(url, headers=bearer(staff))
    assert got.content == JPEG
    listed = (await client.get("/api/v1/machine-events", headers=admin.headers)).json()
    [row] = [e for e in listed if e["id"] == str(defect)]
    assert [p["id"] for p in row["photos"]] == [str(photo)]
