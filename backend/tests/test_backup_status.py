import json
from datetime import UTC, datetime
from pathlib import Path

from httpx import AsyncClient

from app.api.v1.backup import backup_status
from tests.conftest import AdminLogin

NOW = datetime(2026, 12, 3, 9, tzinfo=UTC)


def _write(tmp_path: Path, **values: object) -> Path:
    path = tmp_path / "backup.json"
    path.write_text(json.dumps(values), encoding="utf-8")
    return path


def test_no_file_means_no_backup_set_up(tmp_path: Path) -> None:
    status = backup_status(tmp_path / "backup.json", NOW)
    assert status.configured is False
    assert status.failing_since is None


def test_a_recent_success_is_fine(tmp_path: Path) -> None:
    path = _write(tmp_path, last_success="2026-12-03T01:31:00Z", failing_since=None)
    status = backup_status(path, NOW)
    assert status.configured is True
    assert status.failing_since is None
    assert status.last_success == datetime(2026, 12, 3, 1, 31, tzinfo=UTC)


def test_failures_report_the_first_failed_night(tmp_path: Path) -> None:
    path = _write(
        tmp_path,
        last_success="2026-12-01T01:31:00Z",
        last_failure="2026-12-03T02:05:00Z",
        failing_since="2026-12-02T02:06:00Z",
    )
    assert backup_status(path, NOW).failing_since == datetime(2026, 12, 2, 2, 6, tzinfo=UTC)


def test_a_backup_that_stopped_running_counts_as_failing(tmp_path: Path) -> None:
    """No run at all (cron removed, server off) writes nothing, so the age tells."""
    path = _write(tmp_path, last_success="2026-11-30T01:31:00Z", failing_since=None)
    assert backup_status(path, NOW).failing_since == datetime(2026, 12, 1, 1, 31, tzinfo=UTC)


def test_an_unreadable_file_counts_as_failing(tmp_path: Path) -> None:
    path = tmp_path / "backup.json"
    path.write_text("{kaputt", encoding="utf-8")
    assert backup_status(path, NOW).failing_since == NOW


async def test_only_the_farm_manager_sees_it(client: AsyncClient, admin: AdminLogin) -> None:
    response = await client.get("/api/v1/admin/backup-status", headers=admin.headers)
    assert response.status_code == 200
    assert response.json()["configured"] is False
    assert (await client.get("/api/v1/admin/backup-status")).status_code == 401
