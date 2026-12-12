"""More switchable modules (ADR-093): existing farms keep what they use

A new installation chooses its modules on the first sign-in. A farm that already has
plots keeps everything it has: plant protection, stock, machines, alerts and GPS are on
by default anyway; costs, the data donation and the Weingut.db reconciliation are
switched on where they were used. The farm comparison is on everywhere (ADR-094).

Revision ID: 0033
Revises: 0032
Create Date: 2026-12-12
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

from app.ids import uuid7

revision: str = "0033"
down_revision: str | None = "0032"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None

OFF = '\'{"leases": false, "fertilising": false}\'::jsonb'
USED = """jsonb_build_object(
    'costs', EXISTS (SELECT 1 FROM cost_rates) OR EXISTS (SELECT 1 FROM cost_defaults)
        OR EXISTS (SELECT 1 FROM machine_hours_added),
    'weingut', EXISTS (SELECT 1 FROM weingut_uploads)
)"""


def upgrade() -> None:
    bind = op.get_bind()
    bind.execute(
        sa.text(
            f"UPDATE farm_settings SET value = value || {USED}, version = version + 1, "
            "updated_at = now(), server_seq = nextval('server_seq') "
            "WHERE key = 'modules' AND EXISTS (SELECT 1 FROM plots)"
        )
    )
    bind.execute(
        sa.text(
            "INSERT INTO farm_settings (id, key, value) "
            f"SELECT :id, 'modules', {OFF} || {USED} "
            "WHERE EXISTS (SELECT 1 FROM plots) "
            "AND NOT EXISTS (SELECT 1 FROM farm_settings WHERE key = 'modules')"
        ),
        {"id": uuid7()},
    )


def downgrade() -> None:
    op.execute("UPDATE farm_settings SET value = value - 'costs' - 'weingut' WHERE key = 'modules'")
