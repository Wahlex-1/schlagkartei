"""Plots, varieties, crops and cadastre lookup for `admin` (docs/SPEC.md §4, ADR-020/021).

Master data is edited online only (CLAUDE.md rule 4); clients receive it via pull.
"""

import uuid
from datetime import date, datetime
from decimal import Decimal
from typing import Annotated, Any
from zoneinfo import ZoneInfo

from fastapi import APIRouter, Query, Request, Response, status
from pydantic import BaseModel, Field
from sqlalchemy import func, select
from sqlalchemy.exc import IntegrityError

from app import geo
from app.auth.deps import AdminDep, SessionDep
from app.bvl.service import farm_crops, refresh_for_new_crops
from app.cadastre import directory
from app.cadastre.auto import fetch_missing_districts
from app.cadastre.sites import fill_field_names
from app.config import Settings
from app.errors import ApiError
from app.json_sql import as_text, json_list, model_object
from app.models import (
    CadastralParcel,
    District,
    Plot,
    PlotCrop,
    PlotKind,
    PlotParcel,
    PlotSeason,
    PlotStatus,
    Variety,
    VarietyColor,
)
from app.plots import service
from app.plots.importer import varieties as variety_names
from app.plots.naming import refresh_field_labels
from app.plots.purposes import PURPOSE_PATTERN
from app.plots.service import ParcelInput

router = APIRouter(prefix="/admin", tags=["plots"])

BERLIN = ZoneInfo("Europe/Berlin")
EPPO_PATTERN = r"^[0-9A-Z]{5,6}$"
GeoJson = dict[str, Any]


def _today() -> date:
    return datetime.now(BERLIN).date()


def _float(value: Decimal | None) -> float | None:
    return None if value is None else float(value)


# --- cadastre ----------------------------------------------------------------


class DistrictOut(BaseModel):
    number: str
    name: str
    county: str


class CadastralParcelOut(BaseModel):
    id: str
    district_number: str
    flur: int
    label: str
    area_m2_official: float
    geometry: GeoJson

    @classmethod
    def of(cls, p: CadastralParcel) -> "CadastralParcelOut":
        geometry = geo.geojson_of(p.geometry)
        assert geometry is not None  # noqa: S101  # column is NOT NULL
        return cls(
            id=p.id,
            district_number=p.district_number,
            flur=p.flur,
            label=p.label,
            area_m2_official=float(p.area_m2_official),
            geometry=geometry,
        )


class ParcelLookup(BaseModel):
    district_number: str = Field(min_length=1, max_length=8)
    parcel_numbers: list[str] = Field(min_length=1, max_length=200)


class ParcelLookupOut(BaseModel):
    found: list[CadastralParcelOut]
    missing: list[str]


@router.get("/districts")
async def list_districts(
    _: AdminDep, session: SessionDep, q: Annotated[str, Query(max_length=100)] = ""
) -> list[DistrictOut]:
    """Stored districts first, then districts of RLP not loaded yet (ADR-071).

    A district from the directory is fetched from the ALKIS WFS on the first lookup.
    """
    query = select(District).order_by(District.name).limit(50)
    if q:
        query = query.where(District.name.ilike(f"%{q}%") | District.number.startswith(q))
    stored = [
        DistrictOut(number=d.number, name=d.name, county=d.county)
        for d in await session.scalars(query)
    ]
    if q.strip():
        known = {d.number for d in stored}
        stored += [
            DistrictOut(number=e.number, name=e.name, county=e.county)
            for e in directory.search(q, limit=50)
            if e.number not in known
        ]
    return stored[:50]


@router.post("/cadastral-parcels/lookup")
async def lookup_parcels(
    body: ParcelLookup, _: AdminDep, session: SessionDep, request: Request
) -> ParcelLookupOut:
    settings: Settings = request.app.state.settings
    if settings.cadastre_auto_fetch and await session.get(District, body.district_number) is None:
        await fetch_missing_districts(
            session, {body.district_number}, request.app.state.cadastre_transport
        )
    found, missing = await service.find_parcels(session, body.district_number, body.parcel_numbers)
    return ParcelLookupOut(found=[CadastralParcelOut.of(p) for p in found], missing=missing)


# Keeps responses small; the web map only asks from about zoom 15 on.
MAX_BBOX_DEGREES = 0.05
MAX_BBOX_PARCELS = 3000


