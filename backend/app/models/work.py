"""Work types and machines (docs/SPEC.md §4, ADR-030). Master data, `admin` only, online."""

from datetime import date
from decimal import Decimal
from enum import StrEnum
from typing import Any

from sqlalchemy import Date, Index, Integer, Numeric, String, Text, text
from sqlalchemy.dialects.postgresql import JSONB
from sqlalchemy.orm import Mapped, mapped_column

from app.models.base import Base, MasterDataMixin, str_enum


class WorkCategory(StrEnum):
    manual = "manual"
    machine = "machine"
    spray = "spray"
    harvest = "harvest"
    other = "other"


class WorkType(MasterDataMixin, Base):
    __tablename__ = "work_types"
    __table_args__ = (
        Index("uq_work_types_key", "key", unique=True, postgresql_where=text("key IS NOT NULL")),
    )

    # Fixed name for types the code refers to, e.g. "plant_protection"; null for own types.
    key: Mapped[str | None] = mapped_column(String(50))
    # {"de": "Rebschnitt", "en": "Pruning", ...}; German is required (rule 5).
    name_l10n: Mapped[dict[str, Any]] = mapped_column(JSONB)
    category: Mapped[WorkCategory] = mapped_column(str_enum(WorkCategory, "category"))
    # False for work without area, e.g. workshop or transport.
    counts_area: Mapped[bool] = mapped_column(server_default=text("true"))


class MachineKind(StrEnum):
    tractor = "tractor"
    implement = "implement"
    sprayer = "sprayer"
    harvester = "harvester"
    vehicle = "vehicle"
    other = "other"


class Machine(MasterDataMixin, Base):
    __tablename__ = "machines"

    name: Mapped[str] = mapped_column(String(100))
    # Null until the farm manager sets it (machines taken over from Weingut.db).
    kind: Mapped[MachineKind | None] = mapped_column(str_enum(MachineKind, "kind"))
    hour_meter_start: Mapped[Decimal | None] = mapped_column(Numeric(8, 1))
    # For machine costs (§9); not sent to the devices.
    purchase_date: Mapped[date | None] = mapped_column(Date)
    purchase_price: Mapped[Decimal | None] = mapped_column(Numeric(12, 2))
    service_life_years: Mapped[int | None] = mapped_column(Integer)
    notes: Mapped[str | None] = mapped_column(Text)
