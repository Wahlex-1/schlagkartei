"""Sync test table for Phase 0 and the conflict log (docs/SPEC.md §5)."""

import uuid
from datetime import datetime
from typing import Any

from sqlalchemy import String, func
from sqlalchemy.dialects.postgresql import JSONB
from sqlalchemy.orm import Mapped, mapped_column

from app.ids import uuid7
from app.models.base import Base, MovementMixin


class SyncProbe(MovementMixin, Base):
    """Minimal movement record to exercise the sync mechanism (Phase 0)."""

    __tablename__ = "sync_probes"

    note: Mapped[str] = mapped_column(String(500))
    recorded_at: Mapped[datetime]


class SyncConflict(Base):
    """Same id with different content was pushed; rejected and kept for review (rule 3)."""

    __tablename__ = "sync_conflicts"

    id: Mapped[uuid.UUID] = mapped_column(primary_key=True, default=uuid7)
    ts: Mapped[datetime] = mapped_column(server_default=func.now(), index=True)
    table_name: Mapped[str] = mapped_column(String(64))
    row_id: Mapped[uuid.UUID]
    user_id: Mapped[uuid.UUID]
    device_id: Mapped[uuid.UUID]
    payload: Mapped[dict[str, Any]] = mapped_column(JSONB)
