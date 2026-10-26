"""Tables that take part in sync, with visibility and push rules (docs/SPEC.md §2, §5).

New tables in later phases are added to `SYNC_TABLES`; push and pull pick them up.
"""

import uuid
from collections.abc import Callable
from dataclasses import dataclass, field
from datetime import datetime
from typing import Any

from pydantic import AwareDatetime, BaseModel, ConfigDict, Field, model_validator
from sqlalchemy import ColumnElement

from app.auth.deps import Principal
from app.models import Base, SyncProbe, User, UserRole


class PushPayload(BaseModel):
    """Base for payloads clients may push. Unknown fields are rejected."""

    model_config = ConfigDict(extra="forbid", from_attributes=True)


class MovementPayload(PushPayload):
    corrects_id: uuid.UUID | None = None
    is_reversal: bool = False

    @model_validator(mode="after")
    def _reversal_needs_original(self) -> "MovementPayload":
        if self.is_reversal and self.corrects_id is None:
            raise ValueError("is_reversal requires corrects_id")
        return self


Visibility = Callable[[Principal], ColumnElement[bool] | None]


def _everyone(_: Principal) -> None:
    return None


@dataclass(frozen=True)
class SyncTable:
    name: str
    model: type[Base]
    # Fields sent to the client on pull, in addition to id and server_seq.
    pull_fields: tuple[str, ...]
    visible: Visibility = _everyone
    push_payload: type[MovementPayload] | None = None
    push_roles: frozenset[UserRole] = field(default_factory=frozenset)

    def serialize(self, row: Any) -> dict[str, Any]:
        data: dict[str, Any] = {}
        for name in self.pull_fields:
            value = getattr(row, name)
            if isinstance(value, uuid.UUID):
                value = str(value)
            elif isinstance(value, datetime):
                value = value.isoformat()
            data[name] = value
        return data


# --- sync_probes (Phase 0 test table) -----------------------------------------


class SyncProbePayload(MovementPayload):
    note: str = Field(max_length=500)
    recorded_at: AwareDatetime


def _own_rows_for_seasonal(principal: Principal) -> ColumnElement[bool] | None:
    """Seasonal workers only see their own movement data (docs/SPEC.md §2)."""
    if principal.user.role == UserRole.seasonal:
        return SyncProbe.created_by == principal.user.id
    return None


# --- users (master data, read-only for clients) ------------------------------


def _users_visible(principal: Principal) -> ColumnElement[bool] | None:
    if principal.user.role == UserRole.seasonal:
        return User.id == principal.user.id
    return None


MOVEMENT_FIELDS = ("created_at", "created_by", "device_id", "corrects_id", "is_reversal")
MASTER_FIELDS = ("created_at", "updated_at", "version", "active")

SYNC_TABLES: dict[str, SyncTable] = {
    t.name: t
    for t in (
        SyncTable(
            name="users",
            model=User,
            pull_fields=(*MASTER_FIELDS, "display_name", "role", "language"),
            visible=_users_visible,
        ),
        SyncTable(
            name="sync_probes",
            model=SyncProbe,
            pull_fields=(*MOVEMENT_FIELDS, "note", "recorded_at"),
            visible=_own_rows_for_seasonal,
            push_payload=SyncProbePayload,
            push_roles=frozenset(UserRole),
        ),
    )
}
