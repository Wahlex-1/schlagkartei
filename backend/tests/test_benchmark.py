"""AKh/ha compared with other farms, the thesis and KTBL (ADR-059)."""

import csv
import io
import uuid
import zipfile
from datetime import UTC, datetime
from pathlib import Path
from typing import Any

from fastapi import FastAPI
from httpx import AsyncClient
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker

from app.models import PlotSeason
from app.research.benchmark import _cache as benchmark_cache
from app.research.client import InboxClient
from app.research.dataset import CONSENT_VERSION, WORK_COLUMNS
from app.research.service import run_due
from app.research_inbox.benchmark import benchmarks, farm_values
from tests.conftest import AdminLogin
from tests.test_reports import people  # noqa: F401
from tests.test_research import (  # noqa: F401
    inbox_app,
    inbox_dir,
    research_app,
    research_module_on,
)
from tests.test_spray_plans import refs as refs  # fixture
from tests.test_work_sessions import entry, record, work_types  # noqa: F401

BENCHMARK = "/api/v1/admin/benchmark"


def work_row(**values: Any) -> dict[str, Any]:
    row: dict[str, Any] = dict.fromkeys(WORK_COLUMNS, "")
    row |= {"work_type_key": "pruning", "counts_area": "true", "source": "manual",
            "helpers": "0", "transit_time_s": "0", "date": "2034-02-10"}  # fmt: skip
    return row | values


def write_farm(
    participants: Path,
    rows: list[dict[str, Any]],
    plot_m2: int = 10_000,
    training: str | None = None,
) -> Path:
    folder = participants / str(uuid.uuid4())
    folder.mkdir(parents=True)
    out = io.StringIO()
    writer = csv.DictWriter(out, fieldnames=WORK_COLUMNS, lineterminator="\n")
    writer.writeheader()
    writer.writerows(rows)
    with zipfile.ZipFile(folder / "2034-Q1.zip", "w") as archive:
        archive.writestr("meta.json", "{}")
        archive.writestr("work.csv", out.getvalue())
        archive.writestr("plots.csv", f"plot,area_m2\nP1,{plot_m2}\nP2,{plot_m2}\n")
        if training:
            archive.writestr("plot_seasons.csv", f"plot,season,training\nP1,2034,{training}\n")
    return folder


def pruning(
    participants: Path, hours_per_ha: float, *, approved: bool = True, training: str | None = None
) -> Path:
    """One farm that pruned 1 ha with two people."""
    seconds = int(hours_per_ha / 2 * 3600)
    folder = write_farm(participants, [
        work_row(session="s1", plot="P1", field_time_s=seconds, worked_area_m2=10_000),
        work_row(session="s1", plot="P1", field_time_s=seconds, worked_area_m2=10_000),
    ], training=training)  # fmt: skip
    if approved:
        (folder / "approved").write_text("x")
    return folder


def test_a_farm_value_counts_helpers_and_each_pass_once(tmp_path: Path) -> None:
    folder = write_farm(tmp_path, [
        # Two people and one helper, 2 h each on 1 ha.
        work_row(session="a", plot="P1", field_time_s=7200, worked_area_m2=10_000, helpers=1),
        work_row(session="a", plot="P1", field_time_s=7200, worked_area_m2=10_000, helpers=1),
        # A second crew the same day on the same plot: hours count, area does not.
        work_row(session="b", plot="P1", field_time_s=3600, worked_area_m2=10_000),
        # Ticked off without times and November (next season) are apart.
        work_row(session="c", plot="P2", field_time_s=0, worked_area_m2=10_000, source="check"),
        work_row(session="d", plot="P2", field_time_s=3600, worked_area_m2=10_000,
                 date="2034-11-03"),
    ])  # fmt: skip

    values = farm_values(list(folder.glob("*.zip")))

    assert values[(2034, "pruning", "")] == 7.0  # (3 * 2 h + 1 h) / 1 ha
    assert values[(2035, "pruning", "")] == 1.0


def test_only_the_median_of_five_approved_farms_leaves_the_inbox(tmp_path: Path) -> None:
    for value in (10, 20, 30, 40):
        pruning(tmp_path, value)
    # Made-up farms the researcher has not approved do not count.
    unchecked = pruning(tmp_path, 1000, approved=False)
    assert benchmarks(tmp_path) == {}

    (unchecked / "approved").write_text("x")
    result = benchmarks(tmp_path)["2034"]["pruning"]
    assert result == {"farms": 5, "median": 30.0, "p25": 20.0, "p75": 40.0, "by_training": {}}


def test_values_per_training_only_with_five_farms_each(tmp_path: Path) -> None:
    # Five farms with minimal pruning, four with a bow (flat and half together), one
    # with its own wording that counts only for all farms.
    for value in (5, 6, 7, 8, 9):
        pruning(tmp_path, value, training="minimal")
    for value, training in ((30, "flat_bow"), (40, "half_bow"), (50, "flat_bow"), (60, "half_bow")):
        pruning(tmp_path, value, training=training)
    pruning(tmp_path, 20, training="own")

    result = benchmarks(tmp_path)["2034"]["pruning"]

    assert result["farms"] == 10
    assert result["by_training"] == {"minimal": {"farms": 5, "median": 7.0, "p25": 6.0, "p75": 8.0}}
    pruning(tmp_path, 70, training="half_bow")
    assert benchmarks(tmp_path)["2034"]["pruning"]["by_training"]["bow"]["farms"] == 5


