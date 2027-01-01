"""Fertilising after the DüV for `admin` (ADR-091): fertilisers with their content,
Düngebedarfsermittlung, nitrate areas, records, evaluation and export. The fertilisers
of a task belong to the task (ADR-124); its form gets the limits from `/preview`.

Everything here answers only while the module "fertilising" is switched on.
Records may also come from devices by sync; here `admin` writes and corrects them
online, always as reversal plus new row (CLAUDE.md rule 2).
"""

import uuid
from collections.abc import Callable
from datetime import UTC, date, datetime
from decimal import Decimal
from enum import StrEnum
from typing import Annotated, Any
from zoneinfo import ZoneInfo

from fastapi import APIRouter, Depends, Query, Request, Response, status
from pydantic import BaseModel, Field, ValidationError, field_validator
from sqlalchemy import select

from app.api.v1.products import Density, PackageSize
from app.auth.deps import AdminDep, Principal, SessionDep, SettingsDep
from app.errors import ApiError
from app.farm import load_farm, load_modules
from app.fertilising import catalog as c
from app.fertilising import rules as r
from app.fertilising import zones
from app.fertilising.evaluation import (
    Nutrients,
    closed_period,
    evaluate,
    limits,
    need_result,
    needs_for,
    per_ha,
    plot_area,
    product_dose,
    valid_records,
)
from app.fertilising.export import to_pdf, to_xlsx, warning_text
from app.fertilising.from_plots import SuggestionStatus, inputs_for_season, suggest
from app.fertilising.need import InvalidInputs, NeedKind, catalog, compute
from app.fertilising.service import (
    apply_content,
    check_record,
    is_reversed,
    store_record,
    update_plan_status,
)
from app.models import (
    FertiliserNeed,
    FertiliserPlan,
    FertiliserPlanStatus,
    FertiliserRecord,
    FertiliserZone,
    NeedKindColumn,
    Plot,
    Product,
    ProductKind,
    ProductSource,
    ProductUnit,
    Task,
    User,
)
from app.plots.naming import plot_label
from app.reports.service import season_of
from app.sync.registry import FertiliserRecordPayload

BERLIN = ZoneInfo("Europe/Berlin")


async def _module_on(principal: AdminDep, session: SessionDep) -> Principal:
    modules, _ = await load_modules(session)
    if not modules.fertilising:
        raise ApiError(status.HTTP_404_NOT_FOUND, "module_off")
    return principal


FertDep = Annotated[Principal, Depends(_module_on)]

router = APIRouter(prefix="/admin/fertilising", tags=["fertilising"])

Season = Annotated[int, Query(ge=2000, le=2100)]
Text = Annotated[str, Field(max_length=5000)]
Content = Annotated[Decimal, Field(ge=0, le=100, max_digits=8, decimal_places=3)]
Effect = Annotated[Decimal, Field(ge=0, le=100, max_digits=5, decimal_places=1)]
KgHa = Annotated[Decimal, Field(ge=0, max_digits=7, decimal_places=1)]


def _today() -> date:
    return datetime.now(BERLIN).date()


def _unique(v: list[uuid.UUID]) -> list[uuid.UUID]:
    if len(set(v)) != len(v):
        raise ValueError("duplicate plot")
    return v


async def _plots(session: SessionDep, ids: list[uuid.UUID]) -> dict[uuid.UUID, Plot]:
    found = {p.id: p for p in await session.scalars(select(Plot).where(Plot.id.in_(ids)))}
    if len(found) != len(set(ids)):
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "plot_unknown")
    return found


def _check_version(row: Any, version: int) -> None:
    if row.version != version:
        raise ApiError(status.HTTP_409_CONFLICT, "version_conflict")


# catalogue and rules


@router.get("/catalog")
async def get_catalog(_: FertDep) -> dict[str, Any]:
    """Fields and options of the need sheets and the fertilisers of the RLP list."""
    return {
        "needs": catalog(),
        "fertilisers": [
            {
                "name": f.name,
                "n_per_dt": f.n,
                "n_effect_pct": f.n_effect_pct,
                "p2o5_per_dt": f.p2o5,
                "k2o_per_dt": f.k2o,
                "solid_organic": f.solid,
            }
            for f in c.FERTILISERS
        ],
    }


class RulesOut(BaseModel):
    season: int
    rules: dict[str, Any]
    defaults: dict[str, Any]
    overrides: dict[str, Any]
    version: int | None


@router.get("/rules")
async def get_rules(season: Season, _: FertDep, session: SessionDep) -> RulesOut:
    rules, overrides, version = await r.load(session, season)
    return RulesOut(
        season=season,
        rules=rules.model_dump(),
        defaults=r.DEFAULTS.model_dump(),
        overrides=overrides,
        version=version,
    )


