"""Tasks and task events (docs/SPEC.md §4, ADR-032).

Tasks are planning data with master data character: `admin` edits them online,
devices get them by pull (rule 4). Task events are movement data (rule 2); the
status of a task is derived from them and the recorded work, never stored.
"""

import uuid
from datetime import date, datetime
from enum import StrEnum
from typing import Any

from sqlalchemy import ARRAY, Date, ForeignKey, String, Text, Uuid, text
from sqlalchemy.dialects.postgresql import JSONB
from sqlalchemy.orm import Mapped, mapped_column

from app.models.base import Base, MasterDataMixin, MovementMixin, str_enum


class TaskPriority(StrEnum):
    low = "low"
    normal = "normal"
    high = "high"


class Task(MasterDataMixin, Base):
    __tablename__ = "tasks"

    # Null shows the work type's name, e.g. for a task converted from a plan.
    title: Mapped[str | None] = mapped_column(String(200))
    work_type_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("work_types.id"), index=True)
    # Plot periods (plots.id) to be worked.
    plot_ids: Mapped[list[uuid.UUID]] = mapped_column(ARRAY(Uuid))
    due_date: Mapped[date | None] = mapped_column(Date, index=True)
    priority: Mapped[TaskPriority] = mapped_column(
        str_enum(TaskPriority, "priority"), server_default=text("'normal'")
    )
    # Empty: nobody in particular; admin and staff see every task anyway.
    assigned_user_ids: Mapped[list[uuid.UUID]] = mapped_column(
        ARRAY(Uuid), server_default=text("'{}'")
    )
    notes: Mapped[str | None] = mapped_column(Text)
    # What is used, in the order entered (ADR-124): "product_id", "amount_per_ha",
    # "use_ids" and the copies "product_name" and "unit", see app/tasks/materials.py.
    materials: Mapped[list[dict[str, Any]]] = mapped_column(
        JSONB, default=list, server_default=text("'[]'::jsonb")
    )
    # Plant protection only: "treated_share_pct", "water_l_per_ha", "tank_volume_l",
    # "bbch_stage" (expected) and "plot_crops" (ADR-124).
    treatment: Mapped[dict[str, Any] | None] = mapped_column(JSONB(none_as_null=True))
    # False is a draft only `admin` sees; devices get it too and hide it (ADR-124).
    released: Mapped[bool] = mapped_column(server_default=text("true"))
    # Plans were replaced by the task's own products (ADR-124); the links stay, so
    # records made for a plan still find their task.
    spray_plan_id: Mapped[uuid.UUID | None] = mapped_column(
        ForeignKey("spray_plans.id"), unique=True
    )
    fertiliser_plan_id: Mapped[uuid.UUID | None] = mapped_column(
        ForeignKey("fertiliser_plans.id"), unique=True
    )
    # Created as done with its application or fertiliser records: only valid ones make
    # its plots done, neither work nor a tick by hand (ADR-112).
    needs_record: Mapped[bool] = mapped_column(server_default=text("false"))
    # Null for tasks from before ADR-126.
    created_by: Mapped[uuid.UUID | None] = mapped_column(ForeignKey("users.id"))
    # Only for tasks created by `staff`: until then `admin` may erase the task with all
    # that was booked for it, afterwards it stays (ADR-126).
    provisional_until: Mapped[datetime | None]
    # Erased: an empty shell that tells the devices to drop it (ADR-126).
    erased_at: Mapped[datetime | None]


class TaskEventKind(StrEnum):
    started = "started"
    plot_done = "plot_done"
    done = "done"
    comment = "comment"
    cancelled = "cancelled"


class TaskEvent(MovementMixin, Base):
    __tablename__ = "task_events"

    task_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("tasks.id"), index=True)
    kind: Mapped[TaskEventKind] = mapped_column(str_enum(TaskEventKind, "kind"))
    plot_id: Mapped[uuid.UUID | None] = mapped_column(ForeignKey("plots.id"))
    ts: Mapped[datetime]
    text: Mapped[str | None] = mapped_column(Text)
