"""Rules for alerts, their events and photos (docs/SPEC.md §2, §4, ADR-038)."""

import uuid
from typing import Any

from sqlalchemy import ColumnElement, func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.auth.deps import Principal
from app.models import (
    Alert,
    AlertEvent,
    AlertEventKind,
    AlertPhoto,
    AlertSubtype,
    Plot,
    UserRole,
)

# Only admin and staff mark an alert seen or resolved; anyone who sees it comments.
STATUS_KINDS = frozenset({AlertEventKind.seen, AlertEventKind.resolved})


def _own_alerts(principal: Principal) -> Any:
    return select(Alert.id).where(Alert.created_by == principal.user.id)


def alerts_visible(principal: Principal) -> ColumnElement[bool] | None:
    """Seasonal workers see their own alerts; admin and staff see all (§2).

    Who recorded an alert never changes, so the filter is stable for sync.
    """
    if principal.user.role != UserRole.seasonal:
        return None
    return Alert.created_by == principal.user.id


def alert_events_visible(principal: Principal) -> ColumnElement[bool] | None:
    if principal.user.role != UserRole.seasonal:
        return None
    return AlertEvent.alert_id.in_(_own_alerts(principal))


def alert_photos_visible(principal: Principal) -> ColumnElement[bool] | None:
    if principal.user.role != UserRole.seasonal:
        return None
    return AlertPhoto.alert_id.in_(_own_alerts(principal))


async def may_see(session: AsyncSession, principal: Principal, alert_id: uuid.UUID) -> bool:
    alert = await session.get(Alert, alert_id)
    return alert is not None and (
        principal.user.role != UserRole.seasonal or alert.created_by == principal.user.id
    )


async def _reversed(session: AsyncSession, model: Any, row_id: uuid.UUID) -> bool:
    found = await session.scalar(
        select(func.count()).where(model.corrects_id == row_id, model.is_reversal)
    )
    return bool(found)


async def _check_reversal(
    session: AsyncSession, principal: Principal, model: Any, payload: Any, fields: tuple[str, ...]
) -> str | None:
    original = await session.get(model, payload.corrects_id)
    if (
        original is None
        or original.is_reversal
        or any(getattr(original, f) != getattr(payload, f) for f in fields)
    ):
        return "reversal_mismatch"
    if principal.user.role != UserRole.admin and original.created_by != principal.user.id:
        return "reversal_forbidden"
    if await _reversed(session, model, original.id):
        return "already_reversed"
    return None


ALERT_FIELDS = (
    "ts",
    "lat",
    "lon",
    "plot_id",
    "category",
    "subtype_id",
    "subtype_text",
    "severity",
    "incidence_pct",
    "description",
)


async def check_alert(session: AsyncSession, principal: Principal, payload: Any) -> str | None:
    if payload.is_reversal:
        return await _check_reversal(session, principal, Alert, payload, ALERT_FIELDS)
    if payload.plot_id is not None and await session.get(Plot, payload.plot_id) is None:
        return "plot_unknown"
    if payload.subtype_id is not None:
        subtype = await session.get(AlertSubtype, payload.subtype_id)
        if subtype is None:
            return "subtype_unknown"
        if subtype.category != payload.category:
            return "subtype_category"
    return None


async def check_alert_event(
    session: AsyncSession, principal: Principal, payload: Any
) -> str | None:
    if not await may_see(session, principal, payload.alert_id):
        return "alert_unknown"
    if payload.is_reversal:
        return await _check_reversal(
            session, principal, AlertEvent, payload, ("alert_id", "kind", "ts", "text")
        )
    if payload.kind in STATUS_KINDS and principal.user.role == UserRole.seasonal:
        return "forbidden"
    return None


async def check_alert_photo(
    session: AsyncSession, principal: Principal, payload: Any
) -> str | None:
    alert = await session.get(Alert, payload.alert_id)
    if alert is None:
        return "alert_unknown"
    if payload.is_reversal:
        return await _check_reversal(
            session, principal, AlertPhoto, payload, ("alert_id", "sha256")
        )
    # Photos belong to the person who recorded the alert, or admin.
    if principal.user.role != UserRole.admin and alert.created_by != principal.user.id:
        return "forbidden"
    return None
