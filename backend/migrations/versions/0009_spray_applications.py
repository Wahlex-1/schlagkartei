"""spray applications

Revision ID: 0009
Revises: 0008
Create Date: 2026-10-31
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "0009"
down_revision: str | None = "0008"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None

APPEND_ONLY = ("spray_applications", "spray_application_plots", "spray_application_items")


def _synced_columns() -> list[sa.Column[object]]:
    return [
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
    op.create_table(
        "spray_applications",
        sa.Column("plan_id", sa.Uuid(), nullable=True),
        sa.Column("applicator_user_id", sa.Uuid(), nullable=False),
        sa.Column("started_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("ended_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("bbch_stage", sa.String(length=2), nullable=False),
        sa.Column("water_l_per_ha", sa.Numeric(7, 1), nullable=True),
        sa.Column("target", sa.String(length=200), nullable=True),
        sa.Column("weather_note", sa.String(length=500), nullable=True),
        sa.Column("notes", sa.Text(), nullable=True),
        sa.Column("is_reversal", sa.Boolean(), server_default=sa.text("false"), nullable=False),
        sa.Column("created_by", sa.Uuid(), nullable=False),
        sa.Column("device_id", sa.Uuid(), nullable=True),
        sa.Column("corrects_id", sa.Uuid(), nullable=True),
        *_synced_columns(),
        sa.ForeignKeyConstraint(
            ["plan_id"], ["spray_plans.id"], name=op.f("fk_spray_applications_plan_id_spray_plans")
        ),
        sa.ForeignKeyConstraint(
            ["applicator_user_id"],
            ["users.id"],
            name=op.f("fk_spray_applications_applicator_user_id_users"),
        ),
        sa.ForeignKeyConstraint(
            ["created_by"], ["users.id"], name=op.f("fk_spray_applications_created_by_users")
        ),
        sa.ForeignKeyConstraint(
            ["device_id"], ["devices.id"], name=op.f("fk_spray_applications_device_id_devices")
        ),
        sa.ForeignKeyConstraint(
            ["corrects_id"],
            ["spray_applications.id"],
            name=op.f("fk_spray_applications_corrects_id_spray_applications"),
        ),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_spray_applications")),
        sa.UniqueConstraint("server_seq", name=op.f("uq_spray_applications_server_seq")),
    )
    op.create_index(op.f("ix_spray_applications_plan_id"), "spray_applications", ["plan_id"])
    op.create_index(op.f("ix_spray_applications_started_at"), "spray_applications", ["started_at"])
    op.create_table(
        "spray_application_plots",
        sa.Column("application_id", sa.Uuid(), nullable=False),
        sa.Column("plot_id", sa.Uuid(), nullable=False),
        sa.Column("treated_area_m2", sa.Numeric(12, 1), nullable=False),
        sa.Column("crop_eppo_code", sa.String(length=8), nullable=False),
        *_synced_columns(),
        sa.ForeignKeyConstraint(
            ["application_id"],
            ["spray_applications.id"],
            name=op.f("fk_spray_application_plots_application_id_spray_applications"),
        ),
        sa.ForeignKeyConstraint(
            ["plot_id"], ["plots.id"], name=op.f("fk_spray_application_plots_plot_id_plots")
        ),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_spray_application_plots")),
        sa.UniqueConstraint("server_seq", name=op.f("uq_spray_application_plots_server_seq")),
    )
    op.create_index(
        op.f("ix_spray_application_plots_application_id"),
        "spray_application_plots",
        ["application_id"],
    )
    op.create_index(
        op.f("ix_spray_application_plots_plot_id"), "spray_application_plots", ["plot_id"]
    )
    op.create_table(
        "spray_application_items",
        sa.Column("application_id", sa.Uuid(), nullable=False),
        sa.Column("product_id", sa.Uuid(), nullable=False),
        sa.Column("dose_per_ha", sa.Numeric(10, 4), nullable=False),
        sa.Column("total_quantity", sa.Numeric(12, 3), nullable=False),
        sa.Column("product_name", sa.String(length=200), nullable=False),
        sa.Column("registration_number", sa.String(length=16), nullable=True),
        *_synced_columns(),
        sa.ForeignKeyConstraint(
            ["application_id"],
            ["spray_applications.id"],
            name=op.f("fk_spray_application_items_application_id_spray_applications"),
        ),
        sa.ForeignKeyConstraint(
            ["product_id"],
            ["products.id"],
            name=op.f("fk_spray_application_items_product_id_products"),
        ),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_spray_application_items")),
        sa.UniqueConstraint("server_seq", name=op.f("uq_spray_application_items_server_seq")),
    )
    op.create_index(
        op.f("ix_spray_application_items_application_id"),
        "spray_application_items",
        ["application_id"],
    )
    op.create_index(
        op.f("ix_spray_application_items_product_id"), "spray_application_items", ["product_id"]
    )
    op.add_column("stock_movements", sa.Column("spray_application_id", sa.Uuid(), nullable=True))
    op.create_foreign_key(
        op.f("fk_stock_movements_spray_application_id_spray_applications"),
        "stock_movements",
        "spray_applications",
        ["spray_application_id"],
        ["id"],
    )
    op.create_index(
        op.f("ix_stock_movements_spray_application_id"),
        "stock_movements",
        ["spray_application_id"],
    )
    # Records are append-only (CLAUDE.md rule 2), see migration 0003.
    for table in APPEND_ONLY:
        op.execute(
            f"CREATE TRIGGER {table}_append_only BEFORE UPDATE OR DELETE ON {table} "
            "FOR EACH ROW EXECUTE FUNCTION forbid_movement_change()"
        )


def downgrade() -> None:
    for table in APPEND_ONLY:
        op.execute(f"DROP TRIGGER {table}_append_only ON {table}")
    op.drop_index(op.f("ix_stock_movements_spray_application_id"), table_name="stock_movements")
    op.drop_constraint(
        op.f("fk_stock_movements_spray_application_id_spray_applications"),
        "stock_movements",
        type_="foreignkey",
    )
    op.drop_column("stock_movements", "spray_application_id")
    op.drop_table("spray_application_items")
    op.drop_table("spray_application_plots")
    op.drop_table("spray_applications")
