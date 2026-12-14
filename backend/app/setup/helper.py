"""Bridge to the server helper on the host (ADR-092).

The api runs without root in its container. For the few things outside of it (backup
target, test backup, automatic updates, the backup password) it drops a request as a
JSON file into a directory only it may write; `infra/helfer.sh`, started by a systemd
path unit, checks and carries it out and writes its state to `helfer.json`.
"""

import json
import logging
import os
import re
import tempfile
import uuid
from datetime import UTC, datetime
from enum import StrEnum
from pathlib import Path
from typing import Any

from pydantic import BaseModel, Field

from app.ids import uuid7

log = logging.getLogger(__name__)

# Same patterns as infra/helfer.sh; the helper checks again.
REPOSITORY = re.compile(
    r"^(sftp:[A-Za-z0-9._@:/~+-]+|s3:https://[A-Za-z0-9._:/~+-]+|b2:[A-Za-z0-9._:/~+-]+)$"
)
CREDENTIAL = re.compile(r"^[A-Za-z0-9/+=._-]{1,200}$")
STORAGE_BOX_USER = re.compile(r"^u[0-9]{3,10}(-sub[0-9]{1,4})?$")


class Action(StrEnum):
    backup_target = "backup_target"
    backup_test = "backup_test"
    storage_box = "storage_box"
    auto_update = "auto_update"
    password_noted = "password_noted"  # noqa: S105


def storage_box_repository(user: str) -> str:
    """The backup target of a Hetzner Storage Box, as infra/helfer.py builds it."""
    return f"sftp://{user}@{user.split('-sub', 1)[0]}.your-storagebox.de:23//schlagkartei"


class RequestState(BaseModel):
    state: str  # waiting, running, done, failed
    message: str = ""
    at: datetime | None = None


class BackupInfo(BaseModel):
    repository: str = ""
    public_key: str = ""


class HelperState(BaseModel):
    """What infra/helfer.sh reports; `installed` false without its file."""

    installed: bool = False
    updated_at: datetime | None = None
    backup: BackupInfo = Field(default_factory=BackupInfo)
    auto_update: bool = False
    requests: dict[str, RequestState] = Field(default_factory=dict)


class Emergency(BaseModel):
    """The backup password, shown until the farm manager confirms having noted it."""

    restic_password: str
    address: str = ""
    repository: str = ""


class HelperUnavailable(Exception):
    """No helper on this server, or its request directory is not writable."""


def _read(path: Path) -> dict[str, Any] | None:
    try:
        raw = json.loads(path.read_text(encoding="utf-8"))
    except FileNotFoundError:
        return None
    except (OSError, ValueError):
        log.warning("helper file %s unreadable", path)
        return None
    return raw if isinstance(raw, dict) else None


def state(path: Path) -> HelperState:
    raw = _read(path)
    if raw is None:
        return HelperState()
    try:
        return HelperState.model_validate({**raw, "installed": True})
    except ValueError:
        log.warning("helper state %s invalid", path)
        return HelperState(installed=True)


def emergency(path: Path) -> Emergency | None:
    raw = _read(path)
    if raw is None or not raw.get("restic_password"):
        return None
    try:
        return Emergency.model_validate(raw)
    except ValueError:
        return None


def writable(directory: Path) -> bool:
    return directory.is_dir() and os.access(directory, os.W_OK)


def submit(directory: Path, action: Action, params: dict[str, Any] | None = None) -> uuid.UUID:
    """Writes the request atomically; the helper only reads finished `*.json` files."""
    if not writable(directory):
        raise HelperUnavailable
    request_id = uuid7()
    body = {
        "id": str(request_id),
        "action": action.value,
        "params": params or {},
        "at": datetime.now(UTC).isoformat(),
    }
    fd, tmp = tempfile.mkstemp(dir=directory, prefix=".", suffix=".tmp")
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            json.dump(body, f)
        os.chmod(tmp, 0o600)
        os.replace(tmp, directory / f"{request_id}.json")
    except BaseException:
        Path(tmp).unlink(missing_ok=True)
        raise
    return request_id


def pending(directory: Path) -> set[str]:
    """Requests the helper has not picked up yet."""
    try:
        return {p.stem for p in directory.glob("*.json")}
    except OSError:
        return set()
