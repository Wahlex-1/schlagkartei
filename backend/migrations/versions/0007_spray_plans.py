"""spray plans

Revision ID: 0007
Revises: 0006
Create Date: 2026-10-31
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "0007"
down_revision: str | None = "0006"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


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
        sa.Column(
            "server_seq",
            sa.BigInteger(),
            server_default=sa.text("nextval('server_seq')"),
            nullable=False,
        ),
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
    ]


def upgrade() -> None:
    op.create_table(
        "spray_plans",
        sa.Column("planned_date", sa.Date(), nullable=False),
        sa.Column("plot_ids", sa.ARRAY(sa.Uuid()), nullable=False),
        sa.Column(
            "treated_share_pct", sa.Numeric(5, 2), server_default=sa.text("100"), nullable=False
        ),
        sa.Column("water_l_per_ha", sa.Numeric(7, 1), nullable=False),
        sa.Column("tank_volume_l", sa.Numeric(7, 1), nullable=False),
        sa.Column("notes", sa.Text(), nullable=True),
        sa.Column(
            "status",
            sa.Enum(
                "draft",
                "released",
                "done",
                name="status",
                native_enum=False,
                create_constraint=True,
            ),
            server_default=sa.text("'draft'"),
            nullable=False,
        ),
        *_master_columns(),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_spray_plans")),
        sa.UniqueConstraint("server_seq", name=op.f("uq_spray_plans_server_seq")),
    )
    op.create_index(op.f("ix_spray_plans_planned_date"), "spray_plans", ["planned_date"])
    op.create_table(
        "spray_plan_items",
        sa.Column("plan_id", sa.Uuid(), nullable=False),
        sa.Column("product_id", sa.Uuid(), nullable=False),
        sa.Column("dose_per_ha", sa.Numeric(10, 4), nullable=False),
        sa.Column("position", sa.Integer(), server_default=sa.text("0"), nullable=False),
        *_master_columns(),
        sa.ForeignKeyConstraint(
            ["plan_id"], ["spray_plans.id"], name=op.f("fk_spray_plan_items_plan_id_spray_plans")
        ),
        sa.ForeignKeyConstraint(
            ["product_id"], ["products.id"], name=op.f("fk_spray_plan_items_product_id_products")
        ),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_spray_plan_items")),
        sa.UniqueConstraint("server_seq", name=op.f("uq_spray_plan_items_server_seq")),
    )
    op.create_index(op.f("ix_spray_plan_items_plan_id"), "spray_plan_items", ["plan_id"])


def downgrade() -> None:
    op.drop_index(op.f("ix_spray_plan_items_plan_id"), table_name="spray_plan_items")
    op.drop_table("spray_plan_items")
    op.drop_index(op.f("ix_spray_plans_planned_date"), table_name="spray_plans")
    op.drop_table("spray_plans")
