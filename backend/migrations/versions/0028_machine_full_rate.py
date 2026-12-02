"""machine rate with fixed and running costs, farm defaults, added hours (ADR-077)

The defaults start with the values of the course in cost accounting the farm
manager uses (diesel 1.80 EUR/l), so nothing has to be entered.

Revision ID: 0028
Revises: 0027
Create Date: 2026-12-02
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

from app.ids import uuid7

revision: str = "0028"
down_revision: str | None = "0027"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None

MACHINE_COLUMNS = [
    ("residual_value", sa.Numeric(12, 2)),
    ("fuel_l_per_h", sa.Numeric(5, 2)),
    ("repair_per_h", sa.Numeric(7, 2)),
    ("housing_per_year", sa.Numeric(9, 2)),
    ("insurance_per_year", sa.Numeric(9, 2)),
]


def _master_columns() -> list[sa.Column[object]]:
    return [
        sa.Column(
            "updated_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.Column("version", sa.Integer(), server_default=sa.text("1"), nullable=False),
        sa.Column("active", sa.Boolean(), server_default=sa.text("true"), nullable=False),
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
    ]


def upgrade() -> None:
    for name, kind in MACHINE_COLUMNS:
        op.add_column("machines", sa.Column(name, kind, nullable=True))

    op.create_table(
        "cost_defaults",
        sa.Column("valid_from", sa.Date(), nullable=False),
        sa.Column("diesel_price", sa.Numeric(6, 3), nullable=False),
        sa.Column("oil_share_pct", sa.Numeric(5, 2), nullable=False),
        sa.Column("oil_price", sa.Numeric(6, 2), nullable=False),
        sa.Column("interest_pct", sa.Numeric(5, 2), nullable=False),
        sa.Column("housing_pct", sa.Numeric(5, 2), nullable=False),
        sa.Column("insurance_pct", sa.Numeric(5, 2), nullable=False),
        sa.Column("tractor_fuel_l_per_h", sa.Numeric(5, 2), nullable=False),
        sa.Column("tractor_repair_per_h", sa.Numeric(7, 2), nullable=False),
        *_master_columns(),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_cost_defaults")),
        sa.UniqueConstraint("server_seq", name=op.f("uq_cost_defaults_server_seq")),
    )
    op.create_table(
        "machine_hours_added",
        sa.Column("machine_id", sa.Uuid(), nullable=False),
        sa.Column("day", sa.Date(), nullable=False),
        sa.Column("hours", sa.Numeric(8, 1), nullable=False),
        sa.Column("note", sa.Text(), nullable=True),
        *_master_columns(),
        sa.CheckConstraint("hours > 0", name=op.f("ck_machine_hours_added_hours_positive")),
        sa.ForeignKeyConstraint(
            ["machine_id"],
            ["machines.id"],
            name=op.f("fk_machine_hours_added_machine_id_machines"),
        ),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_machine_hours_added")),
        sa.UniqueConstraint("server_seq", name=op.f("uq_machine_hours_added_server_seq")),
    )
    op.create_index(
        op.f("ix_machine_hours_added_machine_id"), "machine_hours_added", ["machine_id"]
    )

    # Valid since always: diesel 1.80 EUR/l, oil 1 % of the diesel at 3 EUR/l, interest
    # 5 %, housing 1 % and insurance 0.5 % of the purchase price, tractors 6 l/h and
    # 4 EUR/h repairs.
    op.get_bind().execute(
        sa.text(
            "INSERT INTO cost_defaults (id, valid_from, diesel_price, oil_share_pct, oil_price,"
            " interest_pct, housing_pct, insurance_pct, tractor_fuel_l_per_h,"
            " tractor_repair_per_h) VALUES (:id, '2000-01-01', 1.80, 1, 3, 5, 1, 0.5, 6, 4)"
        ),
        {"id": uuid7()},
    )


def downgrade() -> None:
    op.drop_index(op.f("ix_machine_hours_added_machine_id"), table_name="machine_hours_added")
    op.drop_table("machine_hours_added")
    op.drop_table("cost_defaults")
    for name, _ in MACHINE_COLUMNS:
        op.drop_column("machines", name)
