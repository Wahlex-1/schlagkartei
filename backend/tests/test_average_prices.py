"""Moving average of the purchase prices (docs/SPEC.md §9, ADR-034, ADR-110)."""

import uuid
from datetime import UTC, datetime, timedelta
from decimal import Decimal

import pytest

from app.models import StockMovement, StockMovementKind
from app.reports.service import AveragePrices

PRODUCT = uuid.uuid4()
START = datetime(2031, 1, 1, 12, tzinfo=UTC)
K = StockMovementKind

type Booking = tuple[StockMovementKind, float, float | None]


def price_after(
    *bookings: Booking, reversal_of: int | None = None, record: bool = False
) -> Decimal | None:
    """Average after the bookings, one a day; [reversal_of]: the last one reverses it."""
    movements = [
        StockMovement(
            id=uuid.uuid4(),
            product_id=PRODUCT,
            kind=kind,
            quantity=Decimal(str(quantity)),
            unit_price=None if price is None else Decimal(str(price)),
            ts=START + timedelta(days=i),
            created_at=START + timedelta(days=i),
            is_reversal=False,
            fertiliser_record_id=uuid.uuid4() if record and kind == K.consumption else None,
        )
        for i, (kind, quantity, price) in enumerate(bookings)
    ]
    if reversal_of is not None:
        movements[-1].is_reversal = True
        movements[-1].corrects_id = movements[reversal_of].id
    return AveragePrices(movements).at(PRODUCT, START + timedelta(days=len(bookings)))


@pytest.mark.parametrize("record", [False, True])
def test_a_purchase_on_negative_stock_costs_what_was_paid(record: bool) -> None:
    """Decision of 26.12.2026 (ADR-110): for every product, not only for those used by
    fertiliser records. Before, 120 EUR were spread over 6 of the 10 l: 20 EUR/l."""
    assert price_after((K.consumption, -4, None), (K.purchase, 10, 12), record=record) == 12
    # Also after an earlier price: what was used is gone, only the new purchase is held.
    assert (
        price_after(
            (K.purchase, 10, 8), (K.consumption, -14, None), (K.purchase, 10, 12), record=record
        )
        == 12
    )


def test_after_that_the_average_goes_on_with_the_booked_stock() -> None:
    # -4 + 10 = 6 l at 12, then 6 l at 24.
    assert price_after((K.consumption, -4, None), (K.purchase, 10, 12), (K.purchase, 6, 24)) == 18


def test_stock_above_and_exactly_zero() -> None:
    assert price_after((K.purchase, 10, 10), (K.purchase, 10, 20)) == 15
    assert price_after((K.purchase, 10, 10), (K.consumption, -5, None), (K.purchase, 15, 20)) == (
        Decimal("17.5")
    )
    assert price_after((K.purchase, 10, 10), (K.consumption, -10, None), (K.purchase, 5, 20)) == 20


def test_still_negative_or_zero_after_the_purchase() -> None:
    assert price_after((K.consumption, -20, None), (K.purchase, 10, 12)) == 12
    assert price_after((K.consumption, -10, None), (K.purchase, 10, 12)) == 12
    # The next purchase is not mixed with the one already used up.
    assert price_after((K.consumption, -20, None), (K.purchase, 10, 12), (K.purchase, 15, 30)) == 30


def test_a_purchase_without_a_price_on_negative_stock_changes_the_stock_only() -> None:
    assert price_after((K.consumption, -4, None), (K.purchase, 10, None)) is None
    assert price_after((K.purchase, 10, 8), (K.consumption, -14, None), (K.purchase, 10, None)) == 8
    # 6 l are left at 8, then 6 l at 20.
    assert (
        price_after(
            (K.purchase, 10, 8),
            (K.consumption, -14, None),
            (K.purchase, 10, None),
            (K.purchase, 6, 20),
        )
        == 14
    )


def test_a_reversed_purchase_before_the_right_one_leaves_no_trace() -> None:
    """The app reverses without a price. 4 l were used meanwhile: the stock is negative."""
    typo: list[Booking] = [
        (K.purchase, 10, 100),
        (K.consumption, -4, None),
        (K.purchase, -10, None),
    ]
    assert price_after(*typo, (K.purchase, 10, 10)) == 10


@pytest.mark.parametrize("kind", [K.return_, K.disposal, K.inventory_correction])
def test_other_outgoing_bookings_keep_the_average(kind: StockMovementKind) -> None:
    assert price_after((K.purchase, 10, 10), (kind, -5, None)) == 10
    # The remaining 5 l at 10 are mixed with 5 l at 20.
    assert price_after((K.purchase, 10, 10), (kind, -5, None), (K.purchase, 5, 20)) == 15
    # More out than was booked in.
    assert price_after((K.purchase, 10, 10), (kind, -14, None), (K.purchase, 10, 20)) == 20


def test_an_inventory_lifting_a_negative_stock_keeps_the_average() -> None:
    lifted: list[Booking] = [
        (K.purchase, 10, 10),
        (K.consumption, -14, None),
        (K.inventory_correction, 9, None),
    ]
    assert price_after(*lifted) == 10
    assert price_after(*lifted, (K.purchase, 5, 20)) == 15
