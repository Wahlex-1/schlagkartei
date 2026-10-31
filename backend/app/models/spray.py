"""Spray plans (Spritzplan) with their products (docs/SPEC.md §4, §8, ADR-026).

Planning data with master data character: `admin` edits them online, devices get
them by pull (CLAUDE.md rule 4). Removed items are deactivated, not deleted.
"""

import uuid
from datetime import date
from decimal import Decimal
from enum import StrEnum

from sqlalchemy import ARRAY, Date, ForeignKey, Integer, Numeric, Text, Uuid, text
from sqlalchemy.orm import Mapped, mapped_column

from app.models.base import Base, MasterDataMixin, str_enum


class SprayPlanStatus(StrEnum):
    draft = "draft"
    released = "released"
    done = "done"


class SprayPlan(MasterDataMixin, Base):
    __tablename__ = "spray_plans"

    planned_date: Mapped[date] = mapped_column(Date, index=True)
    # Plot periods (plots.id) to be treated.
    plot_ids: Mapped[list[uuid.UUID]] = mapped_column(ARRAY(Uuid))
    # Share of each plot's area that is treated, e.g. 33 for the under-vine strip.
    treated_share_pct: Mapped[Decimal] = mapped_column(Numeric(5, 2), server_default=text("100"))
    water_l_per_ha: Mapped[Decimal] = mapped_column(Numeric(7, 1))
    tank_volume_l: Mapped[Decimal] = mapped_column(Numeric(7, 1))
    notes: Mapped[str | None] = mapped_column(Text)
    status: Mapped[SprayPlanStatus] = mapped_column(
        str_enum(SprayPlanStatus, "status"), server_default=text("'draft'")
    )


class SprayPlanItem(MasterDataMixin, Base):
    __tablename__ = "spray_plan_items"

    plan_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("spray_plans.id"), index=True)
    product_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("products.id"))
    dose_per_ha: Mapped[Decimal] = mapped_column(Numeric(10, 4))
    position: Mapped[int] = mapped_column(Integer, server_default=text("0"))
