"""Loads and finished plots for the web (ADR-131); phones have them by pull.

Recording goes through sync push from everywhere, like fertiliser records.
"""

import uuid
from datetime import date, datetime
from decimal import Decimal
from typing import Annotated, Any

from fastapi import APIRouter, Depends, status
from pydantic import BaseModel, ConfigDict
from sqlalchemy import select

from app.auth.deps import Principal, SessionDep, require_role
from app.errors import ApiError
from app.farm import load_modules
from app.models import HarvestLoad, HarvestMark, HarvestSplit, UserRole

router = APIRouter(prefix="/harvest", tags=["harvest"])


async def _module_on(
    principal: Annotated[Principal, Depends(require_role(UserRole.admin, UserRole.staff))],
    session: SessionDep,
) -> Principal:
    modules, _ = await load_modules(session)
    if not modules.harvest:
        raise ApiError(status.HTTP_404_NOT_FOUND, "module_off")
    return principal


class _Row(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    created_at: datetime
    created_by: uuid.UUID
    corrects_id: uuid.UUID | None
    is_reversal: bool


class LoadOut(_Row):
    harvested_on: date
    season: int
    net_kg: Decimal
    gross_kg: Decimal | None
    tare_kg: Decimal | None
    parts: list[dict[str, Any]]
    split: HarvestSplit
    oechsle: Decimal | None
    moisture_pct: Decimal | None
    protein_pct: Decimal | None
    sugar_pct: Decimal | None
    buyer: str | None
    ticket_number: str | None
    notes: str | None


class MarkOut(_Row):
    plot_id: uuid.UUID
    season: int
    finished: bool


class HarvestOut(BaseModel):
    loads: list[LoadOut]
    marks: list[MarkOut]


@router.get("")
async def get_harvest(
    _: Annotated[Principal, Depends(_module_on)], session: SessionDep
) -> HarvestOut:
    """Everything of all years: a few hundred rows a year, and a plot shows its history."""
    loads = await session.scalars(select(HarvestLoad).order_by(HarvestLoad.id))
    marks = await session.scalars(select(HarvestMark).order_by(HarvestMark.id))
    return HarvestOut(
        loads=[LoadOut.model_validate(x) for x in loads],
        marks=[MarkOut.model_validate(x) for x in marks],
    )
