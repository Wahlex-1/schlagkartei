"""Push and pull (docs/SPEC.md §5, ADR-005, ADR-016)."""

import logging
import uuid
from collections import defaultdict
from dataclasses import dataclass
from enum import StrEnum
from typing import Any

from pydantic import ValidationError
from sqlalchemy import (
    ARRAY,
    BigInteger,
    Text,
    any_,
    literal,
    literal_column,
    select,
    text,
    union_all,
)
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
        same_content = getattr(existing, "created_by", None) == principal.user.id and (
            table.push_same(existing, payload)
            if table.push_same is not None
            else table.push_payload.model_validate(existing) == payload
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
class PullPage:
    # Each one a JSON object {"table", "id", "server_seq", "data"} (ADR-123).
    changes: list[str]
    cursor: int
    has_more: bool


async def pull(session: AsyncSession, principal: Principal, cursor: int, limit: int) -> PullPage:
    """All rows visible to `principal` with server_seq > cursor, oldest first.

    First the numbers alone: which rows of which tables make up this page. Then only
    those rows are read. The whole read runs in one REPEATABLE READ snapshot so a push
    committing between the queries cannot make the cursor skip a row.
    """
    # Loading the principal already opened a transaction; end it (objects stay loaded,
    # expire_on_commit is off) so the snapshot starts with the queries below.
    await session.commit()
    await session.connection(execution_options={"isolation_level": "REPEATABLE READ"})
    # Most pulls find nothing new. Numbers are only ever handed out upwards, so none
    # above the cursor means no row above it either.
    last_number = await session.scalar(text("SELECT last_value FROM server_seq"))
    if last_number is not None and last_number <= cursor:
        await session.commit()
        return PullPage([], cursor, False)

    heads = []
    for table in SYNC_TABLES.values():
        model: Any = table.model
        head = select(
            literal_column(f"'{table.name}'", Text).label("name"),
            model.server_seq.label("server_seq"),
        ).where(model.server_seq > cursor)
        condition = table.visible(principal)
        if condition is not None:
            head = head.where(condition)
        heads.append(select(head.order_by(model.server_seq).limit(limit + 1).subquery()))
    merged = union_all(*heads).subquery()
    found = (
        await session.execute(select(merged).order_by(merged.c.server_seq).limit(limit + 1))
    ).all()
    page = found[:limit]
    if not page:
        await session.commit()
        return PullPage([], cursor, False)

    numbers: dict[str, list[int]] = defaultdict(list)
    for name, number in page:
        numbers[name].append(number)
    parts = []
    for name, wanted in numbers.items():
        table = SYNC_TABLES[name]
        model = table.model
        parts.append(
            select(model.server_seq.label("server_seq"), table.change().label("change")).where(
                # One array instead of up to `limit` parameters.
                model.server_seq == any_(literal(wanted, ARRAY(BigInteger)))
            )
        )
    rows = union_all(*parts).subquery()
    changes = list(await session.scalars(select(rows.c.change).order_by(rows.c.server_seq)))
    await session.commit()
    return PullPage(changes, page[-1].server_seq, len(found) > limit)
