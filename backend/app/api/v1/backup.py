"""State of the nightly backup for the farm manager (ADR-078).

infra/backup.sh writes `{last_success, last_failure, failing_since}` after each run;
the web app shows a notice while it fails. No file means no backup set up here.
"""

import json
import logging
from datetime import UTC, datetime, timedelta
from pathlib import Path

from fastapi import APIRouter
from pydantic import BaseModel

from app.auth.deps import AdminDep, SettingsDep

log = logging.getLogger(__name__)
router = APIRouter(prefix="/admin", tags=["admin"])

# A nightly backup that has not succeeded for this long counts as failing, also when
# the script did not run at all (cron gone, server off).
OVERDUE = timedelta(hours=36)


class BackupStatus(BaseModel):
    configured: bool
    last_success: datetime | None = None
    # Start of the trouble; null while backups succeed
    failing_since: datetime | None = None


def _time(value: object) -> datetime | None:
    if not isinstance(value, str):
        return None
    try:
        parsed = datetime.fromisoformat(value)
    except ValueError:
        return None
    return parsed if parsed.tzinfo else parsed.replace(tzinfo=UTC)


def backup_status(path: Path, now: datetime) -> BackupStatus:
    try:
        raw = json.loads(path.read_text(encoding="utf-8"))
    except FileNotFoundError:
        return BackupStatus(configured=False)
    except (OSError, ValueError):
        log.warning("backup status %s unreadable", path)
        return BackupStatus(configured=True, failing_since=now)
    if not isinstance(raw, dict):
        return BackupStatus(configured=True, failing_since=now)
    success = _time(raw.get("last_success"))
    since = _time(raw.get("failing_since"))
    if since is None and success is not None and now - success > OVERDUE:
        # The next nightly run after the last success did not happen or not finish.
        since = success + timedelta(days=1)
    return BackupStatus(configured=True, last_success=success, failing_since=since)


@router.get("/backup-status")
async def get_backup_status(_: AdminDep, settings: SettingsDep) -> BackupStatus:
    return backup_status(Path(settings.backup_status_file), datetime.now(UTC))
