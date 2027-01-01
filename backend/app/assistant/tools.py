"""What the assistant may read and suggest (ADR-095).

Every tool sees only what the person sees in the app, and only modules that are on.
Suggestions are never stored: they go back to the app, which opens the normal form.
People appear as "Person N" (app.assistant.people), never by name.
"""

import uuid
from collections.abc import Awaitable, Callable
from dataclasses import dataclass, field
from datetime import date, datetime, time, timedelta
from decimal import Decimal
from typing import Any
from zoneinfo import ZoneInfo

from sqlalchemy import Select, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.alerts.service import alerts_visible
from app.assistant.people import People
from app.farm import Modules
from app.models import (
    Alert,
    AlertCategory,
    AlertEvent,
    AlertEventKind,
    Machine,
    Plot,
    PlotCrop,
    PlotStatus,
    Product,
    SprayApplication,
    Task,
    TaskEvent,
    TaskEventKind,
    TaskPriority,
    User,
    UserRole,
    Variety,
    WorkRecord,
    WorkSession,
    WorkType,
)
from app.plots.naming import plot_label
from app.plots.purposes import crop_text, purpose_of
from app.reports.service import season_of
from app.stock.service import balances
from app.tasks.service import assigned_tasks
from app.work.service import records_visible

BERLIN = ZoneInfo("Europe/Berlin")
# Rows per answer; the model is told when a list was cut.
MAX_ROWS = 150


class ToolInputError(Exception):
    """Wrong arguments from the model; it gets the message and may try again."""


@dataclass
class Proposal:
    """A suggested entry the app opens in its normal form; nothing is saved."""

    kind: str  # "work_entry" | "task" | "alert"
    data: dict[str, Any]


@dataclass
class ToolContext:
    session: AsyncSession
    user: User
    modules: Modules
    people: People
    language: str
    proposals: list[Proposal] = field(default_factory=list)

    @property
    def role(self) -> UserRole:
        return self.user.role


Handler = Callable[[ToolContext, dict[str, Any]], Awaitable[Any]]


@dataclass(frozen=True)
class Tool:
    name: str
    description: str
    schema: dict[str, Any]
    handler: Handler
    available: Callable[[ToolContext], bool] = lambda _ctx: True


# --- helpers ---------------------------------------------------------------------


def _obj(properties: dict[str, Any], required: list[str] | None = None) -> dict[str, Any]:
    return {
        "type": "object",
        "properties": properties,
        "required": required or [],
        "additionalProperties": False,
    }


_DATE = {"type": "string", "description": "Datum JJJJ-MM-TT"}
_UUID = {"type": "string", "description": "id aus einem Lesewerkzeug"}


def _day(value: Any, name: str) -> date:
    try:
        return date.fromisoformat(str(value))
    except ValueError as exc:
        raise ToolInputError(f"{name}: Datum im Format JJJJ-MM-TT erwartet") from exc


def _id(value: Any, name: str) -> uuid.UUID:
    try:
        return uuid.UUID(str(value))
    except ValueError as exc:
        raise ToolInputError(f"{name}: ungültige id") from exc


def _range(args: dict[str, Any], default_days: int) -> tuple[date, date, datetime, datetime]:
    today = datetime.now(BERLIN).date()
    last = _day(args["to"], "to") if args.get("to") else today
    first = _day(args["from"], "from") if args.get("from") else last - timedelta(days=default_days)
    if first > last:
        raise ToolInputError("from liegt nach to")
    start = datetime.combine(first, time.min, BERLIN)
    end = datetime.combine(last + timedelta(days=1), time.min, BERLIN)
    return first, last, start, end


def _berlin(ts: datetime) -> str:
    return ts.astimezone(BERLIN).strftime("%Y-%m-%d %H:%M")


def _hours(seconds: int) -> float:
    return round(seconds / 3600, 2)


def _ha(m2: Decimal | None) -> float | None:
    return None if m2 is None else round(float(m2) / 10_000, 4)


def _name(ctx: ToolContext, l10n: dict[str, Any]) -> str:
    return str(l10n.get(ctx.language) or l10n.get("de") or next(iter(l10n.values()), ""))


def _limited(rows: list[Any]) -> dict[str, Any]:
    out: dict[str, Any] = {"rows": rows[:MAX_ROWS]}
    if len(rows) > MAX_ROWS:
        out["cut"] = f"nur die ersten {MAX_ROWS} von {len(rows)}; Zeitraum oder Filter enger wählen"
    return out


