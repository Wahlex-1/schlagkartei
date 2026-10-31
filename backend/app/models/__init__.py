"""All ORM models; import here so Alembic sees the full metadata."""

from app.models.auth import (
    AuthEvent,
    AuthEventKind,
    Device,
    EnrollmentToken,
    Platform,
    User,
    UserRole,
)
from app.models.base import Base, MasterDataMixin, MovementMixin, SyncedMixin
from app.models.cadastre import CadastralParcel, District
from app.models.plots import (
    Plot,
    PlotCrop,
    PlotGroup,
    PlotKind,
    PlotParcel,
    PlotStatus,
    Variety,
    VarietyColor,
)
from app.models.products import (
    ApprovalStatus,
    BvlCrop,
    BvlProduct,
    BvlRestriction,
    BvlState,
    Product,
    ProductKind,
    ProductSource,
    ProductUnit,
)
from app.models.spray import (
    SprayApplication,
    SprayApplicationItem,
    SprayApplicationPlot,
    SprayPlan,
    SprayPlanItem,
    SprayPlanStatus,
)
from app.models.stock import StockMovement, StockMovementKind
from app.models.sync import SyncConflict, SyncProbe
from app.models.work import Machine, MachineKind, WorkCategory, WorkType

__all__ = [
    "ApprovalStatus",
    "AuthEvent",
    "AuthEventKind",
    "Base",
    "BvlCrop",
    "BvlProduct",
    "BvlRestriction",
    "BvlState",
    "CadastralParcel",
    "Device",
    "District",
    "EnrollmentToken",
    "Machine",
    "MachineKind",
    "MasterDataMixin",
    "MovementMixin",
    "Platform",
    "Plot",
    "PlotCrop",
    "PlotGroup",
    "PlotKind",
    "PlotParcel",
    "PlotStatus",
    "Product",
    "ProductKind",
    "ProductSource",
    "ProductUnit",
    "SprayApplication",
    "SprayApplicationItem",
    "SprayApplicationPlot",
    "SprayPlan",
    "SprayPlanItem",
    "SprayPlanStatus",
    "StockMovement",
    "StockMovementKind",
    "SyncConflict",
    "SyncProbe",
    "SyncedMixin",
    "User",
    "UserRole",
    "Variety",
    "VarietyColor",
    "WorkCategory",
    "WorkType",
]
