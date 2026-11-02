"""machine upkeep: maintenance items, machine events and defect photos

Revision ID: 0016
Revises: 0015
Create Date: 2026-11-02
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "0016"
down_revision: str | None = "0015"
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


def _machine_fk(table: str) -> sa.ForeignKeyConstraint:
    return sa.ForeignKeyConstraint(
        ["machine_id"], ["machines.id"], name=op.f(f"fk_{table}_machine_id_machines")
    )


def upgrade() -> None:
    op.create_table(
        "maintenance_items",
        sa.Column("machine_id", sa.Uuid(), nullable=False),
        sa.Column("title", sa.String(length=200), nullable=False),
        sa.Column("interval_hours", sa.Numeric(8, 1), nullable=True),
        sa.Column("interval_days", sa.Integer(), nullable=True),
        sa.Column(
            "updated_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.Column("version", sa.Integer(), server_default=sa.text("1"), nullable=False),
        sa.Column("active", sa.Boolean(), server_default=sa.text("true"), nullable=False),
        *_synced_columns(),
        sa.CheckConstraint(
            "interval_hours IS NOT NULL OR interval_days IS NOT NULL",
            name=op.f("ck_maintenance_items_has_interval"),
        ),
        sa.CheckConstraint(
            "interval_hours IS NULL OR interval_hours > 0",
            name=op.f("ck_maintenance_items_hours_positive"),
        ),
        sa.CheckConstraint(
            "interval_days IS NULL OR interval_days > 0",
            name=op.f("ck_maintenance_items_days_positive"),
        ),
        _machine_fk("maintenance_items"),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_maintenance_items")),
        sa.UniqueConstraint("server_seq", name=op.f("uq_maintenance_items_server_seq")),
    )
    op.create_index(op.f("ix_maintenance_items_machine_id"), "maintenance_items", ["machine_id"])
    _movement(
        "machine_events",
        sa.Column("machine_id", sa.Uuid(), nullable=False),
        sa.Column(
            "kind",
            sa.Enum(
                "hour_meter_reading",
                "maintenance_done",
                "defect",
                "defect_resolved",
                name="machine_event_kind",
                native_enum=False,
                create_constraint=True,
            ),
            nullable=False,
        ),
        sa.Column("ts", sa.DateTime(timezone=True), nullable=False),
        sa.Column("hours", sa.Numeric(8, 1), nullable=True),
        sa.Column("maintenance_item_id", sa.Uuid(), nullable=True),
        sa.Column("defect_id", sa.Uuid(), nullable=True),
        sa.Column("text", sa.Text(), nullable=True),
        sa.CheckConstraint(
            "kind <> 'hour_meter_reading' OR hours IS NOT NULL",
            name=op.f("ck_machine_events_reading_has_hours"),
        ),
        sa.CheckConstraint(
            "kind <> 'maintenance_done' OR maintenance_item_id IS NOT NULL",
            name=op.f("ck_machine_events_maintenance_has_item"),
        ),
        sa.CheckConstraint(
            "kind <> 'defect_resolved' OR defect_id IS NOT NULL",
            name=op.f("ck_machine_events_resolves_defect"),
        ),
        sa.CheckConstraint(
            "hours IS NULL OR hours >= 0", name=op.f("ck_machine_events_hours_not_negative")
        ),
        fks=[
            _machine_fk("machine_events"),
            sa.ForeignKeyConstraint(
                ["maintenance_item_id"],
                ["maintenance_items.id"],
                name=op.f("fk_machine_events_maintenance_item_id_maintenance_items"),
            ),
            sa.ForeignKeyConstraint(
                ["defect_id"],
                ["machine_events.id"],
                name=op.f("fk_machine_events_defect_id_machine_events"),
            ),
        ],
    )
    op.create_index(op.f("ix_machine_events_machine_id"), "machine_events", ["machine_id"])
    _movement(
        "machine_event_photos",
        sa.Column("machine_event_id", sa.Uuid(), nullable=False),
        sa.Column("sha256", sa.String(length=64), nullable=False),
        sa.Column("content_type", sa.String(length=50), nullable=False),
        sa.Column("size_bytes", sa.Integer(), nullable=False),
        sa.Column("width", sa.Integer(), nullable=False),
        sa.Column("height", sa.Integer(), nullable=False),
        fks=[
            sa.ForeignKeyConstraint(
                ["machine_event_id"],
                ["machine_events.id"],
                name=op.f("fk_machine_event_photos_machine_event_id_machine_events"),
            )
        ],
    )
    op.create_index(
        op.f("ix_machine_event_photos_machine_event_id"),
        "machine_event_photos",
        ["machine_event_id"],
    )
    op.create_index(op.f("ix_machine_event_photos_sha256"), "machine_event_photos", ["sha256"])


def downgrade() -> None:
    op.drop_table("machine_event_photos")
    op.drop_table("machine_events")
    op.drop_table("maintenance_items")