async def test_own_value_next_to_others_thesis_and_ktbl(
    client: AsyncClient,
    admin: AdminLogin,
    research_app: FastAPI,  # noqa: F811
    inbox_dir: Path,  # noqa: F811
    refs: dict[str, Any],
    work_types: dict[str, str],  # noqa: F811
    people: dict[str, dict[str, Any]],  # noqa: F811
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    staff = people["staff"]
    crew = [staff["user"]["id"], people["seasonal"]["user"]["id"]]
    plots = [p["id"] for p in refs["plots"]]
    # Two people, 2.5 h each, on 0.25 ha per plot: 20 AKh/ha.
    may = ("2034-05-04T07:00:00+02:00", "2034-05-04T09:30:00+02:00")
    noon = ("2034-05-04T10:00:00+02:00", "2034-05-04T12:30:00+02:00")
    work = entry(work_types["pruning"], crew, [(plots[0], may), (plots[1], noon)])
    assert (await record(client, staff["access_token"], work))[1] == "accepted"
    # Both plots have two flat bows in the wine year 2034 (ADR-099).
    async with sessionmaker() as session:
        session.add_all([
            PlotSeason(plot_id=uuid.UUID(p), season=2034, training="flat_bow", training_canes=2)
            for p in plots[:2]
        ])  # fmt: skip
        await session.commit()

    before = (await client.get(BENCHMARK, params={"season": 2034}, headers=admin.headers)).json()
    row = next(r for r in before["rows"] if r["key"] == "pruning")
    assert row["own_akh_ha"] == 20.0
    assert row["own_area_ha"] == 0.5
    assert row["thesis"] == [13.38, 9.98]
    assert (row["ktbl_min"], row["ktbl_max"]) == (25.0, 40.0)
    assert row["others"] is None
    assert row["by_training"] == [{"training": "bow", "own_akh_ha": 20.0, "own_hours": 10.0,
                                   "own_area_ha": 0.5, "others": None}]  # fmt: skip
    assert before["joined"] is False
    # Every reference work type is listed, also without own data.
    assert {"plant_protection", "tucking"} <= {r["key"] for r in before["rows"]}

    await client.put(
        "/api/v1/admin/research",
        json={"join": True, "consent_version": CONSENT_VERSION},
        headers=admin.headers,
    )
    inbox = InboxClient("http://inbox", research_app.state.research_transport)
    async with sessionmaker() as session:
        sent = await run_due(session, inbox, datetime(2034, 7, 20, tzinfo=UTC), force=True)
    assert "2034-Q2" in sent.sent
    for value in (10, 30, 40, 50):
        pruning(inbox_dir / "participants", value, training="half_bow")

    waiting = (await client.get(BENCHMARK, params={"season": 2034}, headers=admin.headers)).json()
    assert (waiting["joined"], waiting["approved"]) == (True, False)
    assert all(r["others"] is None for r in waiting["rows"])

    # The researcher approves the farm; the farm server caches for an hour.
    farm = (await client.get("/api/v1/admin/research", headers=admin.headers)).json()
    (inbox_dir / "participants" / farm["participant_id"] / "approved").write_text("x")
    benchmark_cache.clear()
    after = (await client.get(BENCHMARK, params={"season": 2034}, headers=admin.headers)).json()
    assert after["approved"] is True
    assert after["others_reachable"] is True
    row = next(r for r in after["rows"] if r["key"] == "pruning")
    assert row["others"] == {"farms": 5, "median": 30.0, "p25": 20.0, "p75": 40.0}
    assert row["by_training"][0]["others"] == {"farms": 5, "median": 30.0, "p25": 20.0,
                                               "p75": 40.0}  # fmt: skip


async def test_benchmarks_only_for_farms_that_take_part(inbox_app: FastAPI) -> None:  # noqa: F811
    from httpx import ASGITransport

    async with AsyncClient(transport=ASGITransport(app=inbox_app), base_url="http://i") as c:
        response = await c.get(
            "/v1/benchmarks", params={"participant": str(uuid.uuid4())},
            headers={"Authorization": "Bearer " + "x" * 40},
        )  # fmt: skip
    assert response.status_code == 404


async def test_trunk_cleaning_and_rotary_tillage_are_fixed_work_types(
    client: AsyncClient,
    admin: AdminLogin,
    work_types: dict[str, str],  # noqa: F811
) -> None:
    assert {"trunk_cleaning", "rotary_tillage"} <= set(work_types)
    rows = (await client.get(BENCHMARK, params={"season": 2026}, headers=admin.headers)).json()
    trunk = next(r for r in rows["rows"] if r["key"] == "trunk_cleaning")
    assert trunk["name"]["de"] == "Stockputzen"
    assert trunk["thesis"] == [1.53, 1.73]
