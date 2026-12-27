"""Load the BVL reference data and keep the farm's products up to date (ADR-024).

`sync_bvl` checks the BVL data date (table STAND) and reloads the reference tables
only when it changed. `refresh_products` then copies authorisation dates, active
substances and the uses for the farm's crops into `products`; it only writes rows
that actually changed, so an unchanged night does not make every device pull again.
"""

import logging
from collections.abc import Iterable, Mapping, Sequence
from dataclasses import dataclass
from datetime import UTC, date, datetime, timedelta
from typing import Any, Protocol
from zoneinfo import ZoneInfo

from sqlalchemy import delete, func, insert, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.bvl import reference
from app.models import (
    ApprovalStatus,
    BvlCrop,
    BvlProduct,
    BvlRestriction,
    BvlState,
    Plot,
    PlotCrop,
    Product,
    ProductSource,
)
from app.models.plots import VINE_EPPO_CODE
from app.reports.service import season_of

logger = logging.getLogger(__name__)

BERLIN = ZoneInfo("Europe/Berlin")
STATE_ID = 1
INSERT_CHUNK = 500
# How long after its end (31 October) a season's crops still count: until New Year.
LATE_RECORDS = timedelta(days=61)


class BvlFetcher(Protocol):
    async def fetch(self, table: str) -> list[dict[str, Any]]: ...


@dataclass(frozen=True)
class BvlSyncResult:
    data_as_of: datetime
    reloaded: bool
    products: int
    updated_products: int


def _today() -> date:
    return datetime.now(BERLIN).date()


async def _data_date(fetcher: BvlFetcher) -> datetime:
    rows = await fetcher.fetch("stand")
    if not rows:
        raise ValueError("BVL table STAND is empty")
    return datetime.fromisoformat(str(rows[0]["datum"]).replace("Z", "+00:00"))


async def _insert_chunked(
    session: AsyncSession, model: type[Any], rows: Sequence[dict[str, Any]]
) -> None:
    for start in range(0, len(rows), INSERT_CHUNK):
        await session.execute(insert(model), list(rows[start : start + INSERT_CHUNK]))


async def load_reference(session: AsyncSession, ref: reference.Reference, as_of: datetime) -> None:
    """Replace the reference tables within the caller's transaction."""
    await session.execute(delete(BvlProduct))
    await session.execute(delete(BvlCrop))
    await session.execute(delete(BvlRestriction))
    await _insert_chunked(session, BvlProduct, ref.products)
    await _insert_chunked(session, BvlCrop, ref.crops)
    await _insert_chunked(
        session,
        BvlRestriction,
        [{"code": c, "text": t} for c, t in sorted(ref.restriction_texts.items())],
    )
    state = await session.get(BvlState, STATE_ID)
    if state is None:
        state = BvlState(id=STATE_ID, data_as_of=as_of, products=len(ref.products))
        session.add(state)
    state.data_as_of = as_of
    state.products = len(ref.products)
    state.synced_at = datetime.now(UTC)


async def sync_bvl(
    session: AsyncSession, fetcher: BvlFetcher, *, force: bool = False
) -> BvlSyncResult:
    """Reload the reference data if the BVL has a new data set, then refresh products."""
    as_of = await _data_date(fetcher)
    state = await session.get(BvlState, STATE_ID)
    # Data loaded before the adjuvants were part of it (ADR-076) is loaded again once.
    without_adjuvants = (
        await session.scalar(select(BvlProduct.registration_number).where(BvlProduct.adjuvant))
        is None
    )
    # The same for data from before the purposes of the uses (ADR-113).
    without_purposes = bool(
        await session.scalar(
            select(BvlProduct.registration_number)
            .where(
                func.jsonb_array_length(BvlProduct.uses) > 0,
                ~BvlProduct.uses[0].has_key("purposes"),
            )
            .limit(1)
        )
    )
    reloaded = (
        force or state is None or state.data_as_of != as_of or without_adjuvants or without_purposes
    )
    if reloaded:
        tables = {}
        for table in reference.TABLES:
            tables[table] = await fetcher.fetch(table)
            logger.info("BVL %s: %d Zeilen", table, len(tables[table]))
        await load_reference(session, reference.build_reference(tables), as_of)
    updated = await refresh_products(session)
    state = await session.get(BvlState, STATE_ID)
    await session.commit()
    return BvlSyncResult(as_of, reloaded, state.products if state else 0, updated)


