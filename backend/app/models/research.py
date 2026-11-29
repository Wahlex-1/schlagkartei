"""Voluntary data donation for research (ADR-058).

Server-only: neither table is synced to the devices, so the secret never leaves
the server except towards the research inbox.
"""

import uuid
from datetime import datetime
from enum import StrEnum
from typing import Any

from sqlalchemy import ForeignKey, Integer, String, Text, Uuid
from sqlalchemy.dialects.postgresql import JSONB
from sqlalchemy.orm import Mapped, mapped_column

from app.models.base import Base, str_enum


class ResearchStatus(StrEnum):
    joined = "joined"
    declined = "declined"
    # Joined before; the inbox is asked to delete everything (`delete_pending`).
    withdrawn = "withdrawn"


class ResearchParticipation(Base):
    """The farm's one decision; no row while nobody has decided."""

    __tablename__ = "research_participation"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    status: Mapped[ResearchStatus] = mapped_column(str_enum(ResearchStatus, "status"))
    decided_at: Mapped[datetime]
    decided_by: Mapped[uuid.UUID] = mapped_column(ForeignKey("users.id"))
    # Version of the consent text the decision was made on.
    consent_version: Mapped[str] = mapped_column(String(32))
    # Random, new on every joining; the inbox knows the farm only by it.
    participant_id: Mapped[uuid.UUID | None] = mapped_column(Uuid)
    secret: Mapped[str | None] = mapped_column(String(128))
    # Key for the plot and session pseudonyms; stays with the farm.
    pseudonym_key: Mapped[str | None] = mapped_column(String(128))
    registered: Mapped[bool] = mapped_column(default=False)
    delete_pending: Mapped[bool] = mapped_column(default=False)
    last_attempt_at: Mapped[datetime | None]
    last_error: Mapped[str | None] = mapped_column(Text)


class ResearchExport(Base):
    """One dataset sent to the inbox, or a deletion request."""

    __tablename__ = "research_exports"

    id: Mapped[uuid.UUID] = mapped_column(Uuid, primary_key=True, default=uuid.uuid4)
    participant_id: Mapped[uuid.UUID] = mapped_column(Uuid)
    # "2026-Q3", or "delete".
    quarter: Mapped[str] = mapped_column(String(16))
    sent_at: Mapped[datetime]
    # Rows per file, e.g. {"work.csv": 412, "plots.csv": 98}.
    rows: Mapped[dict[str, Any]] = mapped_column(JSONB)
