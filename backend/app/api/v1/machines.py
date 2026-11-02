"""Machine upkeep: maintenance items for `admin`, events for the web, defect photos (ADR-039).

Machine events and photo descriptions are recorded by sync push like all
movement data; the photo file follows here as with alerts.
"""

import uuid
from datetime import datetime
from decimal import Decimal

from fastapi import APIRouter, Request, Response, status
from fastapi.responses import FileResponse
from pydantic import BaseModel, Field, model_validator
from sqlalchemy import select

from app.auth.deps import AdminDep, PrincipalDep, SessionDep, SettingsDep
from app.errors import ApiError
from app.models import Machine, MachineEvent, MachineEventKind, MachineEventPhoto, MaintenanceItem
from app.photos import serve_photo, store_photo

router = APIRouter(tags=["machines"])

ITEMS = "/admin/maintenance-items"


class ItemCreate(BaseModel):
    machine_id: uuid.UUID
    title: str = Field(min_length=1, max_length=200)
    interval_hours: Decimal | None = Field(default=None, gt=0, max_digits=8, decimal_places=1)
    interval_days: int | None = Field(default=None, gt=0, le=3650)

    @model_validator(mode="after")
    def _has_interval(self) -> "ItemCreate":
        if self.interval_hours is None and self.interval_days is None:
            raise ValueError("hours or days required")
        return self


class ItemUpdate(BaseModel):
    """Intervals are replaced together, so one of them can be removed."""

    version: int
    title: str | None = Field(default=None, min_length=1, max_length=200)
    interval_hours: Decimal | None = Field(default=None, gt=0, max_digits=8, decimal_places=1)
    interval_days: int | None = Field(default=None, gt=0, le=3650)
    active: bool | None = None


class ItemOut(BaseModel):
    id: uuid.UUID
    machine_id: uuid.UUID
    title: str
    interval_hours: Decimal | None
    interval_days: int | None
    active: bool
    version: int


@router.get(ITEMS)
async def list_items(_: AdminDep, session: SessionDep) -> list[ItemOut]:
    """All items, also deactivated ones, so they can be switched on again."""
    rows = await session.scalars(select(MaintenanceItem).order_by(MaintenanceItem.title))
    return [ItemOut.model_validate(r, from_attributes=True) for r in rows]


@router.post(ITEMS, status_code=status.HTTP_201_CREATED)
async def create_item(body: ItemCreate, _: AdminDep, session: SessionDep) -> ItemOut:
    if await session.get(Machine, body.machine_id) is None:
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "machine_unknown")
    row = MaintenanceItem(**body.model_dump())
    session.add(row)
    await session.commit()
    await session.refresh(row)
    return ItemOut.model_validate(row, from_attributes=True)


@router.patch(f"{ITEMS}/{{row_id}}")
async def update_item(
    row_id: uuid.UUID, body: ItemUpdate, _: AdminDep, session: SessionDep
) -> ItemOut:
    row = await session.get(MaintenanceItem, row_id)
    if row is None:
        raise ApiError(status.HTTP_404_NOT_FOUND, "not_found")
    if row.version != body.version:
        raise ApiError(status.HTTP_409_CONFLICT, "version_conflict")
    changes = body.model_dump(exclude={"version"}, exclude_unset=True)
    hours = changes.get("interval_hours", row.interval_hours)
    days = changes.get("interval_days", row.interval_days)
    if hours is None and days is None:
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "interval_required")
    for name, value in changes.items():
        if value is not None or name.startswith("interval_"):
            setattr(row, name, value)
    await session.commit()
    await session.refresh(row)
    return ItemOut.model_validate(row, from_attributes=True)


class PhotoOut(BaseModel):
    id: uuid.UUID
    sha256: str
    width: int
    height: int
    is_reversal: bool
    corrects_id: uuid.UUID | None


class EventOut(BaseModel):
    id: uuid.UUID
    machine_id: uuid.UUID
    kind: MachineEventKind
    ts: datetime
    hours: Decimal | None
    maintenance_item_id: uuid.UUID | None
    defect_id: uuid.UUID | None
    text: str | None
    created_by: uuid.UUID
    is_reversal: bool
    corrects_id: uuid.UUID | None
    photos: list[PhotoOut]


@router.get("/machine-events")
async def list_events(_: PrincipalDep, session: SessionDep) -> list[EventOut]:
    """All machine events with photos for the web client (ADR-013); visible to everyone."""
    events = list(await session.scalars(select(MachineEvent).order_by(MachineEvent.ts)))
    photos: dict[uuid.UUID, list[PhotoOut]] = {e.id: [] for e in events}
    for p in await session.scalars(select(MachineEventPhoto).order_by(MachineEventPhoto.id)):
        photos[p.machine_event_id].append(PhotoOut.model_validate(p, from_attributes=True))
    return [
        EventOut.model_validate(
            {
                **{f: getattr(e, f) for f in EventOut.model_fields if f != "photos"},
                "photos": photos[e.id],
            }
        )
        for e in events
    ]


@router.put("/machine-event-photos/{photo_id}/content", status_code=status.HTTP_204_NO_CONTENT)
async def upload_photo(
    photo_id: uuid.UUID,
    request: Request,
    principal: PrincipalDep,
    session: SessionDep,
    settings: SettingsDep,
) -> Response:
    photo = await session.get(MachineEventPhoto, photo_id)
    return await store_photo(photo, request, principal, settings.photo_dir)


@router.get("/machine-event-photos/{photo_id}/content")
async def download_photo(
    photo_id: uuid.UUID, _: PrincipalDep, session: SessionDep, settings: SettingsDep
) -> FileResponse:
    photo = await session.get(MachineEventPhoto, photo_id)
    if photo is None:
        raise ApiError(status.HTTP_404_NOT_FOUND, "photo_unknown")
    return serve_photo(photo.sha256, settings.photo_dir)