@router.put("/rules")
async def put_rules(
    season: Season, body: r.RulesUpdate, principal: FertDep, session: SessionDep
) -> RulesOut:
    _rules, _overrides, version = await r.load(session, season)
    if version != body.version:
        raise ApiError(status.HTTP_409_CONFLICT, "version_conflict")
    try:
        await r.store(session, season, body.overrides)
    except ValidationError as exc:
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "rules_invalid", str(exc)) from exc
    await session.commit()
    return await get_rules(season, principal, session)


# fertilisers


class FertiliserIn(BaseModel):
    name: str = Field(min_length=1, max_length=200)
    n_per_dt: Content
    n_effect_pct: Effect = Decimal(100)
    p2o5_per_dt: Content = Decimal(0)
    k2o_per_dt: Content = Decimal(0)
    solid_organic: bool = False
    manufacturer: str | None = Field(default=None, max_length=200)
    notes: Text | None = None
    # How it is stocked (ADR-110); left as it is when not sent, as older apps do.
    unit: ProductUnit | None = None
    package_size: PackageSize | None = None
    density_kg_per_l: Density | None = None


STOCK_FIELDS = {"unit", "package_size", "density_kg_per_l"}


class FertiliserUpdate(FertiliserIn):
    version: int
    active: bool | None = None
    # Rewrite the records of this harvest year with the new content.
    apply_to_season: int | None = Field(default=None, ge=2000, le=2100)


class FertiliserOut(BaseModel):
    id: uuid.UUID
    name: str
    manufacturer: str | None
    n_per_dt: Decimal | None
    n_effect_pct: Decimal | None
    p2o5_per_dt: Decimal | None
    k2o_per_dt: Decimal | None
    solid_organic: bool
    notes: str | None
    unit: ProductUnit
    package_size: float | None
    density_kg_per_l: float | None
    active: bool
    version: int
    # Records rewritten by the last change.
    corrected: int = 0


def _fertiliser_out(p: Product, corrected: int = 0) -> FertiliserOut:
    out = FertiliserOut.model_validate(p, from_attributes=True)
    out.corrected = corrected
    return out


@router.get("/fertilisers")
async def list_fertilisers(_: FertDep, session: SessionDep) -> list[FertiliserOut]:
    rows = await session.scalars(
        select(Product).where(Product.kind == ProductKind.fertilizer).order_by(Product.name)
    )
    return [_fertiliser_out(p) for p in rows]


@router.post("/fertilisers", status_code=status.HTTP_201_CREATED)
async def create_fertiliser(body: FertiliserIn, _: FertDep, session: SessionDep) -> FertiliserOut:
    product = Product(
        kind=ProductKind.fertilizer,
        unit=body.unit or ProductUnit.kg,
        source=ProductSource.manual,
        **body.model_dump(exclude={"unit"}),
    )
    session.add(product)
    await session.commit()
    await session.refresh(product)
    return _fertiliser_out(product)


class FromCatalog(BaseModel):
    names: list[str] = Field(min_length=1, max_length=100)


@router.post("/fertilisers/from-catalog", status_code=status.HTTP_201_CREATED)
async def add_from_catalog(
    body: FromCatalog, _: FertDep, session: SessionDep
) -> list[FertiliserOut]:
    """Adds fertilisers of the RLP list; one with the same name is updated instead."""
    known = {f.name: f for f in c.FERTILISERS}
    unknown = [n for n in body.names if n not in known]
    if unknown:
        raise ApiError(
            status.HTTP_422_UNPROCESSABLE_CONTENT, "fertiliser_unknown", ", ".join(unknown)
        )
    existing = {
        p.name: p
        for p in await session.scalars(
            select(Product).where(Product.kind == ProductKind.fertilizer)
        )
    }
    out = []
    for name in dict.fromkeys(body.names):
        f = known[name]
        product = existing.get(name)
        if product is None:
            product = Product(
                kind=ProductKind.fertilizer,
                unit=ProductUnit.kg,
                source=ProductSource.manual,
                name=name,
            )
            session.add(product)
        product.n_per_dt = Decimal(str(f.n))
        product.n_effect_pct = Decimal(str(f.n_effect_pct))
        product.p2o5_per_dt = Decimal(str(f.p2o5))
        product.k2o_per_dt = Decimal(str(f.k2o))
        product.solid_organic = f.solid
        product.active = True
        out.append(product)
    await session.commit()
    for p in out:
        await session.refresh(p)
    return [_fertiliser_out(p) for p in out]


@router.patch("/fertilisers/{product_id}")
async def update_fertiliser(
    product_id: uuid.UUID, body: FertiliserUpdate, principal: FertDep, session: SessionDep
) -> FertiliserOut:
    product = await session.get(Product, product_id)
    if product is None or product.kind != ProductKind.fertilizer:
        raise ApiError(status.HTTP_404_NOT_FOUND, "product_not_found")
    _check_version(product, body.version)
    keep = STOCK_FIELDS - body.model_fields_set
    if body.unit is None:
        keep.add("unit")
    values = body.model_dump(exclude={"version", "active", "apply_to_season", *keep})
    for key, value in values.items():
        if getattr(product, key) != value:
            setattr(product, key, value)
    if body.active is not None and product.active != body.active:
        product.active = body.active
    await session.flush()
    corrected = 0
    if body.apply_to_season is not None:
        corrected = await apply_content(session, principal, product, body.apply_to_season)
    await session.commit()
    await session.refresh(product)
    return _fertiliser_out(product, corrected)


