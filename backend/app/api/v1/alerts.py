"""Alerts: subtypes for `admin`, lists for the web and the photo files (ADR-038).

Alerts, events and photo descriptions are recorded by sync push like all
movement data; the photo file follows here as the raw JPEG body (PUT), stored
once per SHA-256.
"""

import hashlib
import os
import uuid
from datetime import datetime
from decimal import Decimal
from pathlib import Path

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
    UserRole,
)
from app.sync.registry import PHOTO_MAX_BYTES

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


def photo_path(photo_dir: str, sha256: str) -> Path:
    return Path(photo_dir) / sha256[:2] / f"{sha256}.jpg"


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
    if photo is None:
        raise ApiError(status.HTTP_404_NOT_FOUND, "photo_unknown")
    if photo.created_by != principal.user.id and principal.user.role != UserRole.admin:
        raise ApiError(status.HTTP_403_FORBIDDEN, "forbidden")
    target = photo_path(settings.photo_dir, photo.sha256)
    if target.is_file():
        return Response(status_code=status.HTTP_204_NO_CONTENT)
    body = bytearray()
    async for part in request.stream():
        body += part
        if len(body) > PHOTO_MAX_BYTES:
            raise ApiError(status.HTTP_413_CONTENT_TOO_LARGE, "photo_too_large")
    if len(body) != photo.size_bytes or hashlib.sha256(body).hexdigest() != photo.sha256:
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "photo_mismatch")
    if not body.startswith(b"\xff\xd8\xff"):
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "photo_not_jpeg")
    target.parent.mkdir(parents=True, exist_ok=True)
    partial = target.with_suffix(f".{uuid.uuid4().hex}.part")
    partial.write_bytes(body)
    os.replace(partial, target)
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.get("/alert-photos/{photo_id}/content")
async def download_photo(
    photo_id: uuid.UUID, principal: PrincipalDep, session: SessionDep, settings: SettingsDep
) -> FileResponse:
    photo = await session.get(AlertPhoto, photo_id)
    if photo is None or not await may_see(session, principal, photo.alert_id):
        raise ApiError(status.HTTP_404_NOT_FOUND, "photo_unknown")
    path = photo_path(settings.photo_dir, photo.sha256)
    if not path.is_file():
        # Described by sync, the file is still on its way from the device.
        raise ApiError(status.HTTP_404_NOT_FOUND, "photo_missing")
    return FileResponse(
        path,
        media_type="image/jpeg",
        headers={"Cache-Control": "private, max-age=31536000, immutable"},
    )
