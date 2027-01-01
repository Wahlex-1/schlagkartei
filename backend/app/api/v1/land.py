"""Land of the farm for `admin`: parcels, lessors, leases, plough swaps and the
agreements behind them (ADR-089).

An optional module; while it is off every request here answers 404 `module_off`.
Online only (rule 4). The Weingut sync on the iMac may write here too (ADR-064).
"""

import uuid
from collections import defaultdict
from datetime import date, datetime
from decimal import Decimal
from typing import Annotated, Any
from zoneinfo import ZoneInfo

from fastapi import APIRouter, Depends, Query, Request, status
from fastapi.responses import FileResponse
from pydantic import BaseModel, Field, model_validator
from sqlalchemy import or_, select
from sqlalchemy.ext.asyncio import AsyncSession

from app import geo
from app.auth.deps import AdminDep, Principal, SessionDep, SettingsDep
from app.cadastre.auto import fetch_missing_districts
from app.config import Settings
from app.errors import ApiError
from app.farm import load_modules
from app.land import files
from app.land.terms import LeaseStatus, due_on, next_payday, terms, yearly_rent
from app.models import (
    Agreement,
    AgreementFile,
    AgreementKind,
    CadastralParcel,
    CompensationPayer,
    District,
    LandParcel,
    Lease,
    Lessor,
    MasterDataMixin,
    Plot,
    PlotParcel,
    PloughSwap,
    Tenure,
    User,
)
from app.plots import service as plots
from app.plots.naming import plot_label

BERLIN = ZoneInfo("Europe/Berlin")
PREFIX = "/admin/land"


async def _module_on(principal: AdminDep, session: SessionDep) -> Principal:
    modules, _ = await load_modules(session)
    if not modules.leases:
        raise ApiError(status.HTTP_404_NOT_FOUND, "module_off")
    return principal


LandDep = Annotated[Principal, Depends(_module_on)]

router = APIRouter(prefix=PREFIX, tags=["land"])


def _today() -> date:
    return datetime.now(BERLIN).date()


Text = Annotated[str, Field(max_length=5000)]
Money = Annotated[Decimal, Field(ge=0, max_digits=12, decimal_places=2)]
Area = Annotated[Decimal, Field(gt=0, max_digits=12, decimal_places=1)]


# --- output ----------------------------------------------------------------------


class ParcelOut(BaseModel):
    id: uuid.UUID
    cadastral_parcel_id: str | None
    district_number: str
    district: str
    flur: int
    parcel_number: str
    area_m2: Decimal | None
    tenure: Tenure
    note: str | None
    geometry: dict[str, Any] | None
    # Current plots on the parcel, by name.
    plots: list[str]
    version: int


class LessorOut(BaseModel):
    id: uuid.UUID
    name: str
    address: str | None
    phone: str | None
    email: str | None
    note: str | None
    version: int


class FileOut(BaseModel):
    id: uuid.UUID
    agreement_id: uuid.UUID
    filename: str
    content_type: str
    size_bytes: int
    created_at: datetime
    version: int


class AgreementOut(BaseModel):
    id: uuid.UUID
    kind: AgreementKind
    title: str
    partner: str | None
    concluded_on: date | None
    note: str | None
    superseded: bool
    files: list[FileOut]
    version: int


class LeaseOut(BaseModel):
    id: uuid.UUID
    land_parcel_id: uuid.UUID
    lessor_id: uuid.UUID | None
    agreement_id: uuid.UUID | None
    starts_on: date | None
    ends_on: date | None
    renews_years: int | None
    notice_months: int | None
    rent_per_a: Decimal | None
    rent_per_year: Decimal | None
    leased_area_m2: Decimal | None
    note: str | None
    version: int
    # Derived.
    status: LeaseStatus
    current_end: date | None
    notice_by: date | None
    yearly_rent: Decimal | None


