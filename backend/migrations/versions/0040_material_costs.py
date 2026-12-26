"""Fertiliser consumption from the stock, density and fixed product prices (ADR-110).

Records that exist already keep `books_stock` false: their consumption is not
booked afterwards, which would silently change today's stock.

Revision ID: 0040
Revises: 0038
Create Date: 2026-12-26
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "0040"
down_revision: str | None = "0038"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.add_column(
        "products", sa.Column("density_kg_per_l", sa.Numeric(precision=6, scale=3), nullable=True)
    )
    op.add_column(
        "fertiliser_records",
        sa.Column("books_stock", sa.Boolean(), server_default=sa.text("false"), nullable=False),
    )
    op.add_column("stock_movements", sa.Column("fertiliser_record_id", sa.Uuid(), nullable=True))
    op.create_foreign_key(
        op.f("fk_stock_movements_fertiliser_record_id_fertiliser_records"),
        "stock_movements",
        "fertiliser_records",
        ["fertiliser_record_id"],
        ["id"],
    )
    # One movement per record at most: the consumption can never be booked twice.
    op.create_index(
        op.f("ix_stock_movements_fertiliser_record_id"),
        "stock_movements",
        ["fertiliser_record_id"],
        unique=True,
    )
    op.create_table(
        "product_prices",
        sa.Column("product_id", sa.Uuid(), nullable=False),
        sa.Column("price", sa.Numeric(precision=10, scale=4), nullable=False),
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
        sa.ForeignKeyConstraint(
            ["product_id"], ["products.id"], name=op.f("fk_product_prices_product_id_products")
        ),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_product_prices")),
        sa.UniqueConstraint("server_seq", name=op.f("uq_product_prices_server_seq")),
    )
    op.create_index(op.f("ix_product_prices_product_id"), "product_prices", ["product_id"])


def downgrade() -> None:
    op.drop_index(op.f("ix_product_prices_product_id"), table_name="product_prices")
    op.drop_table("product_prices")
    op.drop_index(op.f("ix_stock_movements_fertiliser_record_id"), table_name="stock_movements")
    op.drop_constraint(
        op.f("fk_stock_movements_fertiliser_record_id_fertiliser_records"),
        "stock_movements",
        type_="foreignkey",
    )
    op.drop_column("stock_movements", "fertiliser_record_id")
    op.drop_column("fertiliser_records", "books_stock")
    op.drop_column("products", "density_kg_per_l")
