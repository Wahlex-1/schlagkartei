"""Farm-wide settings for `admin`: GPS parameters (docs/SPEC.md §7, ADR-035) and the
farm details (ADR-041).

Master data, edited online (rule 4); every device receives them by pull.
"""

from fastapi import APIRouter, status
from pydantic import BaseModel
from sqlalchemy import select

from app.auth.deps import AdminDep, PrincipalDep, SessionDep, SettingsDep
from app.errors import ApiError
from app.farm import (
    FARM_SETTINGS_KEY,
    FARM_TYPE_KEY,
    FarmDetails,
    FarmType,
    Modules,
    load_farm,
    load_farm_type,
    load_modules,
    store_modules,
)
from app.models import FarmSetting
from app.work.gps import GPS_SETTINGS_KEY, GpsParams

router = APIRouter(prefix="/admin/settings", tags=["settings"])
# Readable for every signed-in person, e.g. the web client of `staff`.
public_router = APIRouter(prefix="/settings", tags=["settings"])


class GpsSettingsOut(BaseModel):
    params: GpsParams
    # Null while the defaults apply.
    version: int | None


class GpsSettingsUpdate(BaseModel):
    version: int | None
    params: GpsParams


@router.get("/gps")
async def get_gps(_: AdminDep, session: SessionDep) -> GpsSettingsOut:
    row = await session.scalar(select(FarmSetting).where(FarmSetting.key == GPS_SETTINGS_KEY))
    if row is None:
        return GpsSettingsOut(params=GpsParams(), version=None)
    return GpsSettingsOut(params=GpsParams.model_validate(row.value), version=row.version)


@router.put("/gps")
async def put_gps(body: GpsSettingsUpdate, _: AdminDep, session: SessionDep) -> GpsSettingsOut:
    row = await session.scalar(select(FarmSetting).where(FarmSetting.key == GPS_SETTINGS_KEY))
    if (row.version if row is not None else None) != body.version:
        raise ApiError(status.HTTP_409_CONFLICT, "version_conflict")
    value = body.params.model_dump()
    if row is None:
        row = FarmSetting(key=GPS_SETTINGS_KEY, value=value)
        session.add(row)
    else:
        row.value = value
    await session.commit()
    await session.refresh(row)
    return GpsSettingsOut(params=GpsParams.model_validate(row.value), version=row.version)


class FarmOut(BaseModel):
    details: FarmDetails
    version: int | None


class FarmUpdate(BaseModel):
    version: int | None
    details: FarmDetails


@router.get("/farm")
async def get_farm(_: AdminDep, session: SessionDep, settings: SettingsDep) -> FarmOut:
    details, version = await load_farm(session, settings.farm_name)
    return FarmOut(details=details, version=version)


@router.put("/farm")
async def put_farm(body: FarmUpdate, _: AdminDep, session: SessionDep) -> FarmOut:
    row = await session.scalar(select(FarmSetting).where(FarmSetting.key == FARM_SETTINGS_KEY))
    if (row.version if row is not None else None) != body.version:
        raise ApiError(status.HTTP_409_CONFLICT, "version_conflict")
    # Apps before ADR-076 send no manager; keep the stored one then.
    manager = body.details.manager
    if "manager" not in body.details.model_fields_set and row is not None:
        manager = FarmDetails.model_validate(row.value).manager
    details = FarmDetails(
        name=body.details.name.strip(),
        address=body.details.address.strip(),
        manager=manager.strip(),
    )
    if row is None:
        row = FarmSetting(key=FARM_SETTINGS_KEY, value=details.model_dump())
        session.add(row)
    else:
        row.value = details.model_dump()
    await session.commit()
    await session.refresh(row)
    return FarmOut(details=FarmDetails.model_validate(row.value), version=row.version)


class FarmTypeOut(BaseModel):
    # False until the farm manager has chosen (first sign-in, ADR-061).
    chosen: bool
    vineyard: bool
    arable: bool
    version: int | None


class FarmTypeUpdate(BaseModel):
    version: int | None
    vineyard: bool
    arable: bool


def _farm_type_out(value: FarmType | None, version: int | None) -> FarmTypeOut:
    # Until chosen everything is shown.
    shown = value or FarmType(vineyard=True, arable=True)
    return FarmTypeOut(
        chosen=value is not None, vineyard=shown.vineyard, arable=shown.arable, version=version
    )


@public_router.get("/farm-type")
async def get_farm_type(_: PrincipalDep, session: SessionDep) -> FarmTypeOut:
    return _farm_type_out(*await load_farm_type(session))


@router.put("/farm-type")
async def put_farm_type(body: FarmTypeUpdate, _: AdminDep, session: SessionDep) -> FarmTypeOut:
    if not (body.vineyard or body.arable):
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "farm_type_empty")
    row = await session.scalar(select(FarmSetting).where(FarmSetting.key == FARM_TYPE_KEY))
    if (row.version if row is not None else None) != body.version:
        raise ApiError(status.HTTP_409_CONFLICT, "version_conflict")
    value = FarmType(vineyard=body.vineyard, arable=body.arable).model_dump()
    if row is None:
        row = FarmSetting(key=FARM_TYPE_KEY, value=value)
        session.add(row)
    else:
        row.value = value
    await session.commit()
    await session.refresh(row)
    return _farm_type_out(FarmType.model_validate(row.value), row.version)


class ModulesOut(Modules):
    # Null while nothing is stored (the defaults apply).
    version: int | None


class ModulesUpdate(BaseModel):
    version: int | None
    # A switch left out keeps its stored value (older apps know only some).
    leases: bool | None = None
    fertilising: bool | None = None
    spray: bool | None = None
    stock: bool | None = None
    machines: bool | None = None
    alerts: bool | None = None
    gps: bool | None = None
    costs: bool | None = None
    research: bool | None = None
    weingut: bool | None = None
    assistant: bool | None = None
    harvest: bool | None = None


def _out(modules: Modules, version: int | None) -> ModulesOut:
    return ModulesOut(**modules.model_dump(), version=version)


@public_router.get("/modules")
async def get_modules(_: PrincipalDep, session: SessionDep) -> ModulesOut:
    """Optional modules (ADR-089, ADR-093); switching off only hides, the data stay."""
    return _out(*await load_modules(session))


@router.put("/modules")
async def put_modules(body: ModulesUpdate, _: AdminDep, session: SessionDep) -> ModulesOut:
    current, version = await load_modules(session)
    if version != body.version:
        raise ApiError(status.HTTP_409_CONFLICT, "version_conflict")
    changes = body.model_dump(exclude={"version"}, exclude_none=True)
    row = await store_modules(session, current.model_copy(update=changes))
    await session.commit()
    await session.refresh(row)
    return _out(Modules.model_validate(row.value), row.version)
