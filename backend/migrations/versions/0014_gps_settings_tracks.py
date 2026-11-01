"""farm settings, GPS track chunks

Revision ID: 0014
Revises: 0013
Create Date: 2026-11-01
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects import postgresql

revision: str = "0014"
down_revision: str | None = "0013"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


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


def upgrade() -> None:
    op.create_table(
        "farm_settings",
        sa.Column("key", sa.String(length=64), nullable=False),
        sa.Column("value", postgresql.JSONB(astext_type=sa.Text()), nullable=False),
        sa.Column(
            "updated_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.Column("version", sa.Integer(), server_default=sa.text("1"), nullable=False),
        sa.Column("active", sa.Boolean(), server_default=sa.text("true"), nullable=False),
        *_synced_columns(),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_farm_settings")),
        sa.UniqueConstraint("key", name=op.f("uq_farm_settings_key")),
        sa.UniqueConstraint("server_seq", name=op.f("uq_farm_settings_server_seq")),
    )
    op.create_table(
        "track_chunks",
        sa.Column("session_id", sa.Uuid(), nullable=False),
        sa.Column("started_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("ended_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("points", postgresql.JSONB(astext_type=sa.Text()), nullable=False),
        sa.Column("is_reversal", sa.Boolean(), server_default=sa.text("false"), nullable=False),
        sa.Column("created_by", sa.Uuid(), nullable=False),
        sa.Column("device_id", sa.Uuid(), nullable=True),
        sa.Column("corrects_id", sa.Uuid(), nullable=True),
        *_synced_columns(),
        sa.ForeignKeyConstraint(
            ["session_id"],
            ["work_sessions.id"],
            name=op.f("fk_track_chunks_session_id_work_sessions"),
        ),
        sa.ForeignKeyConstraint(
            ["created_by"], ["users.id"], name=op.f("fk_track_chunks_created_by_users")
        ),
        sa.ForeignKeyConstraint(
            ["device_id"], ["devices.id"], name=op.f("fk_track_chunks_device_id_devices")
        ),
        sa.ForeignKeyConstraint(
            ["corrects_id"],
            ["track_chunks.id"],
            name=op.f("fk_track_chunks_corrects_id_track_chunks"),
        ),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_track_chunks")),
        sa.UniqueConstraint("server_seq", name=op.f("uq_track_chunks_server_seq")),
    )
    op.create_index(op.f("ix_track_chunks_session_id"), "track_chunks", ["session_id"])
    op.create_index(op.f("ix_track_chunks_ended_at"), "track_chunks", ["ended_at"])


def downgrade() -> None:
    op.drop_index(op.f("ix_track_chunks_ended_at"), table_name="track_chunks")
    op.drop_index(op.f("ix_track_chunks_session_id"), table_name="track_chunks")
    op.drop_table("track_chunks")
    op.drop_table("farm_settings")
