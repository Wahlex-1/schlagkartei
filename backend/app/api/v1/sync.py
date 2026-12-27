"""Sync endpoints (docs/SPEC.md §5)."""

import json
import uuid
from typing import Annotated, Any

from fastapi import APIRouter, Query, Response
from pydantic import BaseModel, Field

from app.auth.deps import PrincipalDep, SessionDep
from app.json_sql import json_array, json_response
from app.sync import service
from app.sync.service import PushStatus

router = APIRouter(prefix="/sync", tags=["sync"])

MAX_PUSH_BATCH = 500
# Apps ask without a limit. Each page is a round trip, on the phone network easily
# 100 ms, so a first sync gets large ones (ADR-123).
MAX_PULL_PAGE = 2000


class ChangeIn(BaseModel):
    table: str = Field(max_length=64)
    id: uuid.UUID
    payload: dict[str, Any]


class PushRequest(BaseModel):
    changes: list[ChangeIn] = Field(max_length=MAX_PUSH_BATCH)


class PushResultOut(BaseModel):
    id: uuid.UUID
    status: PushStatus
    reason: str | None = None


class PushResponse(BaseModel):
    results: list[PushResultOut]


@router.post("/push")
async def push(body: PushRequest, principal: PrincipalDep, session: SessionDep) -> PushResponse:
    results = await service.push(
        session,
        principal,
        [service.PushChange(c.table, c.id, c.payload) for c in body.changes],
    )
    return PushResponse(
        results=[PushResultOut(id=r.id, status=r.status, reason=r.reason) for r in results]
    )


class ChangeOut(BaseModel):
    table: str
    id: uuid.UUID
    server_seq: int
    data: dict[str, Any]


# What this server understands beyond the first sync protocol, so apps only offer
# fields an older server would not reject (ADR-076).
# "material_costs": fertiliser records book the stock, density, fixed prices (ADR-110).
# "spray_plan_crops": spray plans keep crop, growth stage and authorised use (ADR-111).
# "done_tasks": tasks created as already done, `task_id` of an application (ADR-112).
# "crop_purpose": intended use of a crop, also with an application (ADR-113).
# "spray_machines": machine and implement of an application (ADR-120).
# "task_materials": tasks carry products, treatment and draft state; plans are read only
# (ADR-124).
# "staff_tasks": `staff` creates tasks by push, `admin` may erase them for a week (ADR-126).
FEATURES = [
    "plant_height",
    "material_costs",
    "spray_plan_crops",
    "done_tasks",
    "crop_purpose",
    "spray_machines",
    "task_materials",
    "staff_tasks",
]


class PullResponse(BaseModel):
    changes: list[ChangeOut]
    cursor: int
    has_more: bool
    features: list[str] = FEATURES


@router.get("/pull", response_model=PullResponse)
async def pull(
    principal: PrincipalDep,
    session: SessionDep,
    cursor: Annotated[int, Query(ge=0)] = 0,
    limit: Annotated[int, Query(ge=1, le=MAX_PULL_PAGE)] = MAX_PULL_PAGE,
) -> Response:
    page = await service.pull(session, principal, cursor, limit)
    return json_response(
        f'{{"changes":{json_array(page.changes)},"cursor":{page.cursor},'
        f'"has_more":{json.dumps(page.has_more)},"features":{json.dumps(FEATURES)}}}'
    )
