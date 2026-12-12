"""Users, devices, enrollment tokens and the auth audit log (docs/SPEC.md §4, §6)."""

import uuid
from datetime import datetime
from enum import StrEnum
from typing import Any, Literal

from sqlalchemy import ForeignKey, String, func, text
from sqlalchemy.dialects.postgresql import JSONB
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.ids import uuid7
from app.models.base import Base, MasterDataMixin, str_enum

# UI languages of the app; German is the reference (ADR-009, ADR-040).
Language = Literal["de", "en", "pl", "ro"]


class UserRole(StrEnum):
    admin = "admin"
    staff = "staff"
    seasonal = "seasonal"


class PlotNaming(StrEnum):
    """Which name of a plot the person sees (ADR-052)."""

    # The plot's own name, as the unit in Weingut.db.
    unit = "unit"
    # Worked out from the Gewanne (`plots.field_label`).
    field = "field"


class Platform(StrEnum):
    android = "android"
    ios = "ios"
    web = "web"
    # The reconciliation program on the iMac (ADR-045).
    macos = "macos"


class User(MasterDataMixin, Base):
    __tablename__ = "users"

    # Login name for the web; users who only enroll via QR code have none.
    username: Mapped[str | None] = mapped_column(String(64), unique=True)
    display_name: Mapped[str] = mapped_column(String(200))
    role: Mapped[UserRole] = mapped_column(str_enum(UserRole, "role"))
    language: Mapped[str] = mapped_column(String(8), server_default=text("'de'"))
    plot_naming: Mapped[PlotNaming] = mapped_column(
        str_enum(PlotNaming, "plot_naming"), server_default=text("'unit'")
    )
    # Seasonal workers record for a crew only with this (ADR-031); admin and staff always may.
    can_lead_crew: Mapped[bool] = mapped_column(server_default=text("false"))
    password_hash: Mapped[str | None] = mapped_column(String(255))
    # Deleted by admin: hidden from the user list, kept for the names in old
    # records (ADR-043).
    deleted_at: Mapped[datetime | None]


class Device(Base):
    """A signed-in client. Each device has its own revocable refresh token (ADR-007)."""

    __tablename__ = "devices"

    id: Mapped[uuid.UUID] = mapped_column(primary_key=True, default=uuid7)
    user_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("users.id"), index=True)
    name: Mapped[str] = mapped_column(String(200))
    platform: Mapped[Platform] = mapped_column(str_enum(Platform, "platform"))
    refresh_token_hash: Mapped[str] = mapped_column(String(64))
    # Kept so a client that missed the response to a refresh can retry (ADR-017).
    previous_refresh_token_hash: Mapped[str | None] = mapped_column(String(64))
    created_at: Mapped[datetime] = mapped_column(server_default=func.now())
    last_seen_at: Mapped[datetime | None]
    revoked_at: Mapped[datetime | None]

    user: Mapped[User] = relationship(lazy="joined")


class EnrollmentToken(Base):
    __tablename__ = "enrollment_tokens"

    id: Mapped[uuid.UUID] = mapped_column(primary_key=True, default=uuid7)
    user_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("users.id"), index=True)
    token_hash: Mapped[str] = mapped_column(String(64), unique=True)
    expires_at: Mapped[datetime]
    used_at: Mapped[datetime | None]
    created_by: Mapped[uuid.UUID] = mapped_column(ForeignKey("users.id"))
    created_at: Mapped[datetime] = mapped_column(server_default=func.now())


class AuthEventKind(StrEnum):
    login = "login"
    login_failed = "login_failed"
    enrollment_token_created = "enrollment_token_created"
    enrolled = "enrolled"
    enroll_failed = "enroll_failed"
    refresh_previous_token_used = "refresh_previous_token_used"
    # Neither the current nor the previous token: copied, or a race on the device (ADR-065).
    refresh_token_reused = "refresh_token_reused"
    logout = "logout"
    device_revoked = "device_revoked"
    user_deactivated = "user_deactivated"
    user_reactivated = "user_reactivated"
    user_deleted = "user_deleted"
    # First farm manager through the setup link (ADR-092)
    setup_completed = "setup_completed"
    setup_failed = "setup_failed"
    backup_target_changed = "backup_target_changed"


class AuthEvent(Base):
    """Audit log for enrollments, logins and revocations (docs/SPEC.md §6)."""

    __tablename__ = "auth_events"

    id: Mapped[uuid.UUID] = mapped_column(primary_key=True, default=uuid7)
    ts: Mapped[datetime] = mapped_column(server_default=func.now(), index=True)
    kind: Mapped[AuthEventKind] = mapped_column(str_enum(AuthEventKind, "kind"))
    user_id: Mapped[uuid.UUID | None] = mapped_column(ForeignKey("users.id"))
    device_id: Mapped[uuid.UUID | None] = mapped_column(ForeignKey("devices.id"))
    actor_user_id: Mapped[uuid.UUID | None] = mapped_column(ForeignKey("users.id"))
    ip: Mapped[str | None] = mapped_column(String(64))
    detail: Mapped[dict[str, Any] | None] = mapped_column(JSONB)