@router.get("/cadastral-parcels", response_model=list[CadastralParcelOut])
async def parcels_in_bbox(
    _: AdminDep,
    session: SessionDep,
    bbox: Annotated[str, Query(description="west,south,east,north in EPSG:4326")],
) -> Response:
    try:
        west, south, east, north = (float(v) for v in bbox.split(","))
    except ValueError as exc:
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "invalid_bbox") from exc
    if not (0 < east - west <= MAX_BBOX_DEGREES and 0 < north - south <= MAX_BBOX_DEGREES):
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "bbox_too_large")
    envelope = func.ST_MakeEnvelope(west, south, east, north, geo.STORAGE_SRID)
    return await json_list(
        session,
        select(as_text(model_object(CadastralParcelOut, CadastralParcel)))
        .where(CadastralParcel.geometry.intersects(envelope))
        .limit(MAX_BBOX_PARCELS),
    )


# --- varieties ---------------------------------------------------------------


class VarietyOut(BaseModel):
    id: uuid.UUID
    name: str
    color: VarietyColor
    active: bool
    version: int


class VarietyCreate(BaseModel):
    name: str = Field(min_length=1, max_length=100)
    color: VarietyColor


class VarietyUpdate(BaseModel):
    version: int
    name: str | None = Field(default=None, min_length=1, max_length=100)
    color: VarietyColor | None = None
    active: bool | None = None


def _variety_out(v: Variety) -> VarietyOut:
    return VarietyOut(id=v.id, name=v.name, color=v.color, active=v.active, version=v.version)


async def _commit_variety(session: SessionDep, variety: Variety) -> VarietyOut:
    try:
        await session.flush()
        await refresh_field_labels(session)
        await session.commit()
    except IntegrityError as exc:
        await session.rollback()
        raise ApiError(status.HTTP_409_CONFLICT, "variety_name_taken") from exc
    await session.refresh(variety)
    return _variety_out(variety)


@router.get("/varieties")
async def list_varieties(_: AdminDep, session: SessionDep) -> list[VarietyOut]:
    return [_variety_out(v) for v in await session.scalars(select(Variety).order_by(Variety.name))]


class CatalogueVarietyOut(BaseModel):
    name: str
    color: VarietyColor
    other_names: list[str]
    # The farm's variety when it has this one already, under whichever name.
    variety_id: uuid.UUID | None


@router.get("/varieties/catalogue")
async def variety_catalogue(_: AdminDep, session: SessionDep) -> list[CatalogueVarietyOut]:
    """Known varieties to pick from, so a missing one need not be typed in."""
    farm = list(await session.scalars(select(Variety)))
    out = []
    for name, red, other_names in variety_names.catalogue():
        own = next((v for v in farm if variety_names.same_variety(name, v.name)), None)
        out.append(
            CatalogueVarietyOut(
                name=name,
                color=VarietyColor.red if red else VarietyColor.white,
                other_names=other_names,
                variety_id=own.id if own else None,
            )
        )
    return out


@router.post("/varieties", status_code=status.HTTP_201_CREATED)
async def create_variety(body: VarietyCreate, _: AdminDep, session: SessionDep) -> VarietyOut:
    variety = Variety(name=body.name, color=body.color)
    session.add(variety)
    return await _commit_variety(session, variety)


@router.patch("/varieties/{variety_id}")
async def update_variety(
    variety_id: uuid.UUID, body: VarietyUpdate, _: AdminDep, session: SessionDep
) -> VarietyOut:
    variety = await session.get(Variety, variety_id)
    if variety is None:
        raise ApiError(status.HTTP_404_NOT_FOUND, "variety_not_found")
    if variety.version != body.version:
        raise ApiError(status.HTTP_409_CONFLICT, "version_conflict")
    for field in ("name", "color", "active"):
        value = getattr(body, field)
        if value is not None:
            setattr(variety, field, value)
    return await _commit_variety(session, variety)


# --- plots -------------------------------------------------------------------


