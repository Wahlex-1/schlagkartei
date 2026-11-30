"""Audit event refresh_token_reused: an outdated refresh token was presented (ADR-065)

Revision ID: 0026
Revises: 0025
Create Date: 2026-11-30
"""

from collections.abc import Sequence

from alembic import op

revision: str = "0026"
down_revision: str | None = "0025"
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
    "user_deleted",
]


def _kinds(kinds: list[str]) -> None:
    # op.f() keeps the full name; a bare name gets the naming convention applied.
    op.drop_constraint(op.f("ck_auth_events_kind"), "auth_events", type_="check")
    values = ", ".join(f"'{k}'" for k in kinds)
    op.create_check_constraint(op.f("ck_auth_events_kind"), "auth_events", f"kind IN ({values})")


def upgrade() -> None:
    _kinds([*KINDS, "refresh_token_reused"])


def downgrade() -> None:
    op.execute("DELETE FROM auth_events WHERE kind = 'refresh_token_reused'")
    _kinds(KINDS)
