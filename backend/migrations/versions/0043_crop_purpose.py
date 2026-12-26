"""Intended use of an arable crop (ADR-113).

`plot_crops.purpose` is what the crop of a season is grown for; null means what the
name says, or not known. `spray_application_plots.crop_purpose` is the copy kept with
an application; records made before stay without.

Revision ID: 0043
Revises: 0042
Create Date: 2026-12-26
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "0043"
down_revision: str | None = "0042"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.add_column("plot_crops", sa.Column("purpose", sa.String(length=30), nullable=True))
    op.add_column(
        "spray_application_plots", sa.Column("crop_purpose", sa.String(length=30), nullable=True)
    )


def downgrade() -> None:
    op.drop_column("spray_application_plots", "crop_purpose")
    op.drop_column("plot_crops", "purpose")
