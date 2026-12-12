"""Reconciliation with Weingut.db for the program on the iMac (ADR-045); `admin` only."""

import uuid
from datetime import datetime
from typing import Any, Literal

from fastapi import APIRouter, Depends, Request, status
from pydantic import BaseModel, Field
from sqlalchemy import func, select

from app.auth.deps import AdminDep, SessionDep, SettingsDep
from app.errors import ApiError
from app.farm import load_modules
from app.models import (
    HintStatus,
    OpStatus,
    WeingutHint,
    WeingutKind,
    WeingutLink,
    WeingutOp,
    WeingutUpload,
)
from app.weingut import service


async def _module_on(_admin: AdminDep, session: SessionDep) -> None:
    """Only farms that reconcile a Weingut.db switch this on (ADR-093)."""
    modules, _ = await load_modules(session)
    if not modules.weingut:
        raise ApiError(status.HTTP_404_NOT_FOUND, "module_off")


router = APIRouter(prefix="/admin/weingut", tags=["weingut"], dependencies=[Depends(_module_on)])


class UploadOut(BaseModel):
    upload_id: uuid.UUID
    linked: int
    open_hints: int


class StatusOut(BaseModel):
    last_upload_at: datetime | None
    last_upload_bytes: int | None
    linked: int
    open_hints: int
    pending_ops: int


class HintOut(BaseModel):
    id: uuid.UUID
    created_at: datetime
    kind: WeingutKind
    weingut_id: int | None
    app_id: uuid.UUID | None
    label: str
    field: str | None
    direction: str
    weingut_value: Any
    app_value: Any
    base_value: Any
    status: HintStatus

    @classmethod
    def of(cls, h: WeingutHint) -> "HintOut":
        return cls(
            id=h.id,
            created_at=h.created_at,
            kind=h.kind,
            weingut_id=h.weingut_id,
            app_id=h.app_id,
            label=h.label,
            field=h.field,
            direction=h.direction,
            weingut_value=h.weingut_value,
            app_value=h.app_value,
            base_value=h.base_value,
            status=h.status,
        )


class Decision(BaseModel):
    # weingut: take the value of Weingut.db; app: write the app's value there;
    # unlink: separate a pair whose row is gone on one side.
    choice: Literal["weingut", "app", "unlink"]


class LinkCreate(BaseModel):
    kind: WeingutKind
    weingut_id: int
    app_id: uuid.UUID


class OpOut(BaseModel):
    id: uuid.UUID
    created_at: datetime
    kind: WeingutKind
    weingut_id: int | None
    field: str | None
    value: Any
    details: dict[str, Any] | None
    label: str | None

    @classmethod
    def of(cls, op: WeingutOp, label: str | None) -> "OpOut":
        return cls(
            id=op.id,
            created_at=op.created_at,
            kind=op.kind,
            weingut_id=op.weingut_id,
            field=op.field,
            value=op.value,
            details=op.details,
            label=label,
        )


class OpFinish(BaseModel):
    # Null when the change was written.
    error: str | None = Field(default=None, max_length=500)
    # Id of a row created in Weingut.db.
    new_id: int | None = None


async def _read_body(request: Request) -> bytes:
    body = bytearray()
    async for part in request.stream():
        body += part
        if len(body) > service.MAX_BYTES:
            raise ApiError(status.HTTP_413_CONTENT_TOO_LARGE, "weingut_too_large")
    return bytes(body)


@router.put("/upload")
async def upload(
    request: Request, principal: AdminDep, session: SessionDep, settings: SettingsDep
) -> UploadOut:
    """A copy of Weingut.db as raw bytes; kept as a backup and compared with the app."""
    summary = await service.store_upload(
        session,
        await _read_body(request),
        principal.user,
        settings.weingut_dir,
        settings.weingut_keep_days,
    )
    await session.commit()
    return UploadOut(
        upload_id=summary.upload_id, linked=summary.linked, open_hints=summary.open_hints
    )


