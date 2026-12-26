"""Voluntary data donation for research (ADR-058)."""

import csv
import io
import json
import uuid
import zipfile
from collections import Counter
from collections.abc import AsyncIterator
from datetime import UTC, datetime, time, timedelta
from pathlib import Path
from typing import Any

import pytest
from fastapi import FastAPI
from httpx import ASGITransport, AsyncClient
from sqlalchemy import delete
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker

from app.farm import Modules, store_modules
from app.models import FarmSetting, PlotSeason, ResearchExport, ResearchParticipation
from app.research import schedule
from app.research.client import InboxClient
from app.research.dataset import CONSENT_VERSION, build_dataset
from app.research.service import load, run_due
from app.research_inbox.collect import collect
from app.research_inbox.main import InboxSettings
from app.research_inbox.main import create_app as create_inbox
from tests.conftest import AdminLogin
from tests.test_reports import add_machine, people  # noqa: F401
from tests.test_spray_plans import refs as refs  # fixture
from tests.test_work_sessions import entry, mirror, record, work_types  # noqa: F401


@pytest.fixture(autouse=True)
async def research_module_on(sessionmaker: async_sessionmaker[AsyncSession]) -> AsyncIterator[None]:
    """The research module is off on a new installation (ADR-093)."""
    async with sessionmaker() as session:
        await store_modules(session, Modules(research=True))
        await session.commit()
    yield
    async with sessionmaker() as session:
        await session.execute(delete(FarmSetting).where(FarmSetting.key == "modules"))
        await session.commit()


RESEARCH = "/api/v1/admin/research"
# A quarter far ahead, so the shared test database has no other work in it.
SPRING = ("2033-05-04T07:00:00+02:00", "2033-05-04T09:30:00+02:00")
AFTER = datetime(2033, 7, 20, 12, tzinfo=UTC)


# --- schedule --------------------------------------------------------------------


def test_farms_send_spread_over_six_weeks_and_at_night() -> None:
    ids = [uuid.UUID(int=i * 7919 + 17) for i in range(2000)]
    offsets = [schedule.slot_offset(i) for i in ids]

    days = Counter(day for day, _ in offsets)
    assert set(days) == set(range(schedule.SPREAD_DAYS))
    assert max(days.values()) < 3 * len(ids) / schedule.SPREAD_DAYS
    assert all(time(1) <= clock < time(5) for _, clock in offsets)
    assert schedule.slot_offset(ids[0]) == offsets[0]  # fixed per farm


def test_due_from_the_slot_and_again_the_next_day_after_a_failure() -> None:
    farm = uuid.UUID(int=42)
    slot = schedule.slot(farm, (2033, 3))
    assert slot.date() >= schedule.first_day((2033, 3))

    assert not schedule.is_due(farm, slot - timedelta(minutes=1), None)
    assert schedule.is_due(farm, slot + timedelta(minutes=1), None)
    # Tried (and failed) at the slot: not again the same day, but the next night.
    assert not schedule.is_due(farm, slot + timedelta(hours=5), slot)
    assert not schedule.is_due(farm, slot + timedelta(days=1, minutes=-1), slot)
    assert schedule.is_due(farm, slot + timedelta(days=1, minutes=1), slot)
    assert schedule.next_send(farm, slot - timedelta(days=1)) == slot


def test_quarters() -> None:
    assert schedule.quarters_between((2032, 4), (2033, 2)) == [(2032, 4), (2033, 1), (2033, 2)]
    assert schedule.quarters_between((2033, 2), (2033, 1)) == []
    assert schedule.label(schedule.previous_quarter((2033, 1))) == "2032-Q4"


# --- inbox -----------------------------------------------------------------------


@pytest.fixture
def inbox_dir(tmp_path: Path) -> Path:
    return tmp_path / "inbox"


@pytest.fixture
def inbox_app(inbox_dir: Path) -> FastAPI:
    return create_inbox(
        InboxSettings(
            inbox_dir=str(inbox_dir),
            researcher="Forscherin Test",
            purpose="Benchmarking",
            max_future_years=100,
        )
    )


@pytest.fixture
async def research_app(app: FastAPI, inbox_app: FastAPI) -> FastAPI:
    app.state.research_transport = ASGITransport(app=inbox_app)
    async with app.state.sessionmaker() as session:
        await session.execute(delete(ResearchExport))
        await session.execute(delete(ResearchParticipation))
        await session.commit()
    return app


def _zip_text(path: Path) -> dict[str, str]:
    with zipfile.ZipFile(path) as archive:
        return {n: archive.read(n).decode() for n in archive.namelist()}