def _where(query: Select[Any], condition: Any) -> Select[Any]:
    return query if condition is None else query.where(condition)


async def _plots(ctx: ToolContext, ids: list[uuid.UUID]) -> dict[uuid.UUID, Plot]:
    if not ids:
        return {}
    rows = await ctx.session.scalars(select(Plot).where(Plot.id.in_(ids)))
    return {p.id: p for p in rows}


async def _work_types(ctx: ToolContext) -> dict[uuid.UUID, WorkType]:
    return {t.id: t for t in await ctx.session.scalars(select(WorkType))}


async def _machines(ctx: ToolContext) -> dict[uuid.UUID, Machine]:
    return {m.id: m for m in await ctx.session.scalars(select(Machine))}


def _admin_or_staff(ctx: ToolContext) -> bool:
    return ctx.role != UserRole.seasonal


# --- read tools ------------------------------------------------------------------


def _today() -> date:
    return datetime.now(BERLIN).date()


async def list_plots(ctx: ToolContext, args: dict[str, Any]) -> Any:
    query = select(Plot).where(Plot.active)
    if not args.get("include_cleared"):
        query = query.where(Plot.status == PlotStatus.active)
    plots = sorted(await ctx.session.scalars(query), key=lambda p: plot_label(p, ctx.user).lower())
    varieties = {v.id: v.name for v in await ctx.session.scalars(select(Variety))}
    season = season_of(_today())
    crops = {
        c.plot_id: crop_text(c.crop_eppo_code, c.crop_name, purpose_of(c))
        for c in await ctx.session.scalars(
            select(PlotCrop).where(PlotCrop.active, PlotCrop.season == season)
        )
    }
    return _limited(
        [
            {
                "id": str(p.id),
                "name": plot_label(p, ctx.user),
                "gewann": p.field_name,
                "kind": p.kind.value,
                "variety": varieties.get(p.variety_id) if p.variety_id else None,
                "crop_this_season": crops.get(p.id),
                "area_ha": _ha(p.area_m2_official or p.area_m2_calc),
                "planting_year": p.planting_year,
                "status": p.status.value,
            }
            for p in plots
        ]
    )


async def list_work_types(ctx: ToolContext, _: dict[str, Any]) -> Any:
    types = await ctx.session.scalars(select(WorkType).where(WorkType.active))
    return [
        {"id": str(t.id), "name": _name(ctx, t.name_l10n), "category": t.category.value}
        for t in types
    ]


async def list_machines(ctx: ToolContext, _: dict[str, Any]) -> Any:
    machines = await ctx.session.scalars(
        select(Machine).where(Machine.active).order_by(Machine.name)
    )
    return [
        {"id": str(m.id), "name": m.name, "kind": m.kind.value if m.kind else None}
        for m in machines
    ]


async def list_people(ctx: ToolContext, _: dict[str, Any]) -> Any:
    visible = ctx.people.users.values()
    if ctx.role == UserRole.seasonal and not ctx.user.can_lead_crew:
        visible = [ctx.user]  # type: ignore[assignment]
    return [
        {"ref": ctx.people.ref(u.id), "role": u.role.value, "is_me": u.id == ctx.user.id}
        for u in visible
        if u.active and u.deleted_at is None
    ]


async def work_history(ctx: ToolContext, args: dict[str, Any]) -> Any:
    first, last, start, end = _range(args, 30)
    reversed_ids = select(WorkSession.corrects_id).where(WorkSession.is_reversal)
    query = (
        select(WorkRecord)
        .join(WorkSession, WorkRecord.session_id == WorkSession.id)
        .where(
            WorkSession.is_reversal.is_(False),
            WorkSession.id.not_in(reversed_ids),
            WorkRecord.started_at >= start,
            WorkRecord.started_at < end,
        )
        .order_by(WorkRecord.started_at)
    )
    query = _where(query, records_visible_for(ctx))
    if args.get("plot_id"):
        query = query.where(WorkRecord.plot_id == _id(args["plot_id"], "plot_id"))
    if args.get("work_type_id"):
        query = query.where(WorkRecord.work_type_id == _id(args["work_type_id"], "work_type_id"))
    if args.get("person"):
        person = ctx.people.resolve(str(args["person"]))
        if person is None:
            raise ToolInputError("person: unbekannte Person, list_people verwenden")
        query = query.where(WorkRecord.user_id == person)
    records = list(await ctx.session.scalars(query))
    plots = await _plots(ctx, list({r.plot_id for r in records if r.plot_id}))
    types = await _work_types(ctx)
    machines = await _machines(ctx)
    total_s = sum(r.field_time_s + r.transit_time_s for r in records)
    out = _limited(
        [
            {
                "start": _berlin(r.started_at),
                "plot": plot_label(plots[r.plot_id], ctx.user) if r.plot_id in plots else None,
                "work_type": _name(ctx, types[r.work_type_id].name_l10n),
                "person": ctx.people.ref(r.user_id),
                "field_hours": _hours(r.field_time_s),
                "transit_hours": _hours(r.transit_time_s),
                "machine": machines[r.machine_id].name if r.machine_id in machines else None,
            }
            for r in records
        ]
    )
    out |= {"from": first.isoformat(), "to": last.isoformat(), "total_hours": _hours(total_s)}
    return out


