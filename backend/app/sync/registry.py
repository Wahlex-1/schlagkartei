"""Tables that take part in sync, with visibility and push rules (docs/SPEC.md §2, §5).

New tables in later phases are added to `SYNC_TABLES`; push and pull pick them up.
"""

import uuid
from collections.abc import Awaitable, Callable
from dataclasses import dataclass, field
from datetime import date, datetime
from decimal import Decimal
from itertools import pairwise
from typing import Annotated, Any, Literal

from pydantic import AfterValidator, AwareDatetime, BaseModel, ConfigDict, Field, model_validator
from sqlalchemy import ColumnElement, false, literal_column
from sqlalchemy.ext.asyncio import AsyncSession

from app.alerts.service import (
    alert_events_visible,
    alert_photos_visible,
    alerts_visible,
    check_alert,
    check_alert_event,
    check_alert_photo,
)
from app.auth.deps import Principal
from app.farm import FARM_TYPE_KEY, MODULES_KEY
from app.fertilising.service import check_record, store_record
from app.harvest.service import check_load, check_mark, store_load
from app.json_sql import as_text, json_object
from app.machines.service import check_machine_event, check_machine_event_photo
from app.models import (
    Alert,
    AlertCategory,
    AlertEvent,
    AlertEventKind,
    AlertPhoto,
    AlertSubtype,
    Base,
    FarmSetting,
    FertiliserPlan,
    FertiliserRecord,
    HarvestLoad,
    HarvestMark,
    HarvestSplit,
    Machine,
    MachineEvent,
    MachineEventKind,
    MachineEventPhoto,
    MaintenanceItem,
    Plot,
    PlotCrop,
    PlotGroup,
    PlotParcel,
    PlotSeason,
    Product,
    SprayApplication,
    SprayApplicationItem,
    SprayApplicationPlot,
    SprayPlan,
    SprayPlanItem,
    StockMovement,
    StockMovementKind,
    SyncProbe,
    Task,
    TaskEvent,
    TaskEventKind,
    TaskPriority,
    TrackChunk,
    User,
    UserRole,
    Variety,
    WorkRecord,
    WorkSession,
    WorkSource,
    WorkType,
)
from app.plots.purposes import PURPOSE_PATTERN
from app.spray.service import check_application, store_application
from app.stock.service import check_movement
from app.tasks.materials import MaterialsIn
from app.tasks.service import check_event
from app.tasks.staff import check_task, same_task, store_task
from app.work.gps import GPS_SETTINGS_KEY
from app.work.service import (
    check_session,
    check_track,
    records_visible,
    sessions_visible,
    store_session,
    store_track,
    users_visible,
)


class PushPayload(BaseModel):
    """Base for payloads clients may push. Unknown fields are rejected."""

    model_config = ConfigDict(extra="forbid", from_attributes=True)


class MovementPayload(PushPayload):
    corrects_id: uuid.UUID | None = None
    is_reversal: bool = False

    @model_validator(mode="after")
    def _reversal_needs_original(self) -> "MovementPayload":
        if self.is_reversal and self.corrects_id is None:
            raise ValueError("is_reversal requires corrects_id")
        return self


Visibility = Callable[[Principal], ColumnElement[bool] | None]
# Rules that need the database; returns a rejection reason or None.
PushCheck = Callable[[AsyncSession, Principal, Any], Awaitable[str | None]]
# Stores a payload that does not map onto one row, e.g. with sub-rows.
PushStore = Callable[[AsyncSession, Principal, uuid.UUID, Any], Awaitable[None]]


def _everyone(_: Principal) -> None:
    return None


@dataclass(frozen=True)
class SyncTable:
    name: str
    model: type[Base]
    # Fields sent to the client on pull, in addition to id and server_seq.
    pull_fields: tuple[str, ...]
    visible: Visibility = _everyone
    push_payload: type[MovementPayload] | None = None
    push_roles: frozenset[UserRole] = field(default_factory=frozenset)
    push_check: PushCheck | None = None
    push_store: PushStore | None = None
    # Whether a stored row is what the payload brings again, where fields differ.
    push_same: Callable[[Any, Any], bool] | None = None

    def change(self) -> ColumnElement[str]:
        """A row as the client gets it, written by the database (ADR-123)."""
        data = json_object({name: getattr(self.model, name) for name in self.pull_fields})
        return as_text(
            json_object(
                {
                    "table": literal_column(f"'{self.name}'"),
                    "id": self.model.id,  # type: ignore[attr-defined]
                    "server_seq": self.model.server_seq,  # type: ignore[attr-defined]
                    "data": data,
                }
            )
        )


# --- sync_probes (Phase 0 test table) -----------------------------------------


class SyncProbePayload(MovementPayload):
    note: str = Field(max_length=500)
    recorded_at: AwareDatetime


def _own_rows_for_seasonal(principal: Principal) -> ColumnElement[bool] | None:
    """Seasonal workers only see their own movement data (docs/SPEC.md §2)."""
    if principal.user.role == UserRole.seasonal:
        return SyncProbe.created_by == principal.user.id
    return None


