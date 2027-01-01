"""Field boundaries for steering systems, for `admin`, online (ADR-090)."""

import uuid
from datetime import UTC, datetime
from typing import Annotated, Any

from fastapi import APIRouter, Query, Response, status
from pydantic import BaseModel
from shapely.geometry import mapping

from app import geo
from app.auth.deps import AdminDep, SessionDep, SettingsDep
from app.errors import ApiError
from app.farm import load_farm
from app.guidance.boundaries import Boundary, boundaries
from app.guidance.formats import Field, GuidanceFormat, build_zip

router = APIRouter(prefix="/admin/guidance", tags=["guidance"])


class ParcelOut(BaseModel):
    label: str
    district: str
    partial: bool
    in_cadastre: bool


class BoundaryOut(BaseModel):
    plot_id: uuid.UUID
    name: str
    field_name: str | None
    parcels: list[ParcelOut]
    # null when the plot can be exported
    problem: str | None
    partial: bool
    area_m2: float
    part_area_m2: float
    geometry: dict[str, Any] | None
    part_geometry: dict[str, Any] | None
    # The drawn outline, only where there is no boundary from the cadastre.
    outline: dict[str, Any] | None


def _geojson(shape: Any) -> dict[str, Any] | None:
    return None if shape is None else dict(mapping(shape))


@router.get("/plots")
async def list_boundaries(principal: AdminDep, session: SessionDep) -> list[BoundaryOut]:
    """Every current plot with the boundary from its cadastral parcels."""
    return [
        BoundaryOut(
            plot_id=b.plot_id,
            name=b.name,
            field_name=b.field_name,
            parcels=[ParcelOut(**vars(p)) for p in b.parcels],
            problem=b.problem,
            partial=b.partial,
            area_m2=float(b.whole_m2),
            part_area_m2=float(b.part_m2),
            geometry=_geojson(b.whole),
            part_geometry=_geojson(b.part) if b.partial else None,
            outline=geo.geojson_of(b.outline) if b.whole is None else None,
        )
        for b in await boundaries(session, principal.user)
    ]


def _field(b: Boundary, part: bool) -> Field:
    use_part = part and b.partial and b.part is not None
    geometry = b.part if use_part else b.whole
    assert geometry is not None  # noqa: S101 - checked by the caller
    return Field(
        name=b.name,
        field_name=b.field_name,
        parcels=b.label(),
        area_m2=b.part_m2 if use_part else b.whole_m2,
        geometry=geometry,
        plot_id=b.plot_id,
    )


@router.get("/export")
async def export_boundaries(
    principal: AdminDep,
    session: SessionDep,
    settings: SettingsDep,
    plot_ids: Annotated[list[uuid.UUID], Query(min_length=1, max_length=1000)],
    format: GuidanceFormat = GuidanceFormat.isoxml,
    part_plot_ids: Annotated[list[uuid.UUID] | None, Query(max_length=1000)] = None,
) -> Response:
    """ZIP for a USB stick. Plots without cadastral parcels stop the export: the
    message names them. Partly held parcels go out whole unless the plot is in
    `part_plot_ids`."""
    found = await boundaries(session, principal.user, plot_ids)
    if len(found) != len(set(plot_ids)):
        raise ApiError(status.HTTP_404_NOT_FOUND, "plot_not_found")
    blocked = [b for b in found if b.problem is not None or b.whole is None]
    if blocked:
        raise ApiError(
            status.HTTP_422_UNPROCESSABLE_CONTENT,
            "guidance_no_parcels",
            ", ".join(b.name for b in blocked),
        )
    part = set(part_plot_ids or [])
    farm, _version = await load_farm(session, settings.farm_name)
    body = build_zip(format, [_field(b, b.plot_id in part) for b in found], farm.name)
    day = datetime.now(UTC).date().isoformat()
    name = f"lenksystem_{format.value}_{day}.zip"
    return Response(
        body,
        media_type="application/zip",
        headers={"Content-Disposition": f'attachment; filename="{name}"'},
    )
