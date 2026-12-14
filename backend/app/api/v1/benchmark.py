"""AKh/ha of the farm compared with other farms, the thesis and KTBL; admin (ADR-059)."""

from datetime import date
from typing import Any

from fastapi import APIRouter, Query, Request
from pydantic import BaseModel

from app.auth.deps import AdminDep, SessionDep, SettingsDep
from app.research import service
from app.research.benchmark import Own, build_benchmark
from app.research.references import REFERENCES

TRAINING_ORDER = ("bow", "cordon", "minimal", "reverse")

router = APIRouter(prefix="/admin/benchmark", tags=["benchmark"])


class OthersOut(BaseModel):
    farms: int
    median: float
    p25: float
    p75: float


class TrainingRow(BaseModel):
    # Training group: bow (flat and half bow), cordon, minimal, reverse (ADR-099).
    training: str
    own_akh_ha: float | None
    own_hours: float
    own_area_ha: float
    others: OthersOut | None


class BenchmarkRow(BaseModel):
    key: str
    name: dict[str, str]
    own_akh_ha: float | None
    own_hours: float
    own_area_ha: float
    others: OthersOut | None
    thesis: list[float | None]
    ktbl_min: float | None
    ktbl_max: float | None
    ktbl_note: str | None
    # Only the groups the farm itself has plots of in the wine year.
    by_training: list[TrainingRow]


class BenchmarkOut(BaseModel):
    season: int
    joined: bool
    # False while the farm takes part but the inbox cannot be reached.
    others_reachable: bool
    min_farms: int | None
    # The researcher has not approved the farm yet: no values of others.
    approved: bool
    rows: list[BenchmarkRow]


def _own(own: Own | None) -> dict[str, Any]:
    return {
        "own_akh_ha": round(own.akh_per_ha, 2) if own and own.akh_per_ha is not None else None,
        "own_hours": round(own.hours, 1) if own else 0.0,
        "own_area_ha": round(own.area_m2 / 10_000, 2) if own else 0.0,
    }


def _spread(values: dict[str, Any]) -> dict[str, Any]:
    return {k: values[k] for k in ("farms", "median", "p25", "p75")}


def _current_season() -> int:
    today = date.today()
    return today.year + 1 if today.month >= 11 else today.year


@router.get("")
async def get_benchmark(
    _: AdminDep,
    session: SessionDep,
    settings: SettingsDep,
    request: Request,
    season: int | None = Query(default=None, ge=2000, le=2100),
) -> BenchmarkOut:
    inbox = service.inbox_for(settings, request.app.state.research_transport)
    b = await build_benchmark(session, inbox, season or _current_season())
    keys = [k for k in REFERENCES if k in b.names] + sorted(k for k in b.own if k not in REFERENCES)
    rows = []
    for key in keys:
        own = b.own.get(key)
        ref = REFERENCES.get(key)
        other: dict[str, Any] | None = (b.others or {}).get(key)
        other_groups = (other or {}).get("by_training", {})
        groups = b.own_by_training.get(key, {})
        rows.append(
            BenchmarkRow(
                key=key,
                name=b.names.get(key, {"de": key}),
                **_own(own),
                others=OthersOut(**_spread(other)) if other else None,
                by_training=[
                    TrainingRow(
                        training=g,
                        **_own(groups[g]),
                        others=OthersOut(**_spread(other_groups[g])) if g in other_groups else None,
                    )
                    for g in TRAINING_ORDER
                    if g in groups
                ],
                thesis=list(ref.thesis) if ref else [],
                ktbl_min=ref.ktbl_min if ref else None,
                ktbl_max=ref.ktbl_max if ref else None,
                ktbl_note=ref.ktbl_note if ref else None,
            )
        )
    return BenchmarkOut(
        season=b.season,
        joined=b.joined,
        others_reachable=b.others is not None,
        min_farms=b.min_farms,
        approved=b.approved,
        rows=rows,
    )
