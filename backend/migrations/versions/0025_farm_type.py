"""farm type: vineyard, arable or both (ADR-061)

Farms that already have plots keep everything shown and are not asked; a new
installation chooses on the first sign-in of the farm manager.

Revision ID: 0025
Revises: 0024
Create Date: 2026-11-29
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

from app.ids import uuid7

revision: str = "0025"
down_revision: str | None = "0024"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.get_bind().execute(
        sa.text(
            "INSERT INTO farm_settings (id, key, value) "
            "SELECT :id, 'farm_type', '{\"vineyard\": true, \"arable\": true}'::jsonb "
            "WHERE EXISTS (SELECT 1 FROM plots) "
            "AND NOT EXISTS (SELECT 1 FROM farm_settings WHERE key = 'farm_type')"
        ),
        {"id": uuid7()},
    )


def downgrade() -> None:
    op.execute("DELETE FROM farm_settings WHERE key = 'farm_type'")
