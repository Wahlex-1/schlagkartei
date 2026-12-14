"""Setup of a new farm in the browser (ADR-092).

- `/setup`: the first farm manager through the one-time link from infra/install.sh.
- `/admin/setup/checklist`: the first steps, ticked off by what is already there.
- `/admin/server`: backup target, test backup, automatic updates and the backup password,
  carried out on the host by infra/helfer.sh.
"""

import uuid
from datetime import UTC, datetime, timedelta
from pathlib import Path
from typing import Annotated

from fastapi import APIRouter, Depends, Request, Response, status
from pydantic import BaseModel, Field, model_validator
from sqlalchemy import func, select

from app.api.v1.admin import PASSWORD_MIN_LENGTH
from app.api.v1.auth import TokenResponse, _set_refresh_cookie, _token_response
from app.api.v1.backup import BackupStatus, backup_status
from app.auth import service
from app.auth.deps import AdminDep, SessionDep, SettingsDep
from app.auth.rate_limit import client_ip, limit_auth_requests
from app.auth.security import hash_password, verify_password
from app.errors import ApiError
from app.farm import load_farm
from app.models import AuthEvent, AuthEventKind, FarmSetting, Platform, User, UserRole
from app.setup import checklist, code, helper
from app.setup.emergency_pdf import to_pdf

public_router = APIRouter(
    prefix="/setup", tags=["setup"], dependencies=[Depends(limit_auth_requests)]
)
router = APIRouter(prefix="/admin", tags=["setup"])

# Wrong codes across all clients within this window lock the setup for a while.
SETUP_FAILURE_WINDOW = timedelta(minutes=15)
SETUP_MAX_FAILURES = 10


# --- First farm manager --------------------------------------------------------------


class SetupStatus(BaseModel):
    # True while no farm manager exists; the web app then offers the setup page.
    open: bool


@public_router.get("/status")
async def setup_status(session: SessionDep) -> SetupStatus:
    return SetupStatus(open=not await code.has_admin(session))


class SetupAdmin(BaseModel):
    code: str = Field(min_length=1, max_length=200)
    username: str = Field(min_length=1, max_length=64, pattern=r"^[A-Za-z0-9._-]+$")
    display_name: str = Field(min_length=1, max_length=200)
    password: str = Field(min_length=PASSWORD_MIN_LENGTH, max_length=1024)


async def _locked(session: SessionDep) -> bool:
    since = datetime.now(UTC) - SETUP_FAILURE_WINDOW
    failures = await session.scalar(
        select(func.count())
        .select_from(AuthEvent)
        .where(AuthEvent.kind == AuthEventKind.setup_failed, AuthEvent.ts > since)
    )
    return (failures or 0) >= SETUP_MAX_FAILURES


@public_router.post("/admin")
async def setup_admin(
    body: SetupAdmin,
    request: Request,
    response: Response,
    session: SessionDep,
    settings: SettingsDep,
) -> TokenResponse:
    ip = client_ip(request)
    if await code.has_admin(session):
        raise ApiError(status.HTTP_409_CONFLICT, "setup_closed")
    if await _locked(session):
        raise ApiError(status.HTTP_429_TOO_MANY_REQUESTS, "setup_locked")
    if not await code.check(session, body.code):
        service.log_event(session, AuthEventKind.setup_failed, ip=ip)
        await session.commit()
        raise ApiError(status.HTTP_403_FORBIDDEN, "setup_code_invalid")
    if await session.scalar(select(User).where(User.username == body.username)):
        raise ApiError(status.HTTP_409_CONFLICT, "username_taken")

    user = User(
        username=body.username,
        display_name=body.display_name.strip(),
        role=UserRole.admin,
        password_hash=hash_password(body.password),
    )
    session.add(user)
    await session.flush()
    await code.remove(session)
    device = service._new_device(user, "Web", Platform.web)
    session.add(device)
    issued = service._issue(device, settings)
    await session.flush()
    service.log_event(
        session, AuthEventKind.setup_completed, user_id=user.id, device_id=device.id, ip=ip
    )
    await session.commit()
    _set_refresh_cookie(response, issued.refresh_token, settings)
    return _token_response(issued, include_refresh=False)


# --- Checklist ----------------------------------------------------------------------------


@router.get("/setup/checklist")
async def get_checklist(
    _admin: AdminDep, session: SessionDep, settings: SettingsDep
) -> checklist.Checklist:
    return await checklist.build(session, Path(settings.backup_status_file))


class ChecklistUpdate(BaseModel):
    hidden: bool | None = None
    # Only steps ticked off by hand
    ticked: dict[checklist.Step, bool] = Field(default_factory=dict)

    @model_validator(mode="after")
    def manual_only(self) -> "ChecklistUpdate":
        if any(step not in checklist.MANUAL for step in self.ticked):
            raise ValueError("only manual steps can be ticked off")
        return self


@router.put("/setup/checklist")
async def put_checklist(
    body: ChecklistUpdate, _admin: AdminDep, session: SessionDep, settings: SettingsDep
) -> checklist.Checklist:
    stored, row = await checklist.load_stored(session)
    if body.hidden is not None:
        stored.hidden = body.hidden
    ticked = set(stored.ticked)
    for step, on in body.ticked.items():
        if on:
            ticked.add(step)
        else:
            ticked.discard(step)
    stored.ticked = sorted(ticked)
    value = stored.model_dump(mode="json")
    if row is None:
        session.add(FarmSetting(key=checklist.CHECKLIST_KEY, value=value))
    else:
        row.value = value
    await session.commit()
    return await checklist.build(session, Path(settings.backup_status_file))


# --- Server helper ---------------------------------------------------------------------------


