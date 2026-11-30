"""Creating and changing plots from cadastral parcels (docs/SPEC.md §4, ADR-021)."""

import re
import uuid
from dataclasses import dataclass
from datetime import date, timedelta
from decimal import Decimal
from typing import Any

from fastapi import status
from geoalchemy2 import WKTElement
from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app import geo
from app.errors import ApiError
from app.ids import uuid7
from app.models import CadastralParcel, District, Plot, PlotGroup, PlotKind, PlotParcel
from app.models.plots import VINE_EPPO_CODE

_SPACES = re.compile(r"\s+")


def normalise_parcel_number(number: str) -> str:
    """'5400/0' and ' 5400 ' -> '5400', '2323 / 2' -> '2323/2'."""
    number = _SPACES.sub("", number)
    return number.removesuffix("/0")


@dataclass
class ParcelInput:
    district_number: str
    parcel_number: str
    cadastral_parcel_id: str | None = None
    flur: int | None = None
    district: str | None = None
    share_m2: Decimal | None = None
    site_name: str | None = None
    site_number: str | None = None
    owned: bool | None = None
    cooperative_delivery: bool | None = None

    @classmethod
    def kept(cls, p: PlotParcel) -> "ParcelInput":
        """A current parcel unchanged, e.g. for a successor or a new parcel set."""
        return cls(
            district_number=p.district_number,
            parcel_number=p.parcel_number,
            cadastral_parcel_id=p.cadastral_parcel_id,
            flur=p.flur,
            district=p.district,
            share_m2=p.share_m2,
            site_name=p.site_name,
            site_number=p.site_number,
            owned=p.owned,
            cooperative_delivery=p.cooperative_delivery,
        )


async def find_parcels(
    session: AsyncSession, district_number: str, numbers: list[str]
) -> tuple[list[CadastralParcel], list[str]]:
    """Parcels of a district by number; returns the found ones and the missing numbers."""
    wanted = {normalise_parcel_number(n) for n in numbers if n.strip()}
    found = list(
        await session.scalars(
            select(CadastralParcel)
            .where(
                CadastralParcel.district_number == district_number,
                CadastralParcel.label.in_(wanted),
            )
            .order_by(CadastralParcel.numerator, CadastralParcel.denominator)
        )
    )
    missing = sorted(wanted - {p.label for p in found})
    return found, missing


async def _resolve(session: AsyncSession, item: ParcelInput) -> PlotParcel:
    parcel: CadastralParcel | None = None
    if item.cadastral_parcel_id is not None:
        parcel = await session.get(CadastralParcel, item.cadastral_parcel_id)
        if parcel is None:
            raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "parcel_not_found")
    else:
        candidates, _ = await find_parcels(session, item.district_number, [item.parcel_number])
        if item.flur is not None:
            candidates = [c for c in candidates if c.flur == item.flur]
        if len(candidates) > 1:
            raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "parcel_ambiguous")
        parcel = candidates[0] if candidates else None

    district_number = parcel.district_number if parcel else item.district_number
    district = await session.get(District, district_number)
    district_name = district.name if district else item.district
    if district_name is None:
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "district_not_found")
    share = (
        item.share_m2
        if item.share_m2 is not None
        else (parcel.area_m2_official if parcel else None)
    )
    if share is None:
        # A parcel outside the imported cadastre needs its share entered by hand.
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "share_required")

    return PlotParcel(
        cadastral_parcel_id=parcel.id if parcel else None,
        district_number=district_number,
        district=district_name,
        flur=parcel.flur if parcel else (item.flur or 0),
        parcel_number=parcel.label if parcel else normalise_parcel_number(item.parcel_number),
        parcel_area_m2=parcel.area_m2_official if parcel else None,
        share_m2=share,
        site_name=item.site_name,
        site_number=item.site_number,
        owned=item.owned,
        cooperative_delivery=item.cooperative_delivery,
    )


def _is_partial(parcel: PlotParcel) -> bool:
    return parcel.parcel_area_m2 is not None and parcel.share_m2 < parcel.parcel_area_m2 - 1


async def _parcel_union(session: AsyncSession, ids: list[str]) -> WKTElement | None:
    if not ids:
        return None
    geometry, _ = await geo.measure(
        session,
        select(geo.union(CadastralParcel.geometry))
        .where(CadastralParcel.id.in_(ids))
        .scalar_subquery(),
    )
    return geometry


async def _apply_geometry(
    session: AsyncSession, plot: Plot, parcels: list[PlotParcel], geometry: Any
) -> None:
    """Set plot geometry, area and the per-parcel intersections.

    Autoflush is off so the plot is written once, with a single version increment.
    """
    with session.no_autoflush:
        await _measure_into(session, plot, parcels, geometry)


