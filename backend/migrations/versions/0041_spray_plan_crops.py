"""Crop per plot, expected growth stage and authorised use of a spray plan (ADR-111).

Plans that exist already keep an empty choice and are checked as before.

Revision ID: 0041
Revises: 0040
Create Date: 2026-12-26
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects import postgresql

revision: str = "0041"
down_revision: str | None = "0040"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.add_column(
        "spray_plans",
        sa.Column(
            "plot_crops",
            postgresql.JSONB(astext_type=sa.Text()),
            server_default=sa.text("'[]'::jsonb"),
            nullable=False,
        ),
    )
    op.add_column("spray_plans", sa.Column("bbch_stage", sa.String(length=2), nullable=True))
    op.add_column(
        "spray_plan_items",
        sa.Column(
            "use_ids",
            postgresql.ARRAY(sa.String(length=32)),
            server_default=sa.text("'{}'"),
            nullable=False,
        ),
    )


def downgrade() -> None:
    op.drop_column("spray_plan_items", "use_ids")
    op.drop_column("spray_plans", "bbch_stage")
    op.drop_column("spray_plans", "plot_crops")