# --- stock_movements ----------------------------------------------------------

OUTGOING = frozenset(
    {StockMovementKind.consumption, StockMovementKind.return_, StockMovementKind.disposal}
)


class StockMovementPayload(MovementPayload):
    product_id: uuid.UUID
    kind: StockMovementKind
    quantity: Decimal = Field(max_digits=12, decimal_places=3)
    package_count: int | None = Field(default=None, ge=1)
    package_size: Decimal | None = Field(default=None, gt=0, max_digits=10, decimal_places=3)
    unit_price: Decimal | None = Field(default=None, ge=0, max_digits=10, decimal_places=4)
    counted_quantity: Decimal | None = Field(default=None, ge=0, max_digits=12, decimal_places=3)
    ts: AwareDatetime
    notes: str | None = Field(default=None, max_length=2000)
    spray_application_id: uuid.UUID | None = None

    @model_validator(mode="after")
    def _consistent(self) -> "StockMovementPayload":
        if self.quantity == 0:
            raise ValueError("quantity must not be zero")
        if (self.package_count is None) != (self.package_size is None):
            raise ValueError("package_count and package_size go together")
        if (
            self.package_count is not None
            and self.package_size is not None
            and abs(self.quantity) != self.package_count * self.package_size
        ):
            raise ValueError("quantity must equal package_count * package_size")
        if self.unit_price is not None and self.kind not in (
            StockMovementKind.purchase,
            StockMovementKind.return_,
        ):
            raise ValueError("unit_price only for purchases and returns")
        is_inventory = self.kind == StockMovementKind.inventory_correction
        if (self.counted_quantity is not None) != (is_inventory and not self.is_reversal):
            raise ValueError("counted_quantity belongs to inventory corrections")
        # A reversal negates its original; check_movement compares the two.
        if not self.is_reversal:
            if self.kind == StockMovementKind.purchase and self.quantity < 0:
                raise ValueError("purchases add to the stock")
            if self.kind in OUTGOING and self.quantity > 0:
                raise ValueError("this kind takes from the stock")
        return self


# --- spray_applications ------------------------------------------------------

EppoCode = Annotated[str, Field(pattern=r"^[A-Z0-9]{3,8}$")]


class SprayApplicationPlotPayload(PushPayload):
    id: uuid.UUID
    plot_id: uuid.UUID
    treated_area_m2: Decimal = Field(gt=0, max_digits=12, decimal_places=1)
    crop_eppo_code: EppoCode
    crop_purpose: str | None = Field(default=None, pattern=PURPOSE_PATTERN)


class SprayApplicationItemPayload(PushPayload):
    id: uuid.UUID
    product_id: uuid.UUID
    dose_per_ha: Decimal = Field(gt=0, max_digits=10, decimal_places=4)
    total_quantity: Decimal = Field(gt=0, max_digits=12, decimal_places=3)


class FertiliserRecordPayload(MovementPayload):
    """Düngeaufzeichnung (ADR-091); the server adds the fertiliser's content."""

    plot_id: uuid.UUID
    product_id: uuid.UUID
    applied_on: date
    season: int = Field(ge=2000, le=2100)
    amount_kg_per_ha: Decimal = Field(ge=0, max_digits=9, decimal_places=2)
    area_m2: Decimal = Field(gt=0, max_digits=12, decimal_places=1)
    plan_id: uuid.UUID | None = None
    task_id: uuid.UUID | None = None
    applicator_user_id: uuid.UUID
    notes: str | None = Field(default=None, max_length=2000)


Kg = Annotated[Decimal, Field(ge=0, max_digits=10, decimal_places=1)]
Percent = Annotated[Decimal, Field(ge=0, le=100, max_digits=4, decimal_places=1)]


class HarvestPartPayload(PushPayload):
    """What of a plot is in a load: all of it, a share, or some of its rows."""

    plot_id: uuid.UUID
    share: Decimal = Field(gt=0, le=1, max_digits=7, decimal_places=6)
    rows: Decimal | None = Field(default=None, gt=0, max_digits=6, decimal_places=1)
    rows_total: int | None = Field(default=None, gt=0, le=10_000)
    area_m2: Decimal = Field(gt=0, max_digits=12, decimal_places=1)
    kg: Kg

    @model_validator(mode="after")
    def _rows_of_total(self) -> "HarvestPartPayload":
        if (self.rows is None) != (self.rows_total is None):
            raise ValueError("rows and rows_total belong together")
        if self.rows is not None and self.rows_total is not None and self.rows > self.rows_total:
            raise ValueError("more rows than the plot has")
        return self


