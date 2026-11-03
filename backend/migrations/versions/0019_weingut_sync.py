"""Reconciliation with Weingut.db: uploads, links, hints, ops; devices on macOS (ADR-045)

Revision ID: 0019
Revises: 0018
Create Date: 2026-11-03
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects import postgresql

revision: str = "0019"
down_revision: str | None = "0018"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None

PLATFORMS = ["android", "ios", "web"]
KINDS = ["variety", "plot", "machine"]


def _check(table: str, column: str, values: list[str]) -> sa.CheckConstraint:
    listed = ", ".join(f"'{v}'" for v in values)
    return sa.CheckConstraint(f"{column} IN ({listed})", name=op.f(f"ck_{table}_{column}"))


def _platforms(platforms: list[str]) -> None:
    op.drop_constraint(op.f("ck_devices_platform"), "devices", type_="check")
    values = ", ".join(f"'{p}'" for p in platforms)
    op.create_check_constraint(op.f("ck_devices_platform"), "devices", f"platform IN ({values})")


def upgrade() -> None:
    _platforms([*PLATFORMS, "macos"])
    op.create_table(
        "weingut_uploads",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column(
            "created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False
        ),
        sa.Column("uploaded_by", sa.Uuid(), nullable=False),
        sa.Column("sha256", sa.String(length=64), nullable=False),
        sa.Column("size_bytes", sa.BigInteger(), nullable=False),
        sa.Column("file_name", sa.String(length=200), nullable=True),
        sa.ForeignKeyConstraint(
            ["uploaded_by"], ["users.id"], name=op.f("fk_weingut_uploads_uploaded_by_users")
        ),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_weingut_uploads")),
    )
    op.create_table(
        "weingut_links",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("kind", sa.String(length=7), nullable=False),
        sa.Column("weingut_id", sa.Integer(), nullable=False),
        sa.Column("app_id", sa.Uuid(), nullable=False),
        sa.Column(
            "base",
            postgresql.JSONB(astext_type=sa.Text()),
            server_default=sa.text("'{}'::jsonb"),
            nullable=False,
        ),
        sa.Column(
            "created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False
        ),
        sa.Column(
            "updated_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False
        ),
        _check("weingut_links", "kind", KINDS),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_weingut_links")),
    )
    op.create_index(
        "uq_weingut_links_kind_weingut", "weingut_links", ["kind", "weingut_id"], unique=True
    )
    op.create_index(op.f("ix_weingut_links_app_id"), "weingut_links", ["app_id"])
    op.create_table(
        "weingut_hints",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column(
            "created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False
        ),
        sa.Column("kind", sa.String(length=7), nullable=False),
        sa.Column("weingut_id", sa.Integer(), nullable=True),
        sa.Column("app_id", sa.Uuid(), nullable=True),
        sa.Column("label", sa.String(length=200), nullable=False),
        sa.Column("field", sa.String(length=100), nullable=True),
        sa.Column("direction", sa.String(length=20), nullable=False),
        sa.Column("weingut_value", postgresql.JSONB(astext_type=sa.Text()), nullable=True),
        sa.Column("app_value", postgresql.JSONB(astext_type=sa.Text()), nullable=True),
        sa.Column("base_value", postgresql.JSONB(astext_type=sa.Text()), nullable=True),
        sa.Column("status", sa.String(length=7), server_default=sa.text("'open'"), nullable=False),
        sa.Column("decided_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("decided_by", sa.Uuid(), nullable=True),
        _check("weingut_hints", "kind", KINDS),
        _check("weingut_hints", "status", ["open", "applied", "ignored"]),
        sa.ForeignKeyConstraint(
            ["decided_by"], ["users.id"], name=op.f("fk_weingut_hints_decided_by_users")
        ),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_weingut_hints")),
    )
    op.create_table(
        "weingut_ops",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column(
            "created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False
        ),
        sa.Column("hint_id", sa.Uuid(), nullable=True),
        sa.Column("kind", sa.String(length=7), nullable=False),
        sa.Column("weingut_id", sa.Integer(), nullable=True),
        sa.Column("field", sa.String(length=100), nullable=True),
        sa.Column("value", postgresql.JSONB(astext_type=sa.Text()), nullable=True),
        sa.Column("details", postgresql.JSONB(astext_type=sa.Text()), nullable=True),
        sa.Column(
            "status", sa.String(length=7), server_default=sa.text("'pending'"), nullable=False
        ),
        sa.Column("error", sa.String(length=500), nullable=True),
        sa.Column("finished_at", sa.DateTime(timezone=True), nullable=True),
        _check("weingut_ops", "kind", KINDS),
        _check("weingut_ops", "status", ["pending", "done", "failed"]),
        sa.ForeignKeyConstraint(
            ["hint_id"], ["weingut_hints.id"], name=op.f("fk_weingut_ops_hint_id_weingut_hints")
        ),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_weingut_ops")),
    )


def downgrade() -> None:
    op.drop_table("weingut_ops")
    op.drop_table("weingut_hints")
    op.drop_index(op.f("ix_weingut_links_app_id"), table_name="weingut_links")
    op.drop_index("uq_weingut_links_kind_weingut", table_name="weingut_links")
    op.drop_table("weingut_links")
    op.drop_table("weingut_uploads")
    op.execute("DELETE FROM devices WHERE platform = 'macos'")
    _platforms(PLATFORMS)
