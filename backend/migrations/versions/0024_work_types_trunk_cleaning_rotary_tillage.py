"""fixed work types Stockputzen and Fräsen for the comparison (ADR-059)

An own work type of the same German name gets the fixed key instead of a second
entry, so its history stays with it.

Revision ID: 0024
Revises: 0023
Create Date: 2026-11-29
"""

import json
from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

from app.ids import uuid7

revision: str = "0024"
down_revision: str | None = "0023"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None

# (key, category, German, English, Polish, Romanian)
NEW = [
    ("trunk_cleaning", "manual", "Stockputzen", "Trunk cleaning",
     "Czyszczenie pni", "Curățarea tulpinii"),
    ("rotary_tillage", "machine", "Fräsen", "Rotary tillage", "Frezowanie", "Frezare"),
]  # fmt: skip


def upgrade() -> None:
    conn = op.get_bind()
    for key, category, de, en, pl, ro in NEW:
        own = conn.execute(
            sa.text(
                "SELECT id FROM work_types WHERE key IS NULL AND active "
                "AND lower(name_l10n->>'de') = lower(:de) ORDER BY created_at LIMIT 1"
            ),
            {"de": de},
        ).scalar()
        if own is not None:
            # version and server_seq move on, so the devices pull the change.
            conn.execute(
                sa.text(
                    "UPDATE work_types SET key = :key, version = version + 1, "
                    "server_seq = nextval('server_seq'), updated_at = now() WHERE id = :id"
                ),
                {"key": key, "id": own},
            )
            continue
        conn.execute(
            sa.text(
                "INSERT INTO work_types (id, key, category, counts_area, name_l10n) "
                "VALUES (:id, :key, :category, true, CAST(:names AS jsonb))"
            ),
            {
                "id": uuid7(),
                "key": key,
                "category": category,
                "names": json.dumps({"de": de, "en": en, "pl": pl, "ro": ro}),
            },
        )


def downgrade() -> None:
    op.execute("UPDATE work_types SET key = NULL WHERE key IN ('trunk_cleaning', 'rotary_tillage')")
