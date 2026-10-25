"""initial: postgis extension and global server_seq

Revision ID: 0001
Revises:
Create Date: 2026-10-25
"""

from collections.abc import Sequence

from alembic import op

revision: str = "0001"
down_revision: str | None = None
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.execute("CREATE EXTENSION IF NOT EXISTS postgis")
    # One sequence for all synced tables; the pull cursor refers to it (docs/SPEC.md §5, ADR-016).
    op.execute("CREATE SEQUENCE server_seq AS bigint")


def downgrade() -> None:
    op.execute("DROP SEQUENCE server_seq")
