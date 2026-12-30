"""harvest: loads with their weight per plot, finished plots (ADR-131)

Revision ID: 0047
Revises: 0046
Create Date: 2026-12-30
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects import postgresql

revision: str = "0047"
down_revision: str | None = "0046"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def _movement(table: str) -> list[sa.Column[object] | sa.Constraint]:
    return [
        sa.Column("is_reversal", sa.Boolean(), server_default=sa.text("false"), nullable=False),
        sa.Column("created_by", sa.Uuid(), nullable=False),
        sa.Column("device_id", sa.Uuid(), nullable=True),
        sa.Column("corrects_id", sa.Uuid(), nullable=True),
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.Column(
            "server_seq",
            sa.BigInteger(),
            server_default=sa.text("nextval('server_seq')"),
            nullable=False,
        ),
        sa.ForeignKeyConstraint(
            ["created_by"], ["users.id"], name=op.f(f"fk_{table}_created_by_users")
        ),
        sa.ForeignKeyConstraint(
            ["device_id"], ["devices.id"], name=op.f(f"fk_{table}_device_id_devices")
        ),
        sa.ForeignKeyConstraint(
            ["corrects_id"], [f"{table}.id"], name=op.f(f"fk_{table}_corrects_id_{table}")
        ),
        sa.PrimaryKeyConstraint("id", name=op.f(f"pk_{table}")),
        sa.UniqueConstraint("server_seq", name=op.f(f"uq_{table}_server_seq")),
    ]


def _append_only(table: str) -> None:
    # CLAUDE.md rule 2, see migration 0003.
    op.execute(
        f"CREATE TRIGGER {table}_append_only BEFORE UPDATE OR DELETE ON {table} "
        "FOR EACH ROW EXECUTE FUNCTION forbid_movement_change()"
    )


def _kg(name: str, *, nullable: bool) -> sa.Column[object]:
    return sa.Column(name, sa.Numeric(precision=10, scale=1), nullable=nullable)


def upgrade() -> None:
    op.create_table(
        "harvest_loads",
        sa.Column("harvested_on", sa.Date(), nullable=False),
        sa.Column("season", sa.Integer(), nullable=False),
        _kg("net_kg", nullable=False),
        _kg("gross_kg", nullable=True),
        _kg("tare_kg", nullable=True),
        sa.Column("parts", postgresql.JSONB(astext_type=sa.Text()), nullable=False),
        sa.Column(
            "split",
            sa.Enum(
                "area", "manual", name="harvest_split", native_enum=False, create_constraint=True
            ),
            nullable=False,
        ),
        *(
            sa.Column(name, sa.Numeric(precision=4, scale=1), nullable=True)
            for name in ("oechsle", "moisture_pct", "protein_pct", "sugar_pct")
        ),
        sa.Column("buyer", sa.String(length=200), nullable=True),
        sa.Column("ticket_number", sa.String(length=100), nullable=True),
        sa.Column("notes", sa.Text(), nullable=True),
        *_movement("harvest_loads"),
    )
    for column in ("harvested_on", "season"):
        op.create_index(op.f(f"ix_harvest_loads_{column}"), "harvest_loads", [column])
    _append_only("harvest_loads")

    op.create_table(
        "harvest_marks",
        sa.Column("plot_id", sa.Uuid(), nullable=False),
        sa.Column("season", sa.Integer(), nullable=False),
        sa.Column("finished", sa.Boolean(), nullable=False),
        sa.ForeignKeyConstraint(
            ["plot_id"], ["plots.id"], name=op.f("fk_harvest_marks_plot_id_plots")
        ),
        *_movement("harvest_marks"),
    )
    op.create_index(op.f("ix_harvest_marks_plot_id"), "harvest_marks", ["plot_id"])
    _append_only("harvest_marks")

    # Phones read the stored switches, where a missing one would count as off.
    op.execute(
        "UPDATE farm_settings SET value = value || '{\"harvest\": true}'::jsonb, "
        "version = version + 1, updated_at = now(), server_seq = nextval('server_seq') "
        "WHERE key = 'modules'"
    )


def downgrade() -> None:
    op.execute("UPDATE farm_settings SET value = value - 'harvest' WHERE key = 'modules'")
    for table in ("harvest_marks", "harvest_loads"):
        op.execute(f"DROP TRIGGER {table}_append_only ON {table}")
        op.drop_table(table)
