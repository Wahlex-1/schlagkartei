"""Stock and stock movements for the web client (docs/SPEC.md §4, ADR-013, ADR-025).

Bookings are movement data and arrive via sync push, also from the web; the
devices compute the stock from their local copy.
"""

import uuid
from datetime import datetime

from fastapi import APIRouter
from pydantic import BaseModel
from sqlalchemy import select
from sqlalchemy.orm import aliased

from app.auth.deps import AdminDep, SessionDep
from app.models import StockMovement, StockMovementKind, User
from app.stock import service
from app.tasks.erase import movement_not_erased

router = APIRouter(prefix="/admin", tags=["stock"])


class StockOut(BaseModel):
    product_id: uuid.UUID
    quantity: float


class StockMovementOut(BaseModel):
    id: uuid.UUID
    product_id: uuid.UUID
    kind: StockMovementKind
    quantity: float
    package_count: int | None
    package_size: float | None
    unit_price: float | None
    counted_quantity: float | None
    ts: datetime
    notes: str | None
    is_reversal: bool
    corrects_id: uuid.UUID | None
    spray_application_id: uuid.UUID | None
    fertiliser_record_id: uuid.UUID | None
    created_at: datetime
    created_by: uuid.UUID
    created_by_name: str = ""


@router.get("/stock")
async def list_stock(_: AdminDep, session: SessionDep) -> list[StockOut]:
    return [
        StockOut(product_id=product_id, quantity=float(quantity))
        for product_id, quantity in (await service.balances(session)).items()
    ]


@router.get("/stock/{product_id}/movements")
async def list_movements(
    product_id: uuid.UUID, _: AdminDep, session: SessionDep
) -> list[StockMovementOut]:
    author = aliased(User)
    rows = await session.execute(
        select(StockMovement, author.display_name)
        .join(author, author.id == StockMovement.created_by)
        .where(StockMovement.product_id == product_id, movement_not_erased())
        .order_by(StockMovement.ts.desc(), StockMovement.created_at.desc())
    )
    return [
        StockMovementOut.model_validate(m, from_attributes=True).model_copy(
            update={"created_by_name": name}
        )
        for m, name in rows
    ]
