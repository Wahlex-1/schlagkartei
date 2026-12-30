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
    """Optional parts of the Schlagkartei a farm can switch on (ADR-089, ADR-093).

    The defaults are those of a new installation; switching off hides, the data stay.
    """

    # Leases, plough swaps and their agreements.
    leases: bool = False
    # Fertiliser needs and records after the DüV (ADR-091).
    fertilising: bool = False
    # Plant protection: applications, tank calculator, export (ADR-026, ADR-028).
    spray: bool = True
    # Stock of products, as the sum of its bookings (ADR-025).
    stock: bool = True
    # Machines with operating hours, maintenance and defects (ADR-030, ADR-039).
    machines: bool = True
    # Damage, infestation and scouting reports with photos (ADR-038).
    alerts: bool = True
    # GPS assignment while working, track lines, live position of colleagues (ADR-033, ADR-087).
    gps: bool = True
    # Cost rates, machine rate and costs in the reports (ADR-034, ADR-077).
    costs: bool = False
    # Farm comparison: the page to join is shown; nothing is sent without the
    # farm manager's consent (ADR-058, ADR-059, ADR-094).
    research: bool = True
    # Reconciliation with a Weingut.db from the iMac (ADR-045).
    weingut: bool = False
    # KI-Assistent with the farm's own API key; sends data to the provider (ADR-095).
    assistant: bool = False
    # Plot description: rootstock, rows, estimated row lengths and the yearly
    # training and soil management per wine year (ADR-099).
    plot_description: bool = False
    # Harvest: loads with their weight per plot (ADR-131).
    harvest: bool = True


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