class SwapOut(BaseModel):
    id: uuid.UUID
    given_parcel_id: uuid.UUID | None
    received_parcel_id: uuid.UUID | None
    partner: str | None
    agreement_id: uuid.UUID | None
    starts_on: date | None
    ends_on: date | None
    given_area_m2: Decimal | None
    received_area_m2: Decimal | None
    compensation_per_year: Decimal | None
    compensation_payer: CompensationPayer | None
    note: str | None
    version: int
    # Ended by its end date.
    ended: bool


class LandOut(BaseModel):
    parcels: list[ParcelOut]
    lessors: list[LessorOut]
    agreements: list[AgreementOut]
    leases: list[LeaseOut]
    swaps: list[SwapOut]
    today: date


def _fields(model: type[BaseModel], row: Any, **extra: Any) -> dict[str, Any]:
    return {
        **{f: getattr(row, f) for f in model.model_fields if f not in extra and hasattr(row, f)},
        **extra,
    }


def _lease_out(lease: Lease, parcel_area: Decimal | None, today: date) -> LeaseOut:
    t = terms(lease, today)
    return LeaseOut(
        **_fields(
            LeaseOut,
            lease,
            status=t.status,
            current_end=t.end,
            notice_by=t.notice_by,
            yearly_rent=yearly_rent(lease, parcel_area),
        )
    )


def _swap_out(swap: PloughSwap, today: date) -> SwapOut:
    return SwapOut(
        **_fields(SwapOut, swap, ended=swap.ends_on is not None and swap.ends_on < today)
    )


async def _plot_names(session: AsyncSession, user: User) -> dict[tuple[str, str], list[str]]:
    """Current plots by parcel, keyed by Kennzeichen and by district and number, with
    the names `user` chose to see (ADR-052)."""
    rows = await session.execute(
        select(
            PlotParcel.cadastral_parcel_id,
            PlotParcel.district_number,
            PlotParcel.parcel_number,
            Plot,
        )
        .join(Plot, Plot.id == PlotParcel.plot_id)
        .where(PlotParcel.active, Plot.active, Plot.valid_to.is_(None))
    )
    names: dict[tuple[str, str], list[str]] = defaultdict(list)
    labelled = [(k, d, n, plot_label(plot, user)) for k, d, n, plot in rows]
    for kennzeichen, district, number, name in sorted(labelled, key=lambda x: x[3].lower()):
        keys = [("id", kennzeichen)] if kennzeichen else []
        keys.append((district, number))
        for key in keys:
            if name not in names[key]:
                names[key].append(name)
    return names


def _parcel_out(p: LandParcel, names: dict[tuple[str, str], list[str]]) -> ParcelOut:
    plot_names = names.get(("id", p.cadastral_parcel_id or ""), []) or names.get(
        (p.district_number, p.parcel_number), []
    )
    return ParcelOut(**_fields(ParcelOut, p, geometry=geo.geojson_of(p.geometry), plots=plot_names))


async def _active(session: AsyncSession, model: type[Any]) -> list[Any]:
    return list(await session.scalars(select(model).where(model.active)))


@router.get("")
async def overview(principal: LandDep, session: SessionDep) -> LandOut:
    """Everything for map and lists in one answer; a farm has a few hundred parcels."""
    today = _today()
    parcels = await _active(session, LandParcel)
    areas = {p.id: p.area_m2 for p in parcels}
    names = await _plot_names(session, principal.user)
    files_by: dict[uuid.UUID, list[FileOut]] = defaultdict(list)
    for f in await session.scalars(
        select(AgreementFile).where(AgreementFile.active).order_by(AgreementFile.created_at)
    ):
        files_by[f.agreement_id].append(FileOut.model_validate(f, from_attributes=True))
    return LandOut(
        parcels=[
            _parcel_out(p, names)
            for p in sorted(parcels, key=lambda p: (p.district, _number_key(p.parcel_number)))
        ],
        lessors=[
            LessorOut.model_validate(r, from_attributes=True)
            for r in sorted(await _active(session, Lessor), key=lambda r: r.name.casefold())
        ],
        agreements=[
            AgreementOut(**_fields(AgreementOut, a, files=files_by[a.id]))
            for a in sorted(await _active(session, Agreement), key=lambda a: a.title.casefold())
        ],
        leases=[
            _lease_out(lease, areas.get(lease.land_parcel_id), today)
            for lease in await _active(session, Lease)
        ],
        swaps=[_swap_out(s, today) for s in await _active(session, PloughSwap)],
        today=today,
    )


