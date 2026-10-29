"""Nightly BVL refresh inside the api process (ADR-024).

The BVL updates its data monthly; checking every night costs one small request when
nothing changed. Without any BVL data yet, the first run starts shortly after start-up.
"""

import asyncio
import logging
from datetime import datetime, time, timedelta
from zoneinfo import ZoneInfo

from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker

from app.bvl.client import HttpBvlFetcher
from app.bvl.service import STATE_ID, sync_bvl
from app.config import Settings
from app.models import BvlState

logger = logging.getLogger(__name__)

BERLIN = ZoneInfo("Europe/Berlin")
FIRST_RUN_DELAY_S = 120


def seconds_until(hour: int, now: datetime) -> float:
    """Seconds from `now` (aware) to the next `hour`:00 in Europe/Berlin."""
    local = now.astimezone(BERLIN)
    target = datetime.combine(local.date(), time(hour), tzinfo=BERLIN)
    if target <= local:
        target = datetime.combine(local.date() + timedelta(days=1), time(hour), tzinfo=BERLIN)
    return (target - local).total_seconds()


async def run_once(sessionmaker: async_sessionmaker[AsyncSession], settings: Settings) -> None:
    try:
        async with sessionmaker() as session:
            result = await sync_bvl(session, HttpBvlFetcher(settings.bvl_api_url))
        logger.info(
            "BVL-Abgleich: Stand %s, %s, %d Mittel aktualisiert",
            result.data_as_of.date(),
            "neu geladen" if result.reloaded else "unverändert",
            result.updated_products,
        )
    except Exception:
        logger.exception("BVL-Abgleich fehlgeschlagen")


async def run_nightly(sessionmaker: async_sessionmaker[AsyncSession], settings: Settings) -> None:
    async with sessionmaker() as session:
        loaded = await session.get(BvlState, STATE_ID) is not None
    if not loaded:
        await asyncio.sleep(FIRST_RUN_DELAY_S)
        await run_once(sessionmaker, settings)
    while True:
        await asyncio.sleep(seconds_until(settings.bvl_sync_hour, datetime.now(BERLIN)))
        await run_once(sessionmaker, settings)