async def test_inbox_accepts_only_its_farm_and_proper_datasets(inbox_app: FastAPI) -> None:
    farm, secret = uuid.uuid4(), "s" * 40
    async with AsyncClient(transport=ASGITransport(app=inbox_app), base_url="http://i") as c:
        assert (await c.get("/v1/info")).json()["researcher"] == "Forscherin Test"
        body = {"participant_id": str(farm), "secret": secret}
        assert (await c.post("/v1/participants", json=body)).status_code == 201
        assert (await c.post("/v1/participants", json=body)).status_code == 200
        other = {"participant_id": str(farm), "secret": "x" * 40}
        assert (await c.post("/v1/participants", json=other)).status_code == 409

        url = f"/v1/participants/{farm}/datasets/2033-Q2"
        good = io.BytesIO()
        with zipfile.ZipFile(good, "w") as archive:
            archive.writestr("meta.json", "{}")
        evil = io.BytesIO()
        with zipfile.ZipFile(evil, "w") as archive:
            archive.writestr("meta.json", "{}")
            archive.writestr("names.csv", "x")

        def auth(s: str) -> dict[str, str]:
            return {"Authorization": f"Bearer {s}"}

        assert (
            await c.put(url, content=good.getvalue(), headers=auth("x" * 40))
        ).status_code == 403
        assert (await c.put(url, content=b"no zip", headers=auth(secret))).status_code == 422
        assert (await c.put(url, content=evil.getvalue(), headers=auth(secret))).status_code == 422
        bad_quarter = f"/v1/participants/{farm}/datasets/..%2Fx"
        assert (
            await c.put(bad_quarter, content=good.getvalue(), headers=auth(secret))
        ).status_code in (404, 422)
        assert (await c.put(url, content=good.getvalue(), headers=auth(secret))).status_code == 204
        assert (
            await c.delete(f"/v1/participants/{farm}", headers=auth("x" * 40))
        ).status_code == 403
        assert (await c.delete(f"/v1/participants/{farm}", headers=auth(secret))).status_code == 204
        assert (await c.delete(f"/v1/participants/{farm}", headers=auth(secret))).status_code == 404


# --- farm side -------------------------------------------------------------------


