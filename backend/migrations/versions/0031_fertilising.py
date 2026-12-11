"""fertiliser needs, plans, records, nitrate areas and fertiliser content (ADR-091)

Revision ID: 0031
Revises: 0030
Create Date: 2026-12-11
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects import postgresql

revision: str = "0031"
down_revision: str | None = "0030"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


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
        *_synced_columns(),
    ]


def _keys(table: str) -> list[sa.Constraint]:
    return [
        sa.PrimaryKeyConstraint("id", name=op.f(f"pk_{table}")),
        sa.UniqueConstraint("server_seq", name=op.f(f"uq_{table}_server_seq")),
    ]


def _enum(name: str, *values: str) -> sa.Enum:
    return sa.Enum(*values, name=name, native_enum=False, create_constraint=True)


def upgrade() -> None:
    for column in ("n_per_dt", "p2o5_per_dt", "k2o_per_dt"):
        op.add_column(
            "products", sa.Column(column, sa.Numeric(precision=8, scale=3), nullable=True)
        )
    op.add_column(
        "products", sa.Column("n_effect_pct", sa.Numeric(precision=5, scale=1), nullable=True)
    )
    op.add_column(
        "products",
        sa.Column("solid_organic", sa.Boolean(), server_default=sa.text("false"), nullable=False),
    )

    op.create_table(
        "fertiliser_needs",
        sa.Column("season", sa.Integer(), nullable=False),
        sa.Column("name", sa.String(length=200), nullable=False),
        sa.Column(
            "kind",
            _enum("need_kind", "vineyard", "arable", "grassland", "field_forage", "catch_crop"),
            nullable=False,
        ),
        sa.Column("plot_ids", postgresql.ARRAY(sa.Uuid()), nullable=False),
        sa.Column("inputs", postgresql.JSONB(astext_type=sa.Text()), nullable=False),
        sa.Column("n_limit_override", sa.Numeric(precision=7, scale=1), nullable=True),
        sa.Column("p2o5_override", sa.Numeric(precision=7, scale=1), nullable=True),
        sa.Column("determined_on", sa.Date(), nullable=True),
        sa.Column("notes", sa.Text(), nullable=True),
        *_master_columns(),
        *_keys("fertiliser_needs"),
    )
    op.create_index(op.f("ix_fertiliser_needs_season"), "fertiliser_needs", ["season"])

    op.create_table(
        "fertiliser_plans",
        sa.Column("planned_date", sa.Date(), nullable=False),
        sa.Column("plot_ids", postgresql.ARRAY(sa.Uuid()), nullable=False),
        sa.Column("product_id", sa.Uuid(), nullable=False),
        sa.Column("amount_kg_per_ha", sa.Numeric(precision=9, scale=2), nullable=False),
        sa.Column("notes", sa.Text(), nullable=True),
        sa.Column(
            "status",
            _enum("fertiliser_plan_status", "draft", "released", "done"),
            server_default=sa.text("'draft'"),
            nullable=False,
        ),
        *_master_columns(),
        sa.ForeignKeyConstraint(
            ["product_id"], ["products.id"], name=op.f("fk_fertiliser_plans_product_id_products")
        ),
        *_keys("fertiliser_plans"),
    )
    op.create_index(op.f("ix_fertiliser_plans_planned_date"), "fertiliser_plans", ["planned_date"])

    table = "fertiliser_records"
    op.create_table(
        table,
        sa.Column("plot_id", sa.Uuid(), nullable=False),
        sa.Column("product_id", sa.Uuid(), nullable=False),
        sa.Column("applied_on", sa.Date(), nullable=False),
        sa.Column("season", sa.Integer(), nullable=False),
        sa.Column("amount_kg_per_ha", sa.Numeric(precision=9, scale=2), nullable=False),
        sa.Column("area_m2", sa.Numeric(precision=12, scale=1), nullable=False),
        sa.Column("plan_id", sa.Uuid(), nullable=True),
        sa.Column("task_id", sa.Uuid(), nullable=True),
        sa.Column("applicator_user_id", sa.Uuid(), nullable=False),
        sa.Column("notes", sa.Text(), nullable=True),
        sa.Column("product_name", sa.String(length=200), nullable=False),
        sa.Column("n_per_dt", sa.Numeric(precision=8, scale=3), nullable=False),
        sa.Column("n_effect_pct", sa.Numeric(precision=5, scale=1), nullable=False),
        sa.Column("p2o5_per_dt", sa.Numeric(precision=8, scale=3), nullable=False),
        sa.Column("k2o_per_dt", sa.Numeric(precision=8, scale=3), nullable=False),
        sa.Column("is_reversal", sa.Boolean(), server_default=sa.text("false"), nullable=False),
        sa.Column("created_by", sa.Uuid(), nullable=False),
        sa.Column("device_id", sa.Uuid(), nullable=True),
        sa.Column("corrects_id", sa.Uuid(), nullable=True),
        *_synced_columns(),
        sa.ForeignKeyConstraint(["plot_id"], ["plots.id"], name=op.f(f"fk_{table}_plot_id_plots")),
        sa.ForeignKeyConstraint(
            ["product_id"], ["products.id"], name=op.f(f"fk_{table}_product_id_products")
        ),
        sa.ForeignKeyConstraint(
            ["plan_id"], ["fertiliser_plans.id"], name=op.f(f"fk_{table}_plan_id_fertiliser_plans")
        ),
        sa.ForeignKeyConstraint(["task_id"], ["tasks.id"], name=op.f(f"fk_{table}_task_id_tasks")),
        sa.ForeignKeyConstraint(
            ["applicator_user_id"],
            ["users.id"],
            name=op.f(f"fk_{table}_applicator_user_id_users"),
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
        *_keys(table),
    )
    for column in ("plot_id", "product_id", "applied_on", "season"):
        op.create_index(op.f(f"ix_{table}_{column}"), table, [column])
    # Records are append-only (CLAUDE.md rule 2), see migration 0003.
    op.execute(
        f"CREATE TRIGGER {table}_append_only BEFORE UPDATE OR DELETE ON {table} "
        "FOR EACH ROW EXECUTE FUNCTION forbid_movement_change()"
    )

    op.create_table(
        "fertiliser_zones",
        sa.Column("plot_id", sa.Uuid(), nullable=False),
        sa.Column("nitrate_share", sa.Numeric(precision=4, scale=3), nullable=True),
        sa.Column("phosphate_share", sa.Numeric(precision=4, scale=3), nullable=True),
        sa.Column("checked_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("nitrate_override", sa.Boolean(), nullable=True),
        sa.Column("phosphate_override", sa.Boolean(), nullable=True),
        sa.Column(
            "updated_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.ForeignKeyConstraint(
            ["plot_id"], ["plots.id"], name=op.f("fk_fertiliser_zones_plot_id_plots")
        ),
        sa.PrimaryKeyConstraint("plot_id", name=op.f("pk_fertiliser_zones")),
    )

    op.add_column("tasks", sa.Column("fertiliser_plan_id", sa.Uuid(), nullable=True))
    op.create_foreign_key(
        op.f("fk_tasks_fertiliser_plan_id_fertiliser_plans"),
        "tasks",
        "fertiliser_plans",
        ["fertiliser_plan_id"],
        ["id"],
    )
    op.create_unique_constraint(
        op.f("uq_tasks_fertiliser_plan_id"), "tasks", ["fertiliser_plan_id"]
    )


def downgrade() -> None:
    op.drop_constraint(op.f("uq_tasks_fertiliser_plan_id"), "tasks", type_="unique")
    op.drop_constraint(
        op.f("fk_tasks_fertiliser_plan_id_fertiliser_plans"), "tasks", type_="foreignkey"
    )
    op.drop_column("tasks", "fertiliser_plan_id")
    op.drop_table("fertiliser_zones")
    op.execute("DROP TRIGGER fertiliser_records_append_only ON fertiliser_records")
    op.drop_table("fertiliser_records")
    op.drop_table("fertiliser_plans")
    op.drop_table("fertiliser_needs")
    for column in ("solid_organic", "n_effect_pct", "k2o_per_dt", "p2o5_per_dt", "n_per_dt"):
        op.drop_column("products", column)
