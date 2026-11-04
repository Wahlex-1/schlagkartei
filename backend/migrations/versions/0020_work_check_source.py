"""work only ticked off, without times: source 'check' (ADR-047)

Revision ID: 0020
Revises: 0019
Create Date: 2026-11-04
"""

from collections.abc import Sequence

from alembic import op

revision: str = "0020"
down_revision: str | None = "0019"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None

WORK_TABLES = ("work_sessions", "work_records")


def _source_check(sources: str) -> None:
    for table in WORK_TABLES:
        # op.f() keeps the full name; a bare name gets the naming convention applied.
        op.drop_constraint(op.f(f"ck_{table}_source"), table, type_="check")
        op.create_check_constraint(op.f(f"ck_{table}_source"), table, f"source IN ({sources})")


def upgrade() -> None:
    _source_check("'manual', 'live', 'gps', 'check'")


def downgrade() -> None:
    op.execute("DELETE FROM work_records WHERE source = 'check'")
    op.execute("DELETE FROM work_sessions WHERE source = 'check'")
    _source_check("'manual', 'live', 'gps'")
