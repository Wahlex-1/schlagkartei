"""Cost rates for the cost accounting (docs/SPEC.md §9, ADR-034).

Master data of `admin`, never sent to the devices (§2: no costs for seasonal
workers). A new rate from a date is a new row; the one valid on the day of the
work counts, a person's rate before their role's.
"""

import uuid
from datetime import date
from decimal import Decimal
from enum import StrEnum

from sqlalchemy import CheckConstraint, Date, ForeignKey, Numeric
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