# nitrate and phosphate areas


class ZoneOut(BaseModel):
    plot_id: uuid.UUID
    plot_name: str
    nitrate_share: float | None
    phosphate_share: float | None
    nitrate_override: bool | None
    phosphate_override: bool | None
    nitrate: bool
    phosphate: bool
    checked_at: datetime | None


async def _current_plots(session: SessionDep) -> list[Plot]:
    return list(
        await session.scalars(
            select(Plot).where(Plot.active, Plot.valid_to.is_(None)).order_by(Plot.name)
        )
    )


@router.get("/zones")
async def list_zones(principal: FertDep, session: SessionDep) -> list[ZoneOut]:
    plots = await _current_plots(session)
    plots.sort(key=lambda p: plot_label(p, principal.user).lower())
    status_of = await zones.load(session, [p.id for p in plots])
    out = []
    for p in plots:
        z = status_of.get(p.id, zones.UNKNOWN)
        out.append(
            ZoneOut(
                plot_id=p.id,
                plot_name=plot_label(p, principal.user),
                nitrate_share=z.nitrate_share,
                phosphate_share=z.phosphate_share,
                nitrate_override=z.nitrate_override,
                phosphate_override=z.phosphate_override,
                nitrate=z.nitrate,
                phosphate=z.phosphate,
                checked_at=z.checked_at,
            )
        )
    return out


@router.post("/zones/refresh")
async def refresh_zones(request: Request, principal: FertDep, session: SessionDep) -> list[ZoneOut]:
    try:
        await zones.refresh(session, getattr(request.app.state, "zones_transport", None))
    except zones.ZonesUnavailable as exc:
        raise ApiError(status.HTTP_502_BAD_GATEWAY, "zones_unavailable") from exc
    await session.commit()
    return await list_zones(principal, session)


class ZoneOverride(BaseModel):
    # None: follow the map service again.
    nitrate_override: bool | None
    phosphate_override: bool | None


@router.put("/zones/{plot_id}")
async def override_zone(
    plot_id: uuid.UUID, body: ZoneOverride, principal: FertDep, session: SessionDep
) -> list[ZoneOut]:
    await _plots(session, [plot_id])
    zone = await session.get(FertiliserZone, plot_id)
    if zone is None:
        zone = FertiliserZone(plot_id=plot_id)
        session.add(zone)
    zone.nitrate_override = body.nitrate_override
    zone.phosphate_override = body.phosphate_override
    await session.commit()
    return await list_zones(principal, session)


# Düngebedarfsermittlung


class NeedIn(BaseModel):
    season: int = Field(ge=2000, le=2100)
    name: str = Field(min_length=1, max_length=200)
    kind: NeedKind
    plot_ids: list[uuid.UUID] = Field(min_length=1)
    inputs: dict[str, Any]
    n_limit_override: KgHa | None = None
    p2o5_override: KgHa | None = None
    determined_on: date | None = None
    notes: Text | None = None

    _plots_unique = field_validator("plot_ids")(_unique)


class NeedUpdate(NeedIn):
    version: int


class NeedPreview(BaseModel):
    season: int = Field(default=2000, ge=2000, le=2100)
    kind: NeedKind
    inputs: dict[str, Any]


class NeedOut(BaseModel):
    id: uuid.UUID
    season: int
    name: str
    kind: NeedKind
    plot_ids: list[uuid.UUID]
    inputs: dict[str, Any]
    n_limit_override: Decimal | None
    p2o5_override: Decimal | None
    determined_on: date | None
    notes: str | None
    version: int
    # computed with the rules of the season
    n_limit_computed: float | None
    p2o5_computed: float | None
    n_limit: float | None
    p2o5: float | None
    steps: list[tuple[str, float]]
    nmin_depth_cm: int | None
    area_m2: float


async def _need_out(session: SessionDep, need: FertiliserNeed) -> NeedOut:
    rules, _, _ = await r.load(session, need.season)
    result = need_result(need, rules)
    n_limit, p2o5 = limits(need, result)
    plots = {p.id: p for p in await session.scalars(select(Plot).where(Plot.id.in_(need.plot_ids)))}
    return NeedOut(
        id=need.id,
        season=need.season,
        name=need.name,
        kind=NeedKind(need.kind),
        plot_ids=need.plot_ids,
        inputs=need.inputs,
        n_limit_override=need.n_limit_override,
        p2o5_override=need.p2o5_override,
        determined_on=need.determined_on,
        notes=need.notes,
        version=need.version,
        n_limit_computed=result.n_limit if result else None,
        p2o5_computed=result.p2o5 if result else None,
        n_limit=n_limit,
        p2o5=p2o5,
        steps=result.steps if result else [],
        nmin_depth_cm=result.nmin_depth_cm if result else None,
        area_m2=sum(plot_area(p) for p in plots.values()),
    )


