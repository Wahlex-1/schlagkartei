"""Tasks created as already done: record of the task, hours without clock times (ADR-112).

`tasks.needs_record`: the task is done by its plant protection application or its
fertiliser records only. `spray_applications.task_id` links the application to it
(fertiliser records have had theirs since ADR-091). Source 'hours' is work with a
number of hours but no clock times.

Revision ID: 0042
Revises: 0040
Create Date: 2026-12-26
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "0042"
down_revision: str | None = "0040"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None

WORK_TABLES = ("work_sessions", "work_records")


def _source_check(sources: str) -> None:
    for table in WORK_TABLES:
        op.drop_constraint(op.f(f"ck_{table}_source"), table, type_="check")
        op.create_check_constraint(op.f(f"ck_{table}_source"), table, f"source IN ({sources})")


def upgrade() -> None:
    _source_check("'manual', 'live', 'gps', 'check', 'hours'")
    op.add_column(
        "tasks",
        sa.Column("needs_record", sa.Boolean(), server_default=sa.text("false"), nullable=False),
    )
    op.add_column("spray_applications", sa.Column("task_id", sa.Uuid(), nullable=True))
    op.create_foreign_key(
        op.f("fk_spray_applications_task_id_tasks"),
        "spray_applications",
        "tasks",
        ["task_id"],
        ["id"],
    )
    op.create_index(op.f("ix_spray_applications_task_id"), "spray_applications", ["task_id"])


def downgrade() -> None:
    op.drop_index(op.f("ix_spray_applications_task_id"), table_name="spray_applications")
    op.drop_constraint(
        op.f("fk_spray_applications_task_id_tasks"), "spray_applications", type_="foreignkey"
    )
    op.drop_column("spray_applications", "task_id")
    op.drop_column("tasks", "needs_record")
    op.execute("DELETE FROM work_records WHERE source = 'hours'")
    op.execute("DELETE FROM work_sessions WHERE source = 'hours'")
    _source_check("'manual', 'live', 'gps', 'check'")
