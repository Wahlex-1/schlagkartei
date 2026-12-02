"""Load missing districts while reading an application (ADR-071).

The FNN and the Weinbaukartei name every parcel with its district number. Districts
the server does not have yet are fetched from the ALKIS WFS of RLP before the proposals
are built, so a new farm does not have to load parcels by hand first.
"""

import logging
from dataclasses import dataclass, field
from typing import Any

import httpx
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.cadastre import wfs
from app.cadastre.importer import import_districts
from app.models import District

logger = logging.getLogger(__name__)

# One district takes a few seconds; more would risk the proxy's time limit.
MAX_DISTRICTS = 15


@dataclass
class FetchReport:
    loaded: list[str] = field(default_factory=list)  # district names
    failed: list[str] = field(default_factory=list)  # district numbers


async def fetch_missing_districts(
    session: AsyncSession,
    numbers: set[str],
    transport: httpx.AsyncBaseTransport | None = None,
) -> FetchReport:
    """Fetch and import the districts among `numbers` that are not stored yet; commits."""
    report = FetchReport()
    known = set(await session.scalars(select(District.number).where(District.number.in_(numbers))))
    missing = sorted(n for n in numbers if n not in known and n.isdigit())
    if not missing:
        return report
    if len(missing) > MAX_DISTRICTS:
        report.failed += missing[MAX_DISTRICTS:]
        missing = missing[:MAX_DISTRICTS]

    features: list[dict[str, Any]] = []
    parcels: dict[str, list[dict[str, Any]]] = {}
    async with wfs.client(transport) as http:
        for number in missing:
            try:
                district = await wfs.find_district(http, number)
                found = await wfs.fetch_parcels(http, district)
            except (ValueError, httpx.HTTPError) as exc:
                logger.warning("district %s not loaded: %s", number, exc)
                report.failed.append(number)
                continue
            if not found:
                report.failed.append(number)
                continue
            parcels[district.number] = found
            features.append(wfs.district_feature(district, found))
            report.loaded.append(district.name)

    if features:
        conn = await session.connection()
        await import_districts(conn, features, lambda d: parcels[d["properties"]["gemarkung_nr"]])
        await session.commit()
    return report