async def _validate_need(session: SessionDep, body: NeedIn) -> dict[str, Any]:
    await _plots(session, body.plot_ids)
    try:
        compute(body.kind, body.inputs)
    except InvalidInputs as exc:
        # A limit set by hand may stand without complete inputs.
        if body.n_limit_override is None:
            raise ApiError(
                status.HTTP_422_UNPROCESSABLE_CONTENT, "need_inputs_invalid", str(exc)
            ) from exc
    return body.inputs


@router.post("/needs/preview")
async def preview_need(body: NeedPreview, _: FertDep, session: SessionDep) -> dict[str, Any]:
    rules, _overrides, _version = await r.load(session, body.season)
    try:
        result = compute(body.kind, body.inputs, rules.vine_n_cap)
    except InvalidInputs as exc:
        raise ApiError(
            status.HTTP_422_UNPROCESSABLE_CONTENT, "need_inputs_invalid", str(exc)
        ) from exc
    return {
        "n_limit": result.n_limit,
        "p2o5": result.p2o5,
        "steps": result.steps,
        "nmin_depth_cm": result.nmin_depth_cm,
    }


class NeedSuggestIn(BaseModel):
    season: int = Field(ge=2000, le=2100)
    plot_ids: list[uuid.UUID] = Field(min_length=1)

    _plots_unique = field_validator("plot_ids")(_unique)


class SuggestionOut(BaseModel):
    status: SuggestionStatus
    value: str | None
    candidates: list[str]
    found: list[str]


class NeedSuggestOut(BaseModel):
    kind: NeedKind | None
    fields: dict[str, SuggestionOut]


@router.post("/needs/suggest")
async def suggest_need(body: NeedSuggestIn, _: FertDep, session: SessionDep) -> NeedSuggestOut:
    """What the plots' crops and yearly values say about a new need (ADR-109)."""
    plots = await _plots(session, body.plot_ids)
    result = await suggest(session, body.season, list(plots.values()))
    return NeedSuggestOut(
        kind=result.kind,
        fields={
            key: SuggestionOut(
                status=s.status, value=s.value, candidates=s.candidates, found=s.found
            )
            for key, s in result.fields.items()
        },
    )


@router.get("/needs")
async def list_needs(season: Season, _: FertDep, session: SessionDep) -> list[NeedOut]:
    rows = await session.scalars(
        select(FertiliserNeed)
        .where(FertiliserNeed.season == season, FertiliserNeed.active)
        .order_by(FertiliserNeed.name)
    )
    return [await _need_out(session, n) for n in rows]


@router.post("/needs", status_code=status.HTTP_201_CREATED)
async def create_need(body: NeedIn, _: FertDep, session: SessionDep) -> NeedOut:
    inputs = await _validate_need(session, body)
    need = FertiliserNeed(
        **body.model_dump(exclude={"kind", "inputs"}),
        kind=NeedKindColumn(body.kind.value),
        inputs=inputs,
    )
    session.add(need)
    await session.commit()
    await session.refresh(need)
    return await _need_out(session, need)


async def _get_need(session: SessionDep, need_id: uuid.UUID) -> FertiliserNeed:
    need = await session.get(FertiliserNeed, need_id)
    if need is None or not need.active:
        raise ApiError(status.HTTP_404_NOT_FOUND, "need_not_found")
    return need


@router.put("/needs/{need_id}")
async def update_need(
    need_id: uuid.UUID, body: NeedUpdate, _: FertDep, session: SessionDep
) -> NeedOut:
    need = await _get_need(session, need_id)
    _check_version(need, body.version)
    inputs = await _validate_need(session, body)
    for key, value in body.model_dump(exclude={"version", "kind", "inputs"}).items():
        if getattr(need, key) != value:
            setattr(need, key, value)
    if need.kind != body.kind.value:
        need.kind = NeedKindColumn(body.kind.value)
    if need.inputs != inputs:
        need.inputs = inputs
    await session.commit()
    await session.refresh(need)
    return await _need_out(session, need)


