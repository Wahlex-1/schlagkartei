"""Tasks: planned by `admin` online, read by everyone (docs/SPEC.md §2, §4, ADR-032).

Devices get tasks and task events by pull; the web client reads them here.
"""

import uuid
from datetime import date, datetime
from typing import Any

from fastapi import APIRouter, Response, status
from pydantic import BaseModel, Field
from sqlalchemy import Select, func, select

from app.auth.deps import AdminDep, PrincipalDep, SessionDep
from app.errors import ApiError
from app.json_sql import as_text, json_list, model_object
from app.models import Plot, Task, TaskEvent, TaskEventKind, TaskPriority, User, WorkType
from app.tasks.done import DoneTaskIn, UniqueIds, create_done_task
from app.tasks.service import assigned_tasks

router = APIRouter(tags=["tasks"])


class TaskIn(BaseModel):
    title: str | None = Field(default=None, max_length=200)
    work_type_id: uuid.UUID
    plot_ids: UniqueIds = Field(min_length=1, max_length=1000)
    due_date: date | None = None
    priority: TaskPriority = TaskPriority.normal
    assigned_user_ids: UniqueIds = Field(default_factory=list, max_length=100)
    notes: str | None = Field(default=None, max_length=5000)


class TaskUpdate(TaskIn):
    # Optimistic locking: the version the admin edited (CLAUDE.md rule 4).
    version: int


class TaskPatch(BaseModel):
    version: int
    active: bool


class TaskOut(BaseModel):
    id: uuid.UUID
    title: str | None
    work_type_id: uuid.UUID
    plot_ids: list[uuid.UUID]
    due_date: date | None
    priority: TaskPriority
    assigned_user_ids: list[uuid.UUID]
    notes: str | None
    spray_plan_id: uuid.UUID | None
    fertiliser_plan_id: uuid.UUID | None
    needs_record: bool
    active: bool
    version: int
    created_at: datetime
    updated_at: datetime


class TaskEventOut(BaseModel):
    id: uuid.UUID
    task_id: uuid.UUID
    kind: TaskEventKind
    plot_id: uuid.UUID | None
    ts: datetime
    text: str | None
    is_reversal: bool
    corrects_id: uuid.UUID | None
    created_by: uuid.UUID
    created_at: datetime


async def _count(session: SessionDep, model: type[Plot] | type[User], ids: list[uuid.UUID]) -> int:
    return int(await session.scalar(select(func.count()).where(model.id.in_(ids))) or 0)


async def _check_refs(session: SessionDep, body: TaskIn | DoneTaskIn) -> None:
    if await session.get(WorkType, body.work_type_id) is None:
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "work_type_not_found")
    if await _count(session, Plot, body.plot_ids) != len(body.plot_ids):
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "plot_not_found")
    if await _count(session, User, body.assigned_user_ids) != len(body.assigned_user_ids):
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "user_not_found")


def _set_fields(task: Task, body: TaskIn) -> None:
    """Only changed fields, so an unchanged save keeps the version."""
    title = (body.title or "").strip() or None
    values = {
        "title": title,
        "work_type_id": body.work_type_id,
        "plot_ids": body.plot_ids,
        "due_date": body.due_date,
        "priority": body.priority,
        "assigned_user_ids": body.assigned_user_ids,
        "notes": (body.notes or "").strip() or None,
    }
    for name, value in values.items():
        if getattr(task, name) != value:
            setattr(task, name, value)


async def _get_task(session: SessionDep, task_id: uuid.UUID, version: int) -> Task:
    task = await session.get(Task, task_id)
    if task is None:
        raise ApiError(status.HTTP_404_NOT_FOUND, "task_not_found")
    if task.version != version:
        raise ApiError(status.HTTP_409_CONFLICT, "version_conflict")
    return task


async def _commit(session: SessionDep, task: Task) -> TaskOut:
    await session.commit()
    await session.refresh(task)
    return TaskOut.model_validate(task, from_attributes=True)