async def test_join_send_pseudonymised_and_withdraw(
    client: AsyncClient,
    admin: AdminLogin,
    research_app: FastAPI,
    inbox_dir: Path,
    refs: dict[str, Any],
    work_types: dict[str, str],  # noqa: F811
    people: dict[str, dict[str, Any]],  # noqa: F811
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    before = (await client.get(RESEARCH, headers=admin.headers)).json()
    assert before["available"] is True
    assert before["status"] is None
    assert before["researcher"]["researcher"] == "Forscherin Test"

    outdated = await client.put(
        RESEARCH, json={"join": True, "consent_version": "alt"}, headers=admin.headers
    )
    assert outdated.status_code == 409
    joined = await client.put(
        RESEARCH, json={"join": True, "consent_version": CONSENT_VERSION}, headers=admin.headers
    )
    assert joined.status_code == 200, joined.text
    assert joined.json()["status"] == "joined"
    assert joined.json()["next_send"] is not None
    farm = joined.json()["participant_id"]

    staff, seasonal = (people[r] for r in ("staff", "seasonal"))
    crew = [staff["user"]["id"], seasonal["user"]["id"]]
    tractor = await add_machine(client, admin, name="Geheimschlepper 4711", kind="tractor")
    plots = [p["id"] for p in refs["plots"]]
    work = entry(
        work_types["pruning"], crew, [(plots[0], SPRING)],
        machine_id=tractor, note="Notiz über Nachbar Müller", helpers=2,
    )  # fmt: skip
    assert (await record(client, staff["access_token"], work))[1] == "accepted"
    wrong = entry(work_types["pruning"], crew, [(plots[1], SPRING)])
    wrong_id, _, _ = await record(client, staff["access_token"], wrong)
    assert (await record(client, staff["access_token"], mirror(wrong, wrong_id)))[1] == "accepted"

    inbox = InboxClient("http://inbox", research_app.state.research_transport)
    async with sessionmaker() as session:
        result = await run_due(session, inbox, AFTER, force=True)
    assert result.error is None
    assert "2033-Q2" in result.sent

    files = _zip_text(inbox_dir / "participants" / farm / "2033-Q2.zip")
    everything = "\n".join(files.values())
    secrets_on_the_farm = [
        "Kirchberg", "Sonnenhang", "Testdorf", "Geheimschlepper", "Notiz", "Müller",
        staff["user"]["display_name"], seasonal["user"]["display_name"],
        staff["user"]["id"], plots[0], tractor, "POLYGON", "coordinates",
    ]  # fmt: skip
    assert [s for s in secrets_on_the_farm if s in everything] == []

    rows = [r for r in csv.DictReader(io.StringIO(files["work.csv"])) if r["date"] == "2033-05-04"]
    # The reversed entry is left out; one row per person.
    assert sorted(r["role"] for r in rows) == ["seasonal", "staff"]
    assert {r["machine_kind"] for r in rows} == {"tractor"}
    assert {(r["crew_size"], r["helpers"], r["field_time_s"]) for r in rows} == {("2", "2", "9000")}
    assert len({r["session"] for r in rows}) == 1
    meta = json.loads(files["meta.json"])
    assert meta["participant"] == farm
    assert meta["consent_version"] == CONSENT_VERSION
    plot_names = {r["plot"] for r in csv.DictReader(io.StringIO(files["plots.csv"]))}
    assert rows[0]["plot"] in plot_names

    # Pseudonyms stay the same in every dataset of the farm.
    async with sessionmaker() as session:
        row = await load(session)
        assert row is not None
        assert row.pseudonym_key is not None
        again = await build_dataset(session, uuid.UUID(farm), row.pseudonym_key, (2033, 2))
        assert again.files["work.csv"].decode() == files["work.csv"]
        # Nothing left to send for this farm.
        assert (await run_due(session, inbox, AFTER, force=True)).sent == []

    preview = await client.get(f"{RESEARCH}/preview", headers=admin.headers)
    assert preview.status_code == 200
    assert set(preview.json()["samples"]) == {
        "plots.csv", "plot_crops.csv", "plot_seasons.csv", "work.csv",
    }  # fmt: skip

    status = (await client.get(RESEARCH, headers=admin.headers)).json()
    assert "2033-Q2" in [e["quarter"] for e in status["exports"]]

    counts = collect(inbox_dir, inbox_dir.parent / "auswertung")
    assert counts["farms.csv"] == 1
    assert counts["work.csv"] >= 2

    # Withdrawing deletes everything in the inbox right away.
    withdrawn = await client.put(
        RESEARCH, json={"join": False, "consent_version": CONSENT_VERSION}, headers=admin.headers
    )
    assert withdrawn.json()["status"] == "withdrawn"
    assert not (inbox_dir / "participants" / farm).exists()
    assert farm in (inbox_dir / "deletions.log").read_text()
    after = (await client.get(RESEARCH, headers=admin.headers)).json()
    assert (after["delete_pending"], after["participant_id"], after["next_send"]) == (
        False,
        None,
        None,
    )
    async with sessionmaker() as session:
        assert (await run_due(session, inbox, AFTER, force=True)).sent == []


async def test_declining_once_sends_nothing(
    client: AsyncClient, admin: AdminLogin, research_app: FastAPI, inbox_dir: Path,
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:  # fmt: skip
    declined = await client.put(
        RESEARCH, json={"join": False, "consent_version": CONSENT_VERSION}, headers=admin.headers
    )
    assert declined.json()["status"] == "declined"
    inbox = InboxClient("http://inbox", research_app.state.research_transport)
    async with sessionmaker() as session:
        assert (await run_due(session, inbox, AFTER, force=True)).sent == []
    assert not (inbox_dir / "participants").exists() or not any(
        (inbox_dir / "participants").iterdir()
    )


async def test_research_is_for_admin_only(
    client: AsyncClient,
    people: dict[str, dict[str, Any]],  # noqa: F811
) -> None:
    token = people["staff"]["access_token"]
    response = await client.get(RESEARCH, headers={"Authorization": f"Bearer {token}"})
    assert response.status_code == 403


async def test_plot_values_per_wine_year_as_keys_and_soil_only_with_the_new_consent(
    refs: dict[str, Any], sessionmaker: async_sessionmaker[AsyncSession]
) -> None:
    """ADR-099: own wording leaves only as "own", notes never; farms that agreed to
    the text before 2026-12-14 send the training only."""
    plots = [uuid.UUID(p["id"]) for p in refs["plots"]]
    async with sessionmaker() as session:
        session.add_all([
            PlotSeason(plot_id=plots[0], season=2047, training="half_bow", training_canes=2,
                       soil="alternate_green", notes="Nachbar Huber mäht mit"),
            PlotSeason(plot_id=plots[0], season=2048, training="Pendelbogen bei Huber",
                       soil="Gasse 3 bei Huber offen"),
            PlotSeason(plot_id=plots[0], season=2049, catch_crop="keine"),
            PlotSeason(plot_id=plots[0], season=2050, catch_crop="Senf vom Huber"),
        ])  # fmt: skip
        await session.commit()

        def rows(dataset: Any, *seasons: str) -> list[dict[str, str]]:
            seasons = seasons or ("2047", "2048")
            text = dataset.files["plot_seasons.csv"].decode()
            assert "Huber" not in text
            assert "Huber" not in dataset.files["plots.csv"].decode()
            return [r for r in csv.DictReader(io.StringIO(text)) if r["season"] in seasons]

        key = "k" * 32
        now = await build_dataset(session, uuid.uuid4(), key, (2032, 2))
        assert [(r["training"], r["training_canes"], r["soil"]) for r in rows(now)] == [
            ("half_bow", "2", "alternate_green"), ("own", "", "own"),
        ]  # fmt: skip
        assert [r["catch_crop"] for r in rows(now, "2049", "2050")] == ["keine", "own"]
        plots_csv = list(csv.DictReader(io.StringIO(now.files["plots.csv"].decode())))
        assert "own" in {p["training_system"] for p in plots_csv}

        before = await build_dataset(session, uuid.uuid4(), key, (2032, 2),
                                     consent_version="2026-12-12")  # fmt: skip
        assert [(r["training"], r["soil"]) for r in rows(before)] == [
            ("half_bow", ""), ("own", ""),
        ]  # fmt: skip