class HarvestLoadPayload(MovementPayload):
    """One weighed load and the plots it came from (ADR-131)."""

    harvested_on: date
    season: int = Field(ge=2000, le=2100)
    net_kg: Kg = Field(gt=0)
    gross_kg: Kg | None = None
    tare_kg: Kg | None = None
    parts: list[HarvestPartPayload] = Field(min_length=1, max_length=200)
    split: HarvestSplit
    oechsle: Decimal | None = Field(default=None, ge=0, le=400, max_digits=4, decimal_places=1)
    moisture_pct: Percent | None = None
    protein_pct: Percent | None = None
    sugar_pct: Percent | None = None
    buyer: str | None = Field(default=None, max_length=200)
    ticket_number: str | None = Field(default=None, max_length=100)
    notes: str | None = Field(default=None, max_length=2000)

    @model_validator(mode="after")
    def _adds_up(self) -> "HarvestLoadPayload":
        if len({p.plot_id for p in self.parts}) != len(self.parts):
            raise ValueError("plots must be unique")
        if sum(p.kg for p in self.parts) != self.net_kg:
            raise ValueError("parts must add up to net_kg")
        if (self.gross_kg is None) != (self.tare_kg is None):
            raise ValueError("gross_kg and tare_kg belong together")
        if (
            self.gross_kg is not None
            and self.tare_kg is not None
            and self.gross_kg - self.tare_kg != self.net_kg
        ):
            raise ValueError("net_kg must be gross_kg minus tare_kg")
        # Late crops and ice wine are harvested after the turn of the year.
        if self.season not in (self.harvested_on.year, self.harvested_on.year - 1):
            raise ValueError("season must be the year of the harvest or the one before")
        return self


class HarvestMarkPayload(MovementPayload):
    plot_id: uuid.UUID
    season: int = Field(ge=2000, le=2100)
    finished: bool


class SprayApplicationPayload(MovementPayload):
    """One application with its plots and products; all record fields of §8 are required."""

    plan_id: uuid.UUID | None = None
    task_id: uuid.UUID | None = None
    applicator_user_id: uuid.UUID
    machine_id: uuid.UUID | None = None
    implement_id: uuid.UUID | None = None
    started_at: AwareDatetime
    ended_at: AwareDatetime | None = None
    bbch_stage: str = Field(pattern=r"^\d{2}$")
    plant_height_cm: Decimal | None = Field(default=None, gt=0, max_digits=6, decimal_places=1)
    water_l_per_ha: Decimal | None = Field(default=None, gt=0, max_digits=7, decimal_places=1)
    target: str | None = Field(default=None, max_length=200)
    weather_note: str | None = Field(default=None, max_length=500)
    notes: str | None = Field(default=None, max_length=5000)
    plots: list[SprayApplicationPlotPayload] = Field(min_length=1)
    items: list[SprayApplicationItemPayload] = Field(min_length=1)

    @model_validator(mode="after")
    def _consistent(self) -> "SprayApplicationPayload":
        if self.ended_at is not None and self.ended_at < self.started_at:
            raise ValueError("ended_at before started_at")
        if len({p.plot_id for p in self.plots}) != len(self.plots):
            raise ValueError("plots must be unique")
        if len({i.product_id for i in self.items}) != len(self.items):
            raise ValueError("products must be unique")
        # Same order as the stored rows, so a repeated push compares equal.
        self.plots.sort(key=lambda p: p.id)
        self.items.sort(key=lambda i: i.id)
        return self


# --- work_sessions -----------------------------------------------------------

# Work is accepted from 2000 to 2100 only: anything outside is a wrong clock or
# a typo, and would distort the reports for good (ADR-105).
WORK_FIRST_YEAR = 2000
WORK_LAST_YEAR = 2100


def _work_year(value: datetime) -> datetime:
    if not WORK_FIRST_YEAR <= value.year <= WORK_LAST_YEAR:
        raise ValueError(f"work must lie in {WORK_FIRST_YEAR} to {WORK_LAST_YEAR}")
    return value


WorkTime = Annotated[AwareDatetime, AfterValidator(_work_year)]


class WorkRecordPayload(PushPayload):
    id: uuid.UUID
    user_id: uuid.UUID
    plot_id: uuid.UUID | None = None
    started_at: WorkTime
    ended_at: WorkTime
    worked_area_m2: Decimal | None = Field(default=None, gt=0, max_digits=12, decimal_places=1)
    worked_rows: int | None = Field(default=None, ge=1, le=100_000)
    worked_share_pct: Decimal | None = Field(
        default=None, gt=0, le=100, max_digits=5, decimal_places=2
    )
    # Default: the whole span; from GPS a share of it when plots are worked at
    # the same time, plus the way from the previous plot (ADR-033).
    field_time_s: int | None = Field(default=None, ge=0)
    transit_time_s: int = Field(default=0, ge=0)

    @property
    def duration_s(self) -> int:
        return int((self.ended_at - self.started_at).total_seconds())

    @model_validator(mode="after")
    def _consistent(self) -> "WorkRecordPayload":
        # Equal only for work ticked off without times; the session checks that.
        if self.ended_at < self.started_at:
            raise ValueError("ended_at must not be before started_at")
        if self.field_time_s is None:
            self.field_time_s = self.duration_s
        # Hours without clock times have no span; the session allows only them that.
        if self.duration_s and self.field_time_s > self.duration_s:
            raise ValueError("field time longer than the record")
        if self.worked_rows is not None and self.worked_share_pct is not None:
            raise ValueError("partial area as rows or share, not both")
        if self.plot_id is None and self.worked_area_m2 is not None:
            raise ValueError("area needs a plot")
        return self


