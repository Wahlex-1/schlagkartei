"""Machine upkeep: maintenance items, hour meter readings, defects (docs/SPEC.md §4, ADR-039).

Maintenance items are master data of `admin`. Machine events and their photos
are movement data (rule 2); whether a defect is open or a maintenance is due
is derived from the events, never stored.
"""

import uuid
from datetime import datetime
from decimal import Decimal
from enum import StrEnum

from sqlalchemy import CheckConstraint, ForeignKey, Integer, Numeric, String, Text
from sqlalchemy.orm import Mapped, mapped_column

from app.models.base import Base, MasterDataMixin, MovementMixin, str_enum


class MaintenanceItem(MasterDataMixin, Base):
    """Recurring upkeep of a machine, e.g. oil change every 250 h or every year."""

    __tablename__ = "maintenance_items"
    __table_args__ = (
        CheckConstraint(
            "interval_hours IS NOT NULL OR interval_days IS NOT NULL", name="has_interval"
        ),
        CheckConstraint("interval_hours IS NULL OR interval_hours > 0", name="hours_positive"),
        CheckConstraint("interval_days IS NULL OR interval_days > 0", name="days_positive"),
    )

    machine_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("machines.id"), index=True)
    title: Mapped[str] = mapped_column(String(200))
    interval_hours: Mapped[Decimal | None] = mapped_column(Numeric(8, 1))
    interval_days: Mapped[int | None] = mapped_column(Integer)


class MachineEventKind(StrEnum):
    hour_meter_reading = "hour_meter_reading"
    maintenance_done = "maintenance_done"
    defect = "defect"
    defect_resolved = "defect_resolved"


class MachineEvent(MovementMixin, Base):
    __tablename__ = "machine_events"
    __table_args__ = (
        CheckConstraint(
            "kind <> 'hour_meter_reading' OR hours IS NOT NULL", name="reading_has_hours"
        ),
        CheckConstraint(
            "kind <> 'maintenance_done' OR maintenance_item_id IS NOT NULL",
            name="maintenance_has_item",
        ),
        CheckConstraint(
            "kind <> 'defect_resolved' OR defect_id IS NOT NULL", name="resolves_defect"
        ),
        CheckConstraint("hours IS NULL OR hours >= 0", name="hours_not_negative"),
    )

    machine_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("machines.id"), index=True)
    kind: Mapped[MachineEventKind] = mapped_column(str_enum(MachineEventKind, "machine_event_kind"))
    ts: Mapped[datetime]
    # The hour meter as read; optional for a maintenance.
    hours: Mapped[Decimal | None] = mapped_column(Numeric(8, 1))
    maintenance_item_id: Mapped[uuid.UUID | None] = mapped_column(
        ForeignKey("maintenance_items.id")
    )
    # The defect a `defect_resolved` closes.
    defect_id: Mapped[uuid.UUID | None] = mapped_column(ForeignKey("machine_events.id"))
    text: Mapped[str | None] = mapped_column(Text)


class MachineEventPhoto(MovementMixin, Base):
    """A defect photo's description; the file follows by upload, like alert photos."""

    __tablename__ = "machine_event_photos"

    machine_event_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("machine_events.id"), index=True)
    sha256: Mapped[str] = mapped_column(String(64), index=True)
    content_type: Mapped[str] = mapped_column(String(50))
    size_bytes: Mapped[int] = mapped_column(Integer)
    width: Mapped[int] = mapped_column(Integer)
    height: Mapped[int] = mapped_column(Integer)
