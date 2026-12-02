"""Plant height per spray application, BVL adjuvants (ADR-076)

Revision ID: 0027
Revises: 0026
Create Date: 2026-12-02
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "0027"
down_revision: str | None = "0026"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.add_column(
        "spray_applications", sa.Column("plant_height_cm", sa.Numeric(6, 1), nullable=True)
    )
    op.add_column(
        "bvl_products",
        sa.Column("adjuvant", sa.Boolean(), server_default=sa.text("false"), nullable=False),
    )


def downgrade() -> None:
    op.drop_column("bvl_products", "adjuvant")
    op.drop_column("spray_applications", "plant_height_cm")