def records_visible_for(ctx: ToolContext) -> Any:
    # records_visible takes a principal; it only reads .user.
    return records_visible(_PrincipalLike(ctx.user))  # type: ignore[arg-type]


@dataclass(frozen=True)
class _PrincipalLike:
    user: User


def _materials(task: Task) -> dict[str, Any]:
    """Only where there is something to say, to keep the answer short."""
    out: dict[str, Any] = {}
    if task.materials:
        out["materials"] = [
            {"name": m["product_name"], "per_ha": m["amount_per_ha"], "unit": m["unit"]}
            for m in task.materials
        ]
    if not task.released:
        out["draft"] = True
    return out


async def open_tasks(ctx: ToolContext, _: dict[str, Any]) -> Any:
    reversed_events = select(TaskEvent.corrects_id).where(TaskEvent.is_reversal)
    closed = select(TaskEvent.task_id).where(
        TaskEvent.kind.in_([TaskEventKind.done, TaskEventKind.cancelled]),
        TaskEvent.is_reversal.is_(False),
        TaskEvent.id.not_in(reversed_events),
    )
    query = select(Task).where(Task.active, Task.id.not_in(closed)).order_by(Task.due_date)
    query = _where(query, assigned_tasks(_PrincipalLike(ctx.user)))  # type: ignore[arg-type]
    tasks = list(await ctx.session.scalars(query))
    plots = await _plots(ctx, list({p for t in tasks for p in t.plot_ids}))
    types = await _work_types(ctx)
    return _limited(
        [
            {
                "id": str(t.id),
                "title": t.title,
                "work_type": _name(ctx, types[t.work_type_id].name_l10n),
                "plots": [plot_label(plots[p], ctx.user) for p in t.plot_ids if p in plots],
                "due": t.due_date.isoformat() if t.due_date else None,
                "priority": t.priority.value,
                "assigned": [ctx.people.ref(u) for u in t.assigned_user_ids],
                **_materials(t),
            }
            for t in tasks
        ]
    )


async def spray_history(ctx: ToolContext, args: dict[str, Any]) -> Any:
    first, last, start, end = _range(args, 90)
    reversed_ids = select(SprayApplication.corrects_id).where(SprayApplication.is_reversal)
    query = (
        select(SprayApplication)
        .where(
            SprayApplication.is_reversal.is_(False),
            SprayApplication.id.not_in(reversed_ids),
            SprayApplication.started_at >= start,
            SprayApplication.started_at < end,
        )
        .order_by(SprayApplication.started_at)
    )
    apps = list(await ctx.session.scalars(query))
    wanted = _id(args["plot_id"], "plot_id") if args.get("plot_id") else None
    if wanted:
        apps = [a for a in apps if any(p.plot_id == wanted for p in a.plots)]
    plots = await _plots(ctx, list({p.plot_id for a in apps for p in a.plots}))
    out = _limited(
        [
            {
                "start": _berlin(a.started_at),
                "plots": [
                    plot_label(plots[p.plot_id], ctx.user) for p in a.plots if p.plot_id in plots
                ],
                "products": [
                    {
                        "name": i.product_name,
                        "registration_number": i.registration_number,
                        "dose_per_ha": float(i.dose_per_ha),
                        "total": float(i.total_quantity),
                    }
                    for i in a.items
                ],
                "bbch": a.bbch_stage,
                "target": a.target,
                "water_l_per_ha": float(a.water_l_per_ha) if a.water_l_per_ha else None,
                "applicator": ctx.people.ref(a.applicator_user_id),
            }
            for a in apps
        ]
    )
    return out | {"from": first.isoformat(), "to": last.isoformat()}


