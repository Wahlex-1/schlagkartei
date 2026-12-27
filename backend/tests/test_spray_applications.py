"""Spray applications, the record of §8 (docs/SPEC.md §3 Phase 1, §8, ADR-028)."""

import uuid
from typing import Any

import pytest
from httpx import AsyncClient
from sqlalchemy import text
from sqlalchemy.exc import DBAPIError
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker

from app.ids import uuid7
from app.models import Machine, MachineKind, UserRole
from tests.conftest import AdminLogin, enrolled_device
from tests.test_spray_plans import listed_plan, stored_plan
from tests.test_spray_plans import refs as refs  # fixture
from tests.test_sync import pull_all, push

STARTED = "2026-06-02T07:30:00+02:00"


@pytest.fixture
async def staff(
    client: AsyncClient, admin: AdminLogin, sessionmaker: async_sessionmaker[AsyncSession]
) -> dict[str, Any]:
    return await enrolled_device(client, admin, sessionmaker, role=UserRole.staff)


def application(
    refs: dict[str, Any], applicator: str, plots: list[int] | None = None, **extra: Any
) -> dict[str, Any]:
    chosen = [refs["plots"][i] for i in (plots if plots is not None else [0, 1])]
    return {
        "applicator_user_id": applicator,
        "started_at": STARTED,
        "ended_at": "2026-06-02T09:00:00+02:00",
        "bbch_stage": "61",
        "water_l_per_ha": 400,
        "target": "Oidium",
        "plots": [
            {
                "id": str(uuid7()),
                "plot_id": p["id"],
                "treated_area_m2": 2500.5,
                "crop_eppo_code": "VITVI",
            }
            for p in chosen
        ],
        "items": [
            {
                "id": str(uuid7()),
                "product_id": refs["products"][0]["id"],
                "dose_per_ha": 3.2,
                "total_quantity": 1.6,
            },
        ],
        **extra,
    }


def mirror(original: dict[str, Any], original_id: uuid.UUID) -> dict[str, Any]:
    return {
        **original,
        "is_reversal": True,
        "corrects_id": str(original_id),
        "plots": [{**p, "id": str(uuid7())} for p in original["plots"]],
        "items": [{**i, "id": str(uuid7())} for i in original["items"]],
    }


async def record(
    client: AsyncClient, token: str, payload: dict[str, Any], row_id: uuid.UUID | None = None
) -> tuple[uuid.UUID, str, str | None]:
    row_id = row_id or uuid7()
    [result] = await push(client, token, ("spray_applications", row_id, payload))
    return row_id, result["status"], result["reason"]


async def plan_status(client: AsyncClient, admin: AdminLogin, plan_id: str) -> str:
    return str((await listed_plan(client, admin, plan_id))["status"])


async def test_staff_record_their_application_and_pull_it_with_plots_and_items(
    client: AsyncClient, admin: AdminLogin, refs: dict[str, Any], staff: dict[str, Any]
) -> None:
    payload = application(refs, staff["user"]["id"])

    row_id, status, reason = await record(client, staff["access_token"], payload)

    assert (status, reason) == ("accepted", None)
    rows = await pull_all(client, staff["access_token"])
    app = next(c for c in rows if c["id"] == str(row_id))
    assert app["data"]["bbch_stage"] == "61"
    assert app["data"]["started_at"] == "2026-06-02T05:30:00+00:00"
    plots = [
        c
        for c in rows
        if c["table"] == "spray_application_plots" and c["data"]["application_id"] == str(row_id)
    ]
    assert {p["id"] for p in plots} == {p["id"] for p in payload["plots"]}
    item = next(
        c
        for c in rows
        if c["table"] == "spray_application_items" and c["data"]["application_id"] == str(row_id)
    )
    assert item["data"]["product_name"] == refs["products"][0]["name"]
    assert item["data"]["total_quantity"] == 1.6
    # The same push again is a duplicate, a changed one a conflict (rule 3).
    assert (await record(client, staff["access_token"], payload, row_id))[1] == "duplicate"
    changed = {**payload, "bbch_stage": "65"}
    assert (await record(client, staff["access_token"], changed, row_id))[1] == "conflict"


