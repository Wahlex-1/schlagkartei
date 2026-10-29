"""Official cadastral reference data (ALKIS / INSPIRE, LVermGeo RLP), server-only (ADR-020).

Not synced to clients: admins look parcels up online when creating plots. Rows are
replaced by `python -m app.cli import-cadastre`, so nothing may reference them by FK.
"""

from datetime import datetime
from decimal import Decimal

from geoalchemy2 import Geometry, WKBElement
from sqlalchemy import ForeignKey, Index, Integer, Numeric, String, func
from sqlalchemy.orm import Mapped, mapped_column

from app.models.base import Base


class District(Base):
    """Gemarkung."""

    __tablename__ = "districts"

    # Four-digit Gemarkungsnummer within Rhineland-Palatinate, e.g. "5383".
    number: Mapped[str] = mapped_column(String(8), primary_key=True)
    name: Mapped[str] = mapped_column(String(200), index=True)
    county: Mapped[str] = mapped_column(String(200))
    # Amtlicher Regionalschlüssel of the county, e.g. "07337".
    ars: Mapped[str] = mapped_column(String(12))
    geometry: Mapped[WKBElement] = mapped_column(
        Geometry("MULTIPOLYGON", srid=4326, spatial_index=True)
    )
    imported_at: Mapped[datetime] = mapped_column(server_default=func.now())


class CadastralParcel(Base):
    """Flurstück."""

    __tablename__ = "cadastral_parcels"
    __table_args__ = (Index("ix_cadastral_parcels_district_label", "district_number", "label"),)

    # Flurstückskennzeichen, 20 characters, e.g. "075386000023230002__".
    id: Mapped[str] = mapped_column(String(20), primary_key=True)
    district_number: Mapped[str] = mapped_column(ForeignKey("districts.number"))
    flur: Mapped[int] = mapped_column(Integer)
    numerator: Mapped[int] = mapped_column(Integer)
    denominator: Mapped[int | None] = mapped_column(Integer)
    # Display number, "2323/2" or "2323".
    label: Mapped[str] = mapped_column(String(32))
    area_m2_official: Mapped[Decimal] = mapped_column(Numeric(12, 1))
    geometry: Mapped[WKBElement] = mapped_column(
        Geometry("MULTIPOLYGON", srid=4326, spatial_index=True)
    )
    imported_at: Mapped[datetime] = mapped_column(server_default=func.now())
