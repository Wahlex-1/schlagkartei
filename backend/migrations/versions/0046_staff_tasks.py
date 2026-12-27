"""Tasks created by staff, provisional for a week (ADR-126).

`tasks.created_by`, `tasks.provisional_until` (until then `admin` may erase the task)
and `tasks.erased_at` (what is left of an erased task, for the devices).

Revision ID: 0046
Revises: 0045
Create Date: 2026-12-27
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "0046"
down_revision: str | None = "0045"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.add_column("tasks", sa.Column("created_by", sa.Uuid(), nullable=True))
    op.create_foreign_key(
        op.f("fk_tasks_created_by_users"), "tasks", "users", ["created_by"], ["id"]
    )
    for name in ("provisional_until", "erased_at"):
        op.add_column("tasks", sa.Column(name, sa.DateTime(timezone=True), nullable=True))


def downgrade() -> None:
    """Erased tasks stay inactive and empty, as an older server hides them."""
    op.drop_column("tasks", "erased_at")
    op.drop_column("tasks", "provisional_until")
    op.drop_constraint(op.f("fk_tasks_created_by_users"), "tasks", type_="foreignkey")
    op.drop_column("tasks", "created_by")
