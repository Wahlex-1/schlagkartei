"""One-off removal of the test phase before live operation (ADR-041).

Deletes every recorded entry, all devices and every person except the admins.
Master data (plots, products, machines, work types, settings) stays. This breaks
rule 2 on purpose and only on the explicit command of the farm manager; the
devices lose their access and wipe their local data, so no stale entry comes back.
"""

import shutil
from pathlib import Path

from sqlalchemy import select, text
from sqlalchemy.ext.asyncio import AsyncSession

from app.models import User, UserRole

# Children before parents, so that every foreign key holds after each statement.
RECORD_TABLES = (
    "machine_event_photos",
    "machine_events",
    "alert_photos",
    "alert_events",
    "alerts",
    "stock_movements",
    "spray_application_items",
    "spray_application_plots",
    "spray_applications",
    "fertiliser_records",
    "harvest_marks",
    "harvest_loads",
    "live_tracks",
    "track_chunks",
    "work_records",
    "work_sessions",
    "task_events",
    "tasks",
    "fertiliser_plans",
    "spray_plan_items",
    "spray_plans",
    "sync_probes",
    "sync_conflicts",
    "enrollment_tokens",
    "auth_events",
    "devices",
)


async def purge_test_data(session: AsyncSession) -> tuple[dict[str, int], list[str]]:
    """Deletes within the caller's transaction; returns the counts and the kept admins."""
    counts: dict[str, int] = {}
    for table in RECORD_TABLES:
        # The append-only trigger (migration 0003) is lifted only inside this transaction.
        guard = f"{table}_append_only"
        guarded = await session.scalar(
            text("SELECT count(*) FROM pg_trigger WHERE tgname = :name"), {"name": guard}
        )
        if guarded:
            await session.execute(text(f"ALTER TABLE {table} DISABLE TRIGGER {guard}"))
        result = await session.execute(text(f"DELETE FROM {table}"))  # noqa: S608
        counts[table] = result.rowcount  # type: ignore[attr-defined]
        if guarded:
            await session.execute(text(f"ALTER TABLE {table} ENABLE TRIGGER {guard}"))
    result = await session.execute(
        text("DELETE FROM cost_rates WHERE user_id IN (SELECT id FROM users WHERE role <> 'admin')")
    )
    counts["cost_rates"] = result.rowcount  # type: ignore[attr-defined]
    result = await session.execute(text("DELETE FROM users WHERE role <> 'admin'"))
    counts["users"] = result.rowcount  # type: ignore[attr-defined]
    admins = list(
        await session.scalars(
            select(User.display_name).where(User.role == UserRole.admin).order_by(User.display_name)
        )
    )
    return counts, admins


def remove_photo_files(photo_dir: str) -> int:
    """No photo row is left, so every stored file goes."""
    root = Path(photo_dir)
    removed = 0
    if not root.is_dir():
        return 0
    for child in root.iterdir():
        if child.is_dir():
            removed += sum(1 for f in child.rglob("*") if f.is_file())
            shutil.rmtree(child)
    return removed
