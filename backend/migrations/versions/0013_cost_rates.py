"""cost rates, annual hours of machines

Revision ID: 0013
Revises: 0012
Create Date: 2026-11-01
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "0013"
down_revision: str | None = "0012"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "cost_rates",
        sa.Column(
            "subject_type",
            sa.Enum(
                "role",
                "user",
                "machine",
                name="subject_type",
                native_enum=False,
                create_constraint=True,
            ),
            nullable=False,
        ),
        sa.Column(
            "role",
            sa.Enum(
                "admin", "staff", "seasonal", name="role", native_enum=False, create_constraint=True
            ),
            nullable=True,
        ),
        sa.Column("user_id", sa.Uuid(), nullable=True),
        sa.Column("machine_id", sa.Uuid(), nullable=True),
        sa.Column("rate_per_hour", sa.Numeric(8, 2), nullable=False),
        sa.Column("valid_from", sa.Date(), nullable=False),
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
        sa.CheckConstraint(
            "(subject_type = 'role') = (role IS NOT NULL)"
            " AND (subject_type = 'user') = (user_id IS NOT NULL)"
            " AND (subject_type = 'machine') = (machine_id IS NOT NULL)",
            name=op.f("ck_cost_rates_subject"),
        ),
        sa.ForeignKeyConstraint(
            ["user_id"], ["users.id"], name=op.f("fk_cost_rates_user_id_users")
        ),
        sa.ForeignKeyConstraint(
            ["machine_id"], ["machines.id"], name=op.f("fk_cost_rates_machine_id_machines")
        ),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_cost_rates")),
        sa.UniqueConstraint("server_seq", name=op.f("uq_cost_rates_server_seq")),
    )
    op.create_index(op.f("ix_cost_rates_user_id"), "cost_rates", ["user_id"])
    op.create_index(op.f("ix_cost_rates_machine_id"), "cost_rates", ["machine_id"])
    op.add_column("machines", sa.Column("annual_hours", sa.Integer(), nullable=True))


def downgrade() -> None:
    op.drop_column("machines", "annual_hours")
    op.drop_index(op.f("ix_cost_rates_machine_id"), table_name="cost_rates")
    op.drop_index(op.f("ix_cost_rates_user_id"), table_name="cost_rates")
    op.drop_table("cost_rates")
