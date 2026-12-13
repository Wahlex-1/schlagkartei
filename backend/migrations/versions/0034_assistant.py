"""KI-Assistent: provider, encrypted API key, usage per request (ADR-095)

Server-only tables; the module switch itself lives in farm_settings and is off by default.

Revision ID: 0034
Revises: 0033
Create Date: 2026-12-13
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "0034"
down_revision: str | None = "0033"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None

PROVIDERS = "IN ('anthropic', 'openai')"


def upgrade() -> None:
    op.create_table(
        "assistant_config",
        sa.Column("id", sa.Integer(), nullable=False),
        sa.Column("provider", sa.String(length=9), nullable=False),
        sa.Column("model", sa.String(length=100), nullable=False),
        sa.Column("api_key_encrypted", sa.Text(), nullable=True),
        sa.Column("api_key_hint", sa.String(length=8), nullable=True),
        sa.Column("allow_staff", sa.Boolean(), nullable=False),
        sa.Column("allow_seasonal", sa.Boolean(), nullable=False),
        sa.Column("monthly_limit", sa.Integer(), nullable=False),
        sa.Column("consent_version", sa.String(length=32), nullable=True),
        sa.Column("consent_provider", sa.String(length=9), nullable=True),
        sa.Column("consented_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("consented_by", sa.Uuid(), nullable=True),
        sa.Column(
            "updated_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.CheckConstraint(f"provider {PROVIDERS}", name=op.f("ck_assistant_config_provider")),
        sa.CheckConstraint(
            f"consent_provider {PROVIDERS}", name=op.f("ck_assistant_config_consent_provider")
        ),
        sa.ForeignKeyConstraint(
            ["consented_by"], ["users.id"], name=op.f("fk_assistant_config_consented_by_users")
        ),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_assistant_config")),
    )
    op.create_table(
        "assistant_usage",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("user_id", sa.Uuid(), nullable=False),
        sa.Column("provider", sa.String(length=9), nullable=False),
        sa.Column("model", sa.String(length=100), nullable=False),
        sa.Column("input_tokens", sa.Integer(), nullable=False),
        sa.Column("output_tokens", sa.Integer(), nullable=False),
        sa.Column("calls", sa.Integer(), nullable=False),
        sa.Column("error", sa.String(length=64), nullable=True),
        sa.CheckConstraint(f"provider {PROVIDERS}", name=op.f("ck_assistant_usage_provider")),
        sa.ForeignKeyConstraint(
            ["user_id"], ["users.id"], name=op.f("fk_assistant_usage_user_id_users")
        ),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_assistant_usage")),
    )
    op.create_index(op.f("ix_assistant_usage_at"), "assistant_usage", ["at"])
    op.create_index(op.f("ix_assistant_usage_user_id"), "assistant_usage", ["user_id"])


def downgrade() -> None:
    op.drop_index(op.f("ix_assistant_usage_user_id"), table_name="assistant_usage")
    op.drop_index(op.f("ix_assistant_usage_at"), table_name="assistant_usage")
    op.drop_table("assistant_usage")
    op.drop_table("assistant_config")
