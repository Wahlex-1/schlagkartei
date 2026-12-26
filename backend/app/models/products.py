"""Products (Mittelstamm) and the BVL reference data behind them (docs/SPEC.md §4, ADR-024).

`bvl_*` tables are server-only reference data, replaced on every BVL refresh, so
nothing may reference them by FK. `products` is the farm's own list, synced to the
devices; products from the BVL keep a copy of the uses for the farm's crops.
"""

from datetime import date, datetime
from decimal import Decimal
from enum import StrEnum
from typing import Any

from sqlalchemy import Date, Index, Integer, Numeric, String, Text, func, text
from sqlalchemy.dialects.postgresql import ARRAY, JSONB
from sqlalchemy.orm import Mapped, mapped_column

from app.models.base import Base, MasterDataMixin, str_enum


class ProductKind(StrEnum):
    ppp = "ppp"  # plant protection product
    fertilizer = "fertilizer"
    other = "other"


class ProductUnit(StrEnum):
    l = "l"  # noqa: E741  # the unit is called l
    kg = "kg"
    pcs = "pcs"


class ProductSource(StrEnum):
    bvl = "bvl"
    manual = "manual"


class ApprovalStatus(StrEnum):
    authorized = "authorized"
    # Authorisation ended; may still be used until `use_by` (Aufbrauchfrist).
    expired = "expired"
    # No longer listed by the BVL at all.
    unknown = "unknown"


class BvlProduct(Base):
    """One product from the BVL authorisation database, uses resolved to plain text."""

    __tablename__ = "bvl_products"
    __table_args__ = (Index("ix_bvl_products_name", text("lower(name)")),)

    # Zulassungsnummer, e.g. "004634-00".
    registration_number: Mapped[str] = mapped_column(String(16), primary_key=True)
    name: Mapped[str] = mapped_column(String(200))
    formulation: Mapped[str | None] = mapped_column(String(200))
    manufacturer: Mapped[str | None] = mapped_column(String(200))
    status: Mapped[ApprovalStatus] = mapped_column(str_enum(ApprovalStatus, "status"))
    status_note: Mapped[str | None] = mapped_column(String(200))
    first_authorized: Mapped[date | None] = mapped_column(Date)
    authorized_until: Mapped[date | None] = mapped_column(Date)
    use_by: Mapped[date | None] = mapped_column(Date)
    low_risk: Mapped[bool] = mapped_column(server_default=text("false"))
    # Zusatzstoff (adjuvant) from the BVL list of approved adjuvants (ADR-076).
    adjuvant: Mapped[bool] = mapped_column(server_default=text("false"))
    # [{"name", "content", "unit"}]
    active_substances: Mapped[list[dict[str, Any]]] = mapped_column(JSONB)
    # Product-level restrictions (Auflagen): [{"code", "text"}]
    restrictions: Mapped[list[dict[str, Any]]] = mapped_column(JSONB)
    # All uses (Anwendungen), see app/bvl/reference.py for the shape.
    uses: Mapped[list[dict[str, Any]]] = mapped_column(JSONB)


class BvlCrop(Base):
    """EPPO crop code with its BVL crop groups, for matching uses to the farm's crops."""

    __tablename__ = "bvl_crops"

    code: Mapped[str] = mapped_column(String(8), primary_key=True)
    name: Mapped[str] = mapped_column(String(200))
    # Direct groups, e.g. TRZAW (Winterweichweizen) -> [TRZAX] (Weichweizen).
    groups: Mapped[list[str]] = mapped_column(ARRAY(String(8)))


class BvlRestriction(Base):
    """Text of a restriction code (Auflage or Anwendungsbestimmung), e.g. NW605."""

    __tablename__ = "bvl_restrictions"

    code: Mapped[str] = mapped_column(String(16), primary_key=True)
    text: Mapped[str] = mapped_column(Text)


class BvlState(Base):
    """Single row: which BVL data set is loaded."""

    __tablename__ = "bvl_state"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    # Timestamp of the BVL table STAND.
    data_as_of: Mapped[datetime]
    synced_at: Mapped[datetime] = mapped_column(server_default=func.now())
    products: Mapped[int] = mapped_column(Integer)


class Product(MasterDataMixin, Base):
    __tablename__ = "products"
    __table_args__ = (
        Index(
            "uq_products_registration_number",
            "registration_number",
            unique=True,
            postgresql_where=text("active AND registration_number IS NOT NULL"),
        ),
    )

    kind: Mapped[ProductKind] = mapped_column(str_enum(ProductKind, "kind"))
    name: Mapped[str] = mapped_column(String(200))
    registration_number: Mapped[str | None] = mapped_column(String(16))
    manufacturer: Mapped[str | None] = mapped_column(String(200))
    unit: Mapped[ProductUnit] = mapped_column(str_enum(ProductUnit, "unit"))
    # Usual package in `unit`, e.g. 5 for a 5 l can; prefills stock purchases.
    package_size: Mapped[Decimal | None] = mapped_column(Numeric(10, 3))
    source: Mapped[ProductSource] = mapped_column(str_enum(ProductSource, "source"))
    approval_status: Mapped[ApprovalStatus | None] = mapped_column(
        str_enum(ApprovalStatus, "approval_status")
    )
    authorized_until: Mapped[date | None] = mapped_column(Date)
    use_by: Mapped[date | None] = mapped_column(Date)
    active_substances: Mapped[list[dict[str, Any]]] = mapped_column(
        JSONB, server_default=text("'[]'::jsonb")
    )
    restrictions: Mapped[list[dict[str, Any]]] = mapped_column(
        JSONB, server_default=text("'[]'::jsonb")
    )
    # BVL uses for the farm's crops only (vine plus the crops of the arable plots).
    uses: Mapped[list[dict[str, Any]]] = mapped_column(JSONB, server_default=text("'[]'::jsonb"))
    bvl_synced_at: Mapped[datetime | None]
    notes: Mapped[str | None] = mapped_column(Text)
    # Fertilisers only (ADR-091): content in kg per dt (= %), N effect in %
    # (100 = mineral, less = organic), solid manure or compost.
    n_per_dt: Mapped[Decimal | None] = mapped_column(Numeric(8, 3))
    n_effect_pct: Mapped[Decimal | None] = mapped_column(Numeric(5, 1))
    p2o5_per_dt: Mapped[Decimal | None] = mapped_column(Numeric(8, 3))
    k2o_per_dt: Mapped[Decimal | None] = mapped_column(Numeric(8, 3))
    solid_organic: Mapped[bool] = mapped_column(server_default=text("false"))
    # Fertilisers kept in litres: kg per litre, to book amounts given in kg (ADR-110).
    density_kg_per_l: Mapped[Decimal | None] = mapped_column(Numeric(6, 3))
