"""land parcels, lessors, leases, plough swaps and agreements (ADR-089)

Revision ID: 0030
Revises: 0029
Create Date: 2026-12-10
"""

from collections.abc import Sequence

import geoalchemy2
import sqlalchemy as sa
from alembic import op

revision: str = "0030"
down_revision: str | None = "0029"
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


def _keys(table: str) -> list[sa.Constraint]:
    return [
        sa.PrimaryKeyConstraint("id", name=op.f(f"pk_{table}")),
        sa.UniqueConstraint("server_seq", name=op.f(f"uq_{table}_server_seq")),
    ]


def _enum(name: str, *values: str) -> sa.Enum:
    return sa.Enum(*values, name=name, native_enum=False, create_constraint=True)


def upgrade() -> None:
    op.create_table(
        "land_parcels",
        sa.Column("cadastral_parcel_id", sa.String(length=20), nullable=True),
        sa.Column("district_number", sa.String(length=8), nullable=False),
        sa.Column("district", sa.String(length=200), nullable=False),
        sa.Column("flur", sa.Integer(), server_default=sa.text("0"), nullable=False),
        sa.Column("parcel_number", sa.String(length=32), nullable=False),
        sa.Column("area_m2", sa.Numeric(precision=12, scale=1), nullable=True),
        sa.Column(
            "tenure", _enum("tenure", "owned", "leased", "swapped_in", "other"), nullable=False
        ),
        sa.Column("note", sa.Text(), nullable=True),
        sa.Column(
            "geometry",
            geoalchemy2.types.Geometry(
                geometry_type="MULTIPOLYGON",
                srid=4326,
                dimension=2,
                from_text="ST_GeomFromEWKT",
                name="geometry",
            ),
            nullable=True,
        ),
        *_master_columns(),
        *_keys("land_parcels"),
    )
    op.create_index(
        op.f("ix_land_parcels_cadastral_parcel_id"), "land_parcels", ["cadastral_parcel_id"]
    )
    op.create_table(
        "lessors",
        sa.Column("name", sa.String(length=200), nullable=False),
        sa.Column("address", sa.String(length=500), nullable=True),
        sa.Column("phone", sa.String(length=100), nullable=True),
        sa.Column("email", sa.String(length=200), nullable=True),
        sa.Column("note", sa.Text(), nullable=True),
        *_master_columns(),
        *_keys("lessors"),
    )
    op.create_table(
        "agreements",
        sa.Column("kind", _enum("agreement_kind", "written", "oral"), nullable=False),
        sa.Column("title", sa.String(length=200), nullable=False),
        sa.Column("partner", sa.String(length=300), nullable=True),
        sa.Column("concluded_on", sa.Date(), nullable=True),
        sa.Column("note", sa.Text(), nullable=True),
        sa.Column("superseded", sa.Boolean(), server_default=sa.text("false"), nullable=False),
        *_master_columns(),
        *_keys("agreements"),
    )
    op.create_table(
        "agreement_files",
        sa.Column("agreement_id", sa.Uuid(), nullable=False),
        sa.Column("sha256", sa.String(length=64), nullable=False),
        sa.Column("filename", sa.String(length=255), nullable=False),
        sa.Column("content_type", sa.String(length=100), nullable=False),
        sa.Column("size_bytes", sa.Integer(), nullable=False),
        *_master_columns(),
        sa.ForeignKeyConstraint(
            ["agreement_id"],
            ["agreements.id"],
            name=op.f("fk_agreement_files_agreement_id_agreements"),
        ),
        *_keys("agreement_files"),
    )
    op.create_index(op.f("ix_agreement_files_agreement_id"), "agreement_files", ["agreement_id"])
    op.create_table(
        "leases",
        sa.Column("land_parcel_id", sa.Uuid(), nullable=False),
        sa.Column("lessor_id", sa.Uuid(), nullable=True),
        sa.Column("agreement_id", sa.Uuid(), nullable=True),
        sa.Column("starts_on", sa.Date(), nullable=True),
        sa.Column("ends_on", sa.Date(), nullable=True),
        sa.Column("renews_years", sa.Integer(), nullable=True),
        sa.Column("notice_months", sa.Integer(), nullable=True),
        sa.Column("rent_per_a", sa.Numeric(precision=14, scale=6), nullable=True),
        sa.Column("rent_per_year", sa.Numeric(precision=12, scale=2), nullable=True),
        sa.Column("leased_area_m2", sa.Numeric(precision=12, scale=1), nullable=True),
        sa.Column("note", sa.Text(), nullable=True),
        *_master_columns(),
        sa.ForeignKeyConstraint(
            ["land_parcel_id"],
            ["land_parcels.id"],
            name=op.f("fk_leases_land_parcel_id_land_parcels"),
        ),
        sa.ForeignKeyConstraint(
            ["lessor_id"], ["lessors.id"], name=op.f("fk_leases_lessor_id_lessors")
        ),
        sa.ForeignKeyConstraint(
            ["agreement_id"], ["agreements.id"], name=op.f("fk_leases_agreement_id_agreements")
        ),
        *_keys("leases"),
    )
    op.create_index(op.f("ix_leases_land_parcel_id"), "leases", ["land_parcel_id"])
    op.create_index(op.f("ix_leases_lessor_id"), "leases", ["lessor_id"])
    op.create_table(
        "plough_swaps",
        sa.Column("given_parcel_id", sa.Uuid(), nullable=True),
        sa.Column("received_parcel_id", sa.Uuid(), nullable=True),
        sa.Column("partner", sa.String(length=300), nullable=True),
        sa.Column("agreement_id", sa.Uuid(), nullable=True),
        sa.Column("starts_on", sa.Date(), nullable=True),
        sa.Column("ends_on", sa.Date(), nullable=True),
        sa.Column("given_area_m2", sa.Numeric(precision=12, scale=1), nullable=True),
        sa.Column("received_area_m2", sa.Numeric(precision=12, scale=1), nullable=True),
        sa.Column("compensation_per_year", sa.Numeric(precision=12, scale=2), nullable=True),
        sa.Column(
            "compensation_payer", _enum("compensation_payer", "farm", "partner"), nullable=True
        ),
        sa.Column("note", sa.Text(), nullable=True),
        *_master_columns(),
        sa.ForeignKeyConstraint(
            ["given_parcel_id"],
            ["land_parcels.id"],
            name=op.f("fk_plough_swaps_given_parcel_id_land_parcels"),
        ),
        sa.ForeignKeyConstraint(
            ["received_parcel_id"],
            ["land_parcels.id"],
            name=op.f("fk_plough_swaps_received_parcel_id_land_parcels"),
        ),
        sa.ForeignKeyConstraint(
            ["agreement_id"],
            ["agreements.id"],
            name=op.f("fk_plough_swaps_agreement_id_agreements"),
        ),
        *_keys("plough_swaps"),
    )
    op.create_index(op.f("ix_plough_swaps_given_parcel_id"), "plough_swaps", ["given_parcel_id"])
    op.create_index(
        op.f("ix_plough_swaps_received_parcel_id"), "plough_swaps", ["received_parcel_id"]
    )


def downgrade() -> None:
    op.drop_table("plough_swaps")
    op.drop_table("leases")
    op.drop_table("agreement_files")
    op.drop_table("agreements")
    op.drop_table("lessors")
    op.drop_table("land_parcels")
