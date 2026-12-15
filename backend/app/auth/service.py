"""Enrollment, login, token refresh and revocation (docs/SPEC.md §6, ADR-007, ADR-017)."""

import logging
import uuid
from dataclasses import dataclass
from datetime import UTC, datetime, timedelta
from typing import Any
from urllib.parse import urlencode

from fastapi import status
from sqlalchemy import func, select, update
from sqlalchemy.ext.asyncio import AsyncSession

from app.auth.security import (
    AccessClaims,
    create_access_token,
    hash_token,
    make_refresh_token,
    new_secret,
    parse_refresh_token,
    tokens_match,
    verify_password,
)
from app.config import Settings
from app.errors import ApiError
from app.ids import uuid7
from app.models import AuthEvent, AuthEventKind, Device, EnrollmentToken, Platform, User, UserRole

logger = logging.getLogger(__name__)

WEB_LOGIN_ROLES = frozenset({UserRole.admin, UserRole.staff})


def _now() -> datetime:
    return datetime.now(UTC)


def log_event(
    session: AsyncSession,
    kind: AuthEventKind,
    *,
    user_id: uuid.UUID | None = None,
    device_id: uuid.UUID | None = None,
    actor_user_id: uuid.UUID | None = None,
    ip: str | None = None,
    detail: dict[str, Any] | None = None,
) -> None:
    session.add(
        AuthEvent(
            kind=kind,
            user_id=user_id,
            device_id=device_id,
            actor_user_id=actor_user_id,
            ip=ip,
            detail=detail,
        )
    )
    logger.info("auth event %s user=%s device=%s", kind.value, user_id, device_id)


@dataclass(frozen=True)
class IssuedTokens:
    access_token: str
    refresh_token: str
    expires_in: int
    device: Device


def _issue(device: Device, settings: Settings) -> IssuedTokens:
    """Rotate the refresh token of `device` and create a fresh access token."""
    refresh_token, refresh_hash = make_refresh_token(device.id)
    device.refresh_token_hash = refresh_hash
    device.last_seen_at = _now()
    access_token = create_access_token(
        AccessClaims(user_id=device.user_id, device_id=device.id, role=device.user.role),
        settings.jwt_secret,
        settings.access_token_ttl_s,
    )
    return IssuedTokens(access_token, refresh_token, settings.access_token_ttl_s, device)


def _new_device(user: User, name: str, platform: Platform) -> Device:
    device = Device(id=uuid7(), user_id=user.id, user=user, name=name, platform=platform)
    device.refresh_token_hash = ""  # set by _issue
    return device


# --- Enrollment ------------------------------------------------------------


@dataclass(frozen=True)
class CreatedEnrollment:
    token: str
    expires_at: datetime
    enroll_url: str


async def create_enrollment_token(
    session: AsyncSession, user: User, actor: User, settings: Settings, ip: str
) -> CreatedEnrollment:
    if not user.active:
        raise ApiError(status.HTTP_409_CONFLICT, "user_inactive")
    token = new_secret()
    expires_at = _now() + timedelta(seconds=settings.enrollment_token_ttl_s)
    session.add(
        EnrollmentToken(
            user_id=user.id,
            token_hash=hash_token(token),
            expires_at=expires_at,
            created_by=actor.id,
        )
    )
    log_event(
        session,
        AuthEventKind.enrollment_token_created,
        user_id=user.id,
        actor_user_id=actor.id,
        ip=ip,
    )
    await session.commit()
    query = urlencode({"server": settings.public_base_url, "token": token})
    return CreatedEnrollment(token, expires_at, f"schlagkartei://enroll?{query}")


async def enroll(
    session: AsyncSession,
    token: str,
    device_name: str,
    platform: Platform,
    settings: Settings,
    ip: str,
) -> IssuedTokens:
    enrollment = await session.scalar(
        select(EnrollmentToken)
        .where(EnrollmentToken.token_hash == hash_token(token))
        .with_for_update()
    )
    reason = None
    if enrollment is None:
        reason = "unknown"
    elif enrollment.used_at is not None:
        reason = "used"
    elif enrollment.expires_at <= _now():
        reason = "expired"
    user = await session.get(User, enrollment.user_id) if enrollment else None
    if reason is None and (user is None or not user.active):
        reason = "user_inactive"
    if reason is not None or enrollment is None or user is None:
        log_event(
            session,
            AuthEventKind.enroll_failed,
            user_id=enrollment.user_id if enrollment else None,
            ip=ip,
            detail={"reason": reason},
        )
        await session.commit()
        raise ApiError(status.HTTP_401_UNAUTHORIZED, "invalid_enrollment_token")

    enrollment.used_at = _now()
    device = _new_device(user, device_name, platform)
    session.add(device)
    issued = _issue(device, settings)
    await session.flush()  # the audit event references the device
    log_event(
        session,
        AuthEventKind.enrolled,
        user_id=user.id,
        device_id=device.id,
        actor_user_id=enrollment.created_by,
        ip=ip,
        detail={"platform": platform.value, "name": device_name},
    )
    await session.commit()
    return issued


# --- Web login ---------------------------------------------------------------


