"""Rules for loads and marks of the harvest (ADR-131)."""

import uuid
from decimal import Decimal
from typing import Any

from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.auth.deps import Principal
from app.models import HarvestLoad, Plot

SAME_FIELDS = ("harvested_on", "season", "net_kg")


async def check_load(session: AsyncSession, principal: Principal, payload: Any) -> str | None:
    """Rules that need the database; returns a rejection reason or None."""
    wanted = {part.plot_id for part in payload.parts}
    known = await session.scalar(select(func.count()).select_from(Plot).where(Plot.id.in_(wanted)))
    if known != len(wanted):
        return "plot_unknown"
    if payload.corrects_id is None:
        return None
    original = await session.get(HarvestLoad, payload.corrects_id)
    if original is None or original.is_reversal:
        return "corrects_unknown"
    if not payload.is_reversal:
        # Two people changed the same load offline: only the first change counts, or
        # its weight would be there twice.
        replaced = await session.scalar(
            select(HarvestLoad.id).where(
                HarvestLoad.corrects_id == original.id, HarvestLoad.is_reversal.is_(False)
            )
        )
        return None if replaced is None else "already_corrected"
    if any(getattr(original, f) != getattr(payload, f) for f in SAME_FIELDS) or _kg(
        original.parts
    ) != {str(p.plot_id): p.kg for p in payload.parts}:
        return "reversal_mismatch"
    if await _is_reversed(session, original.id):
        return "already_reversed"
    return None


def _kg(parts: list[dict[str, Any]]) -> dict[str, Decimal]:
    return {str(p["plot_id"]): Decimal(str(p["kg"])) for p in parts}


async def _is_reversed(session: AsyncSession, load_id: uuid.UUID) -> bool:
    found = await session.scalar(
        select(HarvestLoad.id).where(HarvestLoad.corrects_id == load_id, HarvestLoad.is_reversal)
    )
    return found is not None


async def store_load(
    session: AsyncSession, principal: Principal, row_id: uuid.UUID, payload: Any
) -> None:
    values = payload.model_dump(exclude={"parts"})
    session.add(
        HarvestLoad(
            id=row_id,
            created_by=principal.user.id,
            device_id=principal.device.id,
            parts=[p.model_dump(mode="json") for p in payload.parts],
            **values,
        )
    )


async def check_mark(session: AsyncSession, principal: Principal, payload: Any) -> str | None:
    if await session.get(Plot, payload.plot_id) is None:
        return "plot_unknown"
    # A mark is undone by a newer one, not by a reversal.
    if payload.corrects_id is not None or payload.is_reversal:
        return "reversal_not_possible"
    return None
