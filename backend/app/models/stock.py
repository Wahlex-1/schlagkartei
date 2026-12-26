"""Stock movements (Lagerbuchungen) of the single farm store (docs/SPEC.md §4, ADR-025).

Movement data, append-only (CLAUDE.md rule 2). The stock of a product is the sum of
`quantity` over all its rows; a reversal carries the negated quantity of its original.
"""

import uuid
from datetime import datetime
from decimal import Decimal
from enum import StrEnum

from sqlalchemy import ForeignKey, Integer, Numeric, Text
from sqlalchemy.orm import Mapped, mapped_column

from app.models.base import Base, MovementMixin, str_enum


class StockMovementKind(StrEnum):
    purchase = "purchase"
    # Booked automatically from spray applications (from the next step on).
    consumption = "consumption"
    # Counted stock minus booked stock.
    inventory_correction = "inventory_correction"
    # Given back to the dealer.
    return_ = "return"
    disposal = "disposal"


class StockMovement(MovementMixin, Base):
    __tablename__ = "stock_movements"

    product_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("products.id"), index=True)
    kind: Mapped[StockMovementKind] = mapped_column(str_enum(StockMovementKind, "kind"))
    # In the product's unit, positive into the store, negative out of it.
    quantity: Mapped[Decimal] = mapped_column(Numeric(12, 3))
    # Entered as packages times size (e.g. 4 cans of 5 l); |quantity| = count * size.
    package_count: Mapped[int | None] = mapped_column(Integer)
    package_size: Mapped[Decimal | None] = mapped_column(Numeric(10, 3))
    # EUR per unit of the product, optional.
    unit_price: Mapped[Decimal | None] = mapped_column(Numeric(10, 4))
    # Inventory: the stock that was counted.
    counted_quantity: Mapped[Decimal | None] = mapped_column(Numeric(12, 3))
    ts: Mapped[datetime]
    # Consumption booked for this application (ADR-028).
    spray_application_id: Mapped[uuid.UUID | None] = mapped_column(
        ForeignKey("spray_applications.id"), index=True
    )
    # Consumption booked by the server for this fertiliser record (ADR-110); unique, so
    # it can never be booked twice.
    fertiliser_record_id: Mapped[uuid.UUID | None] = mapped_column(
        ForeignKey("fertiliser_records.id"), index=True, unique=True
    )
    notes: Mapped[str | None] = mapped_column(Text)
