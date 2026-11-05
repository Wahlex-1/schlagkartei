"""helpers without a name on work sessions and their cost rate (ADR-049)

Revision ID: 0021
Revises: 0020
Create Date: 2026-11-05
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "0021"
down_revision: str | None = "0020"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def _subject_check(subjects: str) -> None:
    # op.f() keeps the full name; a bare name gets the naming convention applied.
    op.drop_constraint(op.f("ck_cost_rates_subject_type"), "cost_rates", type_="check")
    op.create_check_constraint(
        op.f("ck_cost_rates_subject_type"), "cost_rates", f"subject_type IN ({subjects})"
    )


def upgrade() -> None:
    op.add_column(
        "work_sessions",
        sa.Column("helpers", sa.Integer(), server_default=sa.text("0"), nullable=False),
    )
    op.create_check_constraint(
        op.f("ck_work_sessions_helpers"), "work_sessions", "helpers BETWEEN 0 AND 100"
    )
    _subject_check("'role', 'user', 'machine', 'helper'")


def downgrade() -> None:
    op.execute("DELETE FROM cost_rates WHERE subject_type = 'helper'")
    _subject_check("'role', 'user', 'machine'")
    op.drop_constraint(op.f("ck_work_sessions_helpers"), "work_sessions", type_="check")
    op.drop_column("work_sessions", "helpers")