async def stock_levels(ctx: ToolContext, _: dict[str, Any]) -> Any:
    levels = await balances(ctx.session)
    products = await ctx.session.scalars(
        select(Product).where(Product.active).order_by(Product.name)
    )
    return _limited(
        [
            {
                "name": p.name,
                "kind": p.kind.value,
                "registration_number": p.registration_number,
                "stock": float(levels.get(p.id, Decimal(0))),
                "unit": p.unit.value,
            }
            for p in products
        ]
    )


async def recent_alerts(ctx: ToolContext, args: dict[str, Any]) -> Any:
    first, last, start, end = _range(args, 60)
    query = select(Alert).where(
        Alert.is_reversal.is_(False),
        Alert.id.not_in(select(Alert.corrects_id).where(Alert.is_reversal)),
        Alert.ts >= start,
        Alert.ts < end,
    )
    query = _where(query, alerts_visible(_PrincipalLike(ctx.user)))  # type: ignore[arg-type]
    alerts = list(await ctx.session.scalars(query.order_by(Alert.ts)))
    resolved = set(
        await ctx.session.scalars(
            select(AlertEvent.alert_id).where(
                AlertEvent.kind == AlertEventKind.resolved,
                AlertEvent.is_reversal.is_(False),
                AlertEvent.id.not_in(select(AlertEvent.corrects_id).where(AlertEvent.is_reversal)),
            )
        )
    )
    plots = await _plots(ctx, list({a.plot_id for a in alerts if a.plot_id}))
    out = _limited(
        [
            {
                "ts": _berlin(a.ts),
                "plot": plot_label(plots[a.plot_id], ctx.user) if a.plot_id in plots else None,
                "category": a.category.value,
                "what": a.subtype_text,
                "severity": a.severity,
                "incidence_pct": float(a.incidence_pct) if a.incidence_pct is not None else None,
                "description": ctx.people.hide(a.description or ""),
                "resolved": a.id in resolved,
            }
            for a in alerts
        ]
    )
    return out | {"from": first.isoformat(), "to": last.isoformat()}


# --- suggestions -----------------------------------------------------------------


async def _check_plots(ctx: ToolContext, values: Any) -> list[Plot]:
    ids = [_id(v, "plot_ids") for v in values or []]
    plots = await _plots(ctx, ids)
    missing = [str(i) for i in ids if i not in plots or not plots[i].active]
    if missing:
        raise ToolInputError(f"unbekannte Schläge: {', '.join(missing)}; list_plots verwenden")
    return [plots[i] for i in ids]


async def _check_work_type(ctx: ToolContext, value: Any) -> WorkType:
    wt = await ctx.session.get(WorkType, _id(value, "work_type_id"))
    if wt is None or not wt.active:
        raise ToolInputError("unbekannte Arbeitsart; list_work_types verwenden")
    return wt


def _check_people(ctx: ToolContext, refs: Any) -> list[uuid.UUID]:
    ids = []
    for ref in refs or []:
        uid = ctx.people.resolve(str(ref))
        if uid is None:
            raise ToolInputError(f"unbekannte Person {ref}; list_people verwenden")
        ids.append(uid)
    return ids


def _plot_refs(ctx: ToolContext, plots: list[Plot]) -> list[dict[str, str]]:
    return [{"id": str(p.id), "name": plot_label(p, ctx.user)} for p in plots]


def _people_refs(ctx: ToolContext, ids: list[uuid.UUID]) -> list[dict[str, str]]:
    return [{"id": str(u), "name": ctx.people.shown(u)} for u in ids]