def _number_key(number: str) -> tuple[int, int, str]:
    head, _, tail = number.partition("/")
    try:
        return int(head), int(tail or 0), number
    except ValueError:
        return 1 << 30, 0, number


# --- changes -----------------------------------------------------------------------


async def _get(session: AsyncSession, model: type[Any], row_id: uuid.UUID) -> Any:
    row = await session.get(model, row_id)
    if row is None or not row.active:
        raise ApiError(status.HTTP_404_NOT_FOUND, "not_found")
    return row


async def _check_version(row: MasterDataMixin, version: int) -> None:
    if row.version != version:
        raise ApiError(status.HTTP_409_CONFLICT, "version_conflict")


async def _save(session: AsyncSession, row: Any) -> Any:
    session.add(row)
    await session.commit()
    await session.refresh(row)
    return row


def _apply(row: Any, changes: dict[str, Any]) -> None:
    for name, value in changes.items():
        setattr(row, name, value.strip() or None if isinstance(value, str) else value)


async def _new_id(session: AsyncSession, model: type[Any], row_id: uuid.UUID | None) -> None:
    """A client may bring its own id, so repeating a request does not book twice."""
    if row_id is not None and await session.get(model, row_id) is not None:
        raise ApiError(status.HTTP_409_CONFLICT, "id_taken")


# parcels


class ParcelCreate(BaseModel):
    id: uuid.UUID | None = None
    # Either the Kennzeichen, or district and number (looked up, fetched if missing).
    cadastral_parcel_id: str | None = Field(default=None, max_length=20)
    district_number: str | None = Field(default=None, max_length=8)
    parcel_number: str | None = Field(default=None, max_length=32)
    flur: int | None = None
    # Outside the cadastre: name of the district and the area by hand.
    district: str | None = Field(default=None, max_length=200)
    area_m2: Area | None = None
    tenure: Tenure
    note: Text | None = None

    @model_validator(mode="after")
    def _named(self) -> "ParcelCreate":
        if self.cadastral_parcel_id is None and not (self.district_number and self.parcel_number):
            raise ValueError("cadastral_parcel_id or district_number and parcel_number")
        return self


class ParcelUpdate(BaseModel):
    version: int
    tenure: Tenure | None = None
    area_m2: Area | None = None
    note: Text | None = None


async def _cadastral(
    session: AsyncSession, request: Request, body: ParcelCreate
) -> CadastralParcel | None:
    if body.cadastral_parcel_id is not None:
        parcel = await session.get(CadastralParcel, body.cadastral_parcel_id)
        if parcel is None:
            raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "parcel_not_found")
        return parcel
    assert body.district_number is not None  # noqa: S101
    assert body.parcel_number is not None  # noqa: S101
    settings: Settings = request.app.state.settings
    if settings.cadastre_auto_fetch and await session.get(District, body.district_number) is None:
        await fetch_missing_districts(
            session, {body.district_number}, request.app.state.cadastre_transport
        )
    found, _ = await plots.find_parcels(session, body.district_number, [body.parcel_number])
    if body.flur is not None:
        found = [p for p in found if p.flur == body.flur]
    if len(found) > 1:
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "parcel_ambiguous")
    return found[0] if found else None