@router.delete("/needs/{need_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_need(need_id: uuid.UUID, _: FertDep, session: SessionDep) -> None:
    need = await _get_need(session, need_id)
    need.active = False
    await session.commit()


class NeedCopy(BaseModel):
    from_season: int = Field(ge=2000, le=2100)
    to_season: int = Field(ge=2000, le=2100)
    # Asks for `NeedCopyOut`; apps before ADR-109 get the plain list.
    report: bool = False
    # Answers for units skipped before, by the id of the old need and field. Then only
    # these units are copied (ADR-111).
    choices: dict[uuid.UUID, dict[str, str]] | None = None


class NeedChoice(BaseModel):
    # The options that fit what the plots say (`found`).
    candidates: list[str]
    found: list[str]
    # What the old need said, if it is among them.
    previous: str | None


class NeedSkipped(BaseModel):
    name: str
    # E.g. "crop_missing", "previous_crop_choose", "kind_changed".
    reasons: list[str]
    # The old need.
    need_id: uuid.UUID
    # Set when nothing but these choices is missing: send them as `choices`.
    fields: dict[str, NeedChoice] = {}


class NeedCopyOut(BaseModel):
    needs: list[NeedOut]
    # Units of the old year that must be entered anew.
    skipped: list[NeedSkipped]


@router.post("/needs/copy")
async def copy_needs(
    body: NeedCopy, _: FertDep, session: SessionDep
) -> list[NeedOut] | NeedCopyOut:
    """Starts a harvest year from the units of another; Nmin and dates are left empty
    because they must be determined anew. Crops come from the plots' data of the new
    year; a unit where they are not clear is not copied (ADR-109)."""
    taken = set(
        await session.scalars(
            select(FertiliserNeed.name).where(
                FertiliserNeed.season == body.to_season, FertiliserNeed.active
            )
        )
    )
    current = {p.id: p for p in await _current_plots(session)}
    skipped = []
    for old in await session.scalars(
        select(FertiliserNeed)
        .where(FertiliserNeed.season == body.from_season, FertiliserNeed.active)
        .order_by(FertiliserNeed.name)
    ):
        if old.name in taken or (body.choices is not None and old.id not in body.choices):
            continue
        plot_ids = [p for p in old.plot_ids if p in current]
        if not plot_ids:
            continue
        inputs, reasons, open_fields = await inputs_for_season(
            session,
            body.to_season,
            NeedKind(old.kind),
            old.inputs,
            [current[p] for p in plot_ids],
            (body.choices or {}).get(old.id),
        )
        if reasons:
            skipped.append(
                NeedSkipped(
                    name=old.name,
                    reasons=reasons,
                    need_id=old.id,
                    fields={
                        key: NeedChoice(
                            candidates=s.candidates,
                            found=s.found,
                            previous=before
                            if (before := old.inputs.get(key)) in s.candidates
                            else None,
                        )
                        for key, s in open_fields.items()
                    },
                )
            )
            continue
        session.add(
            FertiliserNeed(
                season=body.to_season,
                name=old.name,
                kind=old.kind,
                plot_ids=plot_ids,
                inputs=inputs,
                notes=old.notes,
            )
        )
    await session.commit()
    needs = await list_needs(body.to_season, _, session)
    return NeedCopyOut(needs=needs, skipped=skipped) if body.report else needs


# what a task or plan brings per plot


class PreviewMaterial(BaseModel):
    product_id: uuid.UUID
    amount_per_ha: Annotated[Decimal, Field(gt=0, max_digits=10, decimal_places=4)]


class PreviewIn(BaseModel):
    # The day planned or, for work already done, the day it was applied.
    planned_date: date
    plot_ids: list[uuid.UUID] = Field(min_length=1, max_length=1000)
    # In kg per ha; none yet shows what is left without them.
    materials: list[PreviewMaterial] = Field(default_factory=list, max_length=50)
    # Records of this task are not counted as applied: they are what is planned here.
    task_id: uuid.UUID | None = None

    _plots_unique = field_validator("plot_ids")(_unique)

    @field_validator("materials")
    @classmethod
    def _products_unique(cls, v: list[PreviewMaterial]) -> list[PreviewMaterial]:
        if len({m.product_id for m in v}) != len(v):
            raise ValueError("products must be unique")
        return v


class PlanIn(BaseModel):
    """Only for the preview of apps from before ADR-124."""

    planned_date: date
    plot_ids: list[uuid.UUID] = Field(min_length=1)
    product_id: uuid.UUID
    amount_kg_per_ha: Annotated[Decimal, Field(gt=0, max_digits=9, decimal_places=2)]

    _plots_unique = field_validator("plot_ids")(_unique)


class PlanPlot(BaseModel):
    plot_id: uuid.UUID
    plot_name: str
    area_m2: float
    amount_kg: float
    need_name: str | None
    n_limit: float | None
    p2o5_limit: float | None
    applied: dict[str, float]
    planned: dict[str, float]
    remaining_n: float | None
    remaining_p2o5: float | None
    recorded: bool
    warnings: list[dict[str, Any]]


class PlanOut(BaseModel):
    id: uuid.UUID
    planned_date: date
    plot_ids: list[uuid.UUID]
    product_id: uuid.UUID
    product_name: str
    amount_kg_per_ha: Decimal
    notes: str | None
    status: FertiliserPlanStatus
    version: int
    total_kg: float
    plots: list[PlanPlot]


async def _check_product(session: SessionDep, product_id: uuid.UUID) -> Product:
    product = await session.get(Product, product_id)
    if product is None or product.kind != ProductKind.fertilizer:
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "product_unknown")
    return product