class ParcelIn(BaseModel):
    district_number: str = Field(min_length=1, max_length=8)
    parcel_number: str = Field(min_length=1, max_length=32)
    cadastral_parcel_id: str | None = Field(default=None, max_length=20)
    flur: int | None = Field(default=None, ge=0)
    # Only needed for districts outside the imported cadastre.
    district: str | None = Field(default=None, max_length=200)
    share_m2: Decimal | None = Field(default=None, gt=0, max_digits=12, decimal_places=1)
    site_name: str | None = Field(default=None, max_length=200)
    site_number: str | None = Field(default=None, max_length=16)
    owned: bool | None = None
    cooperative_delivery: bool | None = None

    def to_input(self) -> ParcelInput:
        return ParcelInput(**self.model_dump())


class PlotFields(BaseModel):
    name: str = Field(min_length=1, max_length=200)
    field_name: str | None = Field(default=None, max_length=200)
    kind: PlotKind
    variety_id: uuid.UUID | None = None
    rootstock: str | None = Field(default=None, max_length=100)
    planting_year: int | None = Field(default=None, ge=1900, le=2100)
    row_spacing_m: Decimal | None = Field(default=None, gt=0, max_digits=5, decimal_places=2)
    vine_spacing_m: Decimal | None = Field(default=None, gt=0, max_digits=5, decimal_places=2)
    row_count: int | None = Field(default=None, ge=1)
    row_azimuth_deg: Decimal | None = Field(default=None, ge=0, lt=360, decimal_places=1)
    training_system: str | None = Field(default=None, max_length=100)
    crop_eppo_code: str | None = Field(default=None, pattern=EPPO_PATTERN)
    status: PlotStatus = PlotStatus.active
    notes: str | None = Field(default=None, max_length=5000)


class PlotCreate(PlotFields):
    valid_from: date | None = None
    parcels: list[ParcelIn] = Field(default_factory=list, max_length=200)
    # Drawn outline; without it the plot covers its parcels as a whole.
    geometry: GeoJson | None = None


class PlotUpdate(BaseModel):
    version: int
    name: str | None = Field(default=None, min_length=1, max_length=200)
    field_name: str | None = Field(default=None, max_length=200)
    variety_id: uuid.UUID | None = None
    rootstock: str | None = Field(default=None, max_length=100)
    planting_year: int | None = Field(default=None, ge=1900, le=2100)
    row_spacing_m: Decimal | None = Field(default=None, gt=0, max_digits=5, decimal_places=2)
    vine_spacing_m: Decimal | None = Field(default=None, gt=0, max_digits=5, decimal_places=2)
    row_count: int | None = Field(default=None, ge=1)
    row_azimuth_deg: Decimal | None = Field(default=None, ge=0, lt=360, decimal_places=1)
    training_system: str | None = Field(default=None, max_length=100)
    crop_eppo_code: str | None = Field(default=None, pattern=EPPO_PATTERN)
    status: PlotStatus | None = None
    notes: str | None = Field(default=None, max_length=5000)
    active: bool | None = None


class GeometryUpdate(BaseModel):
    version: int
    # None resets the outline to the union of the cadastral parcels.
    geometry: GeoJson | None


class ParcelsUpdate(BaseModel):
    version: int
    parcels: list[ParcelIn] = Field(max_length=200)


class SuccessorCreate(PlotFields):
    version: int
    valid_from: date
    geometry: GeoJson | None = None


class ParcelOut(BaseModel):
    id: uuid.UUID
    cadastral_parcel_id: str | None
    district_number: str
    district: str
    flur: int
    parcel_number: str
    parcel_area_m2: float | None
    share_m2: float
    site_name: str | None
    site_number: str | None
    owned: bool | None
    cooperative_delivery: bool | None
    geometry: GeoJson | None


class CropOut(BaseModel):
    id: uuid.UUID
    season: int
    crop_eppo_code: str
    crop_name: str
    purpose: str | None
    notes: str | None
    active: bool
    version: int


class SeasonOut(BaseModel):
    """Yearly values of a plot (ADR-099)."""

    id: uuid.UUID
    plot_id: uuid.UUID
    season: int
    training: str | None
    training_canes: int | None
    soil: str | None
    catch_crop: str | None
    notes: str | None
    active: bool
    version: int

    @classmethod
    def of(cls, s: PlotSeason) -> "SeasonOut":
        return cls(
            id=s.id,
            plot_id=s.plot_id,
            season=s.season,
            training=s.training,
            training_canes=s.training_canes,
            soil=s.soil,
            catch_crop=s.catch_crop,
            notes=s.notes,
            active=s.active,
            version=s.version,
        )


