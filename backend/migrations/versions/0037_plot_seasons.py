"""Plot description (ADR-099): yearly values per plot and the module switch

The fixed training system of a vineyard becomes the entry of the last wine year
(the running year from March on, before that the previous one), mapped to a
built-in choice where the wording fits. Farms that filled in any of the extra plot
fields get the module switched on, so nothing they use disappears.

Revision ID: 0037
Revises: 0036
Create Date: 2026-12-14
"""

import re
from collections.abc import Sequence
from datetime import datetime
from zoneinfo import ZoneInfo

import sqlalchemy as sa
from alembic import op

from app.ids import uuid7

revision: str = "0037"
down_revision: str | None = "0036"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None

USED = """EXISTS (SELECT 1 FROM plots WHERE active AND (
    rootstock IS NOT NULL OR planting_year IS NOT NULL OR row_spacing_m IS NOT NULL
    OR vine_spacing_m IS NOT NULL OR row_count IS NOT NULL OR row_azimuth_deg IS NOT NULL
    OR training_system IS NOT NULL))"""


def training_of(text: str) -> tuple[str, int | None]:
    """A built-in choice and its canes for a free-text training system, if it fits."""
    t = text.lower()
    key = None
    if "flachbogen" in t:
        key = "flat_bow"
    elif "halbbogen" in t or "halbbögen" in t:
        key = "half_bow"
    elif "minimal" in t:
        key = "minimal"
    elif "umkehr" in t:
        key = "reverse"
    elif "kordon" in t or "cordon" in t:
        key = "cordon"
    if key is None:
        return text.strip()[:100], None
    canes = None
    if key in ("flat_bow", "half_bow"):
        if re.search(r"\b2\b|zwei|doppel", t):
            canes = 2
        elif re.search(r"\b1\b|einfach|\bein\b", t):
            canes = 1
    return key, canes


def last_wine_year(now: datetime) -> int:
    return now.year if now.month >= 3 else now.year - 1


def upgrade() -> None:
    op.create_table(
        "plot_seasons",
        sa.Column("plot_id", sa.Uuid(), nullable=False),
        sa.Column("season", sa.Integer(), nullable=False),
        sa.Column("training", sa.String(length=100), nullable=True),
        sa.Column("training_canes", sa.SmallInteger(), nullable=True),
        sa.Column("soil", sa.String(length=100), nullable=True),
        sa.Column("catch_crop", sa.String(length=200), nullable=True),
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
            ["plot_id"], ["plots.id"], name=op.f("fk_plot_seasons_plot_id_plots")
        ),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_plot_seasons")),
        sa.UniqueConstraint("server_seq", name=op.f("uq_plot_seasons_server_seq")),
    )
    op.create_index(op.f("ix_plot_seasons_plot_id"), "plot_seasons", ["plot_id"], unique=False)
    op.create_index(
        "uq_plot_seasons_plot_season",
        "plot_seasons",
        ["plot_id", "season"],
        unique=True,
        postgresql_where=sa.text("active"),
    )

    bind = op.get_bind()
    season = last_wine_year(datetime.now(ZoneInfo("Europe/Berlin")))
    rows = bind.execute(
        sa.text(
            "SELECT id, training_system FROM plots "
            "WHERE active AND valid_to IS NULL AND kind = 'vineyard' "
            "AND training_system IS NOT NULL AND btrim(training_system) <> ''"
        )
    ).all()
    for plot_id, text in rows:
        training, canes = training_of(text)
        bind.execute(
            sa.text(
                "INSERT INTO plot_seasons (id, plot_id, season, training, training_canes) "
                "VALUES (:id, :plot, :season, :training, :canes)"
            ),
            {
                "id": uuid7(),
                "plot": plot_id,
                "season": season,
                "training": training,
                "canes": canes,
            },
        )

    bind.execute(
        sa.text(
            "UPDATE farm_settings SET value = value || "
            f"jsonb_build_object('plot_description', {USED}), version = version + 1, "
            "updated_at = now(), server_seq = nextval('server_seq') WHERE key = 'modules'"
        )
    )
    bind.execute(
        sa.text(
            "INSERT INTO farm_settings (id, key, value) "
            "SELECT :id, 'modules', '{\"plot_description\": true}'::jsonb "
            f"WHERE {USED} AND NOT EXISTS (SELECT 1 FROM farm_settings WHERE key = 'modules')"
        ),
        {"id": uuid7()},
    )


def downgrade() -> None:
    op.execute("UPDATE farm_settings SET value = value - 'plot_description' WHERE key = 'modules'")
    op.drop_index("uq_plot_seasons_plot_season", table_name="plot_seasons")
    op.drop_index(op.f("ix_plot_seasons_plot_id"), table_name="plot_seasons")
    op.drop_table("plot_seasons")
