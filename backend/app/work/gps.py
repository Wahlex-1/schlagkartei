"""GPS assignment parameters and raw track retention (docs/SPEC.md §7, §12, ADR-035)."""

import asyncio
import logging
from datetime import UTC, datetime, timedelta

from pydantic import BaseModel, ConfigDict, Field
from sqlalchemy import delete
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker

from app.bvl.scheduler import BERLIN, seconds_until
from app.models import TrackChunk
from app.work.task_tracks import delete_old_live_tracks

logger = logging.getLogger(__name__)

GPS_SETTINGS_KEY = "gps"


class GpsParams(BaseModel):
    """Same names and defaults as `GpsParams` in the app (lib/work/gps_assignment.dart)."""

    model_config = ConfigDict(extra="forbid")

    max_accuracy_m: float = Field(default=15, gt=0, le=100)
    buffer_m: float = Field(default=3, ge=0, le=50)
    enter_points: int = Field(default=3, ge=1, le=50)
    enter_dwell_s: int = Field(default=15, ge=0, le=600)
    exit_after_s: int = Field(default=30, ge=5, le=1800)
    # Recording: a point every this many seconds or metres, whichever comes first.
    interval_s: int = Field(default=5, ge=1, le=60)
    distance_m: int = Field(default=3, ge=0, le=100)
    # Study recording (ADR-108): a point every second with the phone's motion
    # sensors; these raw points are kept beyond the retention period for export.
    study: bool = False


async def delete_old_tracks(session: AsyncSession, now: datetime, retention_days: int) -> int:
    """Raw points are kept for the retention period only (§12); points recorded for
    the study stay until `admin` ends keeping them (ADR-108)."""
    result = await session.execute(
        delete(TrackChunk).where(
            TrackChunk.ended_at < now - timedelta(days=retention_days),
            TrackChunk.study.is_(False),
        )
    )
    await session.commit()
    return int(result.rowcount or 0)  # type: ignore[attr-defined]


async def run_retention_nightly(
    sessionmaker: async_sessionmaker[AsyncSession], retention_days: int, hour: int
) -> None:
    while True:
        try:
            async with sessionmaker() as session:
                deleted = await delete_old_tracks(session, datetime.now(UTC), retention_days)
                live = await delete_old_live_tracks(session, datetime.now(UTC))
            if deleted:
                logger.info("GPS-Rohpunkte: %d alte Pakete gelöscht", deleted)
            if live:
                logger.info("Live-Fahrlinien: %d gelöscht", live)
        except Exception:
            logger.exception("Löschen alter GPS-Rohpunkte fehlgeschlagen")
        await asyncio.sleep(seconds_until(hour, datetime.now(BERLIN)))