async def _measure_into(
    session: AsyncSession, plot: Plot, parcels: list[PlotParcel], geometry: Any
) -> None:
    normalised, area = await geo.measure(session, geometry)
    if normalised is None:
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "geometry_empty")
    plot.geometry = normalised  # type: ignore[assignment]
    plot.area_m2_calc = area
    plot.area_m2_official = sum((p.share_m2 for p in parcels), Decimal(0)) if parcels else None
    for parcel in parcels:
        if parcel.cadastral_parcel_id is None:
            parcel.geometry = None
            continue
        part, _ = await geo.measure(
            session,
            select(
                geo.intersection(func.ST_GeomFromEWKT(normalised.data), CadastralParcel.geometry)
            )
            .where(CadastralParcel.id == parcel.cadastral_parcel_id)
            .scalar_subquery(),
        )
        parcel.geometry = part  # type: ignore[assignment]


def _current_geometry(plot: Plot) -> Any:
    geojson = geo.geojson_of(plot.geometry)
    if geojson is None:
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "geometry_required")
    return geo.from_geojson(geojson)


async def active_parcels(session: AsyncSession, plot_id: uuid.UUID) -> list[PlotParcel]:
    return list(
        await session.scalars(
            select(PlotParcel)
            .where(PlotParcel.plot_id == plot_id, PlotParcel.active)
            .order_by(PlotParcel.district, PlotParcel.parcel_number)
        )
    )


async def create_plot(
    session: AsyncSession,
    plot: Plot,
    parcel_inputs: list[ParcelInput],
    geojson: dict[str, Any] | None,
) -> Plot:
    """Add a plot. Without a drawn geometry it covers its parcels as a whole."""
    if plot.kind == PlotKind.vineyard and plot.crop_eppo_code is None:
        plot.crop_eppo_code = VINE_EPPO_CODE
    parcels = [await _resolve(session, item) for item in parcel_inputs]
    if geojson is not None:
        geometry: Any = geo.from_geojson(geojson)
    else:
        union = await _parcel_union(
            session, [p.cadastral_parcel_id for p in parcels if p.cadastral_parcel_id]
        )
        if union is None:
            raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "geometry_required")
        geometry = func.ST_GeomFromEWKT(union.data)
        # Only a share of a parcel belongs to the plot, but we do not know which part.
        plot.geometry_needs_review = plot.geometry_needs_review or any(map(_is_partial, parcels))
    await _apply_geometry(session, plot, parcels, geometry)
    plot.id = plot.id or uuid7()
    session.add(plot)
    for parcel in parcels:
        parcel.plot_id = plot.id
        session.add(parcel)
    await session.flush()
    return plot


async def change_geometry(
    session: AsyncSession, plot: Plot, geojson: dict[str, Any] | None
) -> None:
    """Correct the geometry of the current period (e.g. redraw a partial parcel).

    None resets it to the union of the cadastral parcels.
    """
    parcels = await active_parcels(session, plot.id)
    if geojson is None:
        union = await _parcel_union(
            session, [p.cadastral_parcel_id for p in parcels if p.cadastral_parcel_id]
        )
        if union is None:
            raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "geometry_required")
        await _apply_geometry(session, plot, parcels, func.ST_GeomFromEWKT(union.data))
        plot.geometry_needs_review = any(map(_is_partial, parcels))
    else:
        await _apply_geometry(session, plot, parcels, geo.from_geojson(geojson))
        plot.geometry_needs_review = False


async def replace_parcels(
    session: AsyncSession, plot: Plot, parcel_inputs: list[ParcelInput]
) -> None:
    """Set the parcel list; removed rows are deactivated so clients drop them on pull."""
    old = {p.cadastral_parcel_id or p.id: p for p in await active_parcels(session, plot.id)}
    new = [await _resolve(session, item) for item in parcel_inputs]
    kept: list[PlotParcel] = []
    for parcel in new:
        existing = old.pop(parcel.cadastral_parcel_id, None) if parcel.cadastral_parcel_id else None
        if existing is None:
            parcel.plot_id = plot.id
            session.add(parcel)
            kept.append(parcel)
            continue
        for field in (
            "share_m2",
            "site_name",
            "site_number",
            "owned",
            "cooperative_delivery",
            "parcel_area_m2",
        ):
            setattr(existing, field, getattr(parcel, field))
        kept.append(existing)
    for removed in old.values():
        removed.active = False
    await session.flush()
    await _apply_geometry(session, plot, kept, _current_geometry(plot))


async def start_successor(
    session: AsyncSession, plot: Plot, successor: Plot, valid_from: date, geojson: Any
) -> Plot:
    """Close `plot` the day before `valid_from` and start a new period (ADR-021)."""
    if plot.valid_to is not None:
        raise ApiError(status.HTTP_409_CONFLICT, "plot_closed")
    if valid_from <= plot.valid_from:
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "valid_from_before_predecessor")
    plot.valid_to = valid_from - timedelta(days=1)
    successor.predecessor_id = plot.id
    successor.valid_from = valid_from
    parcels = [ParcelInput.kept(p) for p in await active_parcels(session, plot.id)]
    if geojson is None:
        geojson = geo.geojson_of(plot.geometry)
        successor.geometry_needs_review = plot.geometry_needs_review
    created = await create_plot(session, successor, parcels, geojson)
    # The new period stays in the groups of the old one (ADR-027).
    for group in await session.scalars(
        select(PlotGroup).where(PlotGroup.plot_ids.contains([plot.id]))
    ):
        group.plot_ids = [*group.plot_ids, created.id]
    return created