@router.post("/parcels", status_code=status.HTTP_201_CREATED)
async def create_parcel(
    body: ParcelCreate, principal: LandDep, session: SessionDep, request: Request
) -> ParcelOut:
    await _new_id(session, LandParcel, body.id)
    cadastral = await _cadastral(session, request, body)
    if cadastral is not None:
        taken = await session.scalar(
            select(LandParcel).where(
                LandParcel.active, LandParcel.cadastral_parcel_id == cadastral.id
            )
        )
        if taken is not None:
            raise ApiError(status.HTTP_409_CONFLICT, "parcel_exists")
        district = await session.get(District, cadastral.district_number)
        row = LandParcel(
            cadastral_parcel_id=cadastral.id,
            district_number=cadastral.district_number,
            district=district.name if district else body.district or cadastral.district_number,
            flur=cadastral.flur,
            parcel_number=cadastral.label,
            area_m2=body.area_m2 or cadastral.area_m2_official,
            geometry=cadastral.geometry,
        )
    else:
        district = await session.get(District, body.district_number)
        name = district.name if district else body.district
        if name is None or body.area_m2 is None:
            # Not in the cadastre: needs the district's name and the area by hand.
            raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "parcel_not_found")
        assert body.district_number is not None  # noqa: S101
        assert body.parcel_number is not None  # noqa: S101
        row = LandParcel(
            district_number=body.district_number,
            district=name,
            flur=body.flur or 0,
            parcel_number=plots.normalise_parcel_number(body.parcel_number),
            area_m2=body.area_m2,
        )
    if body.id is not None:
        row.id = body.id
    row.tenure = body.tenure
    row.note = (body.note or "").strip() or None
    row = await _save(session, row)
    return _parcel_out(row, await _plot_names(session, principal.user))


@router.patch("/parcels/{row_id}")
async def update_parcel(
    row_id: uuid.UUID, body: ParcelUpdate, principal: LandDep, session: SessionDep
) -> ParcelOut:
    row = await _get(session, LandParcel, row_id)
    await _check_version(row, body.version)
    changes = body.model_dump(exclude={"version"}, exclude_unset=True)
    if changes.get("tenure", row.tenure) is None:
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "tenure_required")
    _apply(row, changes)
    row = await _save(session, row)
    return _parcel_out(row, await _plot_names(session, principal.user))


@router.delete("/parcels/{row_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_parcel(row_id: uuid.UUID, _: LandDep, session: SessionDep) -> None:
    row = await _get(session, LandParcel, row_id)
    used = await session.scalar(
        select(Lease.id).where(Lease.active, Lease.land_parcel_id == row.id).limit(1)
    ) or await session.scalar(
        select(PloughSwap.id)
        .where(
            PloughSwap.active,
            or_(PloughSwap.given_parcel_id == row.id, PloughSwap.received_parcel_id == row.id),
        )
        .limit(1)
    )
    if used is not None:
        raise ApiError(status.HTTP_409_CONFLICT, "parcel_in_use")
    row.active = False
    await session.commit()


# lessors


class LessorCreate(BaseModel):
    id: uuid.UUID | None = None
    name: str = Field(min_length=1, max_length=200)
    address: str | None = Field(default=None, max_length=500)
    phone: str | None = Field(default=None, max_length=100)
    email: str | None = Field(default=None, max_length=200)
    note: Text | None = None


class LessorUpdate(BaseModel):
    version: int
    name: str | None = Field(default=None, min_length=1, max_length=200)
    address: str | None = Field(default=None, max_length=500)
    phone: str | None = Field(default=None, max_length=100)
    email: str | None = Field(default=None, max_length=200)
    note: Text | None = None


@router.post("/lessors", status_code=status.HTTP_201_CREATED)
async def create_lessor(body: LessorCreate, _: LandDep, session: SessionDep) -> LessorOut:
    await _new_id(session, Lessor, body.id)
    row = Lessor(name=body.name.strip())
    _apply(row, body.model_dump(exclude={"name"}, exclude_none=True))
    return LessorOut.model_validate(await _save(session, row), from_attributes=True)


@router.patch("/lessors/{row_id}")
async def update_lessor(
    row_id: uuid.UUID, body: LessorUpdate, _: LandDep, session: SessionDep
) -> LessorOut:
    row = await _get(session, Lessor, row_id)
    await _check_version(row, body.version)
    changes = body.model_dump(exclude={"version"}, exclude_unset=True)
    if "name" in changes and changes["name"] is None:
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "name_required")
    _apply(row, changes)
    return LessorOut.model_validate(await _save(session, row), from_attributes=True)


