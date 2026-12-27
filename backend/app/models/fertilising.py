"""Fertilising after the DüV: needs, plans, records and nitrate areas (ADR-091).

Needs (Düngebedarfsermittlung) are planning data for `admin`, online only. Plans are
no longer written: tasks carry the fertilisers (ADR-124). Records are movement data
(rule 2): pushed by devices or written online, corrected by reversal and a new row.
"""

import uuid
from datetime import date, datetime
from decimal import Decimal
from enum import StrEnum
from typing import Any

from sqlalchemy import Date, ForeignKey, Integer, Numeric, String, Text, Uuid, func, text
from sqlalchemy.dialects.postgresql import ARRAY, JSONB
from sqlalchemy.orm import Mapped, mapped_column

from app.models.base import Base, MasterDataMixin, MovementMixin, str_enum


class NeedKindColumn(StrEnum):
    vineyard = "vineyard"
    arable = "arable"
    grassland = "grassland"
    field_forage = "field_forage"
    catch_crop = "catch_crop"


class FertiliserNeed(MasterDataMixin, Base):
    """Düngebedarfsermittlung of one Bewirtschaftungseinheit (or plot) for a harvest year."""

    __tablename__ = "fertiliser_needs"

    season: Mapped[int] = mapped_column(Integer, index=True)
    name: Mapped[str] = mapped_column(String(200))
    kind: Mapped[NeedKindColumn] = mapped_column(str_enum(NeedKindColumn, "need_kind"))
    plot_ids: Mapped[list[uuid.UUID]] = mapped_column(ARRAY(Uuid))
    # Choices and numbers of the sheet, see app/fertilising/need.py.
    inputs: Mapped[dict[str, Any]] = mapped_column(JSONB)
    # Set by hand: replaces the computed N-Obergrenze or P2O5 removal (kg/ha).
    n_limit_override: Mapped[Decimal | None] = mapped_column(Numeric(7, 1))
    p2o5_override: Mapped[Decimal | None] = mapped_column(Numeric(7, 1))
    # When the need was determined; deadlines are checked against it.
    determined_on: Mapped[date | None] = mapped_column(Date)
    notes: Mapped[str | None] = mapped_column(Text)


class FertiliserPlanStatus(StrEnum):
    draft = "draft"
    released = "released"
    done = "done"


class FertiliserPlan(MasterDataMixin, Base):
    __tablename__ = "fertiliser_plans"

    planned_date: Mapped[date] = mapped_column(Date, index=True)
    plot_ids: Mapped[list[uuid.UUID]] = mapped_column(ARRAY(Uuid))
    product_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("products.id"))
    amount_kg_per_ha: Mapped[Decimal] = mapped_column(Numeric(9, 2))
    notes: Mapped[str | None] = mapped_column(Text)
    status: Mapped[FertiliserPlanStatus] = mapped_column(
        str_enum(FertiliserPlanStatus, "fertiliser_plan_status"), server_default=text("'draft'")
    )


class FertiliserRecord(MovementMixin, Base):
    """Düngeaufzeichnung: one fertiliser on one plot on one day."""

    __tablename__ = "fertiliser_records"

    plot_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("plots.id"), index=True)
    product_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("products.id"), index=True)
    applied_on: Mapped[date] = mapped_column(Date, index=True)
    # Harvest year the fertiliser is for (an autumn dose may count for the next one).
    season: Mapped[int] = mapped_column(Integer, index=True)
    amount_kg_per_ha: Mapped[Decimal] = mapped_column(Numeric(9, 2))
    area_m2: Mapped[Decimal] = mapped_column(Numeric(12, 1))
    plan_id: Mapped[uuid.UUID | None] = mapped_column(ForeignKey("fertiliser_plans.id"))
    task_id: Mapped[uuid.UUID | None] = mapped_column(ForeignKey("tasks.id"))
    applicator_user_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("users.id"))
    notes: Mapped[str | None] = mapped_column(Text)
    # Copies of the fertiliser at the time of the record (kg per dt, N effect in %).
    product_name: Mapped[str] = mapped_column(String(200))
    n_per_dt: Mapped[Decimal] = mapped_column(Numeric(8, 3))
    n_effect_pct: Mapped[Decimal] = mapped_column(Numeric(5, 1))
    p2o5_per_dt: Mapped[Decimal] = mapped_column(Numeric(8, 3))
    k2o_per_dt: Mapped[Decimal] = mapped_column(Numeric(8, 3))
    # Whether the consumption comes out of the stock (ADR-110). False for records from
    # before that, and for their corrections, so today's stock does not change by itself.
    books_stock: Mapped[bool] = mapped_column(server_default=text("false"))


class FertiliserZone(Base):
    """Share of a plot in the nitrate and phosphate areas (rot/gelb), from the state's map
    service; an override by hand wins. Server only, not synced."""

    __tablename__ = "fertiliser_zones"

    plot_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("plots.id"), primary_key=True)
    nitrate_share: Mapped[Decimal | None] = mapped_column(Numeric(4, 3))
    phosphate_share: Mapped[Decimal | None] = mapped_column(Numeric(4, 3))
    checked_at: Mapped[datetime | None]
    nitrate_override: Mapped[bool | None]
    phosphate_override: Mapped[bool | None]
    updated_at: Mapped[datetime] = mapped_column(server_default=func.now(), onupdate=func.now())
