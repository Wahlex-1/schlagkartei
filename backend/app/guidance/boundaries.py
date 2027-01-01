"""Field boundaries for steering systems, taken from the cadastre (ADR-090).

A plot's own outline is often drawn loosely, so the boundary is the union of its
whole cadastral parcels. Where the plot holds only part of a parcel, the part
(the parcel cut by the plot outline) is used only when asked for explicitly.
"""

import uuid
from dataclasses import dataclass, field
from decimal import Decimal
from typing import Any

from shapely import wkb as shapely_wkb
from shapely.geometry import MultiPolygon, Polygon
from sqlalchemy import and_, case, func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app import geo
from app.models import CadastralParcel, Plot, PlotParcel, User
from app.plots.naming import plot_label


class Problem:
    no_parcels = "no_parcels"
    parcel_not_in_cadastre = "parcel_not_in_cadastre"


@dataclass
class ParcelRef:
    label: str
    district: str
    partial: bool
    in_cadastre: bool


@dataclass
class Boundary:
    plot_id: uuid.UUID
    name: str
    field_name: str | None
    parcels: list[ParcelRef] = field(default_factory=list)
    whole: Polygon | MultiPolygon | None = None
    whole_m2: Decimal = Decimal(0)
    part: Polygon | MultiPolygon | None = None
    part_m2: Decimal = Decimal(0)
    # The plot's own outline, to show plots that have no parcels on the map.
    outline: Any = None

    @property
    def partial(self) -> bool:
        return any(p.partial for p in self.parcels)

    @property
    def problem(self) -> str | None:
        if not self.parcels:
            return Problem.no_parcels
        if not all(p.in_cadastre for p in self.parcels):
            return Problem.parcel_not_in_cadastre
        return None

    def label(self) -> str:
        return ", ".join(f"{p.district} {p.label}" for p in self.parcels)


def _is_partial() -> Any:
    """Same rule as the plot service: the share is smaller than the parcel."""
    return and_(
        PlotParcel.parcel_area_m2.is_not(None),
        PlotParcel.share_m2 < PlotParcel.parcel_area_m2 - 1,
    )


def _shape(wkb: Any) -> Polygon | MultiPolygon | None:
    if wkb is None:
        return None
    shape = shapely_wkb.loads(bytes(wkb))
    if shape.is_empty or not isinstance(shape, Polygon | MultiPolygon):
        return None
    return shape


async def _unions(
    session: AsyncSession, plot_ids: list[uuid.UUID], piece: Any
) -> dict[uuid.UUID, tuple[Any, Decimal]]:
    union = geo.union(piece)
    rows = await session.execute(
        select(PlotParcel.plot_id, func.ST_AsBinary(union), geo.area_m2(union))
        .join(CadastralParcel, CadastralParcel.id == PlotParcel.cadastral_parcel_id)
        .where(PlotParcel.plot_id.in_(plot_ids), PlotParcel.active, piece.is_not(None))
        .group_by(PlotParcel.plot_id)
    )
    return {plot_id: (wkb, area or Decimal(0)) for plot_id, wkb, area in rows}


async def boundaries(
    session: AsyncSession, user: User, plot_ids: list[uuid.UUID] | None = None
) -> list[Boundary]:
    """Boundaries of the current plots, or of the given ones, ordered by the name
    `user` chose to see (ADR-052)."""
    query = select(Plot).where(Plot.active, Plot.valid_to.is_(None))
    if plot_ids is not None:
        query = query.where(Plot.id.in_(plot_ids))
    plots = sorted(await session.scalars(query), key=lambda p: plot_label(p, user).lower())
    ids = [p.id for p in plots]
    result = {
        p.id: Boundary(
            plot_id=p.id, name=plot_label(p, user), field_name=p.field_name, outline=p.geometry
        )
        for p in plots
    }
    if not ids:
        return []

    known = select(CadastralParcel.id).where(CadastralParcel.id == PlotParcel.cadastral_parcel_id)
    parcel_rows = await session.execute(
        select(
            PlotParcel.plot_id,
            PlotParcel.parcel_number,
            PlotParcel.district,
            _is_partial(),
            known.exists(),
        )
        .where(PlotParcel.plot_id.in_(ids), PlotParcel.active)
        .order_by(PlotParcel.district, PlotParcel.parcel_number)
    )
    for plot_id, number, district, partial, in_cadastre in parcel_rows:
        result[plot_id].parcels.append(ParcelRef(number, district, bool(partial), in_cadastre))

    whole = await _unions(session, ids, CadastralParcel.geometry)
    part = await _unions(
        session,
        ids,
        case((_is_partial(), PlotParcel.geometry), else_=CadastralParcel.geometry),
    )
    for plot_id, boundary in result.items():
        if plot_id in whole:
            boundary.whole, boundary.whole_m2 = _shape(whole[plot_id][0]), whole[plot_id][1]
        if plot_id in part:
            boundary.part, boundary.part_m2 = _shape(part[plot_id][0]), part[plot_id][1]
    return list(result.values())
