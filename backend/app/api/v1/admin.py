"""User and device management for `admin` (docs/SPEC.md §2, §6)."""

import uuid
from datetime import UTC, datetime

from fastapi import APIRouter, Request, status
from pydantic import BaseModel, Field
from sqlalchemy import func, select
from sqlalchemy.exc import IntegrityError

from app.auth import service
from app.auth.deps import AdminDep, SessionDep, SettingsDep
from app.auth.rate_limit import client_ip
from app.auth.security import hash_password
from app.errors import ApiError
from app.models import AuthEvent, AuthEventKind, Device, Language, Platform, User, UserRole
from app.work.service import may_lead_crew, resend_users

router = APIRouter(prefix="/admin", tags=["admin"])

PASSWORD_MIN_LENGTH = 12


class UserOut(BaseModel):
    id: uuid.UUID
    username: str | None
    display_name: str
    role: UserRole
    language: str
    can_lead_crew: bool
    active: bool
    has_password: bool
    version: int
    updated_at: datetime

    @classmethod
    def of(cls, user: User) -> "UserOut":
        return cls(
            id=user.id,
            username=user.username,
            display_name=user.display_name,
            role=user.role,
            language=user.language,
            can_lead_crew=user.can_lead_crew,
            active=user.active,
            has_password=user.password_hash is not None,
            version=user.version,
            updated_at=user.updated_at,
        )


class UserCreate(BaseModel):
    display_name: str = Field(min_length=1, max_length=200)
    role: UserRole
    language: Language = "de"
    can_lead_crew: bool = False
    username: str | None = Field(default=None, min_length=1, max_length=64)
    password: str | None = Field(default=None, min_length=PASSWORD_MIN_LENGTH, max_length=1024)


class UserUpdate(BaseModel):
    # Optimistic locking: the version the admin edited (CLAUDE.md rule 4).
    version: int
    display_name: str | None = Field(default=None, min_length=1, max_length=200)
    role: UserRole | None = None
    language: Language | None = None
    can_lead_crew: bool | None = None
    username: str | None = Field(default=None, min_length=1, max_length=64)
    active: bool | None = None


class PasswordSet(BaseModel):
    password: str = Field(min_length=PASSWORD_MIN_LENGTH, max_length=1024)


class DeviceOut(BaseModel):
    id: uuid.UUID
    user_id: uuid.UUID
    name: str
    platform: Platform
    created_at: datetime
    last_seen_at: datetime | None
    revoked_at: datetime | None
    # Last time an outdated refresh token of this device was presented (ADR-065).
    token_reused_at: datetime | None = None

    @classmethod
    def of(cls, device: Device, token_reused_at: datetime | None = None) -> "DeviceOut":
        return cls(
            id=device.id,
            user_id=device.user_id,
            name=device.name,
            platform=device.platform,
            created_at=device.created_at,
            last_seen_at=device.last_seen_at,
            revoked_at=device.revoked_at,
            token_reused_at=token_reused_at,
        )


class EnrollmentOut(BaseModel):
    token: str
    expires_at: datetime
    enroll_url: str


async def _get_user(session: SessionDep, user_id: uuid.UUID) -> User:
    user = await session.get(User, user_id)
    if user is None or user.deleted_at is not None:
        raise ApiError(status.HTTP_404_NOT_FOUND, "user_not_found")
    return user


async def _commit_user(session: SessionDep, user: User) -> UserOut:
    try:
        await session.commit()
    except IntegrityError as exc:
        await session.rollback()
        raise ApiError(status.HTTP_409_CONFLICT, "username_taken") from exc
    await session.refresh(user)
    return UserOut.of(user)


@router.get("/users")
async def list_users(_: AdminDep, session: SessionDep) -> list[UserOut]:
    users = await session.scalars(
        select(User).where(User.deleted_at.is_(None)).order_by(User.display_name)
    )
    return [UserOut.of(u) for u in users]


@router.post("/users", status_code=status.HTTP_201_CREATED)
async def create_user(body: UserCreate, _: AdminDep, session: SessionDep) -> UserOut:
    if body.password is not None and body.username is None:
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "password_requires_username")
    user = User(
        display_name=body.display_name,
        role=body.role,
        language=body.language,
        can_lead_crew=body.can_lead_crew,
        username=body.username,
        password_hash=hash_password(body.password) if body.password else None,
    )
    session.add(user)
    return await _commit_user(session, user)


