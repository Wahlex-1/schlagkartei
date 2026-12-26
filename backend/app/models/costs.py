"""Cost rates for the cost accounting (docs/SPEC.md §9, ADR-034).

Master data of `admin`, never sent to the devices (§2: no costs for seasonal
workers). A new rate from a date is a new row; the one valid on the day of the
work counts, a person's rate before their role's.
"""

import uuid
from datetime import date
from decimal import Decimal
from enum import StrEnum

from sqlalchemy import CheckConstraint, Date, ForeignKey, Numeric, Text
from sqlalchemy.orm import Mapped, mapped_column

from app.models.auth import UserRole
from app.models.base import Base, MasterDataMixin, str_enum


class CostSubject(StrEnum):
    role = "role"
    user = "user"
    machine = "machine"
    # Helpers without a name in the app, all at one rate (ADR-049).
    helper = "helper"


class CostRate(MasterDataMixin, Base):
    __tablename__ = "cost_rates"
    __table_args__ = (
        CheckConstraint(
            "(subject_type = 'role') = (role IS NOT NULL)"
            " AND (subject_type = 'user') = (user_id IS NOT NULL)"
            " AND (subject_type = 'machine') = (machine_id IS NOT NULL)",
            name="subject",
        ),
    )

    subject_type: Mapped[CostSubject] = mapped_column(str_enum(CostSubject, "subject_type"))
    role: Mapped[UserRole | None] = mapped_column(str_enum(UserRole, "role"))
    user_id: Mapped[uuid.UUID | None] = mapped_column(ForeignKey("users.id"), index=True)
    machine_id: Mapped[uuid.UUID | None] = mapped_column(ForeignKey("machines.id"), index=True)
    # EUR per hour.
    rate_per_hour: Mapped[Decimal] = mapped_column(Numeric(8, 2))
    valid_from: Mapped[date] = mapped_column(Date)


class CostDefaults(MasterDataMixin, Base):
    """Values for the machine rate that are the same for every machine (ADR-077).

    Like a rate, a new set from a date is a new row; the one valid on the day of the
    work counts. The farm starts with the values of a migration, so nothing has to
    be entered.
    """

    __tablename__ = "cost_defaults"

    valid_from: Mapped[date] = mapped_column(Date)
    # EUR per litre.
    diesel_price: Mapped[Decimal] = mapped_column(Numeric(6, 3))
    # Lubricating oil in percent of the diesel litres, and its price per litre.
    oil_share_pct: Mapped[Decimal] = mapped_column(Numeric(5, 2))
    oil_price: Mapped[Decimal] = mapped_column(Numeric(6, 2))
    # Percent per year: interest on the average capital, housing and insurance of the
    # purchase price.
    interest_pct: Mapped[Decimal] = mapped_column(Numeric(5, 2))
    housing_pct: Mapped[Decimal] = mapped_column(Numeric(5, 2))
    insurance_pct: Mapped[Decimal] = mapped_column(Numeric(5, 2))
    # For tractors without own values: litres and repairs per hour.
    tractor_fuel_l_per_h: Mapped[Decimal] = mapped_column(Numeric(5, 2))
    tractor_repair_per_h: Mapped[Decimal] = mapped_column(Numeric(7, 2))


class MachineHoursAdded(MasterDataMixin, Base):
    """Machine hours added by hand, e.g. work not recorded (ADR-077).

    Kept by `admin` online like the rates and never sent to the devices; removed by
    switching `active` off.
    """

    __tablename__ = "machine_hours_added"
    __table_args__ = (CheckConstraint("hours > 0", name="hours_positive"),)

    machine_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("machines.id"), index=True)
    day: Mapped[date] = mapped_column(Date)
    hours: Mapped[Decimal] = mapped_column(Numeric(8, 1))
    note: Mapped[str | None] = mapped_column(Text)


class ProductPrice(MasterDataMixin, Base):
    """Fixed price of a product, for products bought without a price (ADR-110).

    Kept by `admin` online like the rates and never sent to the devices. A new price
    from a date is a new row; a purchase price always goes first.
    """

    __tablename__ = "product_prices"

    product_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("products.id"), index=True)
    # EUR per unit of the product.
    price: Mapped[Decimal] = mapped_column(Numeric(10, 4))
    valid_from: Mapped[date] = mapped_column(Date)
