"""Gewann names of plots from the ALKIS WFS of RLP (ADR-084).

The WFS gives every parcel its official Lagebezeichnung (`lagebeztxt`, e.g. "In der
Lautergewanne"). A current plot without a Gewann gets the one of its parcels with the
largest share, the same rule as on import (ADR-052). Plots with a Gewann are never
changed. Only parcels in Rhineland-Palatinate can be looked up.

Licence: © GeoBasis-DE / LVermGeoRP, dl-de/by-2.0.
"""

import logging
import re
import uuid
from collections import Counter
from collections.abc import Iterable
from dataclasses import dataclass
from decimal import Decimal
from xml.sax.saxutils import escape

import httpx
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.cadastre import wfs
from app.models import Plot, PlotParcel

logger = logging.getLogger(__name__)

# Parcels per request; the filter stays well below URL limits.
BATCH = 40
_LABEL = re.compile(r"^(\d+)(?:/(\d+))?$")


@dataclass
class SiteReport:
    filled: int = 0
    failed: bool = False


def parcel_id(district_number: str, flur: int, parcel_number: str) -> str | None:
    """The 20-character Kennzeichen, e.g. 075355000047500004__ or, without a
    denominator, 07535500000184______; None outside the scheme."""
    m = _LABEL.match(parcel_number.strip())
    if not m or not district_number.isdigit() or len(district_number) > 4:
        return None
    head = f"{wfs.RLP}{district_number.zfill(4)}{flur:03d}{int(m[1]):05d}"
    return f"{head}{int(m[2]):04d}__" if m[2] and int(m[2]) else f"{head}______"


def main_site(parcels: Iterable[tuple[str | None, Decimal]]) -> str | None:
    """The name with the largest area."""
    weight: Counter[str] = Counter()
    for name, share in parcels:
        if name:
            weight[name] += int(share)
    return weight.most_common(1)[0][0] if weight else None


async def fetch_sites(http: httpx.AsyncClient, ids: list[str]) -> dict[str, str]:
    """Lagebezeichnung per Kennzeichen, for those the WFS knows."""
    out: dict[str, str] = {}
    for i in range(0, len(ids), BATCH):
        batch = ids[i : i + BATCH]
        terms = "".join(
            "<PropertyIsEqualTo><ValueReference>flstkennz</ValueReference>"
            f"<Literal>{escape(k)}</Literal></PropertyIsEqualTo>"
            for k in batch
        )
        query = f'<Filter xmlns="http://www.opengis.net/fes/2.0"><Or>{terms}</Or></Filter>'
        if len(batch) == 1:
            query = wfs._equals("flstkennz", batch[0])
        for ft in await wfs._get_features(http, query, "flstkennz,lagebeztxt", len(batch)):
            p = ft["properties"]
            if text := (p.get("lagebeztxt") or "").strip():
                out[p["flstkennz"]] = text
    return out


async def fill_field_names(
    session: AsyncSession,
    transport: httpx.AsyncBaseTransport | None = None,
    plot_ids: set[uuid.UUID] | None = None,
) -> SiteReport:
    """Give current plots without a Gewann the one from the WFS; the caller refreshes
    the labels and commits. A failing WFS leaves the plots as they are."""
    report = SiteReport()
    query = select(Plot).where(
        Plot.active, Plot.valid_to.is_(None), (Plot.field_name.is_(None)) | (Plot.field_name == "")
    )
    if plot_ids is not None:
        query = query.where(Plot.id.in_(plot_ids))
    plots = list(await session.scalars(query))
    if not plots:
        return report
    parcels: dict[uuid.UUID, list[tuple[str, Decimal]]] = {p.id: [] for p in plots}
    for pp in await session.scalars(
        select(PlotParcel).where(PlotParcel.plot_id.in_(parcels), PlotParcel.active)
    ):
        key = pp.cadastral_parcel_id or parcel_id(pp.district_number, pp.flur, pp.parcel_number)
        if key and key.startswith(wfs.RLP):
            parcels[pp.plot_id].append((key, pp.share_m2))
    ids = sorted({k for found in parcels.values() for k, _ in found})
    if not ids:
        return report
    try:
        async with wfs.client(transport) as http:
            sites = await fetch_sites(http, ids)
    except (httpx.HTTPError, ValueError, KeyError) as exc:
        logger.warning("Gewannen not loaded: %s", exc)
        report.failed = True
        return report
    for plot in plots:
        if name := main_site((sites.get(k), share) for k, share in parcels[plot.id]):
            plot.field_name = name
            report.filled += 1
    return report