async def test_only_admin_records_for_someone_else(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    staff: dict[str, Any],
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    other = await enrolled_device(client, admin, sessionmaker, role=UserRole.staff)
    seasonal = await enrolled_device(client, admin, sessionmaker, role=UserRole.seasonal)

    assert (await record(client, staff["access_token"], application(refs, other["user"]["id"])))[
        1:
    ] == ("rejected", "applicator_forbidden")
    assert (await record(client, admin.access_token, application(refs, staff["user"]["id"])))[
        1
    ] == "accepted"
    assert (await record(client, admin.access_token, application(refs, seasonal["user"]["id"])))[
        1:
    ] == ("rejected", "applicator_unknown")
    assert (
        await record(client, seasonal["access_token"], application(refs, seasonal["user"]["id"]))
    )[1:] == ("rejected", "forbidden")
    seasonal_rows = await pull_all(client, seasonal["access_token"])
    assert not [c for c in seasonal_rows if c["table"].startswith("spray_application")]


@pytest.mark.parametrize(
    ("change", "field"),
    [
        ({"bbch_stage": None}, "bbch_stage"),
        ({"bbch_stage": "6"}, "bbch_stage"),
        ({"started_at": None}, "started_at"),
        ({"plots": []}, "plots"),
        ({"items": []}, "items"),
        ({"ended_at": "2026-06-02T07:00:00+02:00"}, "payload"),
    ],
)
async def test_mandatory_record_fields_are_enforced(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    change: dict[str, Any],
    field: str,
) -> None:
    payload = {**application(refs, str(admin.user_id)), **change}

    _, status, reason = await record(client, admin.access_token, payload)

    assert status == "rejected"
    assert reason is not None
    assert reason.startswith("invalid_payload")
    assert field in reason


async def test_plan_is_done_once_all_plots_are_recorded_and_reopens_on_reversal(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    staff: dict[str, Any],
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    """Older apps still record for a plan (ADR-124)."""
    plan = await stored_plan(sessionmaker, refs)
    me = staff["user"]["id"]
    first = application(refs, me, plots=[0], plan_id=plan["id"])

    first_id, status, _ = await record(client, staff["access_token"], first)
    assert status == "accepted"
    assert await plan_status(client, admin, plan["id"]) == "draft"
    second = application(refs, me, plots=[1], plan_id=plan["id"])
    assert (await record(client, staff["access_token"], second))[1] == "accepted"
    assert await plan_status(client, admin, plan["id"]) == "done"

    assert (await record(client, staff["access_token"], mirror(first, first_id)))[1] == "accepted"
    assert await plan_status(client, admin, plan["id"]) == "released"
    assert (await record(client, staff["access_token"], mirror(first, first_id)))[1:] == (
        "rejected",
        "already_reversed",
    )


async def test_reversal_must_mirror_the_original(
    client: AsyncClient, admin: AdminLogin, refs: dict[str, Any]
) -> None:
    original = application(refs, str(admin.user_id))
    row_id, _, _ = await record(client, admin.access_token, original)
    reversal = mirror(original, row_id)
    reversal["items"][0]["total_quantity"] = 1.5

    assert (await record(client, admin.access_token, reversal))[1:] == (
        "rejected",
        "reversal_mismatch",
    )


async def test_staff_book_the_consumption_of_their_own_application_only(
    client: AsyncClient, admin: AdminLogin, refs: dict[str, Any], staff: dict[str, Any]
) -> None:
    app_id, _, _ = await record(
        client, staff["access_token"], application(refs, staff["user"]["id"])
    )
    product = refs["products"][0]["id"]

    def consumption(**extra: Any) -> dict[str, Any]:
        return {
            "product_id": product,
            "kind": "consumption",
            "quantity": -1.6,
            "ts": STARTED,
            "spray_application_id": str(app_id),
            **extra,
        }

    results = await push(
        client,
        staff["access_token"],
        ("stock_movements", uuid7(), consumption()),
        ("stock_movements", uuid7(), consumption(product_id=refs["products"][1]["id"])),
        ("stock_movements", uuid7(), consumption(spray_application_id=None)),
        ("stock_movements", uuid7(), consumption(kind="disposal")),
    )

    assert [(r["status"], r["reason"]) for r in results] == [
        ("accepted", None),
        ("rejected", "application_mismatch"),
        ("rejected", "forbidden"),
        ("rejected", "application_mismatch"),
    ]


async def test_application_and_consumption_in_one_push_and_reversed_together(
    client: AsyncClient, admin: AdminLogin, refs: dict[str, Any], staff: dict[str, Any]
) -> None:
    """As the app sends them: application first, then its bookings (ADR-028)."""
    token = staff["access_token"]
    product = refs["products"][0]["id"]
    original = application(refs, staff["user"]["id"])
    app_id, use_id = uuid7(), uuid7()
    use = {
        "product_id": product,
        "kind": "consumption",
        "quantity": -1.6,
        "ts": STARTED,
        "spray_application_id": str(app_id),
    }
    results = await push(
        client, token, ("spray_applications", app_id, original), ("stock_movements", use_id, use)
    )
    assert [r["status"] for r in results] == ["accepted", "accepted"]

    reversal_id = uuid7()
    results = await push(
        client,
        token,
        ("spray_applications", reversal_id, mirror(original, app_id)),
        (
            "stock_movements",
            uuid7(),
            {
                **use,
                "quantity": 1.6,
                "is_reversal": True,
                "corrects_id": str(use_id),
                "spray_application_id": str(reversal_id),
            },
        ),
    )
    assert [r["status"] for r in results] == ["accepted", "accepted"]
    stock = (await client.get("/api/v1/admin/stock", headers=admin.headers)).json()
    assert {s["product_id"]: s["quantity"] for s in stock}.get(product, 0) == 0


async def test_application_rows_cannot_be_changed_in_database(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    await record(client, admin.access_token, application(refs, str(admin.user_id)))

    async with sessionmaker() as session:
        for table in ("spray_applications", "spray_application_plots", "spray_application_items"):
            with pytest.raises(DBAPIError, match="append-only"):
                await session.execute(text(f"DELETE FROM {table}"))  # noqa: S608
            await session.rollback()


async def test_web_lists_applications_and_applicators(
    client: AsyncClient, admin: AdminLogin, refs: dict[str, Any], staff: dict[str, Any]
) -> None:
    row_id, _, _ = await record(
        client, staff["access_token"], application(refs, staff["user"]["id"])
    )

    listed = (await client.get("/api/v1/admin/spray-applications", headers=admin.headers)).json()
    app = next(a for a in listed if a["id"] == str(row_id))
    assert len(app["plots"]) == 2
    assert app["items"][0]["registration_number"] == refs["products"][0]["registration_number"]
    people = (await client.get("/api/v1/admin/applicators", headers=admin.headers)).json()
    assert staff["user"]["id"] in [p["id"] for p in people]


async def test_machine_and_implement_are_voluntary_and_must_exist(
    client: AsyncClient,
    admin: AdminLogin,
    refs: dict[str, Any],
    staff: dict[str, Any],
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    """ADR-120: kept with the record, listed for the web, left out by older apps."""
    async with sessionmaker() as session, session.begin():
        tractor = Machine(name=f"Schlepper {uuid7()}", kind=MachineKind.tractor)
        sprayer = Machine(name=f"Sprühgerät {uuid7()}", kind=MachineKind.sprayer)
        session.add_all([tractor, sprayer])
    token, user = staff["access_token"], staff["user"]["id"]
    machines = {"machine_id": str(tractor.id), "implement_id": str(sprayer.id)}

    payload = application(refs, user, plots=[0], **machines)
    row_id, status, reason = await record(client, token, payload)
    assert (status, reason) == ("accepted", None)
    assert (await record(client, token, payload, row_id))[1] == "duplicate"
    # An application without them stays possible, also from older apps.
    plain_id, status, _ = await record(client, token, application(refs, user, plots=[1]))
    assert status == "accepted"
    unknown = application(refs, user, plots=[1], machine_id=str(uuid7()))
    assert (await record(client, token, unknown))[1:] == ("rejected", "machine_unknown")

    pulled = {c["id"]: c["data"] for c in await pull_all(client, token)}
    assert machines.items() <= pulled[str(row_id)].items()
    assert pulled[str(plain_id)]["machine_id"] is None
    listed = (await client.get("/api/v1/admin/spray-applications", headers=admin.headers)).json()
    assert machines.items() <= next(a for a in listed if a["id"] == str(row_id)).items()

    # An older app reverses without knowing the fields.
    without = {k: v for k, v in mirror(payload, row_id).items() if k not in machines}
    assert (await record(client, token, without))[1:] == ("accepted", None)