# --- farm products ------------------------------------------------------------


async def farm_crops(session: AsyncSession) -> set[str]:
    """Vine plus the crops of current plots and of arable plots from this season on.

    In November and December the crops of the season just ended stay in, so that a
    treatment of October recorded late is still checked against its crop (ADR-109).
    """
    first_season = season_of(_today() - LATE_RECORDS)
    crops = {VINE_EPPO_CODE}
    crops |= set(
        await session.scalars(
            select(Plot.crop_eppo_code).where(
                Plot.active, Plot.valid_to.is_(None), Plot.crop_eppo_code.is_not(None)
            )
        )
    )
    crops |= set(
        await session.scalars(
            select(PlotCrop.crop_eppo_code)
            .join(Plot, Plot.id == PlotCrop.plot_id)
            .where(PlotCrop.active, Plot.active, PlotCrop.season >= first_season)
        )
    )
    crops.discard(None)
    return crops


@dataclass(frozen=True)
class FarmContext:
    crops: set[str]
    groups: dict[str, list[str]]
    restriction_texts: dict[str, str]


async def farm_context(session: AsyncSession) -> FarmContext:
    # Columns instead of objects: thousands of rows, read for two dicts (ADR-123).
    groups = {
        code: list(groups)
        for code, groups in await session.execute(select(BvlCrop.code, BvlCrop.groups))
    }
    texts = {
        code: text
        for code, text in await session.execute(select(BvlRestriction.code, BvlRestriction.text))
    }
    return FarmContext(await farm_crops(session), groups, texts)


def _with_texts(
    restrictions: Iterable[Mapping[str, Any]], texts: Mapping[str, str]
) -> list[dict[str, Any]]:
    return [{**r, "text": texts.get(r["code"])} for r in restrictions]


def farm_uses(bvl: BvlProduct, ctx: FarmContext) -> list[dict[str, Any]]:
    """The product's uses that cover one of the farm's crops, with restriction texts."""
    result = []
    for use in bvl.uses:
        crops = reference.matched_crops(use, ctx.crops, ctx.groups)
        if crops:
            result.append(
                {
                    **use,
                    "farm_crops": crops,
                    "restrictions": _with_texts(use["restrictions"], ctx.restriction_texts),
                }
            )
    return result


def product_values(bvl: BvlProduct | None, ctx: FarmContext) -> dict[str, Any]:
    """Fields of a BVL product in the farm's list that follow the BVL data."""
    if bvl is None:
        return {"approval_status": ApprovalStatus.unknown}
    return {
        "approval_status": bvl.status,
        "authorized_until": bvl.authorized_until,
        "use_by": bvl.use_by,
        "active_substances": bvl.active_substances,
        "restrictions": _with_texts(bvl.restrictions, ctx.restriction_texts),
        "uses": farm_uses(bvl, ctx),
    }


def apply_values(product: Product, values: Mapping[str, Any]) -> bool:
    changed = False
    for field, value in values.items():
        if getattr(product, field) != value:
            setattr(product, field, value)
            changed = True
    if changed:
        product.bvl_synced_at = datetime.now(UTC)
    return changed


async def refresh_products(session: AsyncSession) -> int:
    """Bring all active BVL products of the farm in line with the reference data."""
    ctx = await farm_context(session)
    updated = 0
    products = await session.scalars(
        select(Product).where(Product.active, Product.source == ProductSource.bvl)
    )
    for product in products:
        assert product.registration_number is not None  # noqa: S101  # BVL products have one
        bvl = await session.get(BvlProduct, product.registration_number)
        if apply_values(product, product_values(bvl, ctx)):
            updated += 1
    await session.flush()
    if updated:
        logger.info("%d Mittel aus den BVL-Daten aktualisiert", updated)
    return updated


async def refresh_for_new_crops(session: AsyncSession, before: set[str]) -> None:
    """After a crop was saved: bring the uses of the farm's products in line at once if
    the farm grows something it did not `before` (`farm_crops`), instead of at night
    (ADR-109). Reads the stored reference data only.

    The crop is already committed; a failure is logged and left to the nightly run.
    """
    try:
        if await farm_crops(session) <= before or await session.get(BvlState, STATE_ID) is None:
            return
        await refresh_products(session)
        await session.commit()
    except Exception:
        logger.exception("Mittel nach neuer Kultur nicht aktualisiert")
        await session.rollback()
