"""The farm's own AKh/ha next to other farms, the thesis and KTBL (ADR-059)."""

import time
import uuid
from dataclasses import dataclass, field
from decimal import Decimal
from typing import Any

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models import ResearchStatus, WorkType
from app.reports.service import build_report, season_bounds
from app.research import service
from app.research.client import InboxClient, InboxError
from app.research.references import REFERENCES

CACHE_S = 3600
_cache: dict[uuid.UUID, tuple[float, dict[str, Any]]] = {}


@dataclass
class Own:
    hours: float = 0.0
    area_m2: float = 0.0

    @property
    def akh_per_ha(self) -> float | None:
        return self.hours / (self.area_m2 / 10_000) if self.area_m2 > 0 else None


@dataclass
class Benchmark:
    season: int
    joined: bool
    # Null while the farm does not take part or the inbox cannot be reached.
    others: dict[str, dict[str, Any]] | None
    min_farms: int | None
    # False until the researcher has approved the farm in the inbox.
    approved: bool = False
    own: dict[str, Own] = field(default_factory=dict)
    names: dict[str, dict[str, str]] = field(default_factory=dict)


async def own_values(
    session: AsyncSession, season: int
) -> tuple[dict[str, Own], dict[str, dict[str, str]]]:
    """Field time without travel per hectare and pass, per fixed work type."""
    first, last = season_bounds(season)
    report = await build_report(session, first, last, include_transit=False)
    types = {t.id: t for t in await session.scalars(select(WorkType))}
    own: dict[str, Own] = {}
    for line in report.labour:
        wt = types.get(line.work_type_id)
        if wt is None or wt.key is None or not wt.counts_area or line.worked_area_m2 <= 0:
            continue
        o = own.setdefault(wt.key, Own())
        o.hours += line.field_time_s / 3600
        o.area_m2 += float(line.worked_area_m2 or Decimal(0))
    names = {t.key: dict(t.name_l10n) for t in types.values() if t.key}
    return own, names


async def others(
    inbox: InboxClient | None, session: AsyncSession
) -> tuple[bool, dict[str, Any] | None]:
    row = await service.load(session)
    joined = row is not None and row.status == ResearchStatus.joined
    if (
        not joined
        or inbox is None
        or row is None
        or row.participant_id is None
        or row.secret is None
    ):
        return joined, None
    cached = _cache.get(row.participant_id)
    if cached and time.monotonic() - cached[0] < CACHE_S:
        return True, cached[1]
    try:
        data = await inbox.benchmarks(row.participant_id, row.secret)
    except (InboxError, ValueError):
        return True, None
    _cache[row.participant_id] = (time.monotonic(), data)
    return True, data


async def build_benchmark(
    session: AsyncSession, inbox: InboxClient | None, season: int
) -> Benchmark:
    own, names = await own_values(session, season)
    joined, data = await others(inbox, session)
    seasons = (data or {}).get("seasons", {})
    return Benchmark(
        season=season,
        joined=joined,
        others=seasons.get(str(season), {}) if data is not None else None,
        min_farms=(data or {}).get("min_farms"),
        approved=bool((data or {}).get("approved", False)),
        own=own,
        names={k: v for k, v in names.items() if k in own or k in REFERENCES},
    )
