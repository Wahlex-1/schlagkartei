"""Alerts: subtypes for `admin`, lists for the web and the photo files (ADR-038).

Alerts, events and photo descriptions are recorded by sync push like all
movement data; the photo file follows here as the raw JPEG body (PUT), stored
once per SHA-256.
"""

import uuid
from datetime import datetime
from decimal import Decimal

from fastapi import APIRouter, Request, Response, status
from fastapi.responses import FileResponse
from pydantic import BaseModel
from sqlalchemy import select

from app.alerts.service import alerts_visible, may_see
from app.api.v1.work import Names
from app.auth.deps import AdminDep, PrincipalDep, SessionDep, SettingsDep
from app.errors import ApiError
from app.models import (
    Alert,
    AlertCategory,
    AlertEvent,
    AlertEventKind,
    AlertPhoto,
    AlertSubtype,
)
from app.photos import serve_photo, store_photo

router = APIRouter(tags=["alerts"])


class SubtypeCreate(BaseModel):
    category: AlertCategory
    name_l10n: Names
    sort_order: int = 0


class SubtypeUpdate(BaseModel):
    version: int
    name_l10n: Names | None = None
    sort_order: int | None = None
    active: bool | None = None


class SubtypeOut(BaseModel):
    id: uuid.UUID
    category: AlertCategory
    name_l10n: dict[str, str]
    sort_order: int
    active: bool
    version: int


@router.get("/admin/alert-subtypes")
async def list_subtypes(_: AdminDep, session: SessionDep) -> list[SubtypeOut]:
    """All subtypes, also deactivated ones, so they can be switched on again."""
    rows = await session.scalars(
        select(AlertSubtype).order_by(AlertSubtype.category, AlertSubtype.sort_order)
    )
    return [SubtypeOut.model_validate(r, from_attributes=True) for r in rows]


@router.post("/admin/alert-subtypes", status_code=status.HTTP_201_CREATED)
async def create_subtype(body: SubtypeCreate, _: AdminDep, session: SessionDep) -> SubtypeOut:
    row = AlertSubtype(**body.model_dump())
    session.add(row)
    await session.commit()
    await session.refresh(row)
    return SubtypeOut.model_validate(row, from_attributes=True)


@router.patch("/admin/alert-subtypes/{row_id}")
async def update_subtype(
    row_id: uuid.UUID, body: SubtypeUpdate, _: AdminDep, session: SessionDep
) -> SubtypeOut:
    row = await session.get(AlertSubtype, row_id)
    if row is None:
        raise ApiError(status.HTTP_404_NOT_FOUND, "not_found")
    if row.version != body.version:
        raise ApiError(status.HTTP_409_CONFLICT, "version_conflict")
    for name, value in body.model_dump(exclude={"version"}, exclude_none=True).items():
        setattr(row, name, value)
    await session.commit()
    await session.refresh(row)
    return SubtypeOut.model_validate(row, from_attributes=True)


class AlertEventOut(BaseModel):
    id: uuid.UUID
    kind: AlertEventKind
    ts: datetime
    text: str | None
    created_by: uuid.UUID
    is_reversal: bool
    corrects_id: uuid.UUID | None


class AlertPhotoOut(BaseModel):
    id: uuid.UUID
    sha256: str
    width: int
    height: int
    is_reversal: bool
    corrects_id: uuid.UUID | None


class AlertOut(BaseModel):
    id: uuid.UUID
    ts: datetime
    lat: float | None
    lon: float | None
    plot_id: uuid.UUID | None
    category: AlertCategory
    subtype_id: uuid.UUID | None
    subtype_text: str | None
    severity: int | None
    incidence_pct: Decimal | None
    description: str | None
    created_by: uuid.UUID
    is_reversal: bool
    corrects_id: uuid.UUID | None
    events: list[AlertEventOut]
    photos: list[AlertPhotoOut]


@router.get("/alerts")
async def list_alerts(principal: PrincipalDep, session: SessionDep) -> list[AlertOut]:
    """Alerts with their events and photos for the web client (ADR-013)."""
    query = select(Alert).order_by(Alert.ts.desc())
    if (visible := alerts_visible(principal)) is not None:
        query = query.where(visible)
    alerts = list(await session.scalars(query))
    ids = [a.id for a in alerts]
    events: dict[uuid.UUID, list[AlertEventOut]] = {i: [] for i in ids}
    for e in await session.scalars(
        select(AlertEvent).where(AlertEvent.alert_id.in_(ids)).order_by(AlertEvent.ts)
    ):
        events[e.alert_id].append(AlertEventOut.model_validate(e, from_attributes=True))
    photos: dict[uuid.UUID, list[AlertPhotoOut]] = {i: [] for i in ids}
    for p in await session.scalars(
        select(AlertPhoto).where(AlertPhoto.alert_id.in_(ids)).order_by(AlertPhoto.id)
    ):
        photos[p.alert_id].append(AlertPhotoOut.model_validate(p, from_attributes=True))
    return [
        AlertOut.model_validate(
            {
                **{
                    f: getattr(a, f) for f in AlertOut.model_fields if f not in ("events", "photos")
                },
                "events": events[a.id],
                "photos": photos[a.id],
            }
        )
        for a in alerts
    ]


@router.put("/alert-photos/{photo_id}/content", status_code=status.HTTP_204_NO_CONTENT)
async def upload_photo(
    photo_id: uuid.UUID,
    request: Request,
    principal: PrincipalDep,
    session: SessionDep,
    settings: SettingsDep,
) -> Response:
    """The JPEG of a pushed photo description; repeating it is harmless."""
    photo = await session.get(AlertPhoto, photo_id)
    return await store_photo(photo, request, principal, settings.photo_dir)


@router.get("/alert-photos/{photo_id}/content")
async def download_photo(
    photo_id: uuid.UUID, principal: PrincipalDep, session: SessionDep, settings: SettingsDep
) -> FileResponse:
    photo = await session.get(AlertPhoto, photo_id)
    if photo is None or not await may_see(session, principal, photo.alert_id):
        raise ApiError(status.HTTP_404_NOT_FOUND, "photo_unknown")
    return serve_photo(photo.sha256, settings.photo_dir)
