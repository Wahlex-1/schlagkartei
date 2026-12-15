"""Plot description (ADR-099): yearly values per wine year and estimated rows.

An optional module for `admin`; while it is off every request answers 404
`module_off`. The yearly values reach the devices by pull (`plot_seasons`).
"""

import uuid
from datetime import date, datetime
from typing import Annotated
from zoneinfo import ZoneInfo

from fastapi import APIRouter, Depends, Query, status
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.exc import IntegrityError

from app.api.v1.plots import SeasonOut
from app.auth.deps import AdminDep, Principal, SessionDep
from app.errors import ApiError
from app.farm import load_modules
from app.models import Plot, PlotCrop, PlotKind, PlotSeason
from app.models.plots import CANE_TRAININGS, SOIL_KEYS, TILLAGE_KEYS, TRAINING_KEYS
from app.plots.shape import plot_shape
from app.reports.service import season_of

BERLIN = ZoneInfo("Europe/Berlin")
# The yearly question opens on 1 March for the running wine year.
SURVEY_MONTH = 3
SEASON_LAST_MONTH = 10

router = APIRouter(prefix="/admin", tags=["plot-description"])


async def _module_on(principal: AdminDep, session: SessionDep) -> Principal:
    modules, _ = await load_modules(session)
    if not modules.plot_description:
        raise ApiError(status.HTTP_404_NOT_FOUND, "module_off")
    return principal


DescriptionDep = Annotated[Principal, Depends(_module_on)]
Season = Annotated[int, Field(ge=1900, le=2100)]


def _today() -> date:
    return datetime.now(BERLIN).date()


def current_season(today: date) -> int:
    """The wine year: the running season, November to October (ADR-105)."""
    return season_of(today)


# --- estimated rows ------------------------------------------------------------


class TaperOut(BaseModel):
    side: str
    short_rows: int
    shortest_m: float


class ShapeOut(BaseModel):
    azimuth_deg: float
    azimuth_source: str
    width_m: float
    extent_m: float
    row_count: int | None
    row_count_source: str | None
    row_min_m: float | None
    row_max_m: float | None
    row_mean_m: float | None
    row_metres: float | None
    vines: int | None
    rows_m: list[float]
    tapers: list[TaperOut]
    headland_m: float


@router.get("/plots/{plot_id}/shape")
async def get_shape(plot_id: uuid.UUID, _: DescriptionDep, session: SessionDep) -> ShapeOut:
    plot = await session.get(Plot, plot_id)
    if plot is None:
        raise ApiError(status.HTTP_404_NOT_FOUND, "plot_not_found")
    e = await plot_shape(session, plot)
    mean = e.row_mean_m
    return ShapeOut(
        azimuth_deg=e.azimuth_deg,
        azimuth_source=e.azimuth_source,
        width_m=e.width_m,
        extent_m=e.extent_m,
        row_count=e.row_count,
        row_count_source=e.row_count_source,
        row_min_m=e.row_min_m,
        row_max_m=e.row_max_m,
        row_mean_m=None if mean is None else round(mean, 1),
        row_metres=e.row_metres,
        vines=e.vines,
        rows_m=e.rows_m,
        tapers=[
            TaperOut(side=t.side, short_rows=t.short_rows, shortest_m=t.shortest_m)
            for t in e.tapers
        ],
        headland_m=e.headland_m,
    )


# --- yearly values ---------------------------------------------------------------


class SeasonValues(BaseModel):
    training: str | None = Field(default=None, max_length=100)
    training_canes: int | None = Field(default=None, ge=1, le=2)
    soil: str | None = Field(default=None, max_length=100)
    catch_crop: str | None = Field(default=None, max_length=200)
    notes: str | None = Field(default=None, max_length=2000)


class SeasonIn(SeasonValues):
    # Null to create; the stored version to change.
    version: int | None = None


def _clean(value: str | None) -> str | None:
    value = (value or "").strip()
    return value or None


def _apply(row: PlotSeason, kind: PlotKind, values: dict[str, object]) -> None:
    for field, value in values.items():
        setattr(row, field, _clean(value) if isinstance(value, str) else value)
    if kind == PlotKind.arable:
        row.training, row.training_canes = None, None
    else:
        row.catch_crop = None
    if row.training not in CANE_TRAININGS:
        row.training_canes = None


async def _commit(session: SessionDep) -> None:
    try:
        await session.commit()
    except IntegrityError as exc:
        await session.rollback()
        raise ApiError(status.HTTP_409_CONFLICT, "version_conflict") from exc


@router.put("/plots/{plot_id}/seasons/{season}")
async def put_season(
    plot_id: uuid.UUID,
    season: int,
    body: SeasonIn,
    _: DescriptionDep,
    session: SessionDep,
) -> SeasonOut:
    if not 1900 <= season <= 2100:
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "season_invalid")
    plot = await session.get(Plot, plot_id)
    if plot is None:
        raise ApiError(status.HTTP_404_NOT_FOUND, "plot_not_found")
    row = await session.scalar(
        select(PlotSeason).where(
            PlotSeason.plot_id == plot_id, PlotSeason.season == season, PlotSeason.active
        )
    )
    if row is None:
        if body.version is not None:
            raise ApiError(status.HTTP_409_CONFLICT, "version_conflict")
        row = PlotSeason(plot_id=plot_id, season=season)
        session.add(row)
    elif body.version != row.version:
        raise ApiError(status.HTTP_409_CONFLICT, "version_conflict")
    _apply(row, plot.kind, body.model_dump(exclude={"version"}))
    await _commit(session)
    await session.refresh(row)
    return SeasonOut.of(row)


