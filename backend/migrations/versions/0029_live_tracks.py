"""track lines of running GPS work for a task (ADR-087)

Revision ID: 0029
Revises: 0028
Create Date: 2026-12-06
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects import postgresql

revision: str = "0029"
down_revision: str | None = "0028"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "live_tracks",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("task_id", sa.Uuid(), nullable=False),
        sa.Column("user_id", sa.Uuid(), nullable=False),
        sa.Column("device_id", sa.Uuid(), nullable=False),
        sa.Column("work_type_id", sa.Uuid(), nullable=False),
        sa.Column("machine_id", sa.Uuid(), nullable=True),
        sa.Column("implement_id", sa.Uuid(), nullable=True),
        sa.Column("started_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("paused", sa.Boolean(), server_default=sa.text("false"), nullable=False),
        sa.Column("ended_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("points", postgresql.JSONB(astext_type=sa.Text()), nullable=False),
        sa.ForeignKeyConstraint(
            ["task_id"], ["tasks.id"], name=op.f("fk_live_tracks_task_id_tasks")
        ),
        sa.ForeignKeyConstraint(
            ["user_id"], ["users.id"], name=op.f("fk_live_tracks_user_id_users")
        ),
        sa.ForeignKeyConstraint(
            ["device_id"], ["devices.id"], name=op.f("fk_live_tracks_device_id_devices")
        ),
        sa.ForeignKeyConstraint(
            ["work_type_id"],
            ["work_types.id"],
            name=op.f("fk_live_tracks_work_type_id_work_types"),
        ),
        sa.ForeignKeyConstraint(
            ["machine_id"], ["machines.id"], name=op.f("fk_live_tracks_machine_id_machines")
        ),
        sa.ForeignKeyConstraint(
            ["implement_id"],
            ["machines.id"],
            name=op.f("fk_live_tracks_implement_id_machines"),
        ),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_live_tracks")),
    )
    op.create_index(op.f("ix_live_tracks_task_id"), "live_tracks", ["task_id"])
    op.create_index(op.f("ix_live_tracks_updated_at"), "live_tracks", ["updated_at"])


def downgrade() -> None:
    op.drop_index(op.f("ix_live_tracks_updated_at"), table_name="live_tracks")
    op.drop_index(op.f("ix_live_tracks_task_id"), table_name="live_tracks")
    op.drop_table("live_tracks")
