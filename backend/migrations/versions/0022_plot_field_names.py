"""Gewanne of plots and the name worked out from it; naming choice per person (ADR-052)

Revision ID: 0022
Revises: 0021
Create Date: 2026-11-17
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "0022"
down_revision: str | None = "0021"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.add_column("plots", sa.Column("field_name", sa.String(200), nullable=True))
    op.add_column("plots", sa.Column("field_label", sa.String(300), nullable=True))
    op.add_column(
        "users",
        sa.Column(
            "plot_naming",
            sa.Enum(
                "unit",
                "field",
                name="plot_naming",
                native_enum=False,
                create_constraint=True,
            ),
            server_default=sa.text("'unit'"),
            nullable=False,
        ),
    )


def downgrade() -> None:
    op.drop_column("users", "plot_naming")
    op.drop_column("plots", "field_label")
    op.drop_column("plots", "field_name")
