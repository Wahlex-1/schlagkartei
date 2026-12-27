"""Spray applications for the web client (docs/SPEC.md §8, ADR-013, ADR-028).

Applications arrive via sync push, also from the web; devices read their local copy.
"""

import uuid
from datetime import UTC, date, datetime
from typing import Annotated

from fastapi import APIRouter, Query, Response, status
from pydantic import BaseModel
from sqlalchemy import select

from app.auth.deps import AdminDep, SessionDep, SettingsDep
from app.errors import ApiError
from app.farm import load_farm
from app.json_sql import as_text, children, json_list, model_object, or_empty
from app.models import SprayApplication, SprayApplicationItem, SprayApplicationPlot, User
from app.spray.export import ExportFormat, ExportOrder, export_rows, to_csv, to_json, to_pdf
from app.spray.service import APPLICATOR_ROLES
from app.tasks.erase import not_erased

router = APIRouter(prefix="/admin", tags=["spray-applications"])


class ApplicationPlotOut(BaseModel):
    id: uuid.UUID
    plot_id: uuid.UUID
    treated_area_m2: float
    crop_eppo_code: str
    crop_purpose: str | None


class ApplicationItemOut(BaseModel):
    id: uuid.UUID
    product_id: uuid.UUID
    dose_per_ha: float
    total_quantity: float
    product_name: str
    registration_number: str | None


class SprayApplicationOut(BaseModel):
    id: uuid.UUID
    plan_id: uuid.UUID | None
    task_id: uuid.UUID | None
    applicator_user_id: uuid.UUID
    machine_id: uuid.UUID | None
    implement_id: uuid.UUID | None
    started_at: datetime
    ended_at: datetime | None
    bbch_stage: str
    plant_height_cm: float | None
    water_l_per_ha: float | None
    target: str | None
    weather_note: str | None
    notes: str | None
    is_reversal: bool
    corrects_id: uuid.UUID | None
    created_by: uuid.UUID
    created_at: datetime
    plots: list[ApplicationPlotOut]
    items: list[ApplicationItemOut]


@router.get("/spray-applications", response_model=list[SprayApplicationOut])
async def list_spray_applications(
    _: AdminDep, session: SessionDep, since: datetime | None = None
) -> Response:
    plots = children(ApplicationPlotOut, SprayApplicationPlot, SprayApplicationPlot.application_id)
    items = children(ApplicationItemOut, SprayApplicationItem, SprayApplicationItem.application_id)
    query = (
        select(
            as_text(
                model_object(
                    SprayApplicationOut,
                    SprayApplication,
                    plots=or_empty(plots.c.rows),
                    items=or_empty(items.c.rows),
                )
            )
        )
        .outerjoin(plots, plots.c.parent_id == SprayApplication.id)
        .outerjoin(items, items.c.parent_id == SprayApplication.id)
        .where(not_erased(SprayApplication))
        .order_by(SprayApplication.started_at.desc(), SprayApplication.id)
    )
    if since is not None:
        query = query.where(SprayApplication.started_at >= since)
    return await json_list(session, query)


MEDIA_TYPES = {
    ExportFormat.csv: "text/csv; charset=utf-8",
    ExportFormat.json: "application/json",
    ExportFormat.pdf: "application/pdf",
}


@router.get("/spray-applications/export")
async def export_spray_applications(
    principal: AdminDep,
    session: SessionDep,
    settings: SettingsDep,
    first_day: Annotated[date, Query(alias="from")],
    last_day: Annotated[date, Query(alias="to")],
    format: ExportFormat = ExportFormat.csv,
    order: ExportOrder = ExportOrder.date,
    plot_ids: Annotated[list[uuid.UUID] | None, Query()] = None,
    application_ids: Annotated[list[uuid.UUID] | None, Query(max_length=1000)] = None,
) -> Response:
    """Plant protection record for a period (Berlin calendar days) and plots (§8)."""
    if last_day < first_day:
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "invalid_period")
    rows = await export_rows(
        session, first_day, last_day, plot_ids, order, principal.user, application_ids
    )
    farm, _version = await load_farm(session, settings.farm_name)
    created = datetime.now(UTC)
    match format:
        case ExportFormat.csv:
            body = to_csv(rows, farm)
        case ExportFormat.json:
            body = to_json(rows, farm, first_day, last_day, created)
        case ExportFormat.pdf:
            body = to_pdf(rows, farm, first_day, last_day, created, order)
    name = f"pflanzenschutz_{first_day.isoformat()}_{last_day.isoformat()}.{format.value}"
    return Response(
        body,
        media_type=MEDIA_TYPES[format],
        headers={"Content-Disposition": f'attachment; filename="{name}"'},
    )


class UserNameOut(BaseModel):
    id: uuid.UUID
    display_name: str


@router.get("/applicators")
async def list_applicators(_: AdminDep, session: SessionDep) -> list[UserNameOut]:
    """People who may be entered as applicator (admin and staff)."""
    users = await session.scalars(
        select(User).where(User.role.in_(APPLICATOR_ROLES)).order_by(User.display_name)
    )
    return [UserNameOut.model_validate(u, from_attributes=True) for u in users]