@router.get("/status")
async def get_status(_: AdminDep, session: SessionDep) -> StatusOut:
    last = await session.scalar(
        select(WeingutUpload).order_by(WeingutUpload.created_at.desc()).limit(1)
    )

    async def count(query: Any) -> int:
        return int(await session.scalar(query) or 0)

    return StatusOut(
        last_upload_at=last.created_at if last else None,
        last_upload_bytes=last.size_bytes if last else None,
        linked=await count(select(func.count()).select_from(WeingutLink)),
        open_hints=await count(
            select(func.count())
            .select_from(WeingutHint)
            .where(WeingutHint.status == HintStatus.open)
        ),
        pending_ops=await count(
            select(func.count()).select_from(WeingutOp).where(WeingutOp.status == OpStatus.pending)
        ),
    )


@router.get("/hints")
async def list_hints(
    _: AdminDep, session: SessionDep, hint_status: HintStatus = HintStatus.open
) -> list[HintOut]:
    hints = await session.scalars(
        select(WeingutHint)
        .where(WeingutHint.status == hint_status)
        .order_by(WeingutHint.kind, WeingutHint.label, WeingutHint.field)
    )
    return [HintOut.of(h) for h in hints]


async def _hint(session: SessionDep, hint_id: uuid.UUID) -> WeingutHint:
    hint = await session.get(WeingutHint, hint_id)
    if hint is None:
        raise ApiError(status.HTTP_404_NOT_FOUND, "hint_not_found")
    return hint


@router.post("/hints/{hint_id}/apply")
async def apply_hint(
    hint_id: uuid.UUID,
    body: Decision,
    principal: AdminDep,
    session: SessionDep,
    settings: SettingsDep,
) -> HintOut:
    hint = await _hint(session, hint_id)
    await service.apply(session, hint, body.choice, principal.user, settings.weingut_dir)
    await session.commit()
    return HintOut.of(hint)


@router.post("/hints/{hint_id}/ignore")
async def ignore_hint(hint_id: uuid.UUID, principal: AdminDep, session: SessionDep) -> HintOut:
    """Hidden until one of the two values changes again."""
    hint = await _hint(session, hint_id)
    if hint.status != HintStatus.open:
        raise ApiError(status.HTTP_409_CONFLICT, "hint_decided")
    await service.ignore(session, hint, principal.user)
    await session.commit()
    return HintOut.of(hint)


@router.post("/links", status_code=status.HTTP_201_CREATED)
async def create_link(
    body: LinkCreate, _: AdminDep, session: SessionDep, settings: SettingsDep
) -> StatusOut:
    await service.link(session, body.kind, body.weingut_id, body.app_id)
    await service.reconcile(session, await service.latest_snapshot(session, settings.weingut_dir))
    await session.commit()
    return await get_status(_, session)


@router.get("/ops")
async def list_ops(_: AdminDep, session: SessionDep) -> list[OpOut]:
    """Changes to write into Weingut.db, oldest first."""
    ops = list(
        await session.scalars(
            select(WeingutOp)
            .where(WeingutOp.status == OpStatus.pending)
            .order_by(WeingutOp.created_at)
        )
    )
    labels = {
        h.id: h.label
        for h in await session.scalars(
            select(WeingutHint).where(WeingutHint.id.in_([op.hint_id for op in ops if op.hint_id]))
        )
    }
    return [OpOut.of(op, labels.get(op.hint_id) if op.hint_id else None) for op in ops]


@router.post("/ops/{op_id}/finish", status_code=status.HTTP_204_NO_CONTENT)
async def finish_op(op_id: uuid.UUID, body: OpFinish, _: AdminDep, session: SessionDep) -> None:
    op = await session.get(WeingutOp, op_id)
    if op is None:
        raise ApiError(status.HTTP_404_NOT_FOUND, "op_not_found")
    await service.finish_op(session, op, body.error, body.new_id)
    await session.commit()
