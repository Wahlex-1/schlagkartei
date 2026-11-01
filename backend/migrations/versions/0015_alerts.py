"""alerts with subtypes, events and photos

Revision ID: 0015
Revises: 0014
Create Date: 2026-11-01
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects import postgresql

from app.ids import uuid7

revision: str = "0015"
down_revision: str | None = "0014"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None

CATEGORIES = ("disease", "pest", "damage", "infrastructure", "other")

# Proposal for the start; admin corrects the list in the app (ADR-038).
START_LIST = [
    ("disease", "Peronospora", "Downy mildew"),
    ("disease", "Oidium", "Powdery mildew"),
    ("disease", "Botrytis", "Botrytis"),
    ("disease", "Schwarzfäule", "Black rot"),
    ("disease", "Esca/Holzkrankheiten", "Esca/trunk diseases"),
    ("disease", "Roter Brenner", "Rotbrenner"),
    ("disease", "Schwarzholzkrankheit", "Bois noir"),
    ("pest", "Traubenwickler", "Grape moth"),
    ("pest", "Kirschessigfliege", "Spotted wing drosophila"),
    ("pest", "Spinnmilben", "Spider mites"),
    ("pest", "Kräuselmilbe", "Grape rust mite"),
    ("pest", "Pockenmilbe", "Grape erineum mite"),
    ("pest", "Rhombenspanner", "Peacock moth"),
    ("pest", "Zikaden", "Leafhoppers"),
    ("pest", "Wespen", "Wasps"),
    ("damage", "Hagel", "Hail"),
    ("damage", "Frost", "Frost"),
    ("damage", "Sturm", "Storm"),
    ("damage", "Wildschaden", "Game damage"),
    ("damage", "Vogelfraß", "Bird damage"),
    ("damage", "Sonnenbrand", "Sunburn"),
    ("damage", "Trockenstress", "Drought stress"),
    ("infrastructure", "Pfahl", "Post"),
    ("infrastructure", "Draht", "Wire"),
    ("infrastructure", "Anker", "Anchor"),
    ("infrastructure", "Zaun/Netz", "Fence/net"),
    ("infrastructure", "Bewässerung", "Irrigation"),
    ("infrastructure", "Weg", "Path"),
]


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


def _movement(table: str, *columns: sa.Column[object], fks: list[sa.ForeignKeyConstraint]) -> None:
    op.create_table(
        table,
        *columns,
        sa.Column("is_reversal", sa.Boolean(), server_default=sa.text("false"), nullable=False),
        sa.Column("created_by", sa.Uuid(), nullable=False),
        sa.Column("device_id", sa.Uuid(), nullable=True),
        sa.Column("corrects_id", sa.Uuid(), nullable=True),
        *_synced_columns(),
        *fks,
        sa.ForeignKeyConstraint(
            ["created_by"], ["users.id"], name=op.f(f"fk_{table}_created_by_users")
        ),
        sa.ForeignKeyConstraint(
            ["device_id"], ["devices.id"], name=op.f(f"fk_{table}_device_id_devices")
        ),
        sa.ForeignKeyConstraint(
            ["corrects_id"], [f"{table}.id"], name=op.f(f"fk_{table}_corrects_id_{table}")
        ),
        sa.PrimaryKeyConstraint("id", name=op.f(f"pk_{table}")),
        sa.UniqueConstraint("server_seq", name=op.f(f"uq_{table}_server_seq")),
    )


def _category() -> sa.Enum:
    return sa.Enum(*CATEGORIES, name="alert_category", native_enum=False, create_constraint=True)


def _alert_fk(table: str) -> sa.ForeignKeyConstraint:
    return sa.ForeignKeyConstraint(
        ["alert_id"], ["alerts.id"], name=op.f(f"fk_{table}_alert_id_alerts")
    )


def upgrade() -> None:
    subtypes = op.create_table(
        "alert_subtypes",
        sa.Column("category", _category(), nullable=False),
        sa.Column("name_l10n", postgresql.JSONB(astext_type=sa.Text()), nullable=False),
        sa.Column("sort_order", sa.Integer(), server_default=sa.text("0"), nullable=False),
        sa.Column(
            "updated_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.Column("version", sa.Integer(), server_default=sa.text("1"), nullable=False),
        sa.Column("active", sa.Boolean(), server_default=sa.text("true"), nullable=False),
        *_synced_columns(),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_alert_subtypes")),
        sa.UniqueConstraint("server_seq", name=op.f("uq_alert_subtypes_server_seq")),
    )
    _movement(
        "alerts",
        sa.Column("ts", sa.DateTime(timezone=True), nullable=False),
        sa.Column("lat", sa.Double(), nullable=True),
        sa.Column("lon", sa.Double(), nullable=True),
        sa.Column("plot_id", sa.Uuid(), nullable=True),
        sa.Column("category", _category(), nullable=False),
        sa.Column("subtype_id", sa.Uuid(), nullable=True),
        sa.Column("subtype_text", sa.String(length=200), nullable=True),
        sa.Column("severity", sa.SmallInteger(), nullable=True),
        sa.Column("incidence_pct", sa.Numeric(5, 2), nullable=True),
        sa.Column("description", sa.Text(), nullable=True),
        sa.CheckConstraint(
            "lat IS NULL OR lat BETWEEN -90 AND 90", name=op.f("ck_alerts_lat_range")
        ),
        sa.CheckConstraint(
            "lon IS NULL OR lon BETWEEN -180 AND 180", name=op.f("ck_alerts_lon_range")
        ),
        sa.CheckConstraint(
            "(lat IS NULL) = (lon IS NULL)", name=op.f("ck_alerts_lat_lon_together")
        ),
        sa.CheckConstraint(
            "severity IS NULL OR severity BETWEEN 0 AND 5", name=op.f("ck_alerts_severity_range")
        ),
        sa.CheckConstraint(
            "incidence_pct IS NULL OR incidence_pct BETWEEN 0 AND 100",
            name=op.f("ck_alerts_incidence_range"),
        ),
        fks=[
            sa.ForeignKeyConstraint(
                ["plot_id"], ["plots.id"], name=op.f("fk_alerts_plot_id_plots")
            ),
            sa.ForeignKeyConstraint(
                ["subtype_id"],
                ["alert_subtypes.id"],
                name=op.f("fk_alerts_subtype_id_alert_subtypes"),
            ),
        ],
    )
    op.create_index(op.f("ix_alerts_ts"), "alerts", ["ts"])
    op.create_index(op.f("ix_alerts_plot_id"), "alerts", ["plot_id"])
    _movement(
        "alert_events",
        sa.Column("alert_id", sa.Uuid(), nullable=False),
        sa.Column(
            "kind",
            sa.Enum(
                "seen",
                "resolved",
                "comment",
                name="alert_event_kind",
                native_enum=False,
                create_constraint=True,
            ),
            nullable=False,
        ),
        sa.Column("ts", sa.DateTime(timezone=True), nullable=False),
        sa.Column("text", sa.Text(), nullable=True),
        fks=[_alert_fk("alert_events")],
    )
    op.create_index(op.f("ix_alert_events_alert_id"), "alert_events", ["alert_id"])
    _movement(
        "alert_photos",
        sa.Column("alert_id", sa.Uuid(), nullable=False),
        sa.Column("sha256", sa.String(length=64), nullable=False),
        sa.Column("content_type", sa.String(length=50), nullable=False),
        sa.Column("size_bytes", sa.Integer(), nullable=False),
        sa.Column("width", sa.Integer(), nullable=False),
        sa.Column("height", sa.Integer(), nullable=False),
        fks=[_alert_fk("alert_photos")],
    )
    op.create_index(op.f("ix_alert_photos_alert_id"), "alert_photos", ["alert_id"])
    op.create_index(op.f("ix_alert_photos_sha256"), "alert_photos", ["sha256"])
    op.bulk_insert(
        subtypes,
        [
            {
                "id": uuid7(),
                "category": category,
                "name_l10n": {"de": de, "en": en},
                "sort_order": i,
            }
            for i, (category, de, en) in enumerate(START_LIST)
        ],
    )


def downgrade() -> None:
    op.drop_table("alert_photos")
    op.drop_table("alert_events")
    op.drop_table("alerts")
    op.drop_table("alert_subtypes")
