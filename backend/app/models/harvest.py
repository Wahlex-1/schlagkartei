"""What was harvested: loads as weighed, and plots that are finished (ADR-131)."""

import uuid
from datetime import date
from decimal import Decimal
from enum import StrEnum
from typing import Any

from sqlalchemy import Date, ForeignKey, Integer, Numeric, String, Text
from sqlalchemy.dialects.postgresql import JSONB
from sqlalchemy.orm import Mapped, mapped_column

from app.models.base import Base, MovementMixin, str_enum


class HarvestSplit(StrEnum):
    # By the harvested area: only an estimate of what each plot gave.
    area = "area"
    # Told by the person recording the load.
    manual = "manual"


class HarvestLoad(MovementMixin, Base):
    """One load (Fuhre) from one or more plots, with its weight."""

    __tablename__ = "harvest_loads"

    harvested_on: Mapped[date] = mapped_column(Date, index=True)
    # Harvest year. Not always the farm year: beets lifted in November still belong
    # to the year they grew in.
    season: Mapped[int] = mapped_column(Integer, index=True)
    net_kg: Mapped[Decimal] = mapped_column(Numeric(10, 1))
    # As weighed full and empty, where the scale gave both.
    gross_kg: Mapped[Decimal | None] = mapped_column(Numeric(10, 1))
    tare_kg: Mapped[Decimal | None] = mapped_column(Numeric(10, 1))
    # Per plot: plot_id, share of the plot (0 to 1) or rows of rows_total, the
    # harvested area in m² and the kg of this load.
    parts: Mapped[list[dict[str, Any]]] = mapped_column(JSONB)
    split: Mapped[HarvestSplit] = mapped_column(str_enum(HarvestSplit, "harvest_split"))
    oechsle: Mapped[Decimal | None] = mapped_column(Numeric(4, 1))
    moisture_pct: Mapped[Decimal | None] = mapped_column(Numeric(4, 1))
    protein_pct: Mapped[Decimal | None] = mapped_column(Numeric(4, 1))
    sugar_pct: Mapped[Decimal | None] = mapped_column(Numeric(4, 1))
    buyer: Mapped[str | None] = mapped_column(String(200))
    ticket_number: Mapped[str | None] = mapped_column(String(100))
    notes: Mapped[str | None] = mapped_column(Text)


class HarvestMark(MovementMixin, Base):
    """Whether a plot is harvested completely; the latest mark of a plot and year counts."""

    __tablename__ = "harvest_marks"

    plot_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("plots.id"), index=True)
    season: Mapped[int] = mapped_column(Integer)
    finished: Mapped[bool]
