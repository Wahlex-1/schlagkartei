"""Plot description (ADR-099, ADR-109): yearly values per season and estimated rows.

An optional module for `admin`; while it is off every request answers 404
`module_off`. The yearly values reach the devices by pull (`plot_seasons`); the crop of
an arable plot is part of the question but stays in `plot_crops`, its only source.
"""

import uuid
from datetime import date, datetime
from typing import Annotated
from zoneinfo import ZoneInfo

from fastapi import APIRouter, Depends, Query, status
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.exc import IntegrityError

from app.api.v1.plots import EPPO_PATTERN, CropOut, SeasonOut, crop_out, set_crop
from app.auth.deps import AdminDep, Principal, SessionDep
from app.bvl.service import farm_crops, refresh_for_new_crops
from app.errors import ApiError
from app.farm import load_modules
from app.models import Plot, PlotCrop, PlotKind, PlotSeason, User
from app.models.plots import CANE_TRAININGS, SOIL_KEYS, TILLAGE_KEYS, TRAINING_KEYS
from app.plots.naming import plot_label
from app.plots.purposes import PURPOSE_PATTERN
from app.plots.shape import plot_shape
from app.reports.service import season_of

BERLIN = ZoneInfo("Europe/Berlin")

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


class CropValue(BaseModel):
    crop_eppo_code: str = Field(pattern=EPPO_PATTERN)
    crop_name: str = Field(min_length=1, max_length=200)
    purpose: str | None = Field(default=None, pattern=PURPOSE_PATTERN)


class SeasonIn(SeasonValues):
    # Null to create; the stored version to change.
    version: int | None = None
    # Arable: the crop of the season; left out, it stays as it is.
    crop: CropValue | None = None
    # Version of the season's crop as shown; null when there was none.
    crop_version: int | None = None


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


async def _season_crop(session: SessionDep, plot_id: uuid.UUID, season: int) -> PlotCrop | None:
    crop: PlotCrop | None = await session.scalar(
        select(PlotCrop).where(
            PlotCrop.plot_id == plot_id, PlotCrop.season == season, PlotCrop.active
        )
    )
    return crop


def _set_crop(
    session: SessionDep, plot: Plot, season: int, current: PlotCrop | None, value: CropValue
) -> None:
    if plot.kind != PlotKind.arable:
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "crops_only_for_arable")
    if current is None:
        session.add(PlotCrop(plot_id=plot.id, season=season, **value.model_dump()))
    else:
        set_crop(current, value.model_dump(exclude_unset=True))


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
    crops_before = await farm_crops(session)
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
    _apply(row, plot.kind, body.model_dump(exclude={"version", "crop", "crop_version"}))
    if body.crop is not None:
        crop = await _season_crop(session, plot_id, season)
        if (crop.version if crop else None) != body.crop_version:
            raise ApiError(status.HTTP_409_CONFLICT, "version_conflict")
        _set_crop(session, plot, season, crop, body.crop)
    await _commit(session)
    await session.refresh(row)
    out = SeasonOut.of(row)
    if body.crop is not None:
        await refresh_for_new_crops(session, crops_before)
    return out


class SurveyPlot(BaseModel):
    plot_id: uuid.UUID
    name: str
    kind: PlotKind
    entry: SeasonOut | None
    # The last entry before the season, also of a predecessor period.
    previous: SeasonOut | None
    # Arable: the crop of the season, if one is set.
    crop_name: str | None
    crop: CropOut | None
    # Arable: the last crop before the season (Vorfrucht), for information only.
    previous_crop: CropOut | None
    open: bool


def is_open(kind: PlotKind, entry: PlotSeason | None, crop: PlotCrop | None) -> bool:
    """Whether the season's question is unanswered: a vineyard needs an entry, an arable
    plot its crop and an answer about the catch crop, which may be "keine"."""
    if kind == PlotKind.arable:
        return crop is None or entry is None or not entry.catch_crop
    return entry is None


class SurveyOut(BaseModel):
    season: int
    # The running season, asked for from its first day.
    current_season: int
    due: bool
    open: int
    open_vineyard: int
    open_arable: int
    plots: list[SurveyPlot]
    # Own wording used so far, offered next to the built-in choices.
    own_training: list[str]
    own_soil: list[str]
    own_tillage: list[str]


