"""Stock rules and balances (docs/SPEC.md §4, §8, ADR-025)."""

import uuid
from datetime import UTC, date, datetime, time
from decimal import ROUND_HALF_UP, Decimal
from typing import Protocol
from zoneinfo import ZoneInfo

from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.auth.deps import Principal
from app.models import (
    FertiliserRecord,
    Product,
    ProductUnit,
    SprayApplication,
    StockMovement,
    StockMovementKind,
    UserRole,
)

BERLIN = ZoneInfo("Europe/Berlin")
M2_PER_HA = Decimal(10_000)


class MovementLike(Protocol):
    """What `check_movement` reads from a push payload."""

    product_id: uuid.UUID
    kind: StockMovementKind
    quantity: Decimal
    is_reversal: bool
    corrects_id: uuid.UUID | None
    spray_application_id: uuid.UUID | None


async def check_movement(
    session: AsyncSession, principal: Principal, payload: MovementLike
) -> str | None:
    """Rules that need the database; returns a rejection reason or None.

    `admin` books everything; staff only the consumption of their own applications.
    """
    if await session.get(Product, payload.product_id) is None:
        return "product_unknown"
    application = None
    if payload.spray_application_id is not None:
        application = await session.get(SprayApplication, payload.spray_application_id)
        if application is None:
            return "application_unknown"
        if payload.kind != StockMovementKind.consumption or payload.product_id not in {
            i.product_id for i in application.items
        }:
            return "application_mismatch"
    if principal.user.role != UserRole.admin and (
        application is None or application.created_by != principal.user.id
    ):
        return "forbidden"
    if not payload.is_reversal:
        return None
    original = await session.get(StockMovement, payload.corrects_id)
    if (
        original is None
        or original.is_reversal
        or original.product_id != payload.product_id
        or original.kind != payload.kind
        or original.quantity != -payload.quantity
    ):
        return "reversal_mismatch"
    if original.fertiliser_record_id is not None:
        # Follows its record: that is corrected or deleted instead (ADR-110).
        return "belongs_to_fertiliser_record"
    reversed_before = await session.scalar(
        select(func.count()).where(
            StockMovement.corrects_id == original.id, StockMovement.is_reversal
        )
    )
    return "already_reversed" if reversed_before else None


def stock_quantity(product: Product, kg: Decimal) -> Decimal | None:
    """[kg] of a fertiliser in the unit it is stocked in; None where that would be a
    guess: litres without a density, or pieces (ADR-110)."""
    if product.unit == ProductUnit.kg:
        quantity = kg
    elif product.unit == ProductUnit.l and product.density_kg_per_l:
        quantity = kg / product.density_kg_per_l
    else:
        return None
    return quantity.quantize(Decimal("0.001"), ROUND_HALF_UP)


def record_kg(record: FertiliserRecord) -> Decimal:
    return record.amount_kg_per_ha * record.area_m2 / M2_PER_HA


async def booked_consumption(session: AsyncSession, record_id: uuid.UUID) -> StockMovement | None:
    """The consumption booked for a fertiliser record or, for a reversal, taken back."""
    movement: StockMovement | None = await session.scalar(
        select(StockMovement).where(StockMovement.fertiliser_record_id == record_id)
    )
    return movement


def noon(day: date) -> datetime:
    """Noon in Berlin, for things known only by their day."""
    return datetime.combine(day, time(12), BERLIN).astimezone(UTC)


async def book_fertiliser(
    session: AsyncSession, record: FertiliserRecord, product: Product
) -> None:
    """Takes the fertiliser of a stored record out of the stock, or puts it back for a
    reversal (ADR-110). The server books, not the device, so older and newer apps lead
    to exactly one movement; who may record at all is decided in `check_record`."""
    if record.is_reversal:
        original = (
            await booked_consumption(session, record.corrects_id) if record.corrects_id else None
        )
        if original is None:
            return  # from before the bookings, or no density then: nothing to put back
        quantity, corrects_id, ts = -original.quantity, original.id, datetime.now(UTC)
    else:
        used = stock_quantity(product, record_kg(record)) if record.books_stock else None
        if not used:
            return
        quantity, corrects_id, ts = -used, None, noon(record.applied_on)
    session.add(
        StockMovement(
            product_id=record.product_id,
            kind=StockMovementKind.consumption,
            quantity=quantity,
            ts=ts,
            fertiliser_record_id=record.id,
            is_reversal=record.is_reversal,
            corrects_id=corrects_id,
            created_by=record.created_by,
            device_id=record.device_id,
        )
    )
    await session.flush()


async def balances(session: AsyncSession) -> dict[uuid.UUID, Decimal]:
    """Current stock per product; reversals cancel their originals in the sum."""
    rows = await session.execute(
        select(StockMovement.product_id, func.sum(StockMovement.quantity)).group_by(
            StockMovement.product_id
        )
    )
    return {product_id: total for product_id, total in rows}
