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
    PlotKind,
    PlotParcel,
    PlotStatus,
    Variety,
    VarietyColor,
)
from app.models.sync import SyncConflict, SyncProbe

__all__ = [
    "AuthEvent",
    "AuthEventKind",
    "Base",
    "CadastralParcel",
    "Device",
    "District",
    "EnrollmentToken",
    "MasterDataMixin",
    "MovementMixin",
    "Platform",
    "Plot",
    "PlotCrop",
    "PlotKind",
    "PlotParcel",
    "PlotStatus",
    "SyncConflict",
    "SyncProbe",
    "SyncedMixin",
    "User",
    "UserRole",
    "Variety",
    "VarietyColor",
]
