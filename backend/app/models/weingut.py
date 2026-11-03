"""Reconciliation with Weingut.db (ADR-045); server only, not synced to devices."""

import uuid
from datetime import datetime
from enum import StrEnum
from typing import Any

from sqlalchemy import BigInteger, ForeignKey, Index, Integer, String, func, text
from sqlalchemy.dialects.postgresql import JSONB
from sqlalchemy.orm import Mapped, mapped_column

from app.ids import uuid7
from app.models.base import Base, str_enum


class WeingutKind(StrEnum):
    variety = "variety"
    plot = "plot"
    machine = "machine"


class HintStatus(StrEnum):
    open = "open"
    applied = "applied"
    ignored = "ignored"


class OpStatus(StrEnum):
    # Waiting for the program on the iMac.
    pending = "pending"
    done = "done"
    failed = "failed"


class WeingutUpload(Base):
    """A copy of Weingut.db sent by the iMac; also its backup on the server."""

    __tablename__ = "weingut_uploads"

    id: Mapped[uuid.UUID] = mapped_column(primary_key=True, default=uuid7)
    created_at: Mapped[datetime] = mapped_column(server_default=func.now())
    uploaded_by: Mapped[uuid.UUID] = mapped_column(ForeignKey("users.id"))
    sha256: Mapped[str] = mapped_column(String(64))
    size_bytes: Mapped[int] = mapped_column(BigInteger)
    # Null once the file was removed after the retention period.
    file_name: Mapped[str | None] = mapped_column(String(200))


class WeingutLink(Base):
    """A row of Weingut.db and its counterpart in the app, with the agreed state."""

    __tablename__ = "weingut_links"
    __table_args__ = (Index("uq_weingut_links_kind_weingut", "kind", "weingut_id", unique=True),)

    id: Mapped[uuid.UUID] = mapped_column(primary_key=True, default=uuid7)
    kind: Mapped[WeingutKind] = mapped_column(str_enum(WeingutKind, "kind"))
    weingut_id: Mapped[int] = mapped_column(Integer)
    # For plots the current period; moves on to a successor.
    app_id: Mapped[uuid.UUID] = mapped_column(index=True)
    # Field -> value both sides last agreed on.
    base: Mapped[dict[str, Any]] = mapped_column(JSONB, server_default=text("'{}'::jsonb"))
    created_at: Mapped[datetime] = mapped_column(server_default=func.now())
    updated_at: Mapped[datetime] = mapped_column(server_default=func.now(), onupdate=func.now())


class WeingutHint(Base):
    """A difference shown to the farm manager: take it over or ignore it."""

    __tablename__ = "weingut_hints"

    id: Mapped[uuid.UUID] = mapped_column(primary_key=True, default=uuid7)
    created_at: Mapped[datetime] = mapped_column(server_default=func.now())
    kind: Mapped[WeingutKind] = mapped_column(str_enum(WeingutKind, "kind"))
    weingut_id: Mapped[int | None] = mapped_column(Integer)
    app_id: Mapped[uuid.UUID | None]
    # Name of the plot, variety or machine, for the list.
    label: Mapped[str] = mapped_column(String(200))
    # Null for hints about the whole row (new, gone).
    field: Mapped[str | None] = mapped_column(String(100))
    direction: Mapped[str] = mapped_column(String(20))
    weingut_value: Mapped[Any] = mapped_column(JSONB, nullable=True)
    app_value: Mapped[Any] = mapped_column(JSONB, nullable=True)
    base_value: Mapped[Any] = mapped_column(JSONB, nullable=True)
    status: Mapped[HintStatus] = mapped_column(
        str_enum(HintStatus, "status"), server_default=text("'open'")
    )
    decided_at: Mapped[datetime | None]
    decided_by: Mapped[uuid.UUID | None] = mapped_column(ForeignKey("users.id"))


class WeingutOp(Base):
    """A change the farm manager chose to write into Weingut.db; the iMac carries it out."""

    __tablename__ = "weingut_ops"

    id: Mapped[uuid.UUID] = mapped_column(primary_key=True, default=uuid7)
    created_at: Mapped[datetime] = mapped_column(server_default=func.now())
    hint_id: Mapped[uuid.UUID | None] = mapped_column(ForeignKey("weingut_hints.id"))
    kind: Mapped[WeingutKind] = mapped_column(str_enum(WeingutKind, "kind"))
    # Null when a new row is to be created.
    weingut_id: Mapped[int | None] = mapped_column(Integer)
    field: Mapped[str | None] = mapped_column(String(100))
    value: Mapped[Any] = mapped_column(JSONB, nullable=True)
    # What Weingut.db needs beyond the compared value, e.g. district name and
    # official area of a parcel to add.
    details: Mapped[dict[str, Any] | None] = mapped_column(JSONB)
    status: Mapped[OpStatus] = mapped_column(
        str_enum(OpStatus, "status"), server_default=text("'pending'")
    )
    error: Mapped[str | None] = mapped_column(String(500))
    finished_at: Mapped[datetime | None]
