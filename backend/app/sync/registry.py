"""Tables that take part in sync, with visibility and push rules (docs/SPEC.md §2, §5).

New tables in later phases are added to `SYNC_TABLES`; push and pull pick them up.
"""

import uuid
from collections.abc import Awaitable, Callable
from dataclasses import dataclass, field
from datetime import date, datetime
from decimal import Decimal
from typing import Any

from geoalchemy2 import WKBElement
from pydantic import AwareDatetime, BaseModel, ConfigDict, Field, model_validator
from sqlalchemy import ColumnElement, false
from sqlalchemy.ext.asyncio import AsyncSession

from app import geo
from app.auth.deps import Principal
from app.models import (
    Base,
    Plot,
    PlotCrop,
    PlotGroup,
    PlotParcel,
    Product,
    SprayPlan,
    SprayPlanItem,
    StockMovement,
    StockMovementKind,
    SyncProbe,
    User,
    UserRole,
    Variety,
)
from app.stock.service import check_movement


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
PushCheck = Callable[[AsyncSession, Any], Awaitable[str | None]]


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

    def serialize(self, row: Any) -> dict[str, Any]:
        data: dict[str, Any] = {}
        for name in self.pull_fields:
            value = getattr(row, name)
            if isinstance(value, uuid.UUID):
                value = str(value)
            elif isinstance(value, list) and value and isinstance(value[0], uuid.UUID):
                value = [str(v) for v in value]
            elif isinstance(value, datetime | date):
                value = value.isoformat()
            elif isinstance(value, Decimal):
                value = float(value)
            elif isinstance(value, WKBElement):
                value = geo.geojson_of(value)
            data[name] = value
        return data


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


# --- users (master data, read-only for clients) ------------------------------


def _users_visible(principal: Principal) -> ColumnElement[bool] | None:
    if principal.user.role == UserRole.seasonal:
        return User.id == principal.user.id
    return None


# --- plots (master data, read-only for clients) -------------------------------


def _not_for_seasonal(principal: Principal) -> ColumnElement[bool] | None:
    """Tables seasonal workers do not get, e.g. land register details or products (§2)."""
    if principal.user.role == UserRole.seasonal:
        return false()
    return None


MOVEMENT_FIELDS = ("created_at", "created_by", "device_id", "corrects_id", "is_reversal")
MASTER_FIELDS = ("created_at", "updated_at", "version", "active")

SYNC_TABLES: dict[str, SyncTable] = {
    t.name: t
    for t in (
        SyncTable(
            name="users",
            model=User,
            pull_fields=(*MASTER_FIELDS, "display_name", "role", "language"),
            visible=_users_visible,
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
                "notes",
            ),
        ),
        SyncTable(
            name="plot_groups",
            model=PlotGroup,
            pull_fields=(*MASTER_FIELDS, "name", "color", "plot_ids"),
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
            ),
            # Seasonal workers record no plant protection (§2).
            visible=_not_for_seasonal,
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
                "notes",
                "status",
            ),
            visible=_not_for_seasonal,
        ),
        SyncTable(
            name="spray_plan_items",
            model=SprayPlanItem,
            pull_fields=(*MASTER_FIELDS, "plan_id", "product_id", "dose_per_ha", "position"),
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
            ),
            # No stock for seasonal workers (§2); booking is for admin only.
            visible=_not_for_seasonal,
            push_payload=StockMovementPayload,
            push_roles=frozenset({UserRole.admin}),
            push_check=check_movement,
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