# After this many failed logins for one user name from one address within the
# window, that address is refused until the window has passed (brute force).
LOGIN_MAX_FAILURES = 10
# From all addresses together a name is locked only after many more failures:
# this still stops a spread-out attack, but a stranger can no longer lock the
# farm manager out with ten wrong passwords from anywhere (ADR-104).
LOGIN_MAX_FAILURES_ALL = 100
LOGIN_LOCK_WINDOW = timedelta(minutes=15)


async def _login_locked(session: AsyncSession, username: str, ip: str) -> bool:
    since = datetime.now(UTC) - LOGIN_LOCK_WINDOW
    last_ok = (
        select(func.max(AuthEvent.ts))
        .join(User, User.id == AuthEvent.user_id)
        .where(AuthEvent.kind == AuthEventKind.login, User.username == username)
        .scalar_subquery()
    )
    row = (
        await session.execute(
            select(
                func.count(),
                func.count().filter(AuthEvent.ip == ip),
            ).where(
                AuthEvent.kind == AuthEventKind.login_failed,
                AuthEvent.detail["username"].astext == username,
                AuthEvent.ts > func.greatest(since, func.coalesce(last_ok, since)),
            )
        )
    ).one()
    everywhere, here = row
    return here >= LOGIN_MAX_FAILURES or everywhere >= LOGIN_MAX_FAILURES_ALL


async def login(
    session: AsyncSession, username: str, password: str, settings: Settings, ip: str
) -> IssuedTokens:
    if await _login_locked(session, username, ip):
        raise ApiError(status.HTTP_429_TOO_MANY_REQUESTS, "login_locked")
    user = await session.scalar(select(User).where(User.username == username))
    password_ok = verify_password(user.password_hash if user else None, password)
    if user is None or not password_ok or not user.active or user.role not in WEB_LOGIN_ROLES:
        log_event(
            session,
            AuthEventKind.login_failed,
            user_id=user.id if user else None,
            ip=ip,
            detail={"username": username},
        )
        await session.commit()
        raise ApiError(status.HTTP_401_UNAUTHORIZED, "invalid_credentials")

    device = _new_device(user, "Web", Platform.web)
    session.add(device)
    issued = _issue(device, settings)
    await session.flush()  # the audit event references the device
    log_event(session, AuthEventKind.login, user_id=user.id, device_id=device.id, ip=ip)
    await session.commit()
    return issued


# --- Refresh -----------------------------------------------------------------


async def refresh(
    session: AsyncSession, refresh_token: str, settings: Settings, ip: str
) -> IssuedTokens:
    invalid = ApiError(status.HTTP_401_UNAUTHORIZED, "invalid_token")
    parsed = parse_refresh_token(refresh_token)
    if parsed is None:
        raise invalid
    device_id, presented_hash = parsed
    device = await session.scalar(
        select(Device).where(Device.id == device_id).with_for_update(of=Device)
    )
    if device is None:
        raise invalid

    is_current = tokens_match(device.refresh_token_hash, presented_hash)
    is_previous = not is_current and tokens_match(
        device.previous_refresh_token_hash, presented_hash
    )
    if not (is_current or is_previous):
        # An older token of a known device: someone may hold a copy. Not revoked
        # automatically, that would wipe unsent entries on the device; the admin
        # sees a warning at the device and decides (ADR-065).
        log_event(
            session,
            AuthEventKind.refresh_token_reused,
            user_id=device.user_id,
            device_id=device.id,
            ip=ip,
        )
        await session.commit()
        raise invalid
    if device.revoked_at is not None or not device.user.active:
        raise ApiError(status.HTTP_401_UNAUTHORIZED, "device_revoked")

    if is_current:
        device.previous_refresh_token_hash = device.refresh_token_hash
    else:
        # The client did not receive the last rotated token (e.g. connection lost in
        # the vineyard). Accept once more instead of locking the device out and
        # wiping its unsent outbox, but keep a record (ADR-017).
        log_event(
            session,
            AuthEventKind.refresh_previous_token_used,
            user_id=device.user_id,
            device_id=device.id,
            ip=ip,
        )
    issued = _issue(device, settings)
    await session.commit()
    return issued


# --- Logout and revocation --------------------------------------------------


async def logout(session: AsyncSession, device: Device, ip: str) -> None:
    device.revoked_at = _now()
    log_event(session, AuthEventKind.logout, user_id=device.user_id, device_id=device.id, ip=ip)
    await session.commit()


async def revoke_device(session: AsyncSession, device: Device, actor: User, ip: str) -> None:
    if device.revoked_at is None:
        device.revoked_at = _now()
        log_event(
            session,
            AuthEventKind.device_revoked,
            user_id=device.user_id,
            device_id=device.id,
            actor_user_id=actor.id,
            ip=ip,
        )
    await session.commit()


async def revoke_all_devices(session: AsyncSession, user: User) -> None:
    """Deactivating a person revokes all their devices, so reactivation needs a new QR code."""
    await session.execute(
        update(Device)
        .where(Device.user_id == user.id, Device.revoked_at.is_(None))
        .values(revoked_at=_now())
    )
