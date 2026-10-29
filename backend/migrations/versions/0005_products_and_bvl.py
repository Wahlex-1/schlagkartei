"""products and bvl reference data

Revision ID: 0005
Revises: 0004
Create Date: 2026-10-29
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects import postgresql

revision: str = "0005"
down_revision: str | None = "0004"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None

APPROVAL = ("authorized", "expired", "unknown")


def _enum(name: str, *values: str) -> sa.Enum:
    return sa.Enum(*values, name=name, native_enum=False, create_constraint=True)


def upgrade() -> None:
    op.create_table(
        "bvl_products",
        sa.Column("registration_number", sa.String(length=16), nullable=False),
        sa.Column("name", sa.String(length=200), nullable=False),
        sa.Column("formulation", sa.String(length=200), nullable=True),
        sa.Column("manufacturer", sa.String(length=200), nullable=True),
        sa.Column("status", _enum("status", *APPROVAL), nullable=False),
        sa.Column("status_note", sa.String(length=200), nullable=True),
        sa.Column("first_authorized", sa.Date(), nullable=True),
        sa.Column("authorized_until", sa.Date(), nullable=True),
        sa.Column("use_by", sa.Date(), nullable=True),
        sa.Column("low_risk", sa.Boolean(), server_default=sa.text("false"), nullable=False),
        sa.Column("active_substances", postgresql.JSONB(), nullable=False),
        sa.Column("restrictions", postgresql.JSONB(), nullable=False),
        sa.Column("uses", postgresql.JSONB(), nullable=False),
        sa.PrimaryKeyConstraint("registration_number", name=op.f("pk_bvl_products")),
    )
    op.create_index("ix_bvl_products_name", "bvl_products", [sa.text("lower(name)")])
    op.create_table(
        "bvl_crops",
        sa.Column("code", sa.String(length=8), nullable=False),
        sa.Column("name", sa.String(length=200), nullable=False),
        sa.Column("groups", postgresql.ARRAY(sa.String(length=8)), nullable=False),
        sa.PrimaryKeyConstraint("code", name=op.f("pk_bvl_crops")),
    )
    op.create_table(
        "bvl_restrictions",
        sa.Column("code", sa.String(length=16), nullable=False),
        sa.Column("text", sa.Text(), nullable=False),
        sa.PrimaryKeyConstraint("code", name=op.f("pk_bvl_restrictions")),
    )
    op.create_table(
        "bvl_state",
        sa.Column("id", sa.Integer(), nullable=False),
        sa.Column("data_as_of", sa.DateTime(timezone=True), nullable=False),
        sa.Column(
            "synced_at", sa.DateTime(timezone=True), server_default=sa.text("now()"), nullable=False
        ),
        sa.Column("products", sa.Integer(), nullable=False),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_bvl_state")),
    )
    op.create_table(
        "products",
        sa.Column("kind", _enum("kind", "ppp", "fertilizer", "other"), nullable=False),
        sa.Column("name", sa.String(length=200), nullable=False),
        sa.Column("registration_number", sa.String(length=16), nullable=True),
        sa.Column("manufacturer", sa.String(length=200), nullable=True),
        sa.Column("unit", _enum("unit", "l", "kg", "pcs"), nullable=False),
        sa.Column("source", _enum("source", "bvl", "manual"), nullable=False),
        sa.Column("approval_status", _enum("approval_status", *APPROVAL), nullable=True),
        sa.Column("authorized_until", sa.Date(), nullable=True),
        sa.Column("use_by", sa.Date(), nullable=True),
        sa.Column(
            "active_substances",
            postgresql.JSONB(),
            server_default=sa.text("'[]'::jsonb"),
            nullable=False,
        ),
        sa.Column(
            "restrictions",
            postgresql.JSONB(),
            server_default=sa.text("'[]'::jsonb"),
            nullable=False,
        ),
        sa.Column(
            "uses", postgresql.JSONB(), server_default=sa.text("'[]'::jsonb"), nullable=False
        ),
        sa.Column("bvl_synced_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("notes", sa.Text(), nullable=True),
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
        sa.PrimaryKeyConstraint("id", name=op.f("pk_products")),
        sa.UniqueConstraint("server_seq", name=op.f("uq_products_server_seq")),
    )
    op.create_index(
        "uq_products_registration_number",
        "products",
        ["registration_number"],
        unique=True,
        postgresql_where=sa.text("active AND registration_number IS NOT NULL"),
    )


def downgrade() -> None:
    op.drop_index(
        "uq_products_registration_number",
        table_name="products",
        postgresql_where=sa.text("active AND registration_number IS NOT NULL"),
    )
    op.drop_table("products")
    op.drop_table("bvl_state")
    op.drop_table("bvl_restrictions")
    op.drop_table("bvl_crops")
    op.drop_index("ix_bvl_products_name", table_name="bvl_products")
    op.drop_table("bvl_products")
