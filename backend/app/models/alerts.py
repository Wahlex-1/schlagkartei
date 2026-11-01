"""Alerts from the field: disease, pests, damage, infrastructure (docs/SPEC.md §4, ADR-038).

Voluntary notes anyone may record when they see something, also during work.
Alerts, their events and photos are movement data (rule 2); the status (open,
seen, resolved) is derived from the events, never stored. Subtypes are master
data of `admin`.
"""

import uuid
from datetime import datetime
from decimal import Decimal
from enum import StrEnum
from typing import Any

from sqlalchemy import (
    CheckConstraint,
    Double,
    ForeignKey,
    Integer,
    Numeric,
    SmallInteger,
    String,
    Text,
    text,
)
from sqlalchemy.dialects.postgresql import JSONB
from sqlalchemy.orm import Mapped, mapped_column

from app.models.base import Base, MasterDataMixin, MovementMixin, str_enum


class AlertCategory(StrEnum):
    disease = "disease"
    pest = "pest"
    damage = "damage"
    infrastructure = "infrastructure"
    other = "other"


class AlertSubtype(MasterDataMixin, Base):
    """Choice within a category, e.g. Peronospora; `admin` keeps the list."""

    __tablename__ = "alert_subtypes"

    category: Mapped[AlertCategory] = mapped_column(str_enum(AlertCategory, "alert_category"))
    # {"de": "Peronospora", "en": "Downy mildew"}; German is required (rule 5).
    name_l10n: Mapped[dict[str, Any]] = mapped_column(JSONB)
    sort_order: Mapped[int] = mapped_column(Integer, server_default=text("0"))


class Alert(MovementMixin, Base):
    __tablename__ = "alerts"
    __table_args__ = (
        CheckConstraint("lat IS NULL OR lat BETWEEN -90 AND 90", name="lat_range"),
        CheckConstraint("lon IS NULL OR lon BETWEEN -180 AND 180", name="lon_range"),
        CheckConstraint("(lat IS NULL) = (lon IS NULL)", name="lat_lon_together"),
        CheckConstraint("severity IS NULL OR severity BETWEEN 0 AND 5", name="severity_range"),
        CheckConstraint(
            "incidence_pct IS NULL OR incidence_pct BETWEEN 0 AND 100", name="incidence_range"
        ),
    )

    ts: Mapped[datetime] = mapped_column(index=True)
    # Tapped on the map (EPSG:4326), never from GPS outside work (rule 6).
    lat: Mapped[float | None] = mapped_column(Double)
    lon: Mapped[float | None] = mapped_column(Double)
    plot_id: Mapped[uuid.UUID | None] = mapped_column(ForeignKey("plots.id"), index=True)
    category: Mapped[AlertCategory] = mapped_column(str_enum(AlertCategory, "alert_category"))
    subtype_id: Mapped[uuid.UUID | None] = mapped_column(ForeignKey("alert_subtypes.id"))
    # Free text when the list has nothing fitting ("Sonstiges").
    subtype_text: Mapped[str | None] = mapped_column(String(200))
    severity: Mapped[int | None] = mapped_column(SmallInteger)
    incidence_pct: Mapped[Decimal | None] = mapped_column(Numeric(5, 2))
    description: Mapped[str | None] = mapped_column(Text)


class AlertEventKind(StrEnum):
    seen = "seen"
    resolved = "resolved"
    comment = "comment"


class AlertEvent(MovementMixin, Base):
    __tablename__ = "alert_events"

    alert_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("alerts.id"), index=True)
    kind: Mapped[AlertEventKind] = mapped_column(str_enum(AlertEventKind, "alert_event_kind"))
    ts: Mapped[datetime]
    text: Mapped[str | None] = mapped_column(Text)


class AlertPhoto(MovementMixin, Base):
    """A photo's description; the file follows by upload and is stored by its hash."""

    __tablename__ = "alert_photos"

    alert_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("alerts.id"), index=True)
    sha256: Mapped[str] = mapped_column(String(64), index=True)
    content_type: Mapped[str] = mapped_column(String(50))
    size_bytes: Mapped[int] = mapped_column(Integer)
    width: Mapped[int] = mapped_column(Integer)
    height: Mapped[int] = mapped_column(Integer)
