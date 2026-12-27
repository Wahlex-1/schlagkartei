"""Spray plans and spray applications (docs/SPEC.md §4, §8, ADR-026, ADR-028).

Plans are planning data with master data character: `admin` edits them online,
devices get them by pull (CLAUDE.md rule 4). Removed items are deactivated.

Applications are the legal record (§8) and movement data (rule 2): pushed by the
device as one payload with their plots and products, never changed afterwards.
"""

import uuid
from datetime import date, datetime
from decimal import Decimal
from enum import StrEnum
from typing import Any

from sqlalchemy import ARRAY, Date, ForeignKey, Integer, Numeric, String, Text, Uuid, text
from sqlalchemy.dialects.postgresql import JSONB
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.models.base import Base, MasterDataMixin, MovementMixin, SyncedMixin, str_enum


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
    # Crop each arable plot is treated for, as {"plot_id", "season", "crop_eppo_code"}:
    # before November the day alone cannot tell it (ADR-111).
    plot_crops: Mapped[list[dict[str, Any]]] = mapped_column(
        JSONB, default=list, server_default=text("'[]'::jsonb")
    )
    # Expected BBCH code, two digits, optional; the record needs its own (rule 8).
    bbch_stage: Mapped[str | None] = mapped_column(String(2))
    notes: Mapped[str | None] = mapped_column(Text)
    status: Mapped[SprayPlanStatus] = mapped_column(
        str_enum(SprayPlanStatus, "status"), server_default=text("'draft'")
    )


class SprayPlanItem(MasterDataMixin, Base):
    __tablename__ = "spray_plan_items"

    plan_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("spray_plans.id"), index=True)
    product_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("products.id"))
    dose_per_ha: Mapped[Decimal] = mapped_column(Numeric(10, 4))
    # Authorised uses (BVL awg_id) the product is applied for, at most one per crop.
    use_ids: Mapped[list[str]] = mapped_column(
        ARRAY(String(32)), default=list, server_default=text("'{}'")
    )
    position: Mapped[int] = mapped_column(Integer, server_default=text("0"))


class SprayApplication(MovementMixin, Base):
    __tablename__ = "spray_applications"

    plan_id: Mapped[uuid.UUID | None] = mapped_column(ForeignKey("spray_plans.id"), index=True)
    # The task this record makes done (ADR-112); tasks of a plan are found by the plan.
    task_id: Mapped[uuid.UUID | None] = mapped_column(ForeignKey("tasks.id"), index=True)
    # Anwender; staff record for themselves, admin also for others.
    applicator_user_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("users.id"))
    # What was used, voluntary (ADR-120). Hours are counted by the work, not here.
    machine_id: Mapped[uuid.UUID | None] = mapped_column(ForeignKey("machines.id"))
    implement_id: Mapped[uuid.UUID | None] = mapped_column(ForeignKey("machines.id"))
    started_at: Mapped[datetime] = mapped_column(index=True)
    ended_at: Mapped[datetime | None]
    # BBCH code, two digits, mandatory for this farm (ADR-028).
    bbch_stage: Mapped[str] = mapped_column(String(2))
    # Plant height in cm at the time of use, optional (ADR-076).
    plant_height_cm: Mapped[Decimal | None] = mapped_column(Numeric(6, 1))
    water_l_per_ha: Mapped[Decimal | None] = mapped_column(Numeric(7, 1))
    # Schaderreger, free text.
    target: Mapped[str | None] = mapped_column(String(200))
    weather_note: Mapped[str | None] = mapped_column(String(500))
    notes: Mapped[str | None] = mapped_column(Text)

    plots: Mapped[list["SprayApplicationPlot"]] = relationship(
        lazy="selectin", order_by="SprayApplicationPlot.id"
    )
    items: Mapped[list["SprayApplicationItem"]] = relationship(
        lazy="selectin", order_by="SprayApplicationItem.id"
    )


class SprayApplicationPlot(SyncedMixin, Base):
    __tablename__ = "spray_application_plots"

    application_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("spray_applications.id"), index=True
    )
    plot_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("plots.id"), index=True)
    treated_area_m2: Mapped[Decimal] = mapped_column(Numeric(12, 1))
    crop_eppo_code: Mapped[str] = mapped_column(String(8))
    # Copy of what the crop was grown for (ADR-113); null where not known.
    crop_purpose: Mapped[str | None] = mapped_column(String(30))


class SprayApplicationItem(SyncedMixin, Base):
    __tablename__ = "spray_application_items"

    application_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("spray_applications.id"), index=True
    )
    product_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("products.id"), index=True)
    # In the product's unit per hectare.
    dose_per_ha: Mapped[Decimal] = mapped_column(Numeric(10, 4))
    # Quantity actually used, in the product's unit (dose x area unless corrected).
    total_quantity: Mapped[Decimal] = mapped_column(Numeric(12, 3))
    # Copies at the time of the application, so the record never changes later.
    product_name: Mapped[str] = mapped_column(String(200))
    registration_number: Mapped[str | None] = mapped_column(String(16))
