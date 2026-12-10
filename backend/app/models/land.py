"""Land of the farm: parcels with ownership, leases, plough swaps and the agreements
behind them (ADR-089).

An optional module, switched on per farm. Server-only and online (rule 4): only
`admin` sees it, nothing is synced to devices. Rows are deactivated, never deleted.
"""

import uuid
from datetime import date
from decimal import Decimal
from enum import StrEnum

from geoalchemy2 import Geometry, WKBElement
from sqlalchemy import Date, ForeignKey, Integer, Numeric, String, Text, text
from sqlalchemy.orm import Mapped, mapped_column

from app.models.base import Base, MasterDataMixin, str_enum


class Tenure(StrEnum):
    """Why the farm works a parcel, or holds a right to it."""

    owned = "owned"
    leased = "leased"
    # Worked in a plough swap; owned or leased by someone else.
    swapped_in = "swapped_in"
    other = "other"


class AgreementKind(StrEnum):
    written = "written"
    oral = "oral"


class CompensationPayer(StrEnum):
    farm = "farm"
    partner = "partner"


class LandParcel(MasterDataMixin, Base):
    """Flurstück the farm holds a right to; independent of the plots, so fallow land
    and leased land nobody works are here too."""

    __tablename__ = "land_parcels"

    # Flurstückskennzeichen; no FK because the cadastre is replaced on re-import.
    cadastral_parcel_id: Mapped[str | None] = mapped_column(String(20), index=True)
    district_number: Mapped[str] = mapped_column(String(8))
    district: Mapped[str] = mapped_column(String(200))
    flur: Mapped[int] = mapped_column(Integer, server_default=text("0"))
    parcel_number: Mapped[str] = mapped_column(String(32))
    area_m2: Mapped[Decimal | None] = mapped_column(Numeric(12, 1))
    tenure: Mapped[Tenure] = mapped_column(str_enum(Tenure, "tenure"))
    note: Mapped[str | None] = mapped_column(Text)
    # Copy of the cadastral outline, so the map stays when the cadastre changes.
    geometry: Mapped[WKBElement | None] = mapped_column(Geometry("MULTIPOLYGON", srid=4326))


class Lessor(MasterDataMixin, Base):
    """Verpächter."""

    __tablename__ = "lessors"

    name: Mapped[str] = mapped_column(String(200))
    address: Mapped[str | None] = mapped_column(String(500))
    phone: Mapped[str | None] = mapped_column(String(100))
    email: Mapped[str | None] = mapped_column(String(200))
    note: Mapped[str | None] = mapped_column(Text)


class Agreement(MasterDataMixin, Base):
    """A contract with its files, or what was agreed orally."""

    __tablename__ = "agreements"

    kind: Mapped[AgreementKind] = mapped_column(str_enum(AgreementKind, "agreement_kind"))
    title: Mapped[str] = mapped_column(String(200))
    # With whom, as free text: a lessor, a neighbour, several people.
    partner: Mapped[str | None] = mapped_column(String(300))
    concluded_on: Mapped[date | None] = mapped_column(Date)
    note: Mapped[str | None] = mapped_column(Text)
    # Replaced by a newer agreement; kept, not deleted.
    superseded: Mapped[bool] = mapped_column(server_default=text("false"))


class AgreementFile(MasterDataMixin, Base):
    """A scan or photo of an agreement, stored once per SHA-256."""

    __tablename__ = "agreement_files"

    agreement_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("agreements.id"), index=True)
    sha256: Mapped[str] = mapped_column(String(64))
    filename: Mapped[str] = mapped_column(String(255))
    content_type: Mapped[str] = mapped_column(String(100))
    size_bytes: Mapped[int] = mapped_column(Integer)


class Lease(MasterDataMixin, Base):
    """Pacht of one parcel."""

    __tablename__ = "leases"

    land_parcel_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("land_parcels.id"), index=True)
    lessor_id: Mapped[uuid.UUID | None] = mapped_column(ForeignKey("lessors.id"), index=True)
    agreement_id: Mapped[uuid.UUID | None] = mapped_column(ForeignKey("agreements.id"))
    starts_on: Mapped[date | None] = mapped_column(Date)
    ends_on: Mapped[date | None] = mapped_column(Date)
    # Renews silently by this many years when nobody gives notice; null: it ends.
    renews_years: Mapped[int | None] = mapped_column(Integer)
    notice_months: Mapped[int | None] = mapped_column(Integer)
    # Rent per Ar or per year; the yearly amount follows from either.
    rent_per_a: Mapped[Decimal | None] = mapped_column(Numeric(14, 6))
    rent_per_year: Mapped[Decimal | None] = mapped_column(Numeric(12, 2))
    # Only part of the parcel; null for all of it.
    leased_area_m2: Mapped[Decimal | None] = mapped_column(Numeric(12, 1))
    note: Mapped[str | None] = mapped_column(Text)


class PloughSwap(MasterDataMixin, Base):
    """Pflugtausch: the farm works [received] and leaves [given] to the partner.

    One step of a chain: a received parcel given on in another swap continues it.
    """

    __tablename__ = "plough_swaps"

    given_parcel_id: Mapped[uuid.UUID | None] = mapped_column(
        ForeignKey("land_parcels.id"), index=True
    )
    received_parcel_id: Mapped[uuid.UUID | None] = mapped_column(
        ForeignKey("land_parcels.id"), index=True
    )
    partner: Mapped[str | None] = mapped_column(String(300))
    agreement_id: Mapped[uuid.UUID | None] = mapped_column(ForeignKey("agreements.id"))
    starts_on: Mapped[date | None] = mapped_column(Date)
    ends_on: Mapped[date | None] = mapped_column(Date)
    given_area_m2: Mapped[Decimal | None] = mapped_column(Numeric(12, 1))
    received_area_m2: Mapped[Decimal | None] = mapped_column(Numeric(12, 1))
    # Yearly compensation for a difference in area or quality, and who pays it.
    compensation_per_year: Mapped[Decimal | None] = mapped_column(Numeric(12, 2))
    compensation_payer: Mapped[CompensationPayer | None] = mapped_column(
        str_enum(CompensationPayer, "compensation_payer")
    )
    note: Mapped[str | None] = mapped_column(Text)