class WorkSessionPayload(MovementPayload):
    """One entry for a crew; every person gets the same plots and times (ADR-031)."""

    crew_user_ids: list[uuid.UUID] = Field(min_length=1, max_length=100)
    helpers: int = Field(default=0, ge=0, le=100)
    work_type_id: uuid.UUID
    machine_id: uuid.UUID | None = None
    implement_id: uuid.UUID | None = None
    task_id: uuid.UUID | None = None
    started_at: WorkTime
    ended_at: WorkTime
    source: WorkSource = WorkSource.manual
    note: str | None = Field(default=None, max_length=5000)
    records: list[WorkRecordPayload] = Field(min_length=1, max_length=5000)

    @model_validator(mode="after")
    def _consistent(self) -> "WorkSessionPayload":
        crew = set(self.crew_user_ids)
        if len(crew) != len(self.crew_user_ids):
            raise ValueError("crew must be unique")
        check = self.source == WorkSource.check
        hours = self.source == WorkSource.hours
        for r in self.records:
            if hours and (r.duration_s != 0 or not r.field_time_s or r.transit_time_s):
                raise ValueError("hours without clock times: only the field time")
            if check and (r.duration_s != 0 or r.field_time_s or r.transit_time_s):
                raise ValueError("work ticked off has no times")
            if check and r.plot_id is None:
                raise ValueError("work ticked off needs a plot")
            if not (check or hours) and r.duration_s == 0:
                raise ValueError("ended_at must be after started_at")
        segments: dict[uuid.UUID, list[tuple[Any, ...]]] = {u: [] for u in crew}
        for r in self.records:
            if r.user_id not in crew:
                raise ValueError("record of a person outside the crew")
            segments[r.user_id].append(
                (
                    r.started_at,
                    r.ended_at,
                    r.plot_id,
                    r.worked_area_m2,
                    r.worked_rows,
                    r.worked_share_pct,
                    r.field_time_s,
                    r.transit_time_s,
                )
            )
            if self.source != WorkSource.gps and not hours and r.field_time_s != r.duration_s:
                raise ValueError("field time is the span of the record")
        lists = [sorted(v, key=lambda x: (x[0], str(x[2]))) for v in segments.values()]
        if any(lst != lists[0] for lst in lists):
            raise ValueError("every person needs the same plots and times")
        first = lists[0]
        if (check or hours) and len({x[2] for x in first}) != len(first):
            raise ValueError("a plot is ticked off once")
        if hours and len({x[0] for x in first}) != 1:
            raise ValueError("hours without clock times belong to one day")
        # From GPS, plots can be worked at the same time (border row, ADR-033).
        if self.source != WorkSource.gps and any(a[1] > b[0] for a, b in pairwise(first)):
            raise ValueError("times overlap")
        first_start, last_end = first[0][0], max(x[1] for x in first)
        if self.source in (WorkSource.gps, WorkSource.live):
            # Started in the yard, stopped after the last plot: records lie within;
            # the way to a plot is its transit time (ADR-033, ADR-036).
            if first_start < self.started_at or last_end > self.ended_at:
                raise ValueError("records must lie within the session")
        elif first_start != self.started_at or last_end != self.ended_at:
            raise ValueError("session must span its records")
        # One second of rounding per record.
        booked = sum(x[6] + x[7] for x in first)
        longest = 24 * 3600 if hours else (self.ended_at - self.started_at).total_seconds()
        if booked > longest + len(first):
            raise ValueError("booked time longer than the session")
        # Same order as the stored rows, so a repeated push compares equal.
        self.crew_user_ids.sort()
        self.records.sort(key=lambda r: r.id)
        return self


class TrackPointPayload(PushPayload):
    ts: AwareDatetime
    lat: float = Field(ge=-90, le=90)
    lon: float = Field(ge=-180, le=180)
    accuracy_m: float = Field(ge=0)
    speed_mps: float | None = Field(default=None, ge=0)
    # Direction of travel from the GPS, 0 = north, clockwise (ADR-108).
    heading_deg: float | None = Field(default=None, ge=0, le=360)
    # Study recording: mean turn rate about the vertical axis since the previous
    # point, positive = left turn, and the spread of the acceleration (ADR-108).
    yaw_rate_dps: float | None = Field(default=None, ge=-1000, le=1000)
    vibration_mps2: float | None = Field(default=None, ge=0, le=500)