async def _plan_plots(
    session: SessionDep,
    user: User,
    planned_date: date,
    plot_ids: list[uuid.UUID],
    materials: list[tuple[Product, Decimal]],
    own: Callable[[FertiliserRecord], bool] = lambda _: False,
) -> list[PlanPlot]:
    """Limits, what is applied and what the materials bring, per plot. `own` marks the
    records of this plan or task."""
    season = season_of(planned_date)
    rules, _, _ = await r.load(session, season)
    plots = await _plots(session, plot_ids)
    needs = await needs_for(session, season, plot_ids)
    records = await valid_records(session, season, plot_ids)
    # Of any harvest year, like the plan's status: a record may count for the next one.
    recorded = {x.plot_id for x in await valid_records(session, None, plot_ids) if own(x)}
    applied: dict[uuid.UUID, Nutrients] = {p: Nutrients() for p in plot_ids}
    for x in records:
        if not own(x):
            applied[x.plot_id].add(per_ha(x))
    dose = Nutrients()
    for product, amount in materials:
        dose.add(product_dose(amount, product))
    total_amount = float(sum(amount for _, amount in materials))
    zone = await zones.load(session, plot_ids)
    out = []
    for plot_id in plot_ids:
        plot = plots[plot_id]
        need = needs.get(plot_id)
        n_limit = p_limit = None
        if need is not None:
            n_limit, p_limit = limits(need, need_result(need, rules))
        before = applied[plot_id]
        warnings = []
        if need is None:
            warnings.append({"code": "no_need", "params": {}})
        if n_limit is not None and before.n_available + dose.n_available > n_limit + 0.5:
            warnings.append(
                {
                    "code": "n_limit_exceeded",
                    "params": {
                        "applied": round(before.n_available + dose.n_available, 1),
                        "limit": n_limit,
                    },
                }
            )
        yellow = zone.get(plot_id, zones.UNKNOWN).phosphate
        if yellow and p_limit is not None and before.p2o5 + dose.p2o5 > p_limit + 0.5:
            warnings.append(
                {
                    "code": "p2o5_exceeded",
                    "params": {"applied": round(before.p2o5 + dose.p2o5, 1), "limit": p_limit},
                }
            )
        kind = str(need.kind) if need else str(plot.kind)
        nitrate = zone.get(plot_id, zones.UNKNOWN).nitrate
        for product, _ in materials:
            period = closed_period(rules, kind, nitrate, product.solid_organic)
            warning = {
                "code": "closed_period",
                "params": {"start": period.start, "end": period.end},
            }
            closed = (product.n_per_dt or 0) > 0 and r.in_period(planned_date, period)
            if closed and warning not in warnings:
                warnings.append(warning)
        area = plot_area(plot)
        out.append(
            PlanPlot(
                plot_id=plot_id,
                plot_name=plot_label(plot, user),
                area_m2=area,
                amount_kg=round(total_amount * area / 10_000, 1),
                need_name=need.name if need else None,
                n_limit=n_limit,
                p2o5_limit=p_limit,
                applied=before.rounded(),
                planned=dose.rounded(),
                remaining_n=None
                if n_limit is None
                else round(n_limit - before.n_available - dose.n_available, 1),
                remaining_p2o5=None
                if p_limit is None
                else round(p_limit - before.p2o5 - dose.p2o5, 1),
                recorded=plot_id in recorded,
                warnings=warnings,
            )
        )
    return out


async def _plan_out(session: SessionDep, user: User, plan: FertiliserPlan) -> PlanOut:
    product = await _check_product(session, plan.product_id)
    plots = await _plan_plots(
        session,
        user,
        plan.planned_date,
        plan.plot_ids,
        [(product, plan.amount_kg_per_ha)],
        lambda x: x.plan_id == plan.id,
    )
    return PlanOut(
        id=plan.id,
        planned_date=plan.planned_date,
        plot_ids=plan.plot_ids,
        product_id=plan.product_id,
        product_name=product.name,
        amount_kg_per_ha=plan.amount_kg_per_ha,
        notes=plan.notes,
        status=plan.status,
        version=plan.version,
        total_kg=round(sum(p.amount_kg for p in plots), 1),
        plots=plots,
    )


@router.post("/preview")
async def preview(body: PreviewIn, principal: FertDep, session: SessionDep) -> list[PlanPlot]:
    """What the fertilisers of a task bring per plot, for its form (ADR-124)."""
    products = {
        p.id: p
        for p in await session.scalars(
            select(Product).where(Product.id.in_([m.product_id for m in body.materials]))
        )
    }
    if len(products) != len(body.materials):
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "product_not_found")
    if any(p.kind != ProductKind.fertilizer for p in products.values()):
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "product_not_fertiliser")
    materials = [(products[m.product_id], m.amount_per_ha) for m in body.materials]
    if body.task_id is None:
        return await _plan_plots(
            session, principal.user, body.planned_date, body.plot_ids, materials
        )
    task = await session.get(Task, body.task_id)
    if task is None:
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "task_not_found")
    plan_id = task.fertiliser_plan_id
    return await _plan_plots(
        session,
        principal.user,
        body.planned_date,
        body.plot_ids,
        materials,
        # Records of older apps may name only the plan the task was converted from.
        lambda x: x.task_id == task.id or (plan_id is not None and x.plan_id == plan_id),
    )