@router.patch("/users/{user_id}")
async def update_user(
    user_id: uuid.UUID, body: UserUpdate, admin: AdminDep, request: Request, session: SessionDep
) -> UserOut:
    user = await _get_user(session, user_id)
    if user.version != body.version:
        raise ApiError(status.HTTP_409_CONFLICT, "version_conflict")
    if user.id == admin.user.id and (
        body.active is False or (body.role is not None and body.role != UserRole.admin)
    ):
        raise ApiError(status.HTTP_409_CONFLICT, "cannot_demote_self")

    could_lead = may_lead_crew(user)
    for field in ("display_name", "role", "language", "can_lead_crew", "username"):
        value = getattr(body, field)
        if value is not None:
            setattr(user, field, value)
    if may_lead_crew(user) and not could_lead:
        # Their devices so far only know themselves (ADR-031).
        await resend_users(session)
    if body.active is not None and body.active != user.active:
        user.active = body.active
        if not body.active:
            await service.revoke_all_devices(session, user)
        service.log_event(
            session,
            AuthEventKind.user_reactivated if body.active else AuthEventKind.user_deactivated,
            user_id=user.id,
            actor_user_id=admin.user.id,
            ip=client_ip(request),
        )
    return await _commit_user(session, user)


@router.delete("/users/{user_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_user(
    user_id: uuid.UUID, admin: AdminDep, request: Request, session: SessionDep
) -> None:
    """Removes a person from the list. Their records keep the name (ADR-043)."""
    user = await _get_user(session, user_id)
    if user.id == admin.user.id:
        raise ApiError(status.HTTP_409_CONFLICT, "cannot_demote_self")
    user.deleted_at = datetime.now(UTC)
    user.active = False
    # The login name becomes free for someone else.
    user.username = None
    user.password_hash = None
    await service.revoke_all_devices(session, user)
    service.log_event(
        session,
        AuthEventKind.user_deleted,
        user_id=user.id,
        actor_user_id=admin.user.id,
        ip=client_ip(request),
    )
    await session.commit()


@router.put("/users/{user_id}/password", status_code=status.HTTP_204_NO_CONTENT)
async def set_password(
    user_id: uuid.UUID, body: PasswordSet, _: AdminDep, session: SessionDep
) -> None:
    user = await _get_user(session, user_id)
    if user.username is None:
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "password_requires_username")
    user.password_hash = hash_password(body.password)
    await session.commit()


@router.post("/users/{user_id}/enrollment-tokens", status_code=status.HTTP_201_CREATED)
async def create_enrollment_token(
    user_id: uuid.UUID,
    admin: AdminDep,
    request: Request,
    session: SessionDep,
    settings: SettingsDep,
) -> EnrollmentOut:
    user = await _get_user(session, user_id)
    created = await service.create_enrollment_token(
        session, user, admin.user, settings, client_ip(request)
    )
    return EnrollmentOut(
        token=created.token, expires_at=created.expires_at, enroll_url=created.enroll_url
    )


@router.get("/devices")
async def list_devices(
    _: AdminDep, session: SessionDep, user_id: uuid.UUID | None = None
) -> list[DeviceOut]:
    query = select(Device).order_by(Device.created_at.desc())
    if user_id is not None:
        query = query.where(Device.user_id == user_id)
    devices = list(await session.scalars(query))
    rows = await session.execute(
        select(AuthEvent.device_id, func.max(AuthEvent.ts))
        .where(
            AuthEvent.kind == AuthEventKind.refresh_token_reused,
            AuthEvent.device_id.in_([d.id for d in devices]),
        )
        .group_by(AuthEvent.device_id)
    )
    reused = {device_id: ts for device_id, ts in rows.tuples()}
    return [DeviceOut.of(d, reused.get(d.id)) for d in devices]


@router.post("/devices/{device_id}/revoke")
async def revoke_device(
    device_id: uuid.UUID, admin: AdminDep, request: Request, session: SessionDep
) -> DeviceOut:
    device = await session.get(Device, device_id)
    if device is None:
        raise ApiError(status.HTTP_404_NOT_FOUND, "device_not_found")
    await service.revoke_device(session, device, admin.user, client_ip(request))
    return DeviceOut.of(device)
