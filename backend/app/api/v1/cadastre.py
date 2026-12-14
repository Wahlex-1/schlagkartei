"""Districts of the farm in the browser: list and load afresh (ADR-100).

Loading a district by hand used to need `app.cli fetch-cadastre` on the server; the
farm manager now does it under Mehr → Betrieb → Flurstücke.
"""

from datetime import datetime
from typing import Annotated

import httpx
from fastapi import APIRouter, Path, Request, status
from pydantic import BaseModel
from sqlalchemy import func, select

from app.auth.deps import AdminDep, SessionDep
from app.cadastre.auto import refresh_district
from app.errors import ApiError
from app.models import CadastralParcel, District

router = APIRouter(prefix="/admin/cadastre", tags=["cadastre"])


class StoredDistrictOut(BaseModel):
    number: str
    name: str
    county: str
    parcels: int
    imported_at: datetime


class RefreshOut(BaseModel):
    number: str
    name: str
    parcels: int
    removed: int


@router.get("/districts")
async def stored_districts(_: AdminDep, session: SessionDep) -> list[StoredDistrictOut]:
    counts = (
        select(CadastralParcel.district_number, func.count().label("n"))
        .group_by(CadastralParcel.district_number)
        .subquery()
    )
    rows = await session.execute(
        select(District, func.coalesce(counts.c.n, 0))
        .outerjoin(counts, counts.c.district_number == District.number)
        .order_by(District.name, District.number)
    )
    return [
        StoredDistrictOut(
            number=d.number,
            name=d.name,
            county=d.county,
            parcels=n,
            imported_at=d.imported_at,
        )
        for d, n in rows.all()
    ]


@router.post("/districts/{number}")
async def load_district(
    number: Annotated[str, Path(pattern=r"^\d{1,4}$")],
    _: AdminDep,
    session: SessionDep,
    request: Request,
) -> RefreshOut:
    """Fetch the district from the ALKIS WFS of RLP and replace its parcels."""
    try:
        report = await refresh_district(
            session, number.zfill(4), request.app.state.cadastre_transport
        )
    except LookupError as exc:
        raise ApiError(status.HTTP_404_NOT_FOUND, "district_not_found") from exc
    except httpx.HTTPError as exc:
        raise ApiError(status.HTTP_502_BAD_GATEWAY, "cadastre_unreachable") from exc
    return RefreshOut(**report.__dict__)