async def propose_work_entry(ctx: ToolContext, args: dict[str, Any]) -> Any:
    wt = await _check_work_type(ctx, args.get("work_type_id"))
    plots = await _check_plots(ctx, args.get("plot_ids"))
    day = _day(args.get("date") or datetime.now(BERLIN).date().isoformat(), "date")
    if day > datetime.now(BERLIN).date():
        raise ToolInputError("date liegt in der Zukunft; dafür eine Aufgabe vorschlagen")
    hours = args.get("hours")
    if hours is not None and not 0 < float(hours) <= 24:
        raise ToolInputError("hours zwischen 0 und 24")
    start = args.get("start_time")
    if start is not None:
        try:
            time.fromisoformat(str(start))
        except ValueError as exc:
            raise ToolInputError("start_time im Format HH:MM") from exc
    machine = None
    if args.get("machine_id"):
        machine = await ctx.session.get(Machine, _id(args["machine_id"], "machine_id"))
        if machine is None or not machine.active:
            raise ToolInputError("unbekannte Maschine; list_machines verwenden")
    crew = _check_people(ctx, args.get("people")) or [ctx.user.id]
    if ctx.role == UserRole.seasonal and not ctx.user.can_lead_crew and crew != [ctx.user.id]:
        raise ToolInputError("nur Einträge für die fragende Person selbst")
    ctx.proposals.append(
        Proposal(
            "work_entry",
            {
                "work_type": {"id": str(wt.id), "name": _name(ctx, wt.name_l10n)},
                "plots": _plot_refs(ctx, plots),
                "date": day.isoformat(),
                "start_time": start,
                "hours": float(hours) if hours is not None else None,
                "machine": {"id": str(machine.id), "name": machine.name} if machine else None,
                "people": _people_refs(ctx, crew),
                "note": ctx.people.reveal(str(args.get("note") or "")) or None,
            },
        )
    )
    return {
        "ok": True,
        "shown_to_user": "Vorschlag als Karte angezeigt; gespeichert wird erst nach Bestätigung",
    }


async def propose_task(ctx: ToolContext, args: dict[str, Any]) -> Any:
    wt = await _check_work_type(ctx, args.get("work_type_id"))
    plots = await _check_plots(ctx, args.get("plot_ids"))
    due = _day(args["due_date"], "due_date") if args.get("due_date") else None
    priority = str(args.get("priority") or TaskPriority.normal.value)
    if priority not in {p.value for p in TaskPriority}:
        raise ToolInputError(f"priority: eines von {[p.value for p in TaskPriority]}")
    assigned = _check_people(ctx, args.get("assigned"))
    ctx.proposals.append(
        Proposal(
            "task",
            {
                "work_type": {"id": str(wt.id), "name": _name(ctx, wt.name_l10n)},
                "title": ctx.people.reveal(str(args.get("title") or "")) or None,
                "plots": _plot_refs(ctx, plots),
                "due_date": due.isoformat() if due else None,
                "priority": priority,
                "assigned": _people_refs(ctx, assigned),
                "notes": ctx.people.reveal(str(args.get("notes") or "")) or None,
            },
        )
    )
    return {
        "ok": True,
        "shown_to_user": "Vorschlag als Karte angezeigt; gespeichert wird erst nach Bestätigung",
    }


async def propose_alert(ctx: ToolContext, args: dict[str, Any]) -> Any:
    category = str(args.get("category") or "")
    if category not in {c.value for c in AlertCategory}:
        raise ToolInputError(f"category: eines von {[c.value for c in AlertCategory]}")
    plots = await _check_plots(ctx, [args["plot_id"]] if args.get("plot_id") else [])
    severity = args.get("severity")
    if severity is not None and int(severity) not in range(1, 6):
        raise ToolInputError("severity 1 bis 5")
    ctx.proposals.append(
        Proposal(
            "alert",
            {
                "category": category,
                "plot": _plot_refs(ctx, plots)[0] if plots else None,
                "severity": int(severity) if severity is not None else None,
                "description": ctx.people.reveal(str(args.get("description") or "")) or None,
            },
        )
    )
    return {
        "ok": True,
        "shown_to_user": "Vorschlag als Karte angezeigt; gespeichert wird erst nach Bestätigung",
    }


_RANGE = {"from": _DATE, "to": _DATE}

