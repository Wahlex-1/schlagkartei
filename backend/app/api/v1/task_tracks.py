"""Track lines of a task on the work map (ADR-087).

Not part of the sync: the lines are only of use while online and are shown on
the device from its last copy otherwise; nothing waits for them (rule 1).
"""

import uuid
from datetime import UTC, datetime
from itertools import pairwise
from typing import Annotated

from fastapi import APIRouter, Response, status
from pydantic import BaseModel, Field, field_validator

from app.auth.deps import PrincipalDep, SessionDep
from app.errors import ApiError
from app.models import LiveTrack, MachineKind, Task
from app.tasks.service import may_work_on
from app.work.task_tracks import MAX_LIVE_POINTS, new_points, task_closed, task_lines

router = APIRouter(tags=["task-tracks"])


class LivePointIn(BaseModel):
    ts: datetime
    lat: Annotated[float, Field(ge=-90, le=90)]
    lon: Annotated[float, Field(ge=-180, le=180)]


class LiveTrackIn(BaseModel):
    work_type_id: uuid.UUID
    machine_id: uuid.UUID | None = None
    implement_id: uuid.UUID | None = None
    started_at: datetime
    paused: bool = False
    ended: bool = False
    points: Annotated[list[LivePointIn], Field(max_length=2000)]

    @field_validator("points")
    @classmethod
    def _in_order(cls, points: list[LivePointIn]) -> list[LivePointIn]:
        if any(b.ts < a.ts for a, b in pairwise(points)):
            raise ValueError("points_not_in_order")
        return points


class LiveTrackOut(BaseModel):
    points: int


async def _task_for(session: SessionDep, principal: PrincipalDep, task_id: uuid.UUID) -> Task:
    task = await session.get(Task, task_id)
    if task is None or task.erased_at is not None:
        raise ApiError(status.HTTP_404_NOT_FOUND, "task_unknown")
    if not may_work_on(principal.user, task):
        raise ApiError(status.HTTP_403_FORBIDDEN, "task_forbidden")
    return task


@router.put("/tasks/{task_id}/live/{live_id}")
async def put_live_track(
    task_id: uuid.UUID,
    live_id: uuid.UUID,
    body: LiveTrackIn,
    principal: PrincipalDep,
    session: SessionDep,
) -> LiveTrackOut:
    """The device's running GPS work for the task: new points, pause, end."""
    task = await _task_for(session, principal, task_id)
    if await task_closed(session, task):
        raise ApiError(status.HTTP_409_CONFLICT, "task_closed")
    now = datetime.now(UTC)
    row = await session.get(LiveTrack, live_id)
    if row is not None and (row.user_id != principal.user.id or row.task_id != task_id):
        raise ApiError(status.HTTP_403_FORBIDDEN, "forbidden")
    incoming = [
        {"ts": p.ts.astimezone(UTC).isoformat(), "lat": p.lat, "lon": p.lon} for p in body.points
    ]
    if row is None:
        row = LiveTrack(
            id=live_id,
            task_id=task_id,
            user_id=principal.user.id,
            device_id=principal.device.id,
            points=[],
        )
        session.add(row)
    added = new_points(row.points, incoming)
    if len(row.points) + len(added) > MAX_LIVE_POINTS:
        raise ApiError(status.HTTP_422_UNPROCESSABLE_ENTITY, "too_many_points")
    row.work_type_id = body.work_type_id
    row.machine_id = body.machine_id
    row.implement_id = body.implement_id
    row.started_at = body.started_at
    row.paused = body.paused
    row.updated_at = now
    row.ended_at = now if body.ended else None
    # A new list, so SQLAlchemy sees the change of the JSON column.
    row.points = [*row.points, *added]
    await session.commit()
    return LiveTrackOut(points=len(row.points))


@router.delete("/tasks/{task_id}/live/{live_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_live_track(
    task_id: uuid.UUID, live_id: uuid.UUID, principal: PrincipalDep, session: SessionDep
) -> Response:
    """Discarded work: its line goes away for everyone."""
    row = await session.get(LiveTrack, live_id)
    if row is not None:
        if row.user_id != principal.user.id or row.task_id != task_id:
            raise ApiError(status.HTTP_403_FORBIDDEN, "forbidden")
        await session.delete(row)
        await session.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)


class TaskTracksIn(BaseModel):
    """Per line the number of points the device has; only the rest is sent."""

    have: Annotated[dict[str, int], Field(max_length=1000)] = {}


class LineOut(BaseModel):
    key: str
    user_id: uuid.UUID
    name: str
    work_type_id: uuid.UUID
    machine_kind: MachineKind | None
    implement_kind: MachineKind | None
    live: bool
    paused: bool
    started_at: datetime
    # Points the device should keep from its copy; `points` follow them.
    offset: int
    total: int
    last_ts: datetime | None
    points: list[list[float]]


class TaskTracksOut(BaseModel):
    closed: bool
    lines: list[LineOut]


@router.post("/tasks/{task_id}/tracks")
async def task_tracks(
    task_id: uuid.UUID, body: TaskTracksIn, principal: PrincipalDep, session: SessionDep
) -> TaskTracksOut:
    """All track lines of the open task, for everyone who may work on it (ADR-087)."""
    task = await _task_for(session, principal, task_id)
    if await task_closed(session, task):
        return TaskTracksOut(closed=True, lines=[])
    out = []
    for line in await task_lines(session, task_id, datetime.now(UTC)):
        total = len(line.points)
        have = body.have.get(line.key, 0)
        offset = have if 0 <= have <= total else 0
        out.append(
            LineOut(
                key=line.key,
                user_id=line.user_id,
                name=line.name,
                work_type_id=line.work_type_id,
                machine_kind=line.machine_kind,
                implement_kind=line.implement_kind,
                live=line.live,
                paused=line.paused,
                started_at=line.started_at,
                offset=offset,
                total=total,
                last_ts=datetime.fromisoformat(line.points[-1]["ts"]) if line.points else None,
                points=[[round(p["lat"], 6), round(p["lon"], 6)] for p in line.points[offset:]],
            )
        )
    return TaskTracksOut(closed=False, lines=out)