class PlotOut(PlotFields):
    # Numbers go out as JSON numbers; Decimal would be serialised as a string.
    row_spacing_m: float | None = None  # type: ignore[assignment]
    vine_spacing_m: float | None = None  # type: ignore[assignment]
    row_azimuth_deg: float | None = None  # type: ignore[assignment]
    id: uuid.UUID
    field_label: str | None
    geometry: GeoJson
    area_m2_calc: float
    area_m2_official: float | None
    valid_from: date
    valid_to: date | None
    predecessor_id: uuid.UUID | None
    geometry_needs_review: bool
    active: bool
    version: int
    updated_at: datetime
    parcels: list[ParcelOut]
    crops: list[CropOut]
    seasons: list[SeasonOut] = Field(default_factory=list)


def _parcel_out(p: PlotParcel) -> ParcelOut:
    return ParcelOut(
        id=p.id,
        cadastral_parcel_id=p.cadastral_parcel_id,
        district_number=p.district_number,
        district=p.district,
        flur=p.flur,
        parcel_number=p.parcel_number,
        parcel_area_m2=_float(p.parcel_area_m2),
        share_m2=float(p.share_m2),
        site_name=p.site_name,
        site_number=p.site_number,
        owned=p.owned,
        cooperative_delivery=p.cooperative_delivery,
        geometry=geo.geojson_of(p.geometry),
    )


def crop_out(c: PlotCrop) -> CropOut:
    return CropOut(
        id=c.id,
        season=c.season,
        crop_eppo_code=c.crop_eppo_code,
        crop_name=c.crop_name,
        purpose=c.purpose,
        notes=c.notes,
        active=c.active,
        version=c.version,
    )


def _plot_out(
    plot: Plot,
    parcels: list[PlotParcel],
    crops: list[PlotCrop],
    seasons: list[PlotSeason] | None = None,
) -> PlotOut:
    geometry = geo.geojson_of(plot.geometry)
    assert geometry is not None  # noqa: S101  # column is NOT NULL
    return PlotOut(
        id=plot.id,
        name=plot.name,
        field_name=plot.field_name,
        field_label=plot.field_label,
        kind=plot.kind,
        variety_id=plot.variety_id,
        rootstock=plot.rootstock,
        planting_year=plot.planting_year,
        row_spacing_m=plot.row_spacing_m,
        vine_spacing_m=plot.vine_spacing_m,
        row_count=plot.row_count,
        row_azimuth_deg=plot.row_azimuth_deg,
        training_system=plot.training_system,
        crop_eppo_code=plot.crop_eppo_code,
        status=plot.status,
        notes=plot.notes,
        geometry=geometry,
        area_m2_calc=float(plot.area_m2_calc),
        area_m2_official=_float(plot.area_m2_official),
        valid_from=plot.valid_from,
        valid_to=plot.valid_to,
        predecessor_id=plot.predecessor_id,
        geometry_needs_review=plot.geometry_needs_review,
        active=plot.active,
        version=plot.version,
        updated_at=plot.updated_at,
        parcels=[_parcel_out(p) for p in parcels],
        crops=[crop_out(c) for c in crops],
        seasons=[SeasonOut.of(s) for s in seasons or [] if s.active],
    )


async def _load_out(session: SessionDep, plot_id: uuid.UUID) -> PlotOut:
    plot = await session.get(Plot, plot_id, populate_existing=True)
    if plot is None:
        raise ApiError(status.HTTP_404_NOT_FOUND, "plot_not_found")
    crops = await session.scalars(
        select(PlotCrop).where(PlotCrop.plot_id == plot_id).order_by(PlotCrop.season.desc())
    )
    seasons = await session.scalars(
        select(PlotSeason)
        .where(PlotSeason.plot_id == plot_id, PlotSeason.active)
        .order_by(PlotSeason.season.desc())
    )
    return _plot_out(
        plot, await service.active_parcels(session, plot_id), list(crops), list(seasons)
    )


async def _get_plot(session: SessionDep, plot_id: uuid.UUID, version: int) -> Plot:
    plot = await session.get(Plot, plot_id)
    if plot is None:
        raise ApiError(status.HTTP_404_NOT_FOUND, "plot_not_found")
    if plot.version != version:
        raise ApiError(status.HTTP_409_CONFLICT, "version_conflict")
    return plot


