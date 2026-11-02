"""Rules for machine events and defect photos (docs/SPEC.md §2, §4, ADR-039)."""

from typing import Any

from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.alerts.service import check_reversal
from app.auth.deps import Principal
from app.models import (
    Machine,
    MachineEvent,
    MachineEventKind,
    MachineEventPhoto,
    MaintenanceItem,
    UserRole,
)

# Readings and defects come from anyone at the machine; closing them is for
# admin and staff.
STAFF_KINDS = frozenset({MachineEventKind.maintenance_done, MachineEventKind.defect_resolved})

EVENT_FIELDS = ("machine_id", "kind", "ts", "hours", "maintenance_item_id", "defect_id", "text")


async def check_machine_event(
    session: AsyncSession, principal: Principal, payload: Any
) -> str | None:
    if await session.get(Machine, payload.machine_id) is None:
        return "machine_unknown"
    if payload.is_reversal:
        return await check_reversal(session, principal, MachineEvent, payload, EVENT_FIELDS)
    if payload.kind in STAFF_KINDS and principal.user.role == UserRole.seasonal:
        return "forbidden"
    if payload.maintenance_item_id is not None:
        item = await session.get(MaintenanceItem, payload.maintenance_item_id)
        if item is None or item.machine_id != payload.machine_id:
            return "maintenance_item_unknown"
    if payload.defect_id is not None:
        defect = await session.get(MachineEvent, payload.defect_id)
        if (
            defect is None
            or defect.kind != MachineEventKind.defect
            or defect.is_reversal
            or defect.machine_id != payload.machine_id
        ):
            return "defect_unknown"
        resolved = await session.scalar(
            select(func.count()).where(
                MachineEvent.defect_id == defect.id,
                MachineEvent.is_reversal.is_(False),
                MachineEvent.id.not_in(
                    select(MachineEvent.corrects_id).where(
                        MachineEvent.is_reversal, MachineEvent.corrects_id.is_not(None)
                    )
                ),
            )
        )
        if resolved:
            return "defect_already_resolved"
    return None


async def check_machine_event_photo(
    session: AsyncSession, principal: Principal, payload: Any
) -> str | None:
    event = await session.get(MachineEvent, payload.machine_event_id)
    if event is None or event.is_reversal or event.kind != MachineEventKind.defect:
        return "defect_unknown"
    if payload.is_reversal:
        return await check_reversal(
            session, principal, MachineEventPhoto, payload, ("machine_event_id", "sha256")
        )
    # Photos belong to the person who reported the defect, or admin.
    if principal.user.role != UserRole.admin and event.created_by != principal.user.id:
        return "forbidden"
    return None
