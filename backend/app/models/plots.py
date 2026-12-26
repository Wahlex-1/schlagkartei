"""Plots and their master data (docs/SPEC.md §4 Stammdaten, ADR-020, ADR-021).

A plot row covers one validity period. A new geometry, clearing or replanting with a
different variety closes the row (`valid_to`) and starts a successor with
`predecessor_id`; other edits change the row in place.
"""

import uuid
from datetime import date
from decimal import Decimal
from enum import StrEnum

from geoalchemy2 import Geometry, WKBElement
from sqlalchemy import (
    Date,
    ForeignKey,
    Index,
    Integer,
    Numeric,
    SmallInteger,
    String,
    Text,
    Uuid,
    text,
)
from sqlalchemy.dialects.postgresql import ARRAY
from sqlalchemy.orm import Mapped, mapped_column

from app.models.base import Base, MasterDataMixin, str_enum

VINE_EPPO_CODE = "VITVI"

# Built-in choices of the plot description (ADR-099); anything else is the farm's own.
TRAINING_KEYS = ("flat_bow", "half_bow", "cordon", "minimal", "reverse")
CANE_TRAININGS = ("flat_bow", "half_bow")
SOIL_KEYS = ("all_green", "alternate_green", "all_open")
TILLAGE_KEYS = ("plough", "mulch_till", "direct_drill")


def training_group(training: str | None) -> str | None:
    """Coarse group for comparing farms: both bows together, own wording apart (ADR-099)."""
    if training in CANE_TRAININGS:
        return "bow"
    return training if training in TRAINING_KEYS else None


class VarietyColor(StrEnum):
    white = "white"
    red = "red"


class PlotKind(StrEnum):
    vineyard = "vineyard"
    arable = "arable"


class PlotStatus(StrEnum):
    active = "active"
    cleared = "cleared"


class Variety(MasterDataMixin, Base):
    __tablename__ = "varieties"

    name: Mapped[str] = mapped_column(String(100), unique=True)
    color: Mapped[VarietyColor] = mapped_column(str_enum(VarietyColor, "color"))


class Plot(MasterDataMixin, Base):
    __tablename__ = "plots"

    name: Mapped[str] = mapped_column(String(200))
    # Gewanne as written in Weingut.db, e.g. "Beim Bierkeller" (ADR-052).
    field_name: Mapped[str | None] = mapped_column(String(200))
    # Name after the Gewanne, unique among the current plots; set by the server.
    field_label: Mapped[str | None] = mapped_column(String(300))
    kind: Mapped[PlotKind] = mapped_column(str_enum(PlotKind, "kind"))
    geometry: Mapped[WKBElement] = mapped_column(Geometry("MULTIPOLYGON", srid=4326))
    # Computed by the server in EPSG:25832 (CLAUDE.md rule 7).
    area_m2_calc: Mapped[Decimal] = mapped_column(Numeric(12, 1))
    # Sum of the parcel shares from the land register.
    area_m2_official: Mapped[Decimal | None] = mapped_column(Numeric(12, 1))
    variety_id: Mapped[uuid.UUID | None] = mapped_column(ForeignKey("varieties.id"))
    rootstock: Mapped[str | None] = mapped_column(String(100))
    planting_year: Mapped[int | None] = mapped_column(Integer)
    row_spacing_m: Mapped[Decimal | None] = mapped_column(Numeric(5, 2))
    vine_spacing_m: Mapped[Decimal | None] = mapped_column(Numeric(5, 2))
    row_count: Mapped[int | None] = mapped_column(Integer)
    row_azimuth_deg: Mapped[Decimal | None] = mapped_column(Numeric(4, 1))
    training_system: Mapped[str | None] = mapped_column(String(100))
    # Fixed crop of vineyards; arable crops change per season (`plot_crops`).
    crop_eppo_code: Mapped[str | None] = mapped_column(String(6))
    status: Mapped[PlotStatus] = mapped_column(
        str_enum(PlotStatus, "status"), server_default=text("'active'")
    )
    valid_from: Mapped[date] = mapped_column(Date)
    valid_to: Mapped[date | None] = mapped_column(Date)
    predecessor_id: Mapped[uuid.UUID | None] = mapped_column(ForeignKey("plots.id"))
    # Set when the geometry is only a guess, e.g. a share of a parcel taken over as a whole.
    geometry_needs_review: Mapped[bool] = mapped_column(server_default=text("false"))
    notes: Mapped[str | None] = mapped_column(Text)