def _task_rows() -> Select[Any]:
    return select(as_text(model_object(TaskOut, Task))).order_by(
        Task.due_date.nulls_last(), Task.created_at
    )


@router.get("/tasks", response_model=list[TaskOut])
async def list_tasks(principal: PrincipalDep, session: SessionDep) -> Response:
    """Active tasks the signed-in person works on (§2), by due date."""
    query = _task_rows().where(Task.active)
    condition = assigned_tasks(principal)
    if condition is not None:
        query = query.where(condition)
    return await json_list(session, query)


@router.get("/tasks/events", response_model=list[TaskEventOut])
async def list_task_events(principal: PrincipalDep, session: SessionDep) -> Response:
    query = select(as_text(model_object(TaskEventOut, TaskEvent))).order_by(TaskEvent.ts)
    condition = assigned_tasks(principal)
    if condition is not None:
        query = query.where(TaskEvent.task_id.in_(select(Task.id).where(condition)))
    return await json_list(session, query)


@router.get("/admin/tasks", response_model=list[TaskOut])
async def list_all_tasks(_: AdminDep, session: SessionDep) -> Response:
    return await json_list(session, _task_rows())


@router.post("/admin/tasks", status_code=status.HTTP_201_CREATED)
async def create_task(body: TaskIn, _: AdminDep, session: SessionDep) -> TaskOut:
    await _check_refs(session, body)
    task = Task()
    _set_fields(task, body)
    session.add(task)
    return await _commit(session, task)


@router.post("/admin/tasks/done", status_code=status.HTTP_201_CREATED)
async def create_task_as_done(
    body: DoneTaskIn, principal: AdminDep, session: SessionDep, response: Response
) -> TaskOut:
    """A task with the work, application or fertiliser records that make it done, all or
    nothing; 200 when the same request came before (ADR-112)."""
    await _check_refs(session, body)
    task, is_new = await create_done_task(session, principal, body)
    if not is_new:
        response.status_code = status.HTTP_200_OK
    return TaskOut.model_validate(task, from_attributes=True)


@router.put("/admin/tasks/{task_id}")
async def update_task(
    task_id: uuid.UUID, body: TaskUpdate, _: AdminDep, session: SessionDep
) -> TaskOut:
    task = await _get_task(session, task_id, body.version)
    await _check_refs(session, body)
    # Work type, plots and date of a spray plan's task follow the plan (ADR-032).
    changes_plan = (
        body.work_type_id != task.work_type_id
        or sorted(body.plot_ids) != sorted(task.plot_ids)
        or body.due_date != task.due_date
    )
    if task.spray_plan_id is not None and changes_plan:
        raise ApiError(status.HTTP_409_CONFLICT, "task_follows_spray_plan")
    # The same for a fertiliser plan's task (ADR-091).
    if task.fertiliser_plan_id is not None and changes_plan:
        raise ApiError(status.HTTP_409_CONFLICT, "task_follows_fertiliser_plan")
    # Its record belongs to this kind of work (ADR-112).
    if task.needs_record and body.work_type_id != task.work_type_id:
        raise ApiError(status.HTTP_409_CONFLICT, "task_has_record")
    _set_fields(task, body)
    return await _commit(session, task)


@router.patch("/admin/tasks/{task_id}")
async def patch_task(
    task_id: uuid.UUID, body: TaskPatch, _: AdminDep, session: SessionDep
) -> TaskOut:
    task = await _get_task(session, task_id, body.version)
    if task.spray_plan_id is not None:
        raise ApiError(status.HTTP_409_CONFLICT, "task_follows_spray_plan")
    if task.fertiliser_plan_id is not None:
        raise ApiError(status.HTTP_409_CONFLICT, "task_follows_fertiliser_plan")
    task.active = body.active
    return await _commit(session, task)