class EmergencyOut(BaseModel):
    restic_password: str
    address: str
    repository: str


class ServerOut(BaseModel):
    # infra/helfer.sh has reported at least once
    installed: bool
    # Requests can be written; false e.g. before the first update with the helper
    available: bool
    repository: str
    public_key: str
    auto_update: bool
    backup: BackupStatus
    requests: dict[str, helper.RequestState]
    # Until the farm manager confirms having noted the password
    emergency: EmergencyOut | None


def _paths(settings: SettingsDep) -> tuple[Path, Path, Path]:
    return (
        Path(settings.helper_request_dir),
        Path(settings.helper_state_file),
        Path(settings.helper_emergency_file),
    )


@router.get("/server")
async def get_server(_admin: AdminDep, settings: SettingsDep) -> ServerOut:
    requests_dir, state_file, emergency_file = _paths(settings)
    state = helper.state(state_file)
    requests = dict(state.requests)
    for waiting in helper.pending(requests_dir):
        requests.setdefault(waiting, helper.RequestState(state="waiting"))
    emergency = helper.emergency(emergency_file)
    return ServerOut(
        installed=state.installed,
        available=helper.writable(requests_dir),
        repository=state.backup.repository,
        public_key=state.backup.public_key,
        auto_update=state.auto_update,
        backup=backup_status(Path(settings.backup_status_file), datetime.now(UTC)),
        requests=requests,
        emergency=EmergencyOut(**emergency.model_dump()) if emergency else None,
    )


class RequestOut(BaseModel):
    request_id: uuid.UUID


def _submit(
    settings: SettingsDep, action: helper.Action, params: dict[str, object] | None = None
) -> RequestOut:
    try:
        request_id = helper.submit(Path(settings.helper_request_dir), action, params)
    except helper.HelperUnavailable as e:
        raise ApiError(status.HTTP_503_SERVICE_UNAVAILABLE, "helper_unavailable") from e
    return RequestOut(request_id=request_id)


Credential = Annotated[str | None, Field(default=None, pattern=helper.CREDENTIAL.pattern)]


class BackupTarget(BaseModel):
    repository: str = Field(max_length=300, pattern=helper.REPOSITORY.pattern)
    # The farm manager's own password: a taken-over session cannot redirect the backup.
    password: str = Field(min_length=1, max_length=1024)
    aws_access_key_id: Credential = None
    aws_secret_access_key: Credential = None
    aws_default_region: Credential = None
    b2_account_id: Credential = None
    b2_account_key: Credential = None


@router.post("/server/backup-target")
async def set_backup_target(
    body: BackupTarget,
    principal: AdminDep,
    request: Request,
    session: SessionDep,
    settings: SettingsDep,
) -> RequestOut:
    if not verify_password(principal.user.password_hash, body.password):
        raise ApiError(status.HTTP_403_FORBIDDEN, "password_wrong")
    params = body.model_dump(exclude={"password"}, exclude_none=True)
    out = _submit(settings, helper.Action.backup_target, params)
    service.log_event(
        session,
        AuthEventKind.backup_target_changed,
        user_id=principal.user.id,
        device_id=principal.device.id,
        ip=client_ip(request),
        detail={"repository": body.repository},
    )
    await session.commit()
    return out


class StorageBox(BaseModel):
    """A Hetzner Storage Box by its user and password (ADR-100).

    The helper installs the backup key with the box password once and forgets it; the
    farm manager no longer copies a key into the provider's account.
    """

    user: str = Field(pattern=helper.STORAGE_BOX_USER.pattern)
    box_password: str = Field(min_length=1, max_length=200, pattern=r"^[^\r\n\x00]+$")
    password: str = Field(min_length=1, max_length=1024)


@router.post("/server/storage-box")
async def connect_storage_box(
    body: StorageBox,
    principal: AdminDep,
    request: Request,
    session: SessionDep,
    settings: SettingsDep,
) -> RequestOut:
    if not verify_password(principal.user.password_hash, body.password):
        raise ApiError(status.HTTP_403_FORBIDDEN, "password_wrong")
    out = _submit(
        settings,
        helper.Action.storage_box,
        {"user": body.user, "box_password": body.box_password},
    )
    service.log_event(
        session,
        AuthEventKind.backup_target_changed,
        user_id=principal.user.id,
        device_id=principal.device.id,
        ip=client_ip(request),
        detail={"repository": helper.storage_box_repository(body.user)},
    )
    await session.commit()
    return out


@router.post("/server/backup-test")
async def start_test_backup(_admin: AdminDep, settings: SettingsDep) -> RequestOut:
    return _submit(settings, helper.Action.backup_test)


class AutoUpdate(BaseModel):
    on: bool


@router.put("/server/auto-update")
async def set_auto_update(body: AutoUpdate, _admin: AdminDep, settings: SettingsDep) -> RequestOut:
    return _submit(settings, helper.Action.auto_update, {"on": body.on})


@router.post("/server/password-noted")
async def password_noted(_admin: AdminDep, settings: SettingsDep) -> RequestOut:
    return _submit(settings, helper.Action.password_noted)


@router.get("/server/emergency.pdf")
async def emergency_sheet(_admin: AdminDep, session: SessionDep, settings: SettingsDep) -> Response:
    emergency = helper.emergency(Path(settings.helper_emergency_file))
    if emergency is None:
        raise ApiError(status.HTTP_404_NOT_FOUND, "emergency_gone")
    farm, _version = await load_farm(session, settings.farm_name)
    body = to_pdf(emergency, farm.name, datetime.now(UTC))
    return Response(
        body,
        media_type="application/pdf",
        headers={"Content-Disposition": 'attachment; filename="notfallblatt.pdf"'},
    )
