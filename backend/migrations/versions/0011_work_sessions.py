"""work sessions and work records, crew leaders

Revision ID: 0011
Revises: 0010
Create Date: 2026-11-01
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "0011"
down_revision: str | None = "0010"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None

APPEND_ONLY = ("work_sessions", "work_records")
SOURCES = ("manual", "gps")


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


def _work_columns(table: str) -> list[sa.Column[object] | sa.ForeignKeyConstraint]:
    return [
        sa.Column("work_type_id", sa.Uuid(), nullable=False),
        sa.Column("machine_id", sa.Uuid(), nullable=True),
        sa.Column("implement_id", sa.Uuid(), nullable=True),
        sa.Column("started_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("ended_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column(
            "source",
            sa.Enum(*SOURCES, name="source", native_enum=False, create_constraint=True),
            nullable=False,
        ),
        sa.ForeignKeyConstraint(
            ["work_type_id"], ["work_types.id"], name=op.f(f"fk_{table}_work_type_id_work_types")
        ),
        sa.ForeignKeyConstraint(
            ["machine_id"], ["machines.id"], name=op.f(f"fk_{table}_machine_id_machines")
        ),
        sa.ForeignKeyConstraint(
            ["implement_id"], ["machines.id"], name=op.f(f"fk_{table}_implement_id_machines")
        ),
    ]


def upgrade() -> None:
    op.add_column(
        "users",
        sa.Column("can_lead_crew", sa.Boolean(), server_default=sa.text("false"), nullable=False),
    )
    op.create_table(
        "work_sessions",
        sa.Column("crew_user_ids", sa.ARRAY(sa.Uuid()), nullable=False),
        *_work_columns("work_sessions"),
        sa.Column("note", sa.Text(), nullable=True),
        sa.Column("is_reversal", sa.Boolean(), server_default=sa.text("false"), nullable=False),
        sa.Column("created_by", sa.Uuid(), nullable=False),
        sa.Column("device_id", sa.Uuid(), nullable=True),
        sa.Column("corrects_id", sa.Uuid(), nullable=True),
        *_synced_columns(),
        sa.ForeignKeyConstraint(
            ["created_by"], ["users.id"], name=op.f("fk_work_sessions_created_by_users")
        ),
        sa.ForeignKeyConstraint(
            ["device_id"], ["devices.id"], name=op.f("fk_work_sessions_device_id_devices")
        ),
        sa.ForeignKeyConstraint(
            ["corrects_id"],
            ["work_sessions.id"],
            name=op.f("fk_work_sessions_corrects_id_work_sessions"),
        ),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_work_sessions")),
        sa.UniqueConstraint("server_seq", name=op.f("uq_work_sessions_server_seq")),
    )
    op.create_index(op.f("ix_work_sessions_work_type_id"), "work_sessions", ["work_type_id"])
    op.create_index(op.f("ix_work_sessions_started_at"), "work_sessions", ["started_at"])
    op.create_table(
        "work_records",
        sa.Column("session_id", sa.Uuid(), nullable=False),
        sa.Column("user_id", sa.Uuid(), nullable=False),
        sa.Column("plot_id", sa.Uuid(), nullable=True),
        *_work_columns("work_records"),
        sa.Column("field_time_s", sa.Integer(), nullable=False),
        sa.Column("transit_time_s", sa.Integer(), server_default=sa.text("0"), nullable=False),
        sa.Column("worked_area_m2", sa.Numeric(12, 1), nullable=True),
        sa.Column("worked_rows", sa.Integer(), nullable=True),
        sa.Column("worked_share_pct", sa.Numeric(5, 2), nullable=True),
        *_synced_columns(),
        sa.ForeignKeyConstraint(
            ["session_id"],
            ["work_sessions.id"],
            name=op.f("fk_work_records_session_id_work_sessions"),
        ),
        sa.ForeignKeyConstraint(
            ["user_id"], ["users.id"], name=op.f("fk_work_records_user_id_users")
        ),
        sa.ForeignKeyConstraint(
            ["plot_id"], ["plots.id"], name=op.f("fk_work_records_plot_id_plots")
        ),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_work_records")),
        sa.UniqueConstraint("server_seq", name=op.f("uq_work_records_server_seq")),
    )
    for column in ("session_id", "user_id", "plot_id", "started_at"):
        op.create_index(op.f(f"ix_work_records_{column}"), "work_records", [column])
    # Records are append-only (CLAUDE.md rule 2), see migration 0003.
    for table in APPEND_ONLY:
        op.execute(
            f"CREATE TRIGGER {table}_append_only BEFORE UPDATE OR DELETE ON {table} "
            "FOR EACH ROW EXECUTE FUNCTION forbid_movement_change()"
        )


def downgrade() -> None:
    for table in APPEND_ONLY:
        op.execute(f"DROP TRIGGER {table}_append_only ON {table}")
    op.drop_table("work_records")
    op.drop_table("work_sessions")
    op.drop_column("users", "can_lead_crew")