async def _check_variety(session: SessionDep, variety_id: uuid.UUID | None) -> None:
    if variety_id is not None and await session.get(Variety, variety_id) is None:
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "variety_not_found")


def _new_plot(fields: PlotFields) -> Plot:
    return Plot(**fields.model_dump(include=set(PlotFields.model_fields)))


@router.get("/plots")
async def list_plots(
    _: AdminDep, session: SessionDep, include_closed: bool = False
) -> list[PlotOut]:
    query = select(Plot).order_by(Plot.name, Plot.valid_from)
    if not include_closed:
        query = query.where(Plot.valid_to.is_(None), Plot.active)
    plots = list(await session.scalars(query))
    ids = [p.id for p in plots]
    parcels: dict[uuid.UUID, list[PlotParcel]] = {i: [] for i in ids}
    for parcel in await session.scalars(
        select(PlotParcel)
        .where(PlotParcel.plot_id.in_(ids), PlotParcel.active)
        .order_by(PlotParcel.district, PlotParcel.parcel_number)
    ):
        parcels[parcel.plot_id].append(parcel)
    crops: dict[uuid.UUID, list[PlotCrop]] = {i: [] for i in ids}
    for crop in await session.scalars(
        select(PlotCrop).where(PlotCrop.plot_id.in_(ids)).order_by(PlotCrop.season.desc())
    ):
        crops[crop.plot_id].append(crop)
    seasons: dict[uuid.UUID, list[PlotSeason]] = {i: [] for i in ids}
    for row in await session.scalars(
        select(PlotSeason)
        .where(PlotSeason.plot_id.in_(ids), PlotSeason.active)
        .order_by(PlotSeason.season.desc())
    ):
        seasons[row.plot_id].append(row)
    return [_plot_out(p, parcels[p.id], crops[p.id], seasons[p.id]) for p in plots]


@router.get("/plots/{plot_id}")
async def get_plot(plot_id: uuid.UUID, _: AdminDep, session: SessionDep) -> PlotOut:
    return await _load_out(session, plot_id)


async def fill_sites(request: Request, session: SessionDep, plot_ids: set[uuid.UUID]) -> None:
    """A new plot without a Gewann gets it from the WFS (ADR-084); best effort."""
    settings: Settings = request.app.state.settings
    if settings.cadastre_auto_fetch:
        await fill_field_names(session, request.app.state.cadastre_transport, plot_ids)


class FieldNamesOut(BaseModel):
    filled: int
    failed: bool


@router.post("/plots/fill-field-names")
async def fill_plot_field_names(
    _: AdminDep, session: SessionDep, request: Request
) -> FieldNamesOut:
    """Gewann for every current plot without one, from the ALKIS WFS (ADR-084)."""
    report = await fill_field_names(session, request.app.state.cadastre_transport)
    await refresh_field_labels(session)
    await session.commit()
    return FieldNamesOut(filled=report.filled, failed=report.failed)


@router.post("/plots", status_code=status.HTTP_201_CREATED)
async def create_plot(
    body: PlotCreate, _: AdminDep, session: SessionDep, request: Request
) -> PlotOut:
    await _check_variety(session, body.variety_id)
    plot = _new_plot(body)
    plot.valid_from = body.valid_from or _today()
    await service.create_plot(session, plot, [p.to_input() for p in body.parcels], body.geometry)
    await fill_sites(request, session, {plot.id})
    await refresh_field_labels(session)
    await session.commit()
    return await _load_out(session, plot.id)


@router.patch("/plots/{plot_id}")
async def update_plot(
    plot_id: uuid.UUID, body: PlotUpdate, _: AdminDep, session: SessionDep
) -> PlotOut:
    plot = await _get_plot(session, plot_id, body.version)
    changes = body.model_dump(exclude_unset=True, exclude={"version"})
    if "variety_id" in changes:
        await _check_variety(session, changes["variety_id"])
    for field, value in changes.items():
        setattr(plot, field, value)
    await refresh_field_labels(session)
    await session.commit()
    return await _load_out(session, plot_id)


@router.put("/plots/{plot_id}/geometry")
async def update_geometry(
    plot_id: uuid.UUID, body: GeometryUpdate, _: AdminDep, session: SessionDep
) -> PlotOut:
    """Correct the outline of the current period; a real change starts a successor."""
    plot = await _get_plot(session, plot_id, body.version)
    await service.change_geometry(session, plot, body.geometry)
    await session.commit()
    return await _load_out(session, plot_id)


