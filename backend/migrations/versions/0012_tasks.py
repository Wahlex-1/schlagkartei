"""tasks and task events, task link and live source on work

Revision ID: 0012
Revises: 0011
Create Date: 2026-11-01
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

from app.ids import uuid7

revision: str = "0012"
down_revision: str | None = "0011"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None

WORK_TABLES = ("work_sessions", "work_records")


def _synced_columns() -> list[sa.Column[object]]:
    return [
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.Column(
            "server_seq",
            sa.BigInteger(),
            server_default=sa.text("nextval('server_seq')"),
            nullable=False,
        ),
    ]


def _master_columns() -> list[sa.Column[object]]:
    return [
        sa.Column(
            "updated_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.Column("version", sa.Integer(), server_default=sa.text("1"), nullable=False),
        sa.Column("active", sa.Boolean(), server_default=sa.text("true"), nullable=False),
    ]


def _source_check(sources: str) -> None:
    for table in WORK_TABLES:
        # op.f() keeps the full name; a bare name gets the naming convention applied.
        op.drop_constraint(op.f(f"ck_{table}_source"), table, type_="check")
        op.create_check_constraint(op.f(f"ck_{table}_source"), table, f"source IN ({sources})")


def upgrade() -> None:
    op.create_table(
        "tasks",
        sa.Column("title", sa.String(length=200), nullable=True),
        sa.Column("work_type_id", sa.Uuid(), nullable=False),
        sa.Column("plot_ids", sa.ARRAY(sa.Uuid()), nullable=False),
        sa.Column("due_date", sa.Date(), nullable=True),
        sa.Column(
            "priority",
            sa.Enum(
                "low", "normal", "high", name="priority", native_enum=False, create_constraint=True
            ),
            server_default=sa.text("'normal'"),
            nullable=False,
        ),
        sa.Column(
            "assigned_user_ids",
            sa.ARRAY(sa.Uuid()),
            server_default=sa.text("'{}'"),
            nullable=False,
        ),
        sa.Column("notes", sa.Text(), nullable=True),
        sa.Column("spray_plan_id", sa.Uuid(), nullable=True),
        *_master_columns(),
        *_synced_columns(),
        sa.ForeignKeyConstraint(
            ["work_type_id"], ["work_types.id"], name=op.f("fk_tasks_work_type_id_work_types")
        ),
        sa.ForeignKeyConstraint(
            ["spray_plan_id"], ["spray_plans.id"], name=op.f("fk_tasks_spray_plan_id_spray_plans")
        ),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_tasks")),
        sa.UniqueConstraint("server_seq", name=op.f("uq_tasks_server_seq")),
        sa.UniqueConstraint("spray_plan_id", name=op.f("uq_tasks_spray_plan_id")),
    )
    op.create_index(op.f("ix_tasks_work_type_id"), "tasks", ["work_type_id"])
    op.create_index(op.f("ix_tasks_due_date"), "tasks", ["due_date"])
    op.create_table(
        "task_events",
        sa.Column("task_id", sa.Uuid(), nullable=False),
        sa.Column(
            "kind",
            sa.Enum(
                "started",
                "plot_done",
                "done",
                "comment",
                "cancelled",
                name="kind",
                native_enum=False,
                create_constraint=True,
            ),
            nullable=False,
        ),
        sa.Column("plot_id", sa.Uuid(), nullable=True),
        sa.Column("ts", sa.DateTime(timezone=True), nullable=False),
        sa.Column("text", sa.Text(), nullable=True),
        sa.Column("is_reversal", sa.Boolean(), server_default=sa.text("false"), nullable=False),
        sa.Column("created_by", sa.Uuid(), nullable=False),
        sa.Column("device_id", sa.Uuid(), nullable=True),
        sa.Column("corrects_id", sa.Uuid(), nullable=True),
        *_synced_columns(),
        sa.ForeignKeyConstraint(
            ["task_id"], ["tasks.id"], name=op.f("fk_task_events_task_id_tasks")
        ),
        sa.ForeignKeyConstraint(
            ["plot_id"], ["plots.id"], name=op.f("fk_task_events_plot_id_plots")
        ),
        sa.ForeignKeyConstraint(
            ["created_by"], ["users.id"], name=op.f("fk_task_events_created_by_users")
        ),
        sa.ForeignKeyConstraint(
            ["device_id"], ["devices.id"], name=op.f("fk_task_events_device_id_devices")
        ),
        sa.ForeignKeyConstraint(
            ["corrects_id"],
            ["task_events.id"],
            name=op.f("fk_task_events_corrects_id_task_events"),
        ),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_task_events")),
        sa.UniqueConstraint("server_seq", name=op.f("uq_task_events_server_seq")),
    )
    op.create_index(op.f("ix_task_events_task_id"), "task_events", ["task_id"])
    op.execute(
        "CREATE TRIGGER task_events_append_only BEFORE UPDATE OR DELETE ON task_events "
        "FOR EACH ROW EXECUTE FUNCTION forbid_movement_change()"
    )
    for table in WORK_TABLES:
        op.add_column(table, sa.Column("task_id", sa.Uuid(), nullable=True))
        op.create_foreign_key(
            op.f(f"fk_{table}_task_id_tasks"), table, "tasks", ["task_id"], ["id"]
        )
        op.create_index(op.f(f"ix_{table}_task_id"), table, ["task_id"])
    _source_check("'manual', 'live', 'gps'")
    _tasks_for_released_plans()


def _tasks_for_released_plans() -> None:
    """Plans released before this migration get their task too (ADR-032)."""
    conn = op.get_bind()
    work_type = conn.execute(
        sa.text("SELECT id FROM work_types WHERE key = 'plant_protection'")
    ).scalar()
    if work_type is None:
        return
    plans = conn.execute(
        sa.text(
            "SELECT id, plot_ids, planned_date FROM spray_plans "
            "WHERE active AND status IN ('released', 'done')"
        )
    ).all()
    for plan_id, plot_ids, planned_date in plans:
        conn.execute(
            sa.text(
                "INSERT INTO tasks (id, work_type_id, plot_ids, due_date, spray_plan_id) "
                "VALUES (:id, :work_type, :plot_ids, :due, :plan)"
            ),
            {
                "id": uuid7(),
                "work_type": work_type,
                "plot_ids": plot_ids,
                "due": planned_date,
                "plan": plan_id,
            },
        )


def downgrade() -> None:
    _source_check("'manual', 'gps'")
    for table in WORK_TABLES:
        op.drop_index(op.f(f"ix_{table}_task_id"), table_name=table)
        op.drop_constraint(op.f(f"fk_{table}_task_id_tasks"), table, type_="foreignkey")
        op.drop_column(table, "task_id")
    op.execute("DROP TRIGGER task_events_append_only ON task_events")
    op.drop_table("task_events")
    op.drop_table("tasks")
