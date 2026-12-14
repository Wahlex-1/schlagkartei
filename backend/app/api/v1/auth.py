"""Authentication endpoints (docs/SPEC.md §6)."""

import uuid
from typing import Annotated

from fastapi import APIRouter, Cookie, Depends, Request, Response, status
from pydantic import BaseModel, Field

from app.auth import service
from app.auth.deps import PrincipalDep, SessionDep, SettingsDep
from app.auth.rate_limit import client_ip, limit_auth_requests
from app.config import Settings
from app.errors import ApiError
from app.farm import load_farm
from app.models import Language, Platform, PlotNaming, User, UserRole

router = APIRouter(prefix="/auth", tags=["auth"], dependencies=[Depends(limit_auth_requests)])

REFRESH_COOKIE = "sk_refresh"
REFRESH_COOKIE_PATH = "/api/v1/auth"


class UserInfo(BaseModel):
    id: uuid.UUID
    display_name: str
    role: UserRole
    language: str
    plot_naming: PlotNaming

    @classmethod
    def of(cls, user: User) -> "UserInfo":
        return cls(
            id=user.id,
            display_name=user.display_name,
            role=user.role,
            language=user.language,
            plot_naming=user.plot_naming,
        )


class TokenResponse(BaseModel):
    access_token: str
    token_type: str = "bearer"  # noqa: S105
    expires_in: int
    # Only for mobile clients; the web client gets it as httpOnly cookie (ADR-013).
    refresh_token: str | None = None
    device_id: uuid.UUID
    user: UserInfo


def _token_response(issued: service.IssuedTokens, *, include_refresh: bool) -> TokenResponse:
    return TokenResponse(
        access_token=issued.access_token,
        expires_in=issued.expires_in,
        refresh_token=issued.refresh_token if include_refresh else None,
        device_id=issued.device.id,
        user=UserInfo.of(issued.device.user),
    )


def _set_refresh_cookie(response: Response, token: str, settings: Settings) -> None:
    response.set_cookie(
        REFRESH_COOKIE,
        token,
        max_age=365 * 24 * 3600,
        path=REFRESH_COOKIE_PATH,
        httponly=True,
        secure=settings.refresh_cookie_secure,
        samesite="strict",
    )


class EnrollRequest(BaseModel):
    token: str = Field(min_length=16, max_length=128)
    device_name: str = Field(min_length=1, max_length=200)
    platform: Platform


@router.post("/enroll")
async def enroll(
    body: EnrollRequest, request: Request, session: SessionDep, settings: SettingsDep
) -> TokenResponse:
    if body.platform == Platform.web:
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "platform_not_enrollable")
    issued = await service.enroll(
        session, body.token, body.device_name, body.platform, settings, client_ip(request)
    )
    return _token_response(issued, include_refresh=True)


class LoginRequest(BaseModel):
    username: str = Field(min_length=1, max_length=64)
    password: str = Field(min_length=1, max_length=1024)


@router.post("/login")
async def login(
    body: LoginRequest,
    request: Request,
    response: Response,
    session: SessionDep,
    settings: SettingsDep,
) -> TokenResponse:
    issued = await service.login(
        session, body.username, body.password, settings, client_ip(request)
    )
    _set_refresh_cookie(response, issued.refresh_token, settings)
    return _token_response(issued, include_refresh=False)


class RefreshRequest(BaseModel):
    refresh_token: str | None = Field(default=None, max_length=256)


@router.post("/refresh")
async def refresh(
    request: Request,
    response: Response,
    session: SessionDep,
    settings: SettingsDep,
    body: RefreshRequest | None = None,
    cookie_token: Annotated[str | None, Cookie(alias=REFRESH_COOKIE)] = None,
) -> TokenResponse:
    from_body = body is not None and body.refresh_token is not None
    token = body.refresh_token if body is not None and from_body else cookie_token
    if token is None:
        raise ApiError(status.HTTP_401_UNAUTHORIZED, "not_authenticated")
    issued = await service.refresh(session, token, settings, client_ip(request))
    if not from_body:
        _set_refresh_cookie(response, issued.refresh_token, settings)
    return _token_response(issued, include_refresh=from_body)


@router.post("/logout", status_code=status.HTTP_204_NO_CONTENT)
async def logout(
    principal: PrincipalDep, request: Request, response: Response, session: SessionDep
) -> None:
    await service.logout(session, principal.device, client_ip(request))
    response.delete_cookie(REFRESH_COOKIE, path=REFRESH_COOKIE_PATH)


class MeInfo(UserInfo):
    # Shown in the app's farm switcher (ADR-103); null while not entered.
    farm_name: str | None = None


@router.get("/me")
async def me(principal: PrincipalDep, session: SessionDep) -> MeInfo:
    farm, _ = await load_farm(session)
    return MeInfo(**UserInfo.of(principal.user).model_dump(), farm_name=farm.name or None)


class LanguageSet(BaseModel):
    language: Language


@router.put("/me/language")
async def set_language(body: LanguageSet, principal: PrincipalDep, session: SessionDep) -> UserInfo:
    """Everyone may switch their own UI language (ADR-040)."""
    user = principal.user
    user.language = body.language
    await session.commit()
    await session.refresh(user)
    return UserInfo.of(user)


class PlotNamingSet(BaseModel):
    plot_naming: PlotNaming


@router.put("/me/plot-naming")
async def set_plot_naming(
    body: PlotNamingSet, principal: PrincipalDep, session: SessionDep
) -> UserInfo:
    """Everyone picks for themselves which plot names they see (ADR-052)."""
    user = principal.user
    user.plot_naming = body.plot_naming
    await session.commit()
    await session.refresh(user)
    return UserInfo.of(user)