async def _survey(session: SessionDep, season: int, user: User) -> SurveyOut:
    """The plots carry the names `user` chose to see (ADR-052)."""
    plots = sorted(
        await session.scalars(select(Plot).where(Plot.active, Plot.valid_to.is_(None))),
        key=lambda p: plot_label(p, user).lower(),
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
    crops: dict[uuid.UUID, list[PlotCrop]] = {}
    for c in await session.scalars(select(PlotCrop).where(PlotCrop.active)):
        crops.setdefault(c.plot_id, []).append(c)

    def previous[T: (PlotSeason, PlotCrop)](
        by_plot: dict[uuid.UUID, list[T]], plot_id: uuid.UUID
    ) -> T | None:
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
        before = previous(by_plot, p.id)
        crop = next((c for c in crops.get(p.id, []) if c.season == season), None)
        crop_before = previous(crops, p.id) if p.kind == PlotKind.arable else None
        out.append(
            SurveyPlot(
                plot_id=p.id,
                name=plot_label(p, user),
                kind=p.kind,
                entry=SeasonOut.of(entry) if entry else None,
                previous=SeasonOut.of(before) if before else None,
                crop_name=crop.crop_name if crop else None,
                crop=crop_out(crop) if crop else None,
                previous_crop=crop_out(crop_before) if crop_before else None,
                open=is_open(p.kind, entry, crop),
            )
        )
    open_arable = sum(1 for p in out if p.open and p.kind == PlotKind.arable)
    open_count = sum(1 for p in out if p.open)
    running = current_season(_today())

    def own(values: set[str | None], keys: tuple[str, ...]) -> list[str]:
        return sorted({v for v in values if v and v not in keys}, key=str.lower)

    return SurveyOut(
        season=season,
        current_season=running,
        due=season == running and open_count > 0,
        open=open_count,
        open_vineyard=open_count - open_arable,
        open_arable=open_arable,
        plots=out,
        own_training=own({r.training for r in rows}, TRAINING_KEYS),
        own_soil=own({r.soil for r in rows if kinds.get(r.plot_id) != PlotKind.arable}, SOIL_KEYS),
        own_tillage=own(
            {r.soil for r in rows if kinds.get(r.plot_id) == PlotKind.arable}, TILLAGE_KEYS
        ),
    )


@router.get("/plot-seasons")
async def get_survey(
    principal: DescriptionDep,
    session: SessionDep,
    season: Annotated[int | None, Query(ge=1900, le=2100)] = None,
) -> SurveyOut:
    return await _survey(session, season or current_season(_today()), principal.user)


class DueOut(BaseModel):
    season: int
    open: int
    due: bool


@router.get("/plot-seasons/due")
async def get_due(principal: DescriptionDep, session: SessionDep) -> DueOut:
    """For the card on the overview: from 1 November until every plot is answered."""
    season = current_season(_today())
    survey = await _survey(session, season, principal.user)
    return DueOut(season=season, open=survey.open, due=survey.due)


class BulkIn(BaseModel):
    season: Season
    plot_ids: list[uuid.UUID] = Field(min_length=1, max_length=2000)
    # Start from last year's values where the season has no entry yet. An arable plot
    # takes over its tillage only: crop and catch crop follow the rotation (ADR-109).
    copy_previous: bool = False
    # Set for all; fields left out stay as they are.
    values: SeasonValues = Field(default_factory=SeasonValues)
    # Arable: the crop of the season for all; replaces one already set.
    crop: CropValue | None = None


@router.post("/plot-seasons/bulk")
async def bulk(body: BulkIn, principal: DescriptionDep, session: SessionDep) -> SurveyOut:
    crops_before = await farm_crops(session)
    survey = await _survey(session, body.season, principal.user)
    wanted = set(body.plot_ids)
    given = body.values.model_dump(exclude_unset=True)
    plots = {p.id: p for p in await session.scalars(select(Plot).where(Plot.id.in_(wanted)))}
    for item in survey.plots:
        if item.plot_id not in wanted or item.plot_id not in plots:
            continue
        if body.crop is not None:
            current = await _season_crop(session, item.plot_id, body.season)
            _set_crop(session, plots[item.plot_id], body.season, current, body.crop)
        start: dict[str, object] = {}
        if body.copy_previous and item.previous is not None:
            if item.kind == PlotKind.arable:
                soil = item.previous.soil
                if soil and (item.entry is None or item.entry.soil is None):
                    start = {"soil": soil}
            elif item.entry is None:
                start = item.previous.model_dump(include={"training", "training_canes", "soil"})
        if item.entry is not None:
            row = await session.get(PlotSeason, item.entry.id)
            assert row is not None  # noqa: S101  # listed just now
        else:
            if not start and not given:
                continue
            row = PlotSeason(plot_id=item.plot_id, season=body.season)
            session.add(row)
        if start:
            _apply(row, item.kind, start)
        if given:
            _apply(row, item.kind, given)
    await _commit(session)
    out = await _survey(session, body.season, principal.user)
    if body.crop is not None:
        await refresh_for_new_crops(session, crops_before)
    return out