class SurveyPlot(BaseModel):
    plot_id: uuid.UUID
    name: str
    kind: PlotKind
    entry: SeasonOut | None
    # The last entry before the season, also of a predecessor period.
    previous: SeasonOut | None
    # Arable: the crop of the season, if one is set.
    crop_name: str | None


class SurveyOut(BaseModel):
    season: int
    # The running wine year, asked for from March on.
    current_season: int
    due: bool
    open: int
    plots: list[SurveyPlot]
    # Own wording used so far, offered next to the built-in choices.
    own_training: list[str]
    own_soil: list[str]
    own_tillage: list[str]


async def _survey(session: SessionDep, season: int) -> SurveyOut:
    plots = list(
        await session.scalars(
            select(Plot).where(Plot.active, Plot.valid_to.is_(None)).order_by(Plot.name)
        )
    )
    predecessor = {
        p.id: p.predecessor_id
        for p in await session.scalars(select(Plot).where(Plot.predecessor_id.is_not(None)))
    }
    rows = list(await session.scalars(select(PlotSeason).where(PlotSeason.active)))
    by_plot: dict[uuid.UUID, list[PlotSeason]] = {}
    for r in rows:
        by_plot.setdefault(r.plot_id, []).append(r)
    kinds = {p.id: p.kind for p in await session.scalars(select(Plot))}
    crops = {
        c.plot_id: c.crop_name
        for c in await session.scalars(
            select(PlotCrop).where(PlotCrop.active, PlotCrop.season == season)
        )
    }

    def previous(plot_id: uuid.UUID) -> PlotSeason | None:
        seen: set[uuid.UUID] = set()
        current: uuid.UUID | None = plot_id
        while current is not None and current not in seen:
            seen.add(current)
            earlier = [r for r in by_plot.get(current, []) if r.season < season]
            if earlier:
                return max(earlier, key=lambda r: r.season)
            current = predecessor.get(current)
        return None

    out = []
    for p in plots:
        entry = next((r for r in by_plot.get(p.id, []) if r.season == season), None)
        before = previous(p.id)
        out.append(
            SurveyPlot(
                plot_id=p.id,
                name=p.name,
                kind=p.kind,
                entry=SeasonOut.of(entry) if entry else None,
                previous=SeasonOut.of(before) if before else None,
                crop_name=crops.get(p.id),
            )
        )
    open_count = sum(1 for p in out if p.entry is None)
    running = current_season(_today())

    def own(values: set[str | None], keys: tuple[str, ...]) -> list[str]:
        return sorted({v for v in values if v and v not in keys}, key=str.lower)

    return SurveyOut(
        season=season,
        current_season=running,
        due=season == running and open_count > 0,
        open=open_count,
        plots=out,
        own_training=own({r.training for r in rows}, TRAINING_KEYS),
        own_soil=own({r.soil for r in rows if kinds.get(r.plot_id) != PlotKind.arable}, SOIL_KEYS),
        own_tillage=own(
            {r.soil for r in rows if kinds.get(r.plot_id) == PlotKind.arable}, TILLAGE_KEYS
        ),
    )


@router.get("/plot-seasons")
async def get_survey(
    _: DescriptionDep,
    session: SessionDep,
    season: Annotated[int | None, Query(ge=1900, le=2100)] = None,
) -> SurveyOut:
    return await _survey(session, season or current_season(_today()))


class DueOut(BaseModel):
    season: int
    open: int
    due: bool


@router.get("/plot-seasons/due")
async def get_due(_: DescriptionDep, session: SessionDep) -> DueOut:
    """For the card on the overview: from 1 March until every plot has its entry."""
    today = _today()
    season = current_season(today)
    # Asked from March, once training and soil care of the year are known.
    if not SURVEY_MONTH <= today.month <= SEASON_LAST_MONTH:
        return DueOut(season=season, open=0, due=False)
    survey = await _survey(session, season)
    return DueOut(season=season, open=survey.open, due=survey.due)


class BulkIn(BaseModel):
    season: Season
    plot_ids: list[uuid.UUID] = Field(min_length=1, max_length=2000)
    # Start from last year's values where the season has no entry yet.
    copy_previous: bool = False
    # Set for all; fields left out stay as they are.
    values: SeasonValues = Field(default_factory=SeasonValues)


@router.post("/plot-seasons/bulk")
async def bulk(body: BulkIn, _: DescriptionDep, session: SessionDep) -> SurveyOut:
    survey = await _survey(session, body.season)
    wanted = set(body.plot_ids)
    given = body.values.model_dump(exclude_unset=True)
    plots = {p.id: p for p in await session.scalars(select(Plot).where(Plot.id.in_(wanted)))}
    for item in survey.plots:
        if item.plot_id not in wanted or item.plot_id not in plots:
            continue
        if item.entry is not None:
            row = await session.get(PlotSeason, item.entry.id)
            assert row is not None  # noqa: S101  # listed just now
        else:
            start: dict[str, object] = {}
            if body.copy_previous and item.previous is not None:
                start = item.previous.model_dump(
                    include={"training", "training_canes", "soil", "catch_crop"}
                )
            if not start and not given:
                continue
            row = PlotSeason(plot_id=item.plot_id, season=body.season)
            session.add(row)
            _apply(row, item.kind, start)
        if given:
            _apply(row, item.kind, given)
    await _commit(session)
    return await _survey(session, body.season)
