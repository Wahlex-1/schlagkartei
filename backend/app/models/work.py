"""Work types, machines and recorded work (docs/SPEC.md §4, ADR-030, ADR-031).

Work types and machines are master data, `admin` only, online (rule 4). Work
sessions are movement data (rule 2): pushed by the device as one payload with
their work records, never changed afterwards.
"""

import uuid
from datetime import date, datetime
from decimal import Decimal
from enum import StrEnum
from typing import Any

from sqlalchemy import (
    ARRAY,
    CheckConstraint,
    Date,
    ForeignKey,
    Index,
    Integer,
    Numeric,
    String,
    Text,
    Uuid,
    text,
)
from sqlalchemy.dialects.postgresql import JSONB
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.models.base import Base, MasterDataMixin, MovementMixin, SyncedMixin, str_enum


class WorkCategory(StrEnum):
    manual = "manual"
    machine = "machine"
    spray = "spray"
    harvest = "harvest"
    other = "other"


class WorkGroup(StrEnum):
    """Topic of a work type in the pickers, e.g. soil for mulching, rotary tillage and
    rotary harrowing (ADR-097). Null for own types the farm manager has not sorted."""

    pruning = "pruning"
    canopy = "canopy"
    vintage = "vintage"
    soil = "soil"
    sowing = "sowing"
    protection = "protection"
    fertilising = "fertilising"
    establishment = "establishment"
    harvest = "harvest"
    general = "general"


class WorkBranch(StrEnum):
    """Branch a work type belongs to; null for both (ADR-061, ADR-097)."""

    vineyard = "vineyard"
    arable = "arable"


# Work that leads to a record of its own (§8, ADR-112, ADR-114); the app has the same
# lists in work_master.dart. Liming and nets are ordinary work, and so are the farm's
# own types, which have no key.
APPLICATION_KEYS = frozenset({"plant_protection", "herbicide", "mating_disruption"})
FERTILISER_KEYS = frozenset({"fertilising", "slurry_spreading", "manure_spreading"})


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
    work_group: Mapped[WorkGroup | None] = mapped_column(str_enum(WorkGroup, "work_group"))
    branch: Mapped[WorkBranch | None] = mapped_column(str_enum(WorkBranch, "work_branch"))

    @property
    def is_plant_protection(self) -> bool:
        """Recorded as a plant protection application."""
        return self.key in APPLICATION_KEYS

    @property
    def is_fertilising(self) -> bool:
        """Recorded as fertiliser records."""
        return self.key in FERTILISER_KEYS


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
    # Estimated hours per year, for a rate from the purchase price (ADR-034).
    annual_hours: Mapped[int | None] = mapped_column(Integer)
    # Machine rate (ADR-077); empty means the farm's defaults.
    residual_value: Mapped[Decimal | None] = mapped_column(Numeric(12, 2))
    fuel_l_per_h: Mapped[Decimal | None] = mapped_column(Numeric(5, 2))
    repair_per_h: Mapped[Decimal | None] = mapped_column(Numeric(7, 2))
    # EUR per year instead of the percentage of the purchase price.
    housing_per_year: Mapped[Decimal | None] = mapped_column(Numeric(9, 2))
    insurance_per_year: Mapped[Decimal | None] = mapped_column(Numeric(9, 2))
    notes: Mapped[str | None] = mapped_column(Text)


class WorkSource(StrEnum):
    # Entered afterwards with from-to times.
    manual = "manual"
    # Start/stop tapped live on the device, without GPS (ADR-032).
    live = "live"
    gps = "gps"
    # Only ticked off, without times; not in the reports (ADR-047).
    check = "check"
    # A number of hours without clock times: start and end are the same moment, noon
    # of the day, and only the field time is known (ADR-112).
    hours = "hours"


