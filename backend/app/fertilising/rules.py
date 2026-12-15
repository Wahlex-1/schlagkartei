"""Deadlines and limits of the DüV and the Landesdüngeverordnung RLP (ADR-091).

Defaults are kept in code; the farm manager may override any value for one
harvest year. The evaluation always reads the values in force now, so a value
changed later applies to past years as well.
"""

from datetime import date
from typing import Any

from pydantic import BaseModel, ConfigDict, Field
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models import FarmSetting

RULES_KEY = "fertilising_rules"
MONTH_DAY = r"^(0[1-9]|1[0-2])-(0[1-9]|[12][0-9]|3[01])$"


class ClosedPeriod(BaseModel):
    """No N fertiliser from `start` to `end` (month-day, may run over New Year)."""

    model_config = ConfigDict(extra="forbid")

    start: str = Field(pattern=MONTH_DAY)
    end: str = Field(pattern=MONTH_DAY)


class Rules(BaseModel):
    model_config = ConfigDict(extra="forbid")

    # Highest N-Obergrenze for vineyards (N-Weinbau sheet).
    vine_n_cap: float = Field(default=80, ge=0, le=500)
    # In nitrate areas the need must be determined by this day of the harvest year.
    need_deadline_red: str = Field(default="03-31", pattern=MONTH_DAY)
    # Days after an application to record it.
    record_days: int = Field(default=2, ge=0, le=365)
    # Day of the following year by which the year's totals must be recorded.
    summary_deadline: str = Field(default="03-31", pattern=MONTH_DAY)
    # Nitrate areas: reduce the sum of the N limits by this percentage ...
    red_reduction_pct: float = Field(default=20, ge=0, le=100)
    # ... unless the area average stays at or below these kg N/ha.
    red_alt_mineral_max: float = Field(default=80, ge=0, le=1000)
    red_alt_total_max: float = Field(default=160, ge=0, le=1000)
    # Total N from organic fertilisers, kg/ha: farm average; in nitrate areas per plot.
    organic_n_max: float = Field(default=170, ge=0, le=1000)
    # Closed periods for N fertilisers. Arable land runs from the harvest of the
    # last main crop; 1 October is the usual latest start.
    closed_arable: ClosedPeriod = ClosedPeriod(start="10-01", end="01-31")
    closed_vineyard: ClosedPeriod = ClosedPeriod(start="10-01", end="01-31")
    closed_grassland: ClosedPeriod = ClosedPeriod(start="11-01", end="01-31")
    closed_grassland_red: ClosedPeriod = ClosedPeriod(start="10-01", end="01-31")
    closed_solid: ClosedPeriod = ClosedPeriod(start="12-01", end="01-15")


DEFAULTS = Rules()


class RulesUpdate(BaseModel):
    """Only the values that differ from the defaults; empty resets the year."""

    model_config = ConfigDict(extra="forbid")

    version: int | None
    overrides: dict[str, Any]


async def _row(session: AsyncSession) -> FarmSetting | None:
    return await session.scalar(select(FarmSetting).where(FarmSetting.key == RULES_KEY))


async def load(session: AsyncSession, season: int) -> tuple[Rules, dict[str, Any], int | None]:
    """The rules for a harvest year, the overrides behind them and the stored version."""
    row = await _row(session)
    overrides: dict[str, Any] = dict((row.value if row else {}).get(str(season), {}))
    return (
        Rules.model_validate({**DEFAULTS.model_dump(), **overrides}),
        overrides,
        (row.version if row else None),
    )


async def store(session: AsyncSession, season: int, overrides: dict[str, Any]) -> FarmSetting:
    """Validates and saves the overrides of one year; the caller commits."""
    # Raises ValidationError for unknown keys or bad values.
    rules = Rules.model_validate({**DEFAULTS.model_dump(), **overrides})
    defaults = DEFAULTS.model_dump()
    kept = {k: v for k, v in rules.model_dump().items() if k in overrides and v != defaults[k]}
    row = await _row(session)
    if row is None:
        row = FarmSetting(key=RULES_KEY, value={})
        session.add(row)
    value = dict(row.value)
    if kept:
        value[str(season)] = kept
    else:
        value.pop(str(season), None)
    row.value = value
    return row


def day(season: int, month_day: str) -> date:
    """The day [month_day] within [season], which runs November to October:
    November and December lie in the year before (ADR-105)."""
    month, d = (int(x) for x in month_day.split("-"))
    return date(season - 1 if month >= 11 else season, month, d)


def in_period(when: date, period: ClosedPeriod) -> bool:
    start = (int(period.start[:2]), int(period.start[3:]))
    end = (int(period.end[:2]), int(period.end[3:]))
    md = (when.month, when.day)
    if start <= end:
        return start <= md <= end
    return md >= start or md <= end