class TrackChunkPayload(MovementPayload):
    """Raw points of a GPS session in chunks (ADR-035); never corrected."""

    session_id: uuid.UUID
    started_at: AwareDatetime
    ended_at: AwareDatetime
    points: list[TrackPointPayload] = Field(min_length=1, max_length=2000)
    study: bool = False

    @model_validator(mode="after")
    def _consistent(self) -> "TrackChunkPayload":
        if self.is_reversal:
            raise ValueError("raw points are not reversed")
        if any(a.ts > b.ts for a, b in pairwise(self.points)):
            raise ValueError("points must be in time order")
        if self.points[0].ts != self.started_at or self.points[-1].ts != self.ended_at:
            raise ValueError("chunk must span its points")
        return self


# --- task_events ---------------------------------------------------------------


class TaskPayload(MovementPayload, MaterialsIn):
    """A task created by `staff`, also offline (ADR-126); changed only by `admin`."""

    title: str | None = Field(default=None, max_length=200)
    work_type_id: uuid.UUID
    plot_ids: list[uuid.UUID] = Field(min_length=1, max_length=1000)
    due_date: date | None = None
    priority: TaskPriority = TaskPriority.normal
    assigned_user_ids: list[uuid.UUID] = Field(default_factory=list, max_length=100)
    notes: str | None = Field(default=None, max_length=5000)

    @model_validator(mode="after")
    def _consistent(self) -> "TaskPayload":
        if self.corrects_id is not None:
            raise ValueError("a task is not corrected by push")
        for ids in (self.plot_ids, self.assigned_user_ids):
            if len(set(ids)) != len(ids):
                raise ValueError("ids must be unique")
        self.title = (self.title or "").strip() or None
        self.notes = (self.notes or "").strip() or None
        return self


class TaskEventPayload(MovementPayload):
    task_id: uuid.UUID
    kind: TaskEventKind
    plot_id: uuid.UUID | None = None
    ts: AwareDatetime
    text: str | None = Field(default=None, max_length=5000)

    @model_validator(mode="after")
    def _consistent(self) -> "TaskEventPayload":
        if (self.plot_id is not None) != (self.kind == TaskEventKind.plot_done):
            raise ValueError("plot_id belongs to plot_done")
        if self.kind == TaskEventKind.comment and not (self.text or "").strip():
            raise ValueError("a comment needs text")
        return self


# --- alerts (ADR-038) ----------------------------------------------------------

# Photos are scaled down on the device; this is far above what it sends.
PHOTO_MAX_BYTES = 10 * 1024 * 1024


class AlertPayload(MovementPayload):
    ts: AwareDatetime
    # Tapped on the map; GPS is not used outside work (rule 6).
    lat: float | None = Field(default=None, ge=-90, le=90)
    lon: float | None = Field(default=None, ge=-180, le=180)
    plot_id: uuid.UUID | None = None
    category: AlertCategory
    subtype_id: uuid.UUID | None = None
    subtype_text: str | None = Field(default=None, max_length=200)
    severity: int | None = Field(default=None, ge=0, le=5)
    incidence_pct: Decimal | None = Field(
        default=None, ge=0, le=100, max_digits=5, decimal_places=2
    )
    description: str | None = Field(default=None, max_length=5000)

    @model_validator(mode="after")
    def _consistent(self) -> "AlertPayload":
        if (self.lat is None) != (self.lon is None):
            raise ValueError("lat and lon go together")
        if self.lat is None and self.plot_id is None:
            raise ValueError("an alert needs a position or a plot")
        if self.subtype_id is not None and self.subtype_text is not None:
            raise ValueError("subtype from the list or as text, not both")
        return self


class AlertEventPayload(MovementPayload):
    alert_id: uuid.UUID
    kind: AlertEventKind
    ts: AwareDatetime
    text: str | None = Field(default=None, max_length=5000)

    @model_validator(mode="after")
    def _consistent(self) -> "AlertEventPayload":
        if self.kind == AlertEventKind.comment and not (self.text or "").strip():
            raise ValueError("a comment needs text")
        return self


class AlertPhotoPayload(MovementPayload):
    alert_id: uuid.UUID
    sha256: str = Field(pattern=r"^[0-9a-f]{64}$")
    content_type: Literal["image/jpeg"]
    size_bytes: int = Field(gt=0, le=PHOTO_MAX_BYTES)
    width: int = Field(gt=0, le=10000)
    height: int = Field(gt=0, le=10000)


# --- machine upkeep (ADR-039) -------------------------------------------------


class MachineEventPayload(MovementPayload):
    machine_id: uuid.UUID
    kind: MachineEventKind
    ts: AwareDatetime
    hours: Decimal | None = Field(default=None, ge=0, max_digits=8, decimal_places=1)
    maintenance_item_id: uuid.UUID | None = None
    defect_id: uuid.UUID | None = None
    text: str | None = Field(default=None, max_length=5000)

    @model_validator(mode="after")
    def _consistent(self) -> "MachineEventPayload":
        kind = MachineEventKind
        if self.kind == kind.hour_meter_reading and self.hours is None:
            raise ValueError("a reading needs hours")
        if self.hours is not None and self.kind not in (
            kind.hour_meter_reading,
            kind.maintenance_done,
        ):
            raise ValueError("hours belong to a reading or a maintenance")
        if (self.kind == kind.maintenance_done) != (self.maintenance_item_id is not None):
            raise ValueError("a maintenance names its item")
        if (self.kind == kind.defect_resolved) != (self.defect_id is not None):
            raise ValueError("a resolution names its defect")
        if self.kind == kind.defect and not (self.text or "").strip():
            raise ValueError("a defect needs a description")
        return self