@router.delete("/lessors/{row_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_lessor(row_id: uuid.UUID, _: LandDep, session: SessionDep) -> None:
    row = await _get(session, Lessor, row_id)
    if await session.scalar(
        select(Lease.id).where(Lease.active, Lease.lessor_id == row.id).limit(1)
    ):
        raise ApiError(status.HTTP_409_CONFLICT, "lessor_in_use")
    row.active = False
    await session.commit()


# agreements


class AgreementCreate(BaseModel):
    id: uuid.UUID | None = None
    kind: AgreementKind
    title: str = Field(min_length=1, max_length=200)
    partner: str | None = Field(default=None, max_length=300)
    concluded_on: date | None = None
    note: Text | None = None
    superseded: bool = False


class AgreementUpdate(BaseModel):
    version: int
    kind: AgreementKind | None = None
    title: str | None = Field(default=None, min_length=1, max_length=200)
    partner: str | None = Field(default=None, max_length=300)
    concluded_on: date | None = None
    note: Text | None = None
    superseded: bool | None = None


async def _agreement_out(session: AsyncSession, row: Agreement) -> AgreementOut:
    found = await session.scalars(
        select(AgreementFile)
        .where(AgreementFile.active, AgreementFile.agreement_id == row.id)
        .order_by(AgreementFile.created_at)
    )
    return AgreementOut(
        **_fields(
            AgreementOut,
            row,
            files=[FileOut.model_validate(f, from_attributes=True) for f in found],
        )
    )


@router.post("/agreements", status_code=status.HTTP_201_CREATED)
async def create_agreement(body: AgreementCreate, _: LandDep, session: SessionDep) -> AgreementOut:
    await _new_id(session, Agreement, body.id)
    row = Agreement(kind=body.kind, title=body.title.strip(), superseded=body.superseded)
    _apply(
        row, body.model_dump(include={"id", "partner", "concluded_on", "note"}, exclude_none=True)
    )
    return await _agreement_out(session, await _save(session, row))


@router.patch("/agreements/{row_id}")
async def update_agreement(
    row_id: uuid.UUID, body: AgreementUpdate, _: LandDep, session: SessionDep
) -> AgreementOut:
    row = await _get(session, Agreement, row_id)
    await _check_version(row, body.version)
    changes = body.model_dump(exclude={"version"}, exclude_unset=True)
    for required in ("kind", "title", "superseded"):
        if required in changes and changes[required] is None:
            raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, f"{required}_required")
    _apply(row, changes)
    return await _agreement_out(session, await _save(session, row))


