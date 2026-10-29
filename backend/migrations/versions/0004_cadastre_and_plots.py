"""cadastre and plots

Revision ID: 0004
Revises: 0003
Create Date: 2026-10-29
"""

from collections.abc import Sequence

import geoalchemy2
import sqlalchemy as sa
from alembic import op

revision: str = "0004"
down_revision: str | None = "0003"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    # GeoAlchemy2 creates the GiST index of each geometry column together with its table.
    op.create_table(
        "districts",
        sa.Column("number", sa.String(length=8), nullable=False),
        sa.Column("name", sa.String(length=200), nullable=False),
        sa.Column("county", sa.String(length=200), nullable=False),
        sa.Column("ars", sa.String(length=12), nullable=False),
        sa.Column(
            "geometry",
            geoalchemy2.types.Geometry(
                geometry_type="MULTIPOLYGON",
                srid=4326,
                dimension=2,
                from_text="ST_GeomFromEWKT",
                name="geometry",
                nullable=False,
            ),
            nullable=False,
        ),
        sa.Column(
            "imported_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.PrimaryKeyConstraint("number", name=op.f("pk_districts")),
    )
    op.create_index(op.f("ix_districts_name"), "districts", ["name"], unique=False)
    op.create_table(
        "varieties",
        sa.Column("name", sa.String(length=100), nullable=False),
        sa.Column(
            "color",
            sa.Enum("white", "red", name="color", native_enum=False, create_constraint=True),
            nullable=False,
        ),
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
        sa.PrimaryKeyConstraint("id", name=op.f("pk_varieties")),
        sa.UniqueConstraint("name", name=op.f("uq_varieties_name")),
        sa.UniqueConstraint("server_seq", name=op.f("uq_varieties_server_seq")),
    )
    op.create_table(
        "cadastral_parcels",
        sa.Column("id", sa.String(length=20), nullable=False),
        sa.Column("district_number", sa.String(length=8), nullable=False),
        sa.Column("flur", sa.Integer(), nullable=False),
        sa.Column("numerator", sa.Integer(), nullable=False),
        sa.Column("denominator", sa.Integer(), nullable=True),
        sa.Column("label", sa.String(length=32), nullable=False),
        sa.Column("area_m2_official", sa.Numeric(precision=12, scale=1), nullable=False),
        sa.Column(
            "geometry",
            geoalchemy2.types.Geometry(
                geometry_type="MULTIPOLYGON",
                srid=4326,
                dimension=2,
                from_text="ST_GeomFromEWKT",
                name="geometry",
                nullable=False,
            ),
            nullable=False,
        ),
        sa.Column(
            "imported_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.ForeignKeyConstraint(
            ["district_number"],
            ["districts.number"],
            name=op.f("fk_cadastral_parcels_district_number_districts"),
        ),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_cadastral_parcels")),
    )
    op.create_index(
        "ix_cadastral_parcels_district_label",
        "cadastral_parcels",
        ["district_number", "label"],
        unique=False,
    )
    op.create_table(
        "plots",
        sa.Column("name", sa.String(length=200), nullable=False),
        sa.Column(
            "kind",
            sa.Enum("vineyard", "arable", name="kind", native_enum=False, create_constraint=True),
            nullable=False,
        ),
        sa.Column(
            "geometry",
            geoalchemy2.types.Geometry(
                geometry_type="MULTIPOLYGON",
                srid=4326,
                dimension=2,
                from_text="ST_GeomFromEWKT",
                name="geometry",
                nullable=False,
            ),
            nullable=False,
        ),
        sa.Column("area_m2_calc", sa.Numeric(precision=12, scale=1), nullable=False),
        sa.Column("area_m2_official", sa.Numeric(precision=12, scale=1), nullable=True),
        sa.Column("variety_id", sa.Uuid(), nullable=True),
        sa.Column("rootstock", sa.String(length=100), nullable=True),
        sa.Column("planting_year", sa.Integer(), nullable=True),
        sa.Column("row_spacing_m", sa.Numeric(precision=5, scale=2), nullable=True),
        sa.Column("vine_spacing_m", sa.Numeric(precision=5, scale=2), nullable=True),
        sa.Column("row_count", sa.Integer(), nullable=True),
        sa.Column("row_azimuth_deg", sa.Numeric(precision=4, scale=1), nullable=True),
        sa.Column("training_system", sa.String(length=100), nullable=True),
        sa.Column("crop_eppo_code", sa.String(length=6), nullable=True),
        sa.Column(
            "status",
            sa.Enum("active", "cleared", name="status", native_enum=False, create_constraint=True),
            server_default=sa.text("'active'"),
            nullable=False,
        ),
        sa.Column("valid_from", sa.Date(), nullable=False),
        sa.Column("valid_to", sa.Date(), nullable=True),
        sa.Column("predecessor_id", sa.Uuid(), nullable=True),
        sa.Column(
            "geometry_needs_review", sa.Boolean(), server_default=sa.text("false"), nullable=False
        ),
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
        sa.ForeignKeyConstraint(
            ["predecessor_id"], ["plots.id"], name=op.f("fk_plots_predecessor_id_plots")
        ),
        sa.ForeignKeyConstraint(
            ["variety_id"], ["varieties.id"], name=op.f("fk_plots_variety_id_varieties")
        ),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_plots")),
        sa.UniqueConstraint("server_seq", name=op.f("uq_plots_server_seq")),
    )
    op.create_table(
        "plot_crops",
        sa.Column("plot_id", sa.Uuid(), nullable=False),
        sa.Column("season", sa.Integer(), nullable=False),
        sa.Column("crop_eppo_code", sa.String(length=6), nullable=False),
        sa.Column("crop_name", sa.String(length=200), nullable=False),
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
        sa.ForeignKeyConstraint(
            ["plot_id"], ["plots.id"], name=op.f("fk_plot_crops_plot_id_plots")
        ),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_plot_crops")),
        sa.UniqueConstraint("server_seq", name=op.f("uq_plot_crops_server_seq")),
    )
    op.create_index(op.f("ix_plot_crops_plot_id"), "plot_crops", ["plot_id"], unique=False)
    op.create_index(
        "uq_plot_crops_plot_season",
        "plot_crops",
        ["plot_id", "season"],
        unique=True,
        postgresql_where=sa.text("active"),
    )
    op.create_table(
        "plot_parcels",
        sa.Column("plot_id", sa.Uuid(), nullable=False),
        sa.Column("cadastral_parcel_id", sa.String(length=20), nullable=True),
        sa.Column("district_number", sa.String(length=8), nullable=False),
        sa.Column("district", sa.String(length=200), nullable=False),
        sa.Column("flur", sa.Integer(), server_default=sa.text("0"), nullable=False),
        sa.Column("parcel_number", sa.String(length=32), nullable=False),
        sa.Column("parcel_area_m2", sa.Numeric(precision=12, scale=1), nullable=True),
        sa.Column("share_m2", sa.Numeric(precision=12, scale=1), nullable=False),
        sa.Column("site_name", sa.String(length=200), nullable=True),
        sa.Column("site_number", sa.String(length=16), nullable=True),
        sa.Column("owned", sa.Boolean(), nullable=True),
        sa.Column("cooperative_delivery", sa.Boolean(), nullable=True),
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
        sa.ForeignKeyConstraint(
            ["plot_id"], ["plots.id"], name=op.f("fk_plot_parcels_plot_id_plots")
        ),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_plot_parcels")),
        sa.UniqueConstraint("server_seq", name=op.f("uq_plot_parcels_server_seq")),
    )
    op.create_index(op.f("ix_plot_parcels_plot_id"), "plot_parcels", ["plot_id"], unique=False)


def downgrade() -> None:
    op.drop_index(op.f("ix_plot_parcels_plot_id"), table_name="plot_parcels")
    op.drop_table("plot_parcels")
    op.drop_index(
        "uq_plot_crops_plot_season", table_name="plot_crops", postgresql_where=sa.text("active")
    )
    op.drop_index(op.f("ix_plot_crops_plot_id"), table_name="plot_crops")
    op.drop_table("plot_crops")
    op.drop_table("plots")
    op.drop_index("ix_cadastral_parcels_district_label", table_name="cadastral_parcels")
    op.drop_table("cadastral_parcels")
    op.drop_table("varieties")
    op.drop_index(op.f("ix_districts_name"), table_name="districts")
    op.drop_table("districts")
