"""Deleting people: users.deleted_at and the audit event user_deleted (ADR-043)

Revision ID: 0018
Revises: 0017
Create Date: 2026-11-03
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "0018"
down_revision: str | None = "0017"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None

KINDS = [
    "login",
    "login_failed",
    "enrollment_token_created",
    "enrolled",
    "enroll_failed",
    "refresh_previous_token_used",
    "logout",
    "device_revoked",
    "user_deactivated",
    "user_reactivated",
]


def _kinds(kinds: list[str]) -> None:
    # op.f() keeps the full name; a bare name gets the naming convention applied.
    op.drop_constraint(op.f("ck_auth_events_kind"), "auth_events", type_="check")
    values = ", ".join(f"'{k}'" for k in kinds)
    op.create_check_constraint(op.f("ck_auth_events_kind"), "auth_events", f"kind IN ({values})")


def upgrade() -> None:
    op.add_column("users", sa.Column("deleted_at", sa.DateTime(timezone=True), nullable=True))
    _kinds([*KINDS, "user_deleted"])


def downgrade() -> None:
    op.execute("DELETE FROM auth_events WHERE kind = 'user_deleted'")
    _kinds(KINDS)
    op.drop_column("users", "deleted_at")