@router.delete("/agreements/{row_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_agreement(row_id: uuid.UUID, _: LandDep, session: SessionDep) -> None:
    """Leases and swaps keep their terms; they only lose the link."""
    row = await _get(session, Agreement, row_id)
    for lease in await session.scalars(
        select(Lease).where(Lease.active, Lease.agreement_id == row.id)
    ):
        lease.agreement_id = None
    for swap in await session.scalars(
        select(PloughSwap).where(PloughSwap.active, PloughSwap.agreement_id == row.id)
    ):
        swap.agreement_id = None
    row.active = False
    await session.commit()


@router.post("/agreements/{row_id}/files", status_code=status.HTTP_201_CREATED)
async def upload_file(
    row_id: uuid.UUID,
    request: Request,
    _: LandDep,
    session: SessionDep,
    settings: SettingsDep,
    filename: Annotated[str, Query(min_length=1, max_length=255)],
) -> FileOut:
    """The raw file as body: PDF, JPEG, PNG or HEIC."""
    agreement = await _get(session, Agreement, row_id)
    body = await files.read_body(request)
    content_type = files.content_type_of(body)
    if content_type is None:
        raise ApiError(status.HTTP_415_UNSUPPORTED_MEDIA_TYPE, "file_type")
    sha256 = files.store(settings.document_dir, body)
    same = await session.scalar(
        select(AgreementFile).where(
            AgreementFile.active,
            AgreementFile.agreement_id == agreement.id,
            AgreementFile.sha256 == sha256,
        )
    )
    if same is not None:
        return FileOut.model_validate(same, from_attributes=True)
    row = AgreementFile(
        agreement_id=agreement.id,
        sha256=sha256,
        filename=filename.replace("/", "_").replace("\\", "_").strip(),
        content_type=content_type,
        size_bytes=len(body),
    )
    return FileOut.model_validate(await _save(session, row), from_attributes=True)


@router.get("/files/{row_id}")
async def download_file(
    row_id: uuid.UUID, _: LandDep, session: SessionDep, settings: SettingsDep
) -> FileResponse:
    row = await _get(session, AgreementFile, row_id)
    return files.serve(settings.document_dir, row.sha256, row.content_type, row.filename)


@router.delete("/files/{row_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_file(row_id: uuid.UUID, _: LandDep, session: SessionDep) -> None:
    """Only hidden; the stored file stays for the backups' sake."""
    row = await _get(session, AgreementFile, row_id)
    row.active = False
    await session.commit()


# leases


class LeaseFields(BaseModel):
    lessor_id: uuid.UUID | None = None
    agreement_id: uuid.UUID | None = None
    starts_on: date | None = None
    ends_on: date | None = None
    renews_years: int | None = Field(default=None, ge=1, le=99)
    notice_months: int | None = Field(default=None, ge=0, le=120)
    rent_per_a: Decimal | None = Field(default=None, ge=0, max_digits=14, decimal_places=6)
    rent_per_year: Money | None = None
    leased_area_m2: Area | None = None
    note: Text | None = None


class LeaseCreate(LeaseFields):
    id: uuid.UUID | None = None
    land_parcel_id: uuid.UUID


class LeaseUpdate(LeaseFields):
    version: int
    land_parcel_id: uuid.UUID | None = None


async def _check_lease(session: AsyncSession, lease: Lease) -> None:
    await _get(session, LandParcel, lease.land_parcel_id)
    if lease.lessor_id is not None:
        await _get(session, Lessor, lease.lessor_id)
    if lease.agreement_id is not None:
        await _get(session, Agreement, lease.agreement_id)
    if lease.starts_on and lease.ends_on and lease.ends_on < lease.starts_on:
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "end_before_start")


async def _lease_response(session: AsyncSession, lease: Lease) -> LeaseOut:
    parcel = await session.get(LandParcel, lease.land_parcel_id)
    return _lease_out(lease, parcel.area_m2 if parcel else None, _today())


@router.post("/leases", status_code=status.HTTP_201_CREATED)
async def create_lease(body: LeaseCreate, _: LandDep, session: SessionDep) -> LeaseOut:
    await _new_id(session, Lease, body.id)
    row = Lease(land_parcel_id=body.land_parcel_id)
    _apply(row, body.model_dump(exclude={"land_parcel_id"}, exclude_none=True))
    await _check_lease(session, row)
    return await _lease_response(session, await _save(session, row))


@router.patch("/leases/{row_id}")
async def update_lease(
    row_id: uuid.UUID, body: LeaseUpdate, _: LandDep, session: SessionDep
) -> LeaseOut:
    row = await _get(session, Lease, row_id)
    await _check_version(row, body.version)
    changes = body.model_dump(exclude={"version"}, exclude_unset=True)
    if "land_parcel_id" in changes and changes["land_parcel_id"] is None:
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "parcel_required")
    _apply(row, changes)
    await _check_lease(session, row)
    return await _lease_response(session, await _save(session, row))