class PlotParcel(MasterDataMixin, Base):
    """Part of a cadastral parcel that belongs to a plot (Flurstücksebene)."""

    __tablename__ = "plot_parcels"

    plot_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("plots.id"), index=True)
    # Flurstückskennzeichen; no FK because the cadastre is replaced on re-import.
    cadastral_parcel_id: Mapped[str | None] = mapped_column(String(20))
    district_number: Mapped[str] = mapped_column(String(8))
    district: Mapped[str] = mapped_column(String(200))
    flur: Mapped[int] = mapped_column(Integer, server_default=text("0"))
    parcel_number: Mapped[str] = mapped_column(String(32))
    parcel_area_m2: Mapped[Decimal | None] = mapped_column(Numeric(12, 1))
    share_m2: Mapped[Decimal] = mapped_column(Numeric(12, 1))
    # Einzellage, e.g. "Steingebiss" / 810307.
    site_name: Mapped[str | None] = mapped_column(String(200))
    site_number: Mapped[str | None] = mapped_column(String(16))
    owned: Mapped[bool | None]
    cooperative_delivery: Mapped[bool | None]
    # Intersection of plot and parcel geometry, for the map at parcel level.
    geometry: Mapped[WKBElement | None] = mapped_column(Geometry("MULTIPOLYGON", srid=4326))


class PlotCrop(MasterDataMixin, Base):
    """Crop of an arable plot in one season (harvest year)."""

    __tablename__ = "plot_crops"
    __table_args__ = (
        Index(
            "uq_plot_crops_plot_season",
            "plot_id",
            "season",
            unique=True,
            postgresql_where=text("active"),
        ),
    )

    plot_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("plots.id"), index=True)
    season: Mapped[int] = mapped_column(Integer)
    crop_eppo_code: Mapped[str] = mapped_column(String(6))
    crop_name: Mapped[str] = mapped_column(String(200))
    # What it is grown for (app/plots/purposes.py); null: as the name says, or unknown.
    purpose: Mapped[str | None] = mapped_column(String(30))
    notes: Mapped[str | None] = mapped_column(Text)


class PlotSeason(MasterDataMixin, Base):
    """What changes yearly on a plot, per wine year (harvest year) (ADR-099).

    Training and soil hold a built-in key (`TRAINING_KEYS`, `SOIL_KEYS`) or the
    farm's own wording. A successor period starts without rows; the yearly question
    offers the predecessor's last values.
    """

    __tablename__ = "plot_seasons"
    __table_args__ = (
        Index(
            "uq_plot_seasons_plot_season",
            "plot_id",
            "season",
            unique=True,
            postgresql_where=text("active"),
        ),
    )

    plot_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("plots.id"), index=True)
    season: Mapped[int] = mapped_column(Integer)
    # Vineyards: flat_bow, half_bow, cordon, minimal, reverse or the farm's own text.
    training: Mapped[str | None] = mapped_column(String(100))
    # Canes for flat_bow and half_bow: 1 or 2.
    training_canes: Mapped[int | None] = mapped_column(SmallInteger)
    # Vineyards: all_green, alternate_green, all_open; arable: plough, mulch_till,
    # direct_drill; or the farm's own text.
    soil: Mapped[str | None] = mapped_column(String(100))
    # Arable: catch crop before this season's crop, or undersown: a choice of the need
    # sheet (`fertilising.catalog.ARABLE_CATCH_CROP`, "keine" included) or own text.
    catch_crop: Mapped[str | None] = mapped_column(String(200))
    notes: Mapped[str | None] = mapped_column(Text)


class PlotGroup(MasterDataMixin, Base):
    """Named set of plots, e.g. a site or a spraying round (ADR-027).

    A plot may be in any number of groups. A successor period is added to the
    groups of its predecessor; the old period stays for evaluations.
    """

    __tablename__ = "plot_groups"
    __table_args__ = (
        Index(
            "uq_plot_groups_name",
            text("lower(name)"),
            unique=True,
            postgresql_where=text("active"),
        ),
    )

    name: Mapped[str] = mapped_column(String(100))
    # "#RRGGBB"
    color: Mapped[str] = mapped_column(String(7))
    plot_ids: Mapped[list[uuid.UUID]] = mapped_column(
        ARRAY(Uuid), server_default=text("'{}'::uuid[]")
    )