class WorkSession(MovementMixin, Base):
    """One entry for a crew: same work and same times for every person (ADR-031)."""

    __tablename__ = "work_sessions"
    __table_args__ = (CheckConstraint("helpers BETWEEN 0 AND 100", name="helpers"),)

    # Everyone who worked; the recording person only if they worked too.
    crew_user_ids: Mapped[list[uuid.UUID]] = mapped_column(ARRAY(Uuid))
    # Helpers without a name who worked the same plots and times; they have no
    # records, the report counts them at the helper rate (ADR-049).
    helpers: Mapped[int] = mapped_column(server_default=text("0"))
    work_type_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("work_types.id"), index=True)
    machine_id: Mapped[uuid.UUID | None] = mapped_column(ForeignKey("machines.id"))
    implement_id: Mapped[uuid.UUID | None] = mapped_column(ForeignKey("machines.id"))
    task_id: Mapped[uuid.UUID | None] = mapped_column(ForeignKey("tasks.id"), index=True)
    started_at: Mapped[datetime] = mapped_column(index=True)
    ended_at: Mapped[datetime]
    source: Mapped[WorkSource] = mapped_column(str_enum(WorkSource, "source"))
    note: Mapped[str | None] = mapped_column(Text)

    records: Mapped[list["WorkRecord"]] = relationship(lazy="selectin", order_by="WorkRecord.id")


class WorkRecord(SyncedMixin, Base):
    """Work of one person on one plot (Arbeitsgang); a sub-row of its session."""

    __tablename__ = "work_records"

    session_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("work_sessions.id"), index=True)
    user_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("users.id"), index=True)
    # Null for work without area, e.g. in the workshop.
    plot_id: Mapped[uuid.UUID | None] = mapped_column(ForeignKey("plots.id"), index=True)
    # Copies of the session, so evaluations need no join (§4).
    work_type_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("work_types.id"))
    machine_id: Mapped[uuid.UUID | None] = mapped_column(ForeignKey("machines.id"))
    implement_id: Mapped[uuid.UUID | None] = mapped_column(ForeignKey("machines.id"))
    task_id: Mapped[uuid.UUID | None] = mapped_column(ForeignKey("tasks.id"), index=True)
    started_at: Mapped[datetime] = mapped_column(index=True)
    ended_at: Mapped[datetime]
    field_time_s: Mapped[int] = mapped_column(Integer)
    transit_time_s: Mapped[int] = mapped_column(Integer, server_default=text("0"))
    worked_area_m2: Mapped[Decimal | None] = mapped_column(Numeric(12, 1))
    # How a partial area was given; both null means the full plot.
    worked_rows: Mapped[int | None] = mapped_column(Integer)
    worked_share_pct: Mapped[Decimal | None] = mapped_column(Numeric(5, 2))
    source: Mapped[WorkSource] = mapped_column(str_enum(WorkSource, "source"))


class TrackChunk(MovementMixin, Base):
    """Raw GPS points of a session in chunks (docs/SPEC.md §7, §12, ADR-035).

    Pushed by the device after its session; never pulled, only `admin` sees them.
    Not append-only: deleted after the retention period (§12), so no trigger.
    """

    __tablename__ = "track_chunks"

    session_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("work_sessions.id"), index=True)
    started_at: Mapped[datetime]
    ended_at: Mapped[datetime] = mapped_column(index=True)
    # [{"ts": ISO time, "lat", "lon", "accuracy_m", "speed_mps", "heading_deg",
    #   "yaw_rate_dps", "vibration_mps2"}, ...] in time order.
    points: Mapped[list[dict[str, Any]]] = mapped_column(JSONB)
    # Recorded for the study (ADR-108): kept beyond the retention period.
    study: Mapped[bool] = mapped_column(server_default=text("false"))


class LiveTrack(Base):
    """The track of GPS work for a task while it runs (ADR-087).

    Sent by the recording device every few seconds, so the others working on the
    task see the line and where the machine is. Not synced and not movement data:
    the device overwrites its own row, and it is deleted once the saved entry's
    track chunks took over, after a week at the latest, and with the task closed
    nobody but `admin` sees track lines any more.
    """

    __tablename__ = "live_tracks"

    # The id of the live work; the first saved entry keeps it (ADR-035).
    id: Mapped[uuid.UUID] = mapped_column(primary_key=True)
    task_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("tasks.id"), index=True)
    user_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("users.id"))
    device_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("devices.id"))
    work_type_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("work_types.id"))
    machine_id: Mapped[uuid.UUID | None] = mapped_column(ForeignKey("machines.id"))
    implement_id: Mapped[uuid.UUID | None] = mapped_column(ForeignKey("machines.id"))
    started_at: Mapped[datetime]
    updated_at: Mapped[datetime] = mapped_column(index=True)
    paused: Mapped[bool] = mapped_column(server_default=text("false"))
    ended_at: Mapped[datetime | None]
    # [{"ts": ISO time, "lat", "lon"}, ...] in time order, only appended.
    points: Mapped[list[dict[str, Any]]] = mapped_column(JSONB)
