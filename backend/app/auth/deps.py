"""FastAPI dependencies for the signed-in principal and role checks."""

from collections.abc import Awaitable, Callable
from dataclasses import dataclass
from typing import Annotated

from fastapi import Depends, Request, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy.ext.asyncio import AsyncSession

from app.auth.security import TokenExpiredError, TokenInvalidError, decode_access_token
from app.config import Settings
from app.db import get_session
from app.errors import ApiError
from app.models import Device, User, UserRole

_bearer = HTTPBearer(auto_error=False)

SessionDep = Annotated[AsyncSession, Depends(get_session)]


def get_settings_from_app(request: Request) -> Settings:
    settings: Settings = request.app.state.settings
    return settings


SettingsDep = Annotated[Settings, Depends(get_settings_from_app)]


@dataclass(frozen=True)
class Principal:
    user: User
    device: Device


def device_revoked() -> ApiError:
    """The app wipes all local data when it receives this code (docs/SPEC.md §6)."""
    return ApiError(status.HTTP_401_UNAUTHORIZED, "device_revoked")


async def get_principal(
    session: SessionDep,
    settings: SettingsDep,
    credentials: Annotated[HTTPAuthorizationCredentials | None, Depends(_bearer)],
) -> Principal:
    if credentials is None:
        raise ApiError(status.HTTP_401_UNAUTHORIZED, "not_authenticated")
    try:
        claims = decode_access_token(credentials.credentials, settings.jwt_secret)
    except TokenExpiredError as exc:
        raise ApiError(status.HTTP_401_UNAUTHORIZED, "token_expired") from exc
    except TokenInvalidError as exc:
        raise ApiError(status.HTTP_401_UNAUTHORIZED, "invalid_token") from exc

    # Checked on every request so a revocation takes effect immediately (ADR-017).
    device = await session.get(Device, claims.device_id)
    if device is None or device.user_id != claims.user_id:
        raise ApiError(status.HTTP_401_UNAUTHORIZED, "invalid_token")
    if device.revoked_at is not None or not device.user.active:
        raise device_revoked()
    return Principal(user=device.user, device=device)


PrincipalDep = Annotated[Principal, Depends(get_principal)]


def require_role(*roles: UserRole) -> Callable[[Principal], Awaitable[Principal]]:
    async def check(principal: PrincipalDep) -> Principal:
        if principal.user.role not in roles:
            raise ApiError(status.HTTP_403_FORBIDDEN, "forbidden")
        return principal

    return check


AdminDep = Annotated[Principal, Depends(require_role(UserRole.admin))]