@router.post("/plans/preview")
async def preview_plan(body: PlanIn, principal: FertDep, session: SessionDep) -> list[PlanPlot]:
    product = await _check_product(session, body.product_id)
    return await _plan_plots(
        session,
        principal.user,
        body.planned_date,
        body.plot_ids,
        [(product, body.amount_kg_per_ha)],
    )


@router.get("/plans")
async def list_plans(principal: FertDep, session: SessionDep) -> list[PlanOut]:
    rows = await session.scalars(
        select(FertiliserPlan)
        .where(FertiliserPlan.active)
        .order_by(FertiliserPlan.planned_date.desc())
    )
    return [await _plan_out(session, principal.user, p) for p in rows]


@router.post("/plans")
@router.put("/plans/{plan_id}")
@router.patch("/plans/{plan_id}")
async def write_plan(_: FertDep) -> None:
    """Whatever an app from before ADR-124 sends: fertilisers belong to the task now."""
    raise ApiError(status.HTTP_410_GONE, "plans_replaced")


# records


class RecordIn(BaseModel):
    id: uuid.UUID
    plot_id: uuid.UUID
    product_id: uuid.UUID
    applied_on: date
    season: int = Field(ge=2000, le=2100)
    amount_kg_per_ha: Annotated[Decimal, Field(ge=0, max_digits=9, decimal_places=2)]
    # Empty: the whole plot.
    area_m2: Annotated[Decimal, Field(gt=0, max_digits=12, decimal_places=1)] | None = None
    plan_id: uuid.UUID | None = None
    # The task it was done for; a correction without it keeps that of the original.
    task_id: uuid.UUID | None = None
    applicator_user_id: uuid.UUID
    notes: Text | None = None


class RecordCorrection(RecordIn):
    """The record as it should read; replaces `corrects_id`."""


class RecordReversal(BaseModel):
    id: uuid.UUID


class RecordOut(BaseModel):
    id: uuid.UUID
    plot_id: uuid.UUID
    plot_name: str
    product_id: uuid.UUID
    product_name: str
    applied_on: date
    season: int
    amount_kg_per_ha: Decimal
    area_m2: Decimal
    amount_kg: float
    plan_id: uuid.UUID | None
    task_id: uuid.UUID | None
    applicator_user_id: uuid.UUID
    applicator_name: str
    notes: str | None
    corrects_id: uuid.UUID | None
    nutrients: dict[str, float]
    warnings: list[dict[str, Any]]
    warning_texts: list[str]
    created_at: datetime


async def _store(
    session: SessionDep,
    principal: Principal,
    body: RecordIn,
    corrects_id: uuid.UUID | None = None,
    is_reversal: bool = False,
    task_id: uuid.UUID | None = None,
) -> None:
    if await session.get(FertiliserRecord, body.id) is not None:
        raise ApiError(status.HTTP_409_CONFLICT, "record_exists")
    plot = await session.get(Plot, body.plot_id)
    if plot is None:
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "plot_unknown")
    payload = FertiliserRecordPayload(
        corrects_id=corrects_id,
        is_reversal=is_reversal,
        plot_id=body.plot_id,
        product_id=body.product_id,
        applied_on=body.applied_on,
        season=body.season,
        amount_kg_per_ha=body.amount_kg_per_ha,
        area_m2=body.area_m2 if body.area_m2 is not None else Decimal(str(plot_area(plot))),
        plan_id=body.plan_id,
        task_id=task_id,
        applicator_user_id=body.applicator_user_id,
        notes=body.notes,
    )
    reason = await check_record(session, principal, payload)
    if reason is not None:
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, reason)
    await store_record(session, principal, body.id, payload)


async def _records_out(session: SessionDep, season: int, user: User) -> list[RecordOut]:
    ev = await evaluate(session, season, _today(), user)
    users = {u.id: u.display_name for u in await session.scalars(select(User))}
    out = []
    for x in reversed(ev.records):
        warnings = ev.record_warnings.get(x.id, [])
        out.append(
            RecordOut(
                id=x.id,
                plot_id=x.plot_id,
                plot_name=ev.plot_names.get(x.plot_id, ""),
                product_id=x.product_id,
                product_name=x.product_name,
                applied_on=x.applied_on,
                season=x.season,
                amount_kg_per_ha=x.amount_kg_per_ha,
                area_m2=x.area_m2,
                amount_kg=round(float(x.amount_kg_per_ha) * float(x.area_m2) / 10_000, 1),
                plan_id=x.plan_id,
                task_id=x.task_id,
                applicator_user_id=x.applicator_user_id,
                applicator_name=users.get(x.applicator_user_id, ""),
                notes=x.notes,
                corrects_id=x.corrects_id,
                nutrients=per_ha(x).rounded(),
                warnings=[w.out() for w in warnings],
                warning_texts=[warning_text(w) for w in warnings],
                created_at=x.created_at,
            )
        )
    return out


