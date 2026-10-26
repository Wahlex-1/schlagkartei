"""sync probes and conflicts

Revision ID: 0003
Revises: 0002
Create Date: 2026-10-26
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects import postgresql

revision: str = "0003"
down_revision: str | None = "0002"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "sync_conflicts",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column(
            "ts", sa.DateTime(timezone=True), server_default=sa.text("now()"), nullable=False
        ),
        sa.Column("table_name", sa.String(length=64), nullable=False),
        sa.Column("row_id", sa.Uuid(), nullable=False),
        sa.Column("user_id", sa.Uuid(), nullable=False),
        sa.Column("device_id", sa.Uuid(), nullable=False),
        sa.Column("payload", postgresql.JSONB(astext_type=sa.Text()), nullable=False),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_sync_conflicts")),
    )
    op.create_index(op.f("ix_sync_conflicts_ts"), "sync_conflicts", ["ts"], unique=False)
    op.create_table(
        "sync_probes",
        sa.Column("note", sa.String(length=500), nullable=False),
        sa.Column("recorded_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("is_reversal", sa.Boolean(), server_default=sa.text("false"), nullable=False),
        sa.Column("created_by", sa.Uuid(), nullable=False),
        sa.Column("device_id", sa.Uuid(), nullable=True),
        sa.Column("corrects_id", sa.Uuid(), nullable=True),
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
        sa.ForeignKeyConstraint(
            ["corrects_id"], ["sync_probes.id"], name=op.f("fk_sync_probes_corrects_id_sync_probes")
        ),
        sa.ForeignKeyConstraint(
            ["created_by"], ["users.id"], name=op.f("fk_sync_probes_created_by_users")
        ),
        sa.ForeignKeyConstraint(
            ["device_id"], ["devices.id"], name=op.f("fk_sync_probes_device_id_devices")
        ),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_sync_probes")),
        sa.UniqueConstraint("server_seq", name=op.f("uq_sync_probes_server_seq")),
    )

    # Movement data is append-only (CLAUDE.md rule 2); enforce it in the database too.
    op.execute(
        """
        CREATE FUNCTION forbid_movement_change() RETURNS trigger
        LANGUAGE plpgsql AS $$
        BEGIN
            RAISE EXCEPTION 'table % is append-only', TG_TABLE_NAME
                USING ERRCODE = 'restrict_violation';
        END;
        $$
        """
    )
    op.execute(
        "CREATE TRIGGER sync_probes_append_only BEFORE UPDATE OR DELETE ON sync_probes "
        "FOR EACH ROW EXECUTE FUNCTION forbid_movement_change()"
    )


def downgrade() -> None:
    op.execute("DROP TRIGGER sync_probes_append_only ON sync_probes")
    op.execute("DROP FUNCTION forbid_movement_change()")
    op.drop_table("sync_probes")
    op.drop_index(op.f("ix_sync_conflicts_ts"), table_name="sync_conflicts")
    op.drop_table("sync_conflicts")
