"""Audit events of the setup link and the backup target (ADR-092)

Revision ID: 0032
Revises: 0031
Create Date: 2026-12-12
"""

from collections.abc import Sequence

from alembic import op

revision: str = "0032"
down_revision: str | None = "0031"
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
    "refresh_token_reused",
]
NEW = ["setup_completed", "setup_failed", "backup_target_changed"]


def _kinds(kinds: list[str]) -> None:
    op.drop_constraint(op.f("ck_auth_events_kind"), "auth_events", type_="check")
    values = ", ".join(f"'{k}'" for k in kinds)
    op.create_check_constraint(op.f("ck_auth_events_kind"), "auth_events", f"kind IN ({values})")


def upgrade() -> None:
    _kinds([*KINDS, *NEW])


def downgrade() -> None:
    values = ", ".join(f"'{k}'" for k in NEW)
    op.execute(f"DELETE FROM auth_events WHERE kind IN ({values})")
    _kinds(KINDS)
