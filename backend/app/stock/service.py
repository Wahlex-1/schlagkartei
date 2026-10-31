"""Stock rules and balances (docs/SPEC.md §4, §8, ADR-025)."""

import uuid
from decimal import Decimal
from typing import Protocol

from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.auth.deps import Principal
from app.models import (
    Product,
    SprayApplication,
    StockMovement,
    StockMovementKind,
    UserRole,
)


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
    reversed_before = await session.scalar(
        select(func.count()).where(
            StockMovement.corrects_id == original.id, StockMovement.is_reversal
        )
    )
    return "already_reversed" if reversed_before else None


async def balances(session: AsyncSession) -> dict[uuid.UUID, Decimal]:
    """Current stock per product; reversals cancel their originals in the sum."""
    rows = await session.execute(
        select(StockMovement.product_id, func.sum(StockMovement.quantity)).group_by(
            StockMovement.product_id
        )
    )
    return {product_id: total for product_id, total in rows}
