"""Moving average of the purchase prices (docs/SPEC.md §9, ADR-034, ADR-110)."""

import uuid
from datetime import UTC, date, datetime, timedelta
from decimal import Decimal

import pytest

from app.models import ProductPrice, StockMovement, StockMovementKind
from app.reports.service import AveragePrices

PRODUCT = uuid.uuid4()
START = datetime(2031, 1, 1, 12, tzinfo=UTC)
K = StockMovementKind

type Booking = tuple[StockMovementKind, float, float | None]


def booked(
    *bookings: Booking, reversals: dict[int, int] | None = None, record: bool = False
) -> list[StockMovement]:
    """One booking a day; [reversals]: index of a reversal -> index of its original."""
    ids = [uuid.uuid4() for _ in bookings]
    originals = {i: ids[original] for i, original in (reversals or {}).items()}
    return [
        StockMovement(
            id=ids[i],
            product_id=PRODUCT,
            kind=kind,
            quantity=Decimal(str(quantity)),
            unit_price=None if price is None else Decimal(str(price)),
            ts=START + timedelta(days=i),
            created_at=START + timedelta(days=i),
            is_reversal=i in originals,
            corrects_id=originals.get(i),
            fertiliser_record_id=uuid.uuid4() if record and kind == K.consumption else None,
        )
        for i, (kind, quantity, price) in enumerate(bookings)
    ]


def price_after(
    *bookings: Booking, reversals: dict[int, int] | None = None, record: bool = False
) -> Decimal | None:
    """Average after all the bookings."""
    movements = booked(*bookings, reversals=reversals, record=record)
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


@pytest.mark.parametrize("reversal_price", [None, 100])
def test_a_reversed_purchase_never_counts(reversal_price: float | None) -> None:
    """Decision of 26.12.2026 (ADR-110). The app reverses without a price; the server
    also accepts one. Before, the first example gave 55."""
    typo: Booking = (K.purchase, 10, 100)
    undo: Booking = (K.purchase, -10, reversal_price)
    right: Booking = (K.purchase, 10, 10)
    assert price_after(typo, right, undo, reversals={2: 0}) == 10
    assert price_after(typo, undo, right, reversals={1: 0}) == 10
    assert price_after(right, typo, undo, reversals={2: 1}) == 10
    # Used in between, the stock is -4 without the pair.
    assert price_after(typo, (K.consumption, -4, None), undo, right, reversals={2: 0}) == 10
    # Two typos, reversed in the other order.
    assert price_after(typo, typo, right, undo, undo, reversals={3: 1, 4: 0}) == 10


def test_the_stock_as_weight_leaves_out_a_reversed_purchase() -> None:
    # 10 l at 10 are held when 10 l at 20 are bought, whenever the typo is reversed.
    assert (
        price_after(
            (K.purchase, 10, 10),
            (K.purchase, 80, 100),
            (K.purchase, 10, 20),
            (K.purchase, -80, None),
            reversals={3: 1},
        )
        == 15
    )
    # The same with a reversed purchase without a price.
    assert (
        price_after(
            (K.purchase, 10, 10),
            (K.purchase, 80, None),
            (K.purchase, 10, 20),
            (K.purchase, -80, None),
            reversals={3: 1},
        )
        == 15
    )


def test_with_the_only_purchase_reversed_the_fixed_price_applies() -> None:
    fixed = [ProductPrice(product_id=PRODUCT, price=Decimal(7), valid_from=date(2030, 1, 1))]
    pair = booked((K.purchase, 10, 100), (K.purchase, -10, None), reversals={1: 0})
    # Before the purchase, between the two and after the reversal.
    for days in (-2, 0.5, 5):
        ts = START + timedelta(days=days)
        assert AveragePrices(pair, fixed).at(PRODUCT, ts) == 7
        assert AveragePrices(pair).at(PRODUCT, ts) is None


def test_a_reversed_purchase_is_not_the_first_later_one() -> None:
    movements = booked(
        (K.consumption, -4, None),
        (K.purchase, 10, 100),
        (K.purchase, -10, None),
        (K.purchase, 10, 12),
        reversals={2: 1},
    )
    assert AveragePrices(movements).at(PRODUCT, START) == 12


@pytest.mark.parametrize("kind", [K.inventory_correction, K.purchase])
def test_stock_without_a_known_price_takes_the_first_price_paid(kind: StockMovementKind) -> None:
    """Decision of 26.12.2026 (ADR-110): before, that stock counted as 0 EUR, which gave 10."""
    assert price_after((kind, 10, None), (K.purchase, 10, 20)) == 20
    # All 20 l are then held at 20.
    assert price_after((kind, 10, None), (K.purchase, 10, 20), (K.purchase, 20, 40)) == 30


def test_a_purchase_without_a_price_keeps_the_average_and_counts_as_stock() -> None:
    assert price_after((K.purchase, 10, 10), (K.purchase, 10, None)) == 10
    # 20 l at 10, then 20 l at 20.
    assert price_after((K.purchase, 10, 10), (K.purchase, 10, None), (K.purchase, 20, 20)) == 15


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