@router.delete("/leases/{row_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_lease(row_id: uuid.UUID, _: LandDep, session: SessionDep) -> None:
    row = await _get(session, Lease, row_id)
    row.active = False
    await session.commit()


# plough swaps


class SwapFields(BaseModel):
    given_parcel_id: uuid.UUID | None = None
    received_parcel_id: uuid.UUID | None = None
    partner: str | None = Field(default=None, max_length=300)
    agreement_id: uuid.UUID | None = None
    starts_on: date | None = None
    ends_on: date | None = None
    given_area_m2: Area | None = None
    received_area_m2: Area | None = None
    compensation_per_year: Money | None = None
    compensation_payer: CompensationPayer | None = None
    note: Text | None = None


class SwapCreate(SwapFields):
    id: uuid.UUID | None = None


class SwapUpdate(SwapFields):
    version: int


async def _check_swap(session: AsyncSession, swap: PloughSwap) -> None:
    if swap.given_parcel_id is None and swap.received_parcel_id is None:
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "swap_needs_parcel")
    if swap.given_parcel_id == swap.received_parcel_id:
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "swap_same_parcel")
    for parcel_id in (swap.given_parcel_id, swap.received_parcel_id):
        if parcel_id is not None:
            await _get(session, LandParcel, parcel_id)
    if swap.agreement_id is not None:
        await _get(session, Agreement, swap.agreement_id)
    if swap.starts_on and swap.ends_on and swap.ends_on < swap.starts_on:
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "end_before_start")


@router.post("/swaps", status_code=status.HTTP_201_CREATED)
async def create_swap(body: SwapCreate, _: LandDep, session: SessionDep) -> SwapOut:
    await _new_id(session, PloughSwap, body.id)
    row = PloughSwap()
    _apply(row, body.model_dump(exclude_none=True))
    await _check_swap(session, row)
    return _swap_out(await _save(session, row), _today())


@router.patch("/swaps/{row_id}")
async def update_swap(
    row_id: uuid.UUID, body: SwapUpdate, _: LandDep, session: SessionDep
) -> SwapOut:
    row = await _get(session, PloughSwap, row_id)
    await _check_version(row, body.version)
    _apply(row, body.model_dump(exclude={"version"}, exclude_unset=True))
    await _check_swap(session, row)
    return _swap_out(await _save(session, row), _today())


@router.delete("/swaps/{row_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_swap(row_id: uuid.UUID, _: LandDep, session: SessionDep) -> None:
    row = await _get(session, PloughSwap, row_id)
    row.active = False
    await session.commit()


# payday


class PaydayLine(BaseModel):
    lessor_id: uuid.UUID | None
    name: str | None
    amount: Decimal
    leases: int
    # Leases of this lessor without a rent that can be worked out.
    without_rent: int


class PaydayOut(BaseModel):
    day: date
    lines: list[PaydayLine]
    total: Decimal


@router.get("/payday")
async def payday(
    _: LandDep, session: SessionDep, on: Annotated[date | None, Query()] = None
) -> PaydayOut:
    """What each lessor would get on Martini (11 November): no payments are booked,
    only the rent of the leases that run on that day."""
    day = on or next_payday(_today())
    areas = {p.id: p.area_m2 for p in await _active(session, LandParcel)}
    names = {r.id: r.name for r in await _active(session, Lessor)}
    lines: dict[uuid.UUID | None, PaydayLine] = {}
    for lease in await _active(session, Lease):
        if lease.land_parcel_id not in areas or not due_on(lease, day):
            continue
        line = lines.setdefault(
            lease.lessor_id,
            PaydayLine(
                lessor_id=lease.lessor_id,
                name=names.get(lease.lessor_id) if lease.lessor_id else None,
                amount=Decimal(0),
                leases=0,
                without_rent=0,
            ),
        )
        line.leases += 1
        rent = yearly_rent(lease, areas[lease.land_parcel_id])
        if rent is None:
            line.without_rent += 1
        else:
            line.amount += rent
    ordered = sorted(
        lines.values(), key=lambda line: (line.name is None, (line.name or "").casefold())
    )
    return PaydayOut(day=day, lines=ordered, total=sum((x.amount for x in ordered), Decimal(0)))
