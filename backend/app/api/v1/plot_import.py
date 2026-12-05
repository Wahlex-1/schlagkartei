"""Plots from the joint application (FNN) and the Weinbaukartei (ADR-057).

The admin uploads the PDFs, checks the proposals and creates the chosen ones. The PDFs
are only read, never stored.
"""

import base64
import binascii
from datetime import datetime
from zoneinfo import ZoneInfo

from fastapi import APIRouter, Request, status
from pydantic import BaseModel, Field

from app.api.v1.plots import fill_sites
from app.auth.deps import AdminDep, SessionDep
from app.cadastre.auto import FetchReport, fetch_missing_districts
from app.config import Settings
from app.errors import ApiError
from app.plots.importer import proposals as importer
from app.plots.importer.fnn import FnnResult, is_fnn, parse_fnn
from app.plots.importer.pdf import MAX_PDF_BYTES, read_pdf
from app.plots.importer.wip import WipResult, is_wip, parse_wip
from app.plots.naming import refresh_field_labels

router = APIRouter(prefix="/admin/plot-import", tags=["plots"])

_MAX_BASE64 = MAX_PDF_BYTES * 4 // 3 + 4


class PreviewIn(BaseModel):
    # PDFs as base64; at least one of them.
    fnn_pdf: str | None = Field(default=None, max_length=_MAX_BASE64)
    wip_pdf: str | None = Field(default=None, max_length=_MAX_BASE64)


class ApplyIn(BaseModel):
    proposals: list[importer.Proposal] = Field(min_length=1, max_length=2000)


class ApplyOut(BaseModel):
    created: int


def _decode(value: str) -> bytes:
    try:
        return base64.b64decode(value, validate=True)
    except (binascii.Error, ValueError) as e:
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "pdf_unreadable") from e


@router.post("/preview")
async def preview(
    body: PreviewIn, _: AdminDep, session: SessionDep, request: Request
) -> importer.ImportPreview:
    if not body.fnn_pdf and not body.wip_pdf:
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "pdf_missing")
    fnn: FnnResult | None = None
    wip: WipResult | None = None
    if body.fnn_pdf:
        pages = read_pdf(_decode(body.fnn_pdf))
        if not is_fnn(pages):
            raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "not_fnn")
        fnn = parse_fnn(pages)
    if body.wip_pdf:
        pages = read_pdf(_decode(body.wip_pdf))
        if not is_wip(pages):
            raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "not_wip")
        wip = parse_wip(pages)

    report = FetchReport()
    settings: Settings = request.app.state.settings
    if settings.cadastre_auto_fetch:
        numbers = {p.district_number for plot in fnn.plots for p in plot.parcels} if fnn else set()
        numbers |= {p.district_number for p in wip.parcels} if wip else set()
        report = await fetch_missing_districts(
            session, numbers, request.app.state.cadastre_transport
        )
    result = await importer.build_preview(session, fnn, wip)
    result.loaded_districts = report.loaded
    result.failed_districts = report.failed
    return result


@router.post("/apply", status_code=status.HTTP_201_CREATED)
async def apply(body: ApplyIn, _: AdminDep, session: SessionDep, request: Request) -> ApplyOut:
    chosen = [p for p in body.proposals if p.creatable]
    today = datetime.now(ZoneInfo("Europe/Berlin")).date()
    created = await importer.apply(session, chosen, today)
    # The Lage of the FNN is kept; plots without one get the official Gewann (ADR-084).
    await fill_sites(request, session, set(created))
    await refresh_field_labels(session)
    await session.commit()
    return ApplyOut(created=len(created))
