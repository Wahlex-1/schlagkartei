"""Tasks carry their products; plans become tasks (ADR-124).

`tasks.materials`, `tasks.treatment` and `tasks.released` (false: a draft only `admin`
sees). Every active plan hands its products over to its task, a draft plan becomes a
draft task. The plan tables stay readable for older apps and for the applications and
fertiliser records made for a plan.

Revision ID: 0045
Revises: 0044
Create Date: 2026-12-27
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects import postgresql

from app.ids import uuid7
from app.models.base import SERVER_SEQ_LOCK_KEY

revision: str = "0045"
down_revision: str | None = "0044"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None

# version and server_seq move on, so the devices pull the change.
BUMP = "version = version + 1, server_seq = nextval('server_seq'), updated_at = now()"

SPRAY = """
    SELECT p.id, p.plot_ids, p.planned_date, p.status, p.notes,
        coalesce((
            SELECT jsonb_agg(jsonb_build_object(
                'product_id', i.product_id,
                'amount_per_ha', trim_scale(i.dose_per_ha),
                'use_ids', to_jsonb(i.use_ids),
                'product_name', r.name,
                'unit', r.unit
            ) ORDER BY i.position, i.id)
            FROM spray_plan_items i JOIN products r ON r.id = i.product_id
            WHERE i.plan_id = p.id AND i.active
        ), '[]'::jsonb) AS materials,
        jsonb_build_object(
            'treated_share_pct', trim_scale(p.treated_share_pct),
            'water_l_per_ha', trim_scale(p.water_l_per_ha),
            'tank_volume_l', trim_scale(p.tank_volume_l),
            'bbch_stage', p.bbch_stage,
            'plot_crops', p.plot_crops
        ) AS treatment
    FROM spray_plans p WHERE p.active
"""
FERTILISER = """
    SELECT p.id, p.plot_ids, p.planned_date, p.status, p.notes,
        jsonb_build_array(jsonb_build_object(
            'product_id', p.product_id,
            'amount_per_ha', trim_scale(p.amount_kg_per_ha),
            'use_ids', '[]'::jsonb,
            'product_name', r.name,
            'unit', 'kg'
        )) AS materials,
        NULL::jsonb AS treatment
    FROM fertiliser_plans p JOIN products r ON r.id = p.product_id WHERE p.active
"""


def _convert(plans: str, link: str, work_type_key: str) -> None:
    """The task of a plan that was only a draft may exist from an earlier release, then
    inactive: it is used again, because a plan has one task at most."""
    conn = op.get_bind()
    conn.execute(
        sa.text(
            f"""
            UPDATE tasks t SET
                materials = p.materials, treatment = p.treatment,
                released = p.status <> 'draft', active = true,
                plot_ids = p.plot_ids, due_date = p.planned_date,
                notes = coalesce(nullif(btrim(t.notes), ''), p.notes), {BUMP}
            FROM ({plans}) p WHERE t.{link} = p.id
            """
        )
    )
    missing = conn.execute(
        sa.text(
            f"SELECT p.id FROM ({plans}) p WHERE p.id NOT IN "
            f"(SELECT {link} FROM tasks WHERE {link} IS NOT NULL) ORDER BY p.id"
        )
    ).scalars()
    for plan_id in missing.all():
        conn.execute(
            sa.text(
                f"""
                INSERT INTO tasks (id, work_type_id, plot_ids, due_date, notes, materials,
                    treatment, released, {link})
                SELECT :id, w.id, p.plot_ids, p.planned_date, p.notes, p.materials,
                    p.treatment, p.status <> 'draft', p.id
                FROM ({plans}) p JOIN work_types w ON w.key = :key WHERE p.id = :plan
                """
            ),
            {"id": uuid7(), "key": work_type_key, "plan": plan_id},
        )


def upgrade() -> None:
    op.add_column(
        "tasks",
        sa.Column(
            "materials",
            postgresql.JSONB(astext_type=sa.Text()),
            server_default=sa.text("'[]'::jsonb"),
            nullable=False,
        ),
    )
    op.add_column(
        "tasks",
        sa.Column("treatment", postgresql.JSONB(astext_type=sa.Text()), nullable=True),
    )
    op.add_column(
        "tasks",
        sa.Column("released", sa.Boolean(), server_default=sa.text("true"), nullable=False),
    )
    # Raw SQL that assigns server_seq takes the lock itself (ADR-016).
    op.execute(f"SELECT pg_advisory_xact_lock({SERVER_SEQ_LOCK_KEY})")
    _convert(SPRAY, "spray_plan_id", "plant_protection")
    _convert(FERTILISER, "fertiliser_plan_id", "fertilising")


def downgrade() -> None:
    """Products leave the tasks again; the plans still have what they had. A draft would
    become visible to everyone, so it goes back to an inactive task."""
    op.execute(f"SELECT pg_advisory_xact_lock({SERVER_SEQ_LOCK_KEY})")
    op.execute(f"UPDATE tasks SET active = false, {BUMP} WHERE active AND NOT released")
    op.drop_column("tasks", "released")
    op.drop_column("tasks", "treatment")
    op.drop_column("tasks", "materials")
