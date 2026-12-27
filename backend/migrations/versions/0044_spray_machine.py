"""Machine and implement of a spray application (ADR-120).

Voluntary: null where nobody entered it, as in all records made before.

Revision ID: 0044
Revises: 0043
Create Date: 2026-12-27
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "0044"
down_revision: str | None = "0043"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    for column in ("machine_id", "implement_id"):
        op.add_column("spray_applications", sa.Column(column, sa.Uuid(), nullable=True))
        op.create_foreign_key(
            op.f(f"fk_spray_applications_{column}_machines"),
            "spray_applications",
            "machines",
            [column],
            ["id"],
        )


def downgrade() -> None:
    for column in ("implement_id", "machine_id"):
        op.drop_constraint(
            op.f(f"fk_spray_applications_{column}_machines"),
            "spray_applications",
            type_="foreignkey",
        )
        op.drop_column("spray_applications", column)