@router.get("/records")
async def list_records(season: Season, principal: FertDep, session: SessionDep) -> list[RecordOut]:
    return await _records_out(session, season, principal.user)


@router.post("/records", status_code=status.HTTP_201_CREATED)
async def create_record(body: RecordIn, principal: FertDep, session: SessionDep) -> RecordOut:
    await _store(session, principal, body, task_id=body.task_id)
    await session.commit()
    return next(
        x for x in await _records_out(session, body.season, principal.user) if x.id == body.id
    )


async def _reverse(
    session: SessionDep, principal: Principal, record_id: uuid.UUID, reversal_id: uuid.UUID
) -> FertiliserRecord:
    original = await session.get(FertiliserRecord, record_id)
    if original is None or original.is_reversal:
        raise ApiError(status.HTTP_404_NOT_FOUND, "record_not_found")
    if await is_reversed(session, original.id):
        raise ApiError(status.HTTP_409_CONFLICT, "already_reversed")
    await _store(
        session,
        principal,
        RecordIn(
            id=reversal_id,
            plot_id=original.plot_id,
            product_id=original.product_id,
            applied_on=original.applied_on,
            season=original.season,
            amount_kg_per_ha=original.amount_kg_per_ha,
            area_m2=original.area_m2,
            plan_id=original.plan_id,
            applicator_user_id=original.applicator_user_id,
            notes=original.notes,
        ),
        corrects_id=original.id,
        is_reversal=True,
        task_id=original.task_id,
    )
    return original


@router.post("/records/{record_id}/correct")
async def correct_record(
    record_id: uuid.UUID,
    body: RecordCorrection,
    principal: FertDep,
    session: SessionDep,
    reversal_id: Annotated[uuid.UUID, Query()],
) -> RecordOut:
    """Changing a record: reversal of the old one plus the record as it should read."""
    original = await _reverse(session, principal, record_id, reversal_id)
    task_id = body.task_id or original.task_id
    await _store(session, principal, body, corrects_id=original.id, task_id=task_id)
    if original.plan_id is not None and original.plan_id != body.plan_id:
        await update_plan_status(session, original.plan_id)
    await session.commit()
    return next(
        x for x in await _records_out(session, body.season, principal.user) if x.id == body.id
    )


@router.post("/records/{record_id}/reverse", status_code=status.HTTP_204_NO_CONTENT)
async def reverse_record(
    record_id: uuid.UUID, body: RecordReversal, principal: FertDep, session: SessionDep
) -> None:
    await _reverse(session, principal, record_id, body.id)
    await session.commit()


# evaluation and export


@router.get("/evaluation")
async def get_evaluation(season: Season, principal: FertDep, session: SessionDep) -> dict[str, Any]:
    ev = await evaluate(session, season, _today(), principal.user)
    return {
        "season": season,
        "rules": ev.rules.model_dump(),
        "units": [
            {
                "need_id": u.need.id,
                "name": u.need.name,
                "kind": str(u.need.kind),
                "area_m2": u.area_m2,
                "red_area_m2": u.red_area_m2,
                "n_limit": u.n_limit,
                "p2o5_limit": u.p2o5_limit,
                "applied": u.applied.rounded(),
                "warnings": [w.out() for w in u.warnings],
                "warning_texts": [warning_text(w) for w in u.warnings],
            }
            for u in ev.units
        ],
        "red": ev.red,
        "farm": ev.farm,
        "by_kind": ev.by_kind,
        "warnings": [w.out() for w in ev.warnings],
        "warning_texts": [warning_text(w) for w in ev.warnings],
    }


class ExportFormat(StrEnum):
    pdf = "pdf"
    xlsx = "xlsx"


MEDIA_TYPES = {
    ExportFormat.pdf: "application/pdf",
    ExportFormat.xlsx: "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
}


@router.get("/export")
async def export(
    season: Season,
    principal: FertDep,
    session: SessionDep,
    settings: SettingsDep,
    format: ExportFormat = ExportFormat.pdf,
) -> Response:
    ev = await evaluate(session, season, _today(), principal.user)
    farm, _version = await load_farm(session, settings.farm_name)
    users = {u.id: u.display_name for u in await session.scalars(select(User))}
    created = datetime.now(UTC)
    body = (to_pdf if format == ExportFormat.pdf else to_xlsx)(ev, farm, users, created)
    return Response(
        body,
        media_type=MEDIA_TYPES[format],
        headers={"Content-Disposition": f'attachment; filename="duengung_{season}.{format.value}"'},
    )
