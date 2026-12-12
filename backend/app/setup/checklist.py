"""First steps of a new farm, ticked off by what is already there (ADR-092)."""

from datetime import UTC, datetime
from enum import StrEnum
from pathlib import Path

from pydantic import BaseModel, Field
from sqlalchemy import Select, func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.v1.backup import backup_status
from app.farm import load_farm, load_modules
from app.models import Device, FarmSetting, Machine, Platform, Plot, Product

CHECKLIST_KEY = "setup_checklist"


class Step(StrEnum):
    farm = "farm"
    plots = "plots"
    outlines = "outlines"
    products = "products"
    machines = "machines"
    devices = "devices"
    backup = "backup"


# Ticked off by hand; the others follow the data. The modules are chosen on the
# first sign-in now (ADR-093), so none is left.
MANUAL: set[Step] = set()


class Stored(BaseModel):
    hidden: bool = False
    # Plain strings: a step may disappear in a later version.
    ticked: list[str] = Field(default_factory=list)


class Item(BaseModel):
    key: Step
    done: bool
    manual: bool
    # e.g. the number of plots still to check
    count: int | None = None


class Checklist(BaseModel):
    hidden: bool
    items: list[Item]

    @property
    def complete(self) -> bool:
        return all(i.done for i in self.items)


async def load_stored(session: AsyncSession) -> tuple[Stored, FarmSetting | None]:
    row = await session.scalar(select(FarmSetting).where(FarmSetting.key == CHECKLIST_KEY))
    return (Stored.model_validate(row.value) if row else Stored()), row


async def _count(session: AsyncSession, query: Select[int]) -> int:
    return int(await session.scalar(query) or 0)


async def build(session: AsyncSession, backup_file: Path) -> Checklist:
    stored, _row = await load_stored(session)
    farm, _version = await load_farm(session)
    plots = await _count(
        session, select(func.count()).select_from(Plot).where(Plot.active.is_(True))
    )
    to_check = await _count(
        session,
        select(func.count())
        .select_from(Plot)
        .where(Plot.active.is_(True), Plot.geometry_needs_review.is_(True)),
    )
    products = await _count(
        session, select(func.count()).select_from(Product).where(Product.active.is_(True))
    )
    machines = await _count(
        session, select(func.count()).select_from(Machine).where(Machine.active.is_(True))
    )
    devices = await _count(
        session,
        select(func.count())
        .select_from(Device)
        .where(Device.platform != Platform.web, Device.revoked_at.is_(None)),
    )
    backup = backup_status(backup_file, datetime.now(UTC))
    done = {
        Step.farm: bool(farm.name.strip() and farm.address.strip()),
        Step.plots: plots > 0,
        Step.outlines: plots > 0 and to_check == 0,
        Step.products: products > 0,
        Step.machines: machines > 0,
        Step.devices: devices > 0,
        Step.backup: backup.last_success is not None and backup.failing_since is None,
    }
    # Steps of switched-off modules are left out (ADR-093).
    modules, _version = await load_modules(session)
    shown = [
        step
        for step in Step
        if (step != Step.products or modules.spray or modules.stock)
        and (step != Step.machines or modules.machines)
    ]
    counts = {Step.plots: plots, Step.outlines: to_check}
    return Checklist(
        hidden=stored.hidden,
        items=[
            Item(key=step, done=done[step], manual=step in MANUAL, count=counts.get(step))
            for step in shown
        ],
    )
