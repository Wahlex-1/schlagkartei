"""Name, address and farm number of the business, e.g. for the plant protection record.

Master data of `admin` in `farm_settings` (rule 4, ADR-041).
"""

from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models import FarmSetting

FARM_SETTINGS_KEY = "farm"
FARM_TYPE_KEY = "farm_type"
MODULES_KEY = "modules"


class FarmDetails(BaseModel):
    name: str = Field(default="", max_length=200)
    address: str = Field(default="", max_length=500)
    # Betriebsleitung, named as the person responsible in the record (ADR-076).
    manager: str = Field(default="", max_length=200)
    # No Betriebsnummer (ADR-070); a stored or sent one is ignored.


async def load_farm(
    session: AsyncSession, fallback_name: str = ""
) -> tuple[FarmDetails, int | None]:
    """The stored details and their version; null while nothing is stored."""
    row = await session.scalar(select(FarmSetting).where(FarmSetting.key == FARM_SETTINGS_KEY))
    if row is None:
        return FarmDetails(name=fallback_name), None
    return FarmDetails.model_validate(row.value), row.version


class FarmType(BaseModel):
    """What the farm uses the Schlagkartei for (ADR-061); at least one of both."""

    vineyard: bool
    arable: bool


async def load_farm_type(session: AsyncSession) -> tuple[FarmType | None, int | None]:
    """The choice and its version; null until the farm manager has chosen."""
    row = await session.scalar(select(FarmSetting).where(FarmSetting.key == FARM_TYPE_KEY))
    if row is None:
        return None, None
    return FarmType.model_validate(row.value), row.version


class Modules(BaseModel):
    """Optional parts of the Schlagkartei a farm can switch on (ADR-089)."""

    # Leases, plough swaps and their agreements.
    leases: bool = False
    # Fertiliser needs, plans and records after the DüV (ADR-091).
    fertilising: bool = False


async def load_modules(session: AsyncSession) -> tuple[Modules, int | None]:
    """The switched-on modules and their version; all off while nothing is stored."""
    row = await session.scalar(select(FarmSetting).where(FarmSetting.key == MODULES_KEY))
    if row is None:
        return Modules(), None
    return Modules.model_validate(row.value), row.version


async def store_modules(session: AsyncSession, modules: Modules) -> FarmSetting:
    """Saves the switches; the caller commits."""
    row = await session.scalar(select(FarmSetting).where(FarmSetting.key == MODULES_KEY))
    if row is None:
        row = FarmSetting(key=MODULES_KEY, value=modules.model_dump())
        session.add(row)
    else:
        row.value = modules.model_dump()
    return row
