"""Farm-wide settings for `admin`: GPS parameters (docs/SPEC.md §7, ADR-035) and the
farm details (ADR-041).

Master data, edited online (rule 4); every device receives them by pull.
"""

from fastapi import APIRouter, status
from pydantic import BaseModel
from sqlalchemy import select

from app.auth.deps import AdminDep, SessionDep, SettingsDep
from app.errors import ApiError
from app.farm import FARM_SETTINGS_KEY, FarmDetails, load_farm
from app.models import FarmSetting
from app.work.gps import GPS_SETTINGS_KEY, GpsParams

router = APIRouter(prefix="/admin/settings", tags=["settings"])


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
    details = FarmDetails(
        name=body.details.name.strip(),
        address=body.details.address.strip(),
        farm_number=body.details.farm_number.strip(),
    )
    if row is None:
        row = FarmSetting(key=FARM_SETTINGS_KEY, value=details.model_dump())
        session.add(row)
    else:
        row.value = details.model_dump()
    await session.commit()
    await session.refresh(row)
    return FarmOut(details=FarmDetails.model_validate(row.value), version=row.version)
