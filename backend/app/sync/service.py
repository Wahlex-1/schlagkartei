"""Push and pull (docs/SPEC.md §5, ADR-005, ADR-016)."""

import logging
import uuid
from dataclasses import dataclass
from enum import StrEnum
from typing import Any

from pydantic import ValidationError
from sqlalchemy import select, text
from sqlalchemy.exc import DBAPIError
from sqlalchemy.ext.asyncio import AsyncSession

from app.auth.deps import Principal
from app.errors import is_refused_value
from app.ids import is_uuid7
from app.models import SyncConflict
from app.models.base import SERVER_SEQ_LOCK_KEY
from app.sync.registry import SYNC_TABLES, SyncTable

logger = logging.getLogger(__name__)


class PushStatus(StrEnum):
    accepted = "accepted"
    duplicate = "duplicate"
    conflict = "conflict"
    rejected = "rejected"


@dataclass(frozen=True)
class PushChange:
    table: str
    id: uuid.UUID
    payload: dict[str, Any]


@dataclass(frozen=True)
class PushResult:
    id: uuid.UUID
    status: PushStatus
    reason: str | None = None


async def push(
    session: AsyncSession, principal: Principal, changes: list[PushChange]
) -> list[PushResult]:
    # Take the server_seq lock up front: it also serialises the existence checks
    # below, so two devices pushing the same id cannot both insert it (ADR-016).
    await session.execute(text("SELECT pg_advisory_xact_lock(:key)"), {"key": SERVER_SEQ_LOCK_KEY})
    session.info["server_seq_locked"] = True

    results = [await _push_one_safely(session, principal, change) for change in changes]
    await session.commit()
    return results


async def _push_one_safely(
    session: AsyncSession, principal: Principal, change: PushChange
) -> PushResult:
    """One change in its own savepoint: a value the database refuses (a NUL
    character, a number beyond the column) rejects only this change. Failing the
    whole batch would make the device resend it forever and never pull again."""
    if _has_nul(change.payload):
        logger.info("push rejected table=%s id=%s reason=nul_character", change.table, change.id)
        return PushResult(change.id, PushStatus.rejected, "invalid_payload:nul_character")
    try:
        async with session.begin_nested():
            return await _push_one(session, principal, change)
    except DBAPIError as exc:
        if not is_refused_value(exc):
            raise
        logger.warning(
            "push rejected table=%s id=%s reason=database_refused: %s",
            change.table,
            change.id,
            str(exc.orig).splitlines()[0] if exc.orig else exc,
        )
        return PushResult(change.id, PushStatus.rejected, "invalid_value")


async def apply_change(
    session: AsyncSession, principal: Principal, change: PushChange
) -> PushResult:
    """One change inside the caller's transaction, e.g. of a task created as done
    (ADR-112). The caller holds the server_seq lock and rolls back what it refuses."""
    if _has_nul(change.payload):
        return PushResult(change.id, PushStatus.rejected, "invalid_payload:nul_character")
    return await _push_one(session, principal, change)


def _has_nul(value: Any) -> bool:
    """PostgreSQL text cannot hold U+0000."""
    if isinstance(value, str):
        return "\x00" in value
    if isinstance(value, dict):
        return any(_has_nul(k) or _has_nul(v) for k, v in value.items())
    if isinstance(value, list):
        return any(_has_nul(v) for v in value)
    return False


async def _push_one(session: AsyncSession, principal: Principal, change: PushChange) -> PushResult:
    def rejected(reason: str) -> PushResult:
        logger.info("push rejected table=%s id=%s reason=%s", change.table, change.id, reason)
        return PushResult(change.id, PushStatus.rejected, reason)

    table = SYNC_TABLES.get(change.table)
    if table is None:
        return rejected("unknown_table")
    if table.push_payload is None:
        return rejected("read_only")
    if principal.user.role not in table.push_roles:
        return rejected("forbidden")
    if not is_uuid7(change.id):
        return rejected("invalid_id")
    try:
        payload = table.push_payload.model_validate(change.payload)
    except ValidationError as exc:
        fields = ",".join(".".join(map(str, e["loc"])) or "payload" for e in exc.errors())
        return rejected(f"invalid_payload:{fields}")

    existing = await session.get(table.model, change.id)
    if existing is not None:
        same_content = (
            getattr(existing, "created_by", None) == principal.user.id
            and table.push_payload.model_validate(existing) == payload
        )
        if same_content:
            return PushResult(change.id, PushStatus.duplicate)
        _log_conflict(session, principal, table, change)
        return PushResult(change.id, PushStatus.conflict, "content_differs")

    if (
        payload.corrects_id is not None
        and await session.get(table.model, payload.corrects_id) is None
    ):
        return rejected("corrects_unknown")
    if table.push_check is not None:
        reason = await table.push_check(session, principal, payload)
        if reason is not None:
            return rejected(reason)

    if table.push_store is not None:
        await table.push_store(session, principal, change.id, payload)
    else:
        session.add(
            table.model(
                id=change.id,
                created_by=principal.user.id,
                device_id=principal.device.id,
                **payload.model_dump(),
            )
        )
    await session.flush()
    return PushResult(change.id, PushStatus.accepted)


def _log_conflict(
    session: AsyncSession, principal: Principal, table: SyncTable, change: PushChange
) -> None:
    logger.warning("push conflict table=%s id=%s user=%s", table.name, change.id, principal.user.id)
    session.add(
        SyncConflict(
            table_name=table.name,
            row_id=change.id,
            user_id=principal.user.id,
            device_id=principal.device.id,
            payload=change.payload,
        )
    )


@dataclass(frozen=True)
class PulledRow:
    table: str
    id: uuid.UUID
    server_seq: int
    data: dict[str, Any]


@dataclass(frozen=True)
class PullPage:
    changes: list[PulledRow]
    cursor: int
    has_more: bool


async def pull(session: AsyncSession, principal: Principal, cursor: int, limit: int) -> PullPage:
    """All rows visible to `principal` with server_seq > cursor, oldest first.

    Every table is queried for up to `limit` rows; the first `limit` of the merged
    result are returned. The whole read runs in one REPEATABLE READ snapshot so a
    push committing between two table queries cannot make the cursor skip a row.
    """
    # Loading the principal already opened a transaction; end it (objects stay loaded,
    # expire_on_commit is off) so the snapshot starts with the queries below.
    await session.commit()
    await session.connection(execution_options={"isolation_level": "REPEATABLE READ"})
    rows: list[PulledRow] = []
    for table in SYNC_TABLES.values():
        model: Any = table.model
        query = select(model).where(model.server_seq > cursor)
        condition = table.visible(principal)
        if condition is not None:
            query = query.where(condition)
        for row in await session.scalars(query.order_by(model.server_seq).limit(limit + 1)):
            rows.append(PulledRow(table.name, row.id, row.server_seq, table.serialize(row)))
    await session.commit()

    rows.sort(key=lambda r: r.server_seq)
    page = rows[:limit]
    return PullPage(
        changes=page,
        cursor=page[-1].server_seq if page else cursor,
        has_more=len(rows) > limit,
    )