TOOLS: list[Tool] = [
    Tool(
        "list_plots",
        "Schläge des Betriebs mit id, Name, Gewann, Art (vineyard/arable), Rebsorte bzw. "
        "Kultur dieses Jahres, Fläche in ha, Pflanzjahr.",
        _obj({"include_cleared": {"type": "boolean", "description": "auch gerodete Schläge"}}),
        list_plots,
    ),
    Tool("list_work_types", "Arbeitsarten mit id und Name.", _obj({}), list_work_types),
    Tool(
        "list_machines",
        "Maschinen und Anbaugeräte mit id und Name.",
        _obj({}),
        list_machines,
        lambda ctx: ctx.modules.machines,
    ),
    Tool(
        "list_people",
        "Personen des Betriebs als Kürzel (Person N) mit Rolle; is_me ist die fragende Person.",
        _obj({}),
        list_people,
    ),
    Tool(
        "work_history",
        "Gebuchte Arbeit (Arbeitsgänge) im Zeitraum, optional je Schlag, Arbeitsart oder "
        "Person, mit Feld- und Wegzeit in Stunden. Ohne Zeitraum: letzte 30 Tage.",
        _obj(
            _RANGE
            | {
                "plot_id": _UUID,
                "work_type_id": _UUID,
                "person": {"type": "string", "description": "Kürzel wie 'Person 3'"},
            }
        ),
        work_history,
    ),
    Tool(
        "open_tasks",
        "Offene Aufgaben mit Arbeitsart, Schlägen, Fälligkeit, Priorität und Zuteilung.",
        _obj({}),
        open_tasks,
    ),
    Tool(
        "spray_history",
        "Pflanzenschutz-Anwendungen im Zeitraum, optional je Schlag: Mittel, Aufwandmenge je ha, "
        "BBCH, Zielorganismus. Ohne Zeitraum: letzte 90 Tage.",
        _obj(_RANGE | {"plot_id": _UUID}),
        spray_history,
        lambda ctx: ctx.modules.spray and _admin_or_staff(ctx),
    ),
    Tool(
        "stock_levels",
        "Aktueller Lagerbestand je Mittel.",
        _obj({}),
        stock_levels,
        lambda ctx: ctx.modules.stock and _admin_or_staff(ctx),
    ),
    Tool(
        "recent_alerts",
        "Meldungen (Krankheit, Schädling, Schaden …) im Zeitraum, ob erledigt. "
        "Ohne Zeitraum: letzte 60 Tage.",
        _obj(_RANGE),
        recent_alerts,
        lambda ctx: ctx.modules.alerts,
    ),
    Tool(
        "propose_work_entry",
        "Schlägt einen Arbeitseintrag für erledigte Arbeit vor. Speichert NICHT: die Person "
        "sieht eine Karte und bestätigt im normalen Formular. ids vorher mit den "
        "Lesewerkzeugen ermitteln.",
        _obj(
            {
                "work_type_id": _UUID,
                "plot_ids": {"type": "array", "items": _UUID},
                "date": _DATE,
                "start_time": {"type": "string", "description": "HH:MM, falls genannt"},
                "hours": {"type": "number", "description": "Dauer in Stunden, falls genannt"},
                "machine_id": _UUID,
                "people": {
                    "type": "array",
                    "items": {"type": "string"},
                    "description": "Kürzel der Beteiligten; leer = fragende Person",
                },
                "note": {"type": "string"},
            },
            ["work_type_id", "plot_ids"],
        ),
        propose_work_entry,
    ),
    Tool(
        "propose_task",
        "Schlägt eine neue Aufgabe vor (geplante Arbeit). Speichert NICHT: die Betriebsleitung "
        "bestätigt im normalen Formular.",
        _obj(
            {
                "work_type_id": _UUID,
                "plot_ids": {"type": "array", "items": _UUID},
                "title": {"type": "string"},
                "due_date": _DATE,
                "priority": {"type": "string", "enum": [p.value for p in TaskPriority]},
                "assigned": {"type": "array", "items": {"type": "string"}},
                "notes": {"type": "string"},
            },
            ["work_type_id", "plot_ids"],
        ),
        propose_task,
        lambda ctx: ctx.role == UserRole.admin,
    ),
    Tool(
        "propose_alert",
        "Schlägt eine Meldung vor (Krankheit, Schädling, Schaden, Infrastruktur). Speichert "
        "NICHT: die Person bestätigt im normalen Formular und kann Fotos anhängen.",
        _obj(
            {
                "category": {"type": "string", "enum": [c.value for c in AlertCategory]},
                "plot_id": _UUID,
                "severity": {"type": "integer", "description": "1 (gering) bis 5 (stark)"},
                "description": {"type": "string"},
            },
            ["category", "description"],
        ),
        propose_alert,
        lambda ctx: ctx.modules.alerts,
    ),
]


def tools_for(ctx: ToolContext) -> list[Tool]:
    return [t for t in TOOLS if t.available(ctx)]


async def call_tool(ctx: ToolContext, tools: list[Tool], name: str, args: dict[str, Any]) -> Any:
    """The tool's result, or {"error": …} the model can react to."""
    tool = next((t for t in tools if t.name == name), None)
    if tool is None:
        return {"error": f"unbekanntes Werkzeug {name}"}
    try:
        return await tool.handler(ctx, args if isinstance(args, dict) else {})
    except ToolInputError as exc:
        return {"error": str(exc)}
    except (TypeError, ValueError, KeyError) as exc:
        return {"error": f"ungültige Eingabe: {exc}"}


__all__ = ["TOOLS", "Proposal", "Tool", "ToolContext", "call_tool", "tools_for"]