class MachineEventPhotoPayload(MovementPayload):
    machine_event_id: uuid.UUID
    sha256: str = Field(pattern=r"^[0-9a-f]{64}$")
    content_type: Literal["image/jpeg"]
    size_bytes: int = Field(gt=0, le=PHOTO_MAX_BYTES)
    width: int = Field(gt=0, le=10000)
    height: int = Field(gt=0, le=10000)


# --- plots (master data, read-only for clients) -------------------------------


def _not_for_seasonal(principal: Principal) -> ColumnElement[bool] | None:
    """Tables seasonal workers do not get, e.g. land register details or products (§2)."""
    if principal.user.role == UserRole.seasonal:
        return false()
    return None


DEVICE_SETTING_KEYS = (GPS_SETTINGS_KEY, FARM_TYPE_KEY, MODULES_KEY)


def _device_settings(_: Principal) -> ColumnElement[bool]:
    return FarmSetting.key.in_(DEVICE_SETTING_KEYS)


MOVEMENT_FIELDS = ("created_at", "created_by", "device_id", "corrects_id", "is_reversal")
MASTER_FIELDS = ("created_at", "updated_at", "version", "active")

SYNC_TABLES: dict[str, SyncTable] = {
    t.name: t
    for t in (
        SyncTable(
            name="users",
            model=User,
            pull_fields=(*MASTER_FIELDS, "display_name", "role", "language", "can_lead_crew"),
            visible=users_visible,
        ),
        # Only what devices use (ADR-035, ADR-061); name and address
        # of the farm stay on the server.
        SyncTable(
            name="farm_settings",
            model=FarmSetting,
            pull_fields=(*MASTER_FIELDS, "key", "value"),
            visible=_device_settings,
        ),
        SyncTable(
            name="varieties",
            model=Variety,
            pull_fields=(*MASTER_FIELDS, "name", "color"),
        ),
        SyncTable(
            name="plots",
            model=Plot,
            pull_fields=(
                *MASTER_FIELDS,
                "name",
                "field_name",
                "field_label",
                "kind",
                "geometry",
                "area_m2_calc",
                "area_m2_official",
                "variety_id",
                "rootstock",
                "planting_year",
                "row_spacing_m",
                "vine_spacing_m",
                "row_count",
                "row_azimuth_deg",
                "training_system",
                "crop_eppo_code",
                "status",
                "valid_from",
                "valid_to",
                "predecessor_id",
                "geometry_needs_review",
                "notes",
            ),
        ),
        SyncTable(
            name="plot_parcels",
            model=PlotParcel,
            pull_fields=(
                *MASTER_FIELDS,
                "plot_id",
                "cadastral_parcel_id",
                "district_number",
                "district",
                "flur",
                "parcel_number",
                "parcel_area_m2",
                "share_m2",
                "site_name",
                "site_number",
                "owned",
                "cooperative_delivery",
                "geometry",
            ),
            visible=_not_for_seasonal,
        ),
        SyncTable(
            name="plot_crops",
            model=PlotCrop,
            pull_fields=(
                *MASTER_FIELDS,
                "plot_id",
                "season",
                "crop_eppo_code",
                "crop_name",
                "purpose",
                "notes",
            ),
        ),
        # Yearly values of the plot description (ADR-099).
        SyncTable(
            name="plot_seasons",
            model=PlotSeason,
            pull_fields=(
                *MASTER_FIELDS,
                "plot_id",
                "season",
                "training",
                "training_canes",
                "soil",
                "catch_crop",
                "notes",
            ),
        ),
        SyncTable(
            name="plot_groups",
            model=PlotGroup,
            pull_fields=(*MASTER_FIELDS, "name", "color", "plot_ids"),
        ),
        # Every role records work (§2); prices stay on the server.
        SyncTable(
            name="work_types",
            model=WorkType,
            pull_fields=(
                *MASTER_FIELDS,
                "key",
                "name_l10n",
                "category",
                "counts_area",
                "work_group",
                "branch",
            ),
        ),
        SyncTable(
            name="machines",
            model=Machine,
            pull_fields=(*MASTER_FIELDS, "name", "kind", "hour_meter_start", "notes"),
        ),
        SyncTable(
            name="products",
            model=Product,
            pull_fields=(
                *MASTER_FIELDS,
                "kind",
                "name",
                "registration_number",
                "manufacturer",
                "unit",
                "package_size",
                "source",
                "approval_status",
                "authorized_until",
                "use_by",
                "active_substances",
                "restrictions",
                "uses",
                "notes",
                "density_kg_per_l",
            ),
            # Seasonal workers record no plant protection (§2).
            visible=_not_for_seasonal,
        ),
        SyncTable(
            name="fertiliser_plans",
            model=FertiliserPlan,
            pull_fields=(
                *MASTER_FIELDS,
                "planned_date",
                "plot_ids",
                "product_id",
                "amount_kg_per_ha",
                "notes",
                "status",
            ),
        ),
        SyncTable(
            name="fertiliser_records",
            model=FertiliserRecord,
            pull_fields=(
                *MOVEMENT_FIELDS,
                "plot_id",
                "product_id",
                "applied_on",
                "season",
                "amount_kg_per_ha",
                "area_m2",
                "plan_id",
                "task_id",
                "applicator_user_id",
                "notes",
                "product_name",
            ),
            # Seasonal workers record no fertilising.
            visible=_not_for_seasonal,
            push_payload=FertiliserRecordPayload,
            push_roles=frozenset({UserRole.admin, UserRole.staff}),
            push_check=check_record,
            push_store=store_record,
        ),
        # Loads and finished plots of the harvest (ADR-131); not for seasonal workers.
        SyncTable(
            name="harvest_loads",
            model=HarvestLoad,
            pull_fields=(
                *MOVEMENT_FIELDS,
                "harvested_on",
                "season",
                "net_kg",
                "gross_kg",
                "tare_kg",
                "parts",
                "split",
                "oechsle",
                "moisture_pct",
                "protein_pct",
                "sugar_pct",
                "buyer",
                "ticket_number",
                "notes",
            ),
            visible=_not_for_seasonal,
            push_payload=HarvestLoadPayload,
            push_roles=frozenset({UserRole.admin, UserRole.staff}),
            push_check=check_load,
            push_store=store_load,
        ),
        SyncTable(
            name="harvest_marks",
            model=HarvestMark,
            pull_fields=(*MOVEMENT_FIELDS, "plot_id", "season", "finished"),
            visible=_not_for_seasonal,
            push_payload=HarvestMarkPayload,
            push_roles=frozenset({UserRole.admin, UserRole.staff}),
            push_check=check_mark,
        ),
        SyncTable(
            name="spray_plans",
            model=SprayPlan,
            pull_fields=(
                *MASTER_FIELDS,
                "planned_date",
                "plot_ids",
                "treated_share_pct",
                "water_l_per_ha",
                "tank_volume_l",
                "plot_crops",
                "bbch_stage",
                "notes",
                "status",
            ),
            visible=_not_for_seasonal,
        ),
        SyncTable(
            name="spray_plan_items",
            model=SprayPlanItem,
            pull_fields=(
                *MASTER_FIELDS,
                "plan_id",
                "product_id",
                "dose_per_ha",
                "use_ids",
                "position",
            ),
            visible=_not_for_seasonal,
        ),
        SyncTable(
            name="spray_applications",
            model=SprayApplication,
            pull_fields=(
                *MOVEMENT_FIELDS,
                "plan_id",
                "task_id",
                "applicator_user_id",
                "machine_id",
                "implement_id",
                "started_at",
                "ended_at",
                "bbch_stage",
                "plant_height_cm",
                "water_l_per_ha",
                "target",
                "weather_note",
                "notes",
            ),
            # Seasonal workers record no plant protection (§2).
            visible=_not_for_seasonal,
            push_payload=SprayApplicationPayload,
            push_roles=frozenset({UserRole.admin, UserRole.staff}),
            push_check=check_application,
            push_store=store_application,
        ),
        SyncTable(
            name="spray_application_plots",
            model=SprayApplicationPlot,
            pull_fields=(
                "created_at",
                "application_id",
                "plot_id",
                "treated_area_m2",
                "crop_eppo_code",
                "crop_purpose",
            ),
            visible=_not_for_seasonal,
        ),
        SyncTable(
            name="spray_application_items",
            model=SprayApplicationItem,
            pull_fields=(
                "created_at",
                "application_id",
                "product_id",
                "dose_per_ha",
                "total_quantity",
                "product_name",
                "registration_number",
            ),
            visible=_not_for_seasonal,
        ),
        SyncTable(
            name="stock_movements",
            model=StockMovement,
            pull_fields=(
                *MOVEMENT_FIELDS,
                "product_id",
                "kind",
                "quantity",
                "package_count",
                "package_size",
                "unit_price",
                "counted_quantity",
                "ts",
                "notes",
                "spray_application_id",
                "fertiliser_record_id",
            ),
            # No stock for seasonal workers (§2); admin books, staff only the
            # consumption of their own applications (check_movement). The consumption of
            # fertiliser records is booked by the server alone (ADR-110).
            visible=_not_for_seasonal,
            push_payload=StockMovementPayload,
            push_roles=frozenset({UserRole.admin, UserRole.staff}),
            push_check=check_movement,
        ),
        # To every device, the app filters for seasonal workers (ADR-032).
        SyncTable(
            name="tasks",
            model=Task,
            pull_fields=(
                *MASTER_FIELDS,
                "title",
                "work_type_id",
                "plot_ids",
                "due_date",
                "priority",
                "assigned_user_ids",
                "notes",
                "materials",
                "treatment",
                "released",
                "spray_plan_id",
                "fertiliser_plan_id",
                "needs_record",
                "created_by",
                "provisional_until",
                "erased_at",
            ),
            push_payload=TaskPayload,
            push_roles=frozenset({UserRole.admin, UserRole.staff}),
            push_check=check_task,
            push_store=store_task,
            push_same=same_task,
        ),
        SyncTable(
            name="task_events",
            model=TaskEvent,
            pull_fields=(*MOVEMENT_FIELDS, "task_id", "kind", "plot_id", "ts", "text"),
            push_payload=TaskEventPayload,
            push_roles=frozenset(UserRole),
            push_check=check_event,
        ),
        SyncTable(
            name="work_sessions",
            model=WorkSession,
            pull_fields=(
                *MOVEMENT_FIELDS,
                "crew_user_ids",
                "helpers",
                "work_type_id",
                "machine_id",
                "implement_id",
                "task_id",
                "started_at",
                "ended_at",
                "source",
                "note",
            ),
            visible=sessions_visible,
            push_payload=WorkSessionPayload,
            push_roles=frozenset(UserRole),
            push_check=check_session,
            push_store=store_session,
        ),
        SyncTable(
            name="alert_subtypes",
            model=AlertSubtype,
            pull_fields=(*MASTER_FIELDS, "category", "name_l10n", "sort_order"),
        ),
        SyncTable(
            name="alerts",
            model=Alert,
            pull_fields=(
                *MOVEMENT_FIELDS,
                "ts",
                "lat",
                "lon",
                "plot_id",
                "category",
                "subtype_id",
                "subtype_text",
                "severity",
                "incidence_pct",
                "description",
            ),
            visible=alerts_visible,
            push_payload=AlertPayload,
            push_roles=frozenset(UserRole),
            push_check=check_alert,
        ),
        SyncTable(
            name="alert_events",
            model=AlertEvent,
            pull_fields=(*MOVEMENT_FIELDS, "alert_id", "kind", "ts", "text"),
            visible=alert_events_visible,
            push_payload=AlertEventPayload,
            push_roles=frozenset(UserRole),
            push_check=check_alert_event,
        ),
        SyncTable(
            name="alert_photos",
            model=AlertPhoto,
            pull_fields=(
                *MOVEMENT_FIELDS,
                "alert_id",
                "sha256",
                "content_type",
                "size_bytes",
                "width",
                "height",
            ),
            visible=alert_photos_visible,
            push_payload=AlertPhotoPayload,
            push_roles=frozenset(UserRole),
            push_check=check_alert_photo,
        ),
        # Upkeep is planned by admin and done by admin or staff (§2).
        SyncTable(
            name="maintenance_items",
            model=MaintenanceItem,
            pull_fields=(
                *MASTER_FIELDS,
                "machine_id",
                "title",
                "interval_hours",
                "interval_days",
            ),
            visible=_not_for_seasonal,
        ),
        # Machine state is no personal data: everyone sees readings and open
        # defects, e.g. to be warned before starting work (ADR-039).
        SyncTable(
            name="machine_events",
            model=MachineEvent,
            pull_fields=(
                *MOVEMENT_FIELDS,
                "machine_id",
                "kind",
                "ts",
                "hours",
                "maintenance_item_id",
                "defect_id",
                "text",
            ),
            push_payload=MachineEventPayload,
            push_roles=frozenset(UserRole),
            push_check=check_machine_event,
        ),
        SyncTable(
            name="machine_event_photos",
            model=MachineEventPhoto,
            pull_fields=(
                *MOVEMENT_FIELDS,
                "machine_event_id",
                "sha256",
                "content_type",
                "size_bytes",
                "width",
                "height",
            ),
            push_payload=MachineEventPhotoPayload,
            push_roles=frozenset(UserRole),
            push_check=check_machine_event_photo,
        ),
        SyncTable(
            name="track_chunks",
            model=TrackChunk,
            pull_fields=(),
            # Only admin sees raw tracks, and only online (§12).
            visible=lambda _: false(),
            push_payload=TrackChunkPayload,
            push_roles=frozenset(UserRole),
            push_check=check_track,
            push_store=store_track,
        ),
        SyncTable(
            name="work_records",
            model=WorkRecord,
            pull_fields=(
                "created_at",
                "session_id",
                "user_id",
                "plot_id",
                "work_type_id",
                "machine_id",
                "implement_id",
                "task_id",
                "started_at",
                "ended_at",
                "field_time_s",
                "transit_time_s",
                "worked_area_m2",
                "worked_rows",
                "worked_share_pct",
                "source",
            ),
            visible=records_visible,
        ),
        SyncTable(
            name="sync_probes",
            model=SyncProbe,
            pull_fields=(*MOVEMENT_FIELDS, "note", "recorded_at"),
            visible=_own_rows_for_seasonal,
            push_payload=SyncProbePayload,
            push_roles=frozenset(UserRole),
        ),
    )
}
