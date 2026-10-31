"""Plot groups for `admin` (docs/SPEC.md §4, ADR-027).

Master data, edited online only (CLAUDE.md rule 4); every device receives them by pull.
"""

import uuid
from datetime import datetime
from typing import Annotated

from fastapi import APIRouter, status
from pydantic import AfterValidator, BaseModel, Field
from sqlalchemy import func, select
from sqlalchemy.exc import IntegrityError

from app.auth.deps import AdminDep, SessionDep
from app.errors import ApiError
from app.models import Plot, PlotGroup

router = APIRouter(prefix="/admin", tags=["plot-groups"])


def _unique(ids: list[uuid.UUID]) -> list[uuid.UUID]:
    if len(set(ids)) != len(ids):
        raise ValueError("plots must be unique")
    return ids


Color = Annotated[str, Field(pattern=r"^#[0-9A-Fa-f]{6}$")]
PlotIds = Annotated[list[uuid.UUID], AfterValidator(_unique)]


class PlotGroupCreate(BaseModel):
    name: str = Field(min_length=1, max_length=100)
    color: Color
    plot_ids: PlotIds = []


class PlotGroupUpdate(BaseModel):
    version: int
    name: str | None = Field(default=None, min_length=1, max_length=100)
    color: Color | None = None
    plot_ids: PlotIds | None = None
    active: bool | None = None


class PlotGroupOut(BaseModel):
    id: uuid.UUID
    name: str
    color: str
    plot_ids: list[uuid.UUID]
    active: bool
    version: int
    updated_at: datetime


async def _check_plots(session: SessionDep, ids: list[uuid.UUID]) -> None:
    found = await session.scalar(select(func.count()).where(Plot.id.in_(ids)))
    if found != len(ids):
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "plot_not_found")


async def _commit(session: SessionDep, group: PlotGroup) -> PlotGroupOut:
    try:
        await session.commit()
    except IntegrityError as exc:
        await session.rollback()
        raise ApiError(status.HTTP_409_CONFLICT, "plot_group_exists") from exc
    await session.refresh(group)
    return PlotGroupOut.model_validate(group, from_attributes=True)


@router.get("/plot-groups")
async def list_plot_groups(_: AdminDep, session: SessionDep) -> list[PlotGroupOut]:
    groups = await session.scalars(
        select(PlotGroup).where(PlotGroup.active).order_by(func.lower(PlotGroup.name))
    )
    return [PlotGroupOut.model_validate(g, from_attributes=True) for g in groups]


@router.post("/plot-groups", status_code=status.HTTP_201_CREATED)
async def create_plot_group(
    body: PlotGroupCreate, _: AdminDep, session: SessionDep
) -> PlotGroupOut:
    await _check_plots(session, body.plot_ids)
    group = PlotGroup(name=body.name.strip(), color=body.color, plot_ids=body.plot_ids)
    session.add(group)
    return await _commit(session, group)


@router.patch("/plot-groups/{group_id}")
async def update_plot_group(
    group_id: uuid.UUID, body: PlotGroupUpdate, _: AdminDep, session: SessionDep
) -> PlotGroupOut:
    group = await session.get(PlotGroup, group_id)
    if group is None:
        raise ApiError(status.HTTP_404_NOT_FOUND, "plot_group_not_found")
    if group.version != body.version:
        raise ApiError(status.HTTP_409_CONFLICT, "version_conflict")
    if body.plot_ids is not None:
        await _check_plots(session, body.plot_ids)
        group.plot_ids = body.plot_ids
    if body.name is not None:
        group.name = body.name.strip()
    if body.color is not None:
        group.color = body.color
    if body.active is not None:
        group.active = body.active
    return await _commit(session, group)
