"""Connector for Claude and ChatGPT: OAuth clients, connections and tokens (ADR-098)

Server-only tables. Tokens are stored as SHA-256 hashes; the switch is off by default.

Revision ID: 0036
Revises: 0035
Create Date: 2026-12-13
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects import postgresql

revision: str = "0036"
down_revision: str | None = "0035"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.add_column(
        "assistant_config",
        sa.Column("mcp_enabled", sa.Boolean(), server_default=sa.false(), nullable=False),
    )
    op.add_column(
        "assistant_config", sa.Column("mcp_consent_version", sa.String(length=32), nullable=True)
    )
    op.add_column(
        "assistant_config",
        sa.Column("mcp_consented_at", sa.DateTime(timezone=True), nullable=True),
    )
    op.add_column("assistant_config", sa.Column("mcp_consented_by", sa.Uuid(), nullable=True))
    op.create_foreign_key(
        op.f("fk_assistant_config_mcp_consented_by_users"),
        "assistant_config",
        "users",
        ["mcp_consented_by"],
        ["id"],
    )
    op.create_table(
        "mcp_clients",
        sa.Column("client_id", sa.String(length=64), nullable=False),
        sa.Column("info", postgresql.JSONB(astext_type=sa.Text()), nullable=False),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.PrimaryKeyConstraint("client_id", name=op.f("pk_mcp_clients")),
    )
    op.create_table(
        "mcp_auth_requests",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("secret_hash", sa.String(length=64), nullable=False),
        sa.Column("user_code", sa.String(length=16), nullable=False),
        sa.Column("client_id", sa.String(length=64), nullable=False),
        sa.Column("params", postgresql.JSONB(astext_type=sa.Text()), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("expires_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("decided_by", sa.Uuid(), nullable=True),
        sa.Column("approved", sa.Boolean(), nullable=True),
        sa.ForeignKeyConstraint(
            ["client_id"],
            ["mcp_clients.client_id"],
            name=op.f("fk_mcp_auth_requests_client_id_mcp_clients"),
        ),
        sa.ForeignKeyConstraint(
            ["decided_by"], ["users.id"], name=op.f("fk_mcp_auth_requests_decided_by_users")
        ),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_mcp_auth_requests")),
        sa.UniqueConstraint("secret_hash", name=op.f("uq_mcp_auth_requests_secret_hash")),
    )
    op.create_index(op.f("ix_mcp_auth_requests_user_code"), "mcp_auth_requests", ["user_code"])
    op.create_table(
        "mcp_grants",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("client_id", sa.String(length=64), nullable=False),
        sa.Column("user_id", sa.Uuid(), nullable=False),
        sa.Column("client_name", sa.String(length=200), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("last_used_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("revoked_at", sa.DateTime(timezone=True), nullable=True),
        sa.ForeignKeyConstraint(
            ["client_id"],
            ["mcp_clients.client_id"],
            name=op.f("fk_mcp_grants_client_id_mcp_clients"),
        ),
        sa.ForeignKeyConstraint(
            ["user_id"], ["users.id"], name=op.f("fk_mcp_grants_user_id_users")
        ),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_mcp_grants")),
    )
    op.create_index(op.f("ix_mcp_grants_user_id"), "mcp_grants", ["user_id"])
    op.create_table(
        "mcp_tokens",
        sa.Column("token_hash", sa.String(length=64), nullable=False),
        sa.Column("kind", sa.String(length=16), nullable=False),
        sa.Column("grant_id", sa.Uuid(), nullable=False),
        sa.Column("expires_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("data", postgresql.JSONB(astext_type=sa.Text()), nullable=False),
        sa.ForeignKeyConstraint(
            ["grant_id"],
            ["mcp_grants.id"],
            name=op.f("fk_mcp_tokens_grant_id_mcp_grants"),
            ondelete="CASCADE",
        ),
        sa.PrimaryKeyConstraint("token_hash", name=op.f("pk_mcp_tokens")),
    )
    op.create_index(op.f("ix_mcp_tokens_grant_id"), "mcp_tokens", ["grant_id"])


def downgrade() -> None:
    op.drop_index(op.f("ix_mcp_tokens_grant_id"), table_name="mcp_tokens")
    op.drop_table("mcp_tokens")
    op.drop_index(op.f("ix_mcp_grants_user_id"), table_name="mcp_grants")
    op.drop_table("mcp_grants")
    op.drop_index(op.f("ix_mcp_auth_requests_user_code"), table_name="mcp_auth_requests")
    op.drop_table("mcp_auth_requests")
    op.drop_table("mcp_clients")
    op.drop_constraint(
        op.f("fk_assistant_config_mcp_consented_by_users"), "assistant_config", type_="foreignkey"
    )
    op.drop_column("assistant_config", "mcp_consented_by")
    op.drop_column("assistant_config", "mcp_consented_at")
    op.drop_column("assistant_config", "mcp_consent_version")
    op.drop_column("assistant_config", "mcp_enabled")
