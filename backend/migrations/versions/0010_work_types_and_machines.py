"""work types and machines

Revision ID: 0010
Revises: 0009
Create Date: 2026-10-31
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects import postgresql

from app.ids import uuid7

revision: str = "0010"
down_revision: str | None = "0009"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None

# Start list chosen by the farm manager (ADR-030); editable afterwards.
# (key, category, counts_area, German, English)
START_LIST = [
    ("pruning", "manual", True, "Rebschnitt", "Pruning"),
    ("wood_removal", "manual", True, "Rebholz ausräumen", "Removing prunings"),
    ("tying", "manual", True, "Biegen/Anbinden", "Bending/tying"),
    ("shoot_thinning", "manual", True, "Ausbrechen", "Shoot thinning"),
    ("tucking", "manual", True, "Heften", "Tucking"),
    ("leaf_removal_hand", "manual", True, "Entblättern (Hand)", "Leaf removal (hand)"),
    ("crop_thinning", "manual", True, "Ertragsregulierung", "Crop thinning"),
    ("planting", "manual", True, "Pflanzen/Nachpflanzen", "Planting/replanting"),
    ("trellis", "manual", True, "Drahtrahmen", "Trellis work"),
    ("pre_pruning", "machine", True, "Vorschneiden", "Pre-pruning"),
    ("mulching", "machine", True, "Mulchen", "Mulching"),
    ("tillage", "machine", True, "Bodenbearbeitung", "Tillage"),
    ("under_vine", "machine", True, "Unterstockpflege", "Under-vine work"),
    ("hedging", "machine", True, "Laubschneiden", "Hedging"),
    (
        "leaf_removal_machine",
        "machine",
        True,
        "Entblättern (Maschine)",
        "Leaf removal (machine)",
    ),
    ("fertilising", "machine", True, "Düngung", "Fertilising"),
    ("sowing", "machine", True, "Aussaat", "Sowing"),
    ("plant_protection", "spray", True, "Pflanzenschutz", "Plant protection"),
    ("herbicide", "spray", True, "Herbizid", "Herbicide"),
    ("hand_harvest", "harvest", True, "Handlese", "Hand harvest"),
    ("machine_harvest", "harvest", True, "Maschinenlese", "Machine harvest"),
    ("arable_harvest", "harvest", True, "Ernte (Acker)", "Harvest (arable)"),
    ("transport", "other", False, "Transport", "Transport"),
    ("workshop", "other", False, "Werkstatt", "Workshop"),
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
    work_types = op.create_table(
        "work_types",
        sa.Column("key", sa.String(length=50), nullable=True),
        sa.Column("name_l10n", postgresql.JSONB(astext_type=sa.Text()), nullable=False),
        sa.Column(
            "category",
            sa.Enum(
                "manual",
                "machine",
                "spray",
                "harvest",
                "other",
                name="category",
                native_enum=False,
                create_constraint=True,
            ),
            nullable=False,
        ),
        sa.Column("counts_area", sa.Boolean(), server_default=sa.text("true"), nullable=False),
        *_master_columns(),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_work_types")),
        sa.UniqueConstraint("server_seq", name=op.f("uq_work_types_server_seq")),
    )
    op.create_index(
        "uq_work_types_key",
        "work_types",
        ["key"],
        unique=True,
        postgresql_where=sa.text("key IS NOT NULL"),
    )
    op.create_table(
        "machines",
        sa.Column("name", sa.String(length=100), nullable=False),
        sa.Column(
            "kind",
            sa.Enum(
                "tractor",
                "implement",
                "sprayer",
                "harvester",
                "vehicle",
                "other",
                name="kind",
                native_enum=False,
                create_constraint=True,
            ),
            nullable=True,
        ),
        sa.Column("hour_meter_start", sa.Numeric(8, 1), nullable=True),
        sa.Column("purchase_date", sa.Date(), nullable=True),
        sa.Column("purchase_price", sa.Numeric(12, 2), nullable=True),
        sa.Column("service_life_years", sa.Integer(), nullable=True),
        sa.Column("notes", sa.Text(), nullable=True),
        *_master_columns(),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_machines")),
        sa.UniqueConstraint("server_seq", name=op.f("uq_machines_server_seq")),
    )
    op.bulk_insert(
        work_types,
        [
            {
                "id": uuid7(),
                "key": key,
                "category": category,
                "counts_area": counts_area,
                "name_l10n": {"de": de, "en": en},
            }
            for key, category, counts_area, de, en in START_LIST
        ],
    )


def downgrade() -> None:
    op.drop_table("machines")
    op.drop_index("uq_work_types_key", table_name="work_types")
    op.drop_table("work_types")
