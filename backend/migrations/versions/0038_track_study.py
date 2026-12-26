"""Study recording (ADR-108): raw track chunks recorded for the study are kept
beyond the retention period until `admin` ends keeping them.

Revision ID: 0038
Revises: 0037
Create Date: 2026-12-26
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "0038"
down_revision: str | None = "0037"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.add_column(
        "track_chunks",
        sa.Column("study", sa.Boolean(), server_default=sa.text("false"), nullable=False),
    )


def downgrade() -> None:
    op.drop_column("track_chunks", "study")