@router.put("/plots/{plot_id}/parcels")
async def update_parcels(
    plot_id: uuid.UUID, body: ParcelsUpdate, _: AdminDep, session: SessionDep, request: Request
) -> PlotOut:
    plot = await _get_plot(session, plot_id, body.version)
    await service.replace_parcels(session, plot, [p.to_input() for p in body.parcels])
    await fill_sites(request, session, {plot.id})
    await refresh_field_labels(session)
    await session.commit()
    return await _load_out(session, plot_id)


@router.post("/plots/{plot_id}/successor", status_code=status.HTTP_201_CREATED)
async def create_successor(
    plot_id: uuid.UUID, body: SuccessorCreate, _: AdminDep, session: SessionDep
) -> PlotOut:
    """New validity period, e.g. after clearing, replanting or a changed outline (ADR-021)."""
    plot = await _get_plot(session, plot_id, body.version)
    await _check_variety(session, body.variety_id)
    successor = await service.start_successor(
        session, plot, _new_plot(body), body.valid_from, body.geometry
    )
    await refresh_field_labels(session)
    await session.commit()
    return await _load_out(session, successor.id)


# --- crops of arable plots ---------------------------------------------------


class CropCreate(BaseModel):
    season: int = Field(ge=1900, le=2100)
    crop_eppo_code: str = Field(pattern=EPPO_PATTERN)
    crop_name: str = Field(min_length=1, max_length=200)
    purpose: str | None = Field(default=None, pattern=PURPOSE_PATTERN)
    notes: str | None = Field(default=None, max_length=2000)


class CropUpdate(BaseModel):
    version: int
    crop_eppo_code: str | None = Field(default=None, pattern=EPPO_PATTERN)
    crop_name: str | None = Field(default=None, min_length=1, max_length=200)
    # Left out, it stays with the same crop and goes with another one.
    purpose: str | None = Field(default=None, pattern=PURPOSE_PATTERN)
    notes: str | None = Field(default=None, max_length=2000)
    active: bool | None = None


def set_crop(crop: PlotCrop, values: dict[str, Any]) -> None:
    """Change what is given. Apps from before ADR-113 do not send the purpose: another
    crop drops it, the same one keeps it."""
    before = (crop.crop_eppo_code, crop.crop_name)
    for field, value in values.items():
        setattr(crop, field, value)
    if "purpose" not in values and (crop.crop_eppo_code, crop.crop_name) != before:
        crop.purpose = None


async def _commit_crop(session: SessionDep, crop: PlotCrop, before: set[str]) -> CropOut:
    try:
        await session.commit()
    except IntegrityError as exc:
        await session.rollback()
        raise ApiError(status.HTTP_409_CONFLICT, "season_taken") from exc
    await session.refresh(crop)
    out = crop_out(crop)
    await refresh_for_new_crops(session, before)
    return out


@router.post("/plots/{plot_id}/crops", status_code=status.HTTP_201_CREATED)
async def create_crop(
    plot_id: uuid.UUID, body: CropCreate, _: AdminDep, session: SessionDep
) -> CropOut:
    plot = await session.get(Plot, plot_id)
    if plot is None:
        raise ApiError(status.HTTP_404_NOT_FOUND, "plot_not_found")
    if plot.kind != PlotKind.arable:
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "crops_only_for_arable")
    before = await farm_crops(session)
    crop = PlotCrop(plot_id=plot_id, **body.model_dump())
    session.add(crop)
    return await _commit_crop(session, crop, before)


@router.patch("/plot-crops/{crop_id}")
async def update_crop(
    crop_id: uuid.UUID, body: CropUpdate, _: AdminDep, session: SessionDep
) -> CropOut:
    crop = await session.get(PlotCrop, crop_id)
    if crop is None:
        raise ApiError(status.HTTP_404_NOT_FOUND, "crop_not_found")
    if crop.version != body.version:
        raise ApiError(status.HTTP_409_CONFLICT, "version_conflict")
    before = await farm_crops(session)
    set_crop(crop, body.model_dump(exclude_unset=True, exclude={"version"}))
    return await _commit_crop(session, crop, before)
