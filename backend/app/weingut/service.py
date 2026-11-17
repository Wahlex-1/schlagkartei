"""Uploads of Weingut.db, linking, hints and their decisions (ADR-045).

The program on the iMac sends the file; the server keeps it as a backup, links its
rows to the app's master data and lists the differences as hints. Taking a value
into the app happens here; writing into Weingut.db is left to the iMac as an op.
"""

import hashlib
import os
import uuid
from collections import defaultdict
from dataclasses import dataclass, field
from datetime import UTC, date, datetime, timedelta
from decimal import Decimal
from pathlib import Path
from typing import Any

from fastapi import status
from sqlalchemy import delete, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.errors import ApiError
from app.importers.weingut import _match_parcel
from app.models import (
    HintStatus,
    Machine,
    OpStatus,
    Plot,
    PlotKind,
    PlotParcel,
    User,
    Variety,
    VarietyColor,
    WeingutHint,
    WeingutKind,
    WeingutLink,
    WeingutOp,
    WeingutUpload,
)
from app.plots import service as plots
from app.plots.naming import refresh_field_labels
from app.plots.service import ParcelInput
from app.weingut.compare import Direction, Values, compare
from app.weingut.snapshot import (
    PARCEL_PREFIX,
    ParcelRow,
    Snapshot,
    is_sqlite,
    number,
    parcel_field,
    parcel_value,
    read_snapshot,
)

MAX_BYTES = 50 * 1024 * 1024


@dataclass
class Side:
    """Comparable rows of one side: id -> (label, values)."""

    rows: dict[WeingutKind, dict[Any, tuple[str, Values]]] = field(
        default_factory=lambda: defaultdict(dict)
    )


@dataclass
class Summary:
    upload_id: uuid.UUID
    linked: int
    open_hints: int


# --- the app side ----------------------------------------------------------------


def _parcel_key(parcel: PlotParcel) -> str:
    return parcel_field(parcel.district_number, parcel.parcel_number)


async def app_side(session: AsyncSession) -> Side:
    side = Side()
    varieties = {v.id: v for v in await session.scalars(select(Variety).where(Variety.active))}
    for v in varieties.values():
        side.rows[WeingutKind.variety][v.id] = (v.name, {"name": v.name, "color": v.color.value})
    for m in await session.scalars(select(Machine).where(Machine.active)):
        side.rows[WeingutKind.machine][m.id] = (
            m.name,
            {
                "name": m.name,
                "purchase_date": m.purchase_date.isoformat() if m.purchase_date else None,
                "purchase_price": number(m.purchase_price),
                "service_life_years": m.service_life_years,
            },
        )
    current = list(
        await session.scalars(
            select(Plot).where(Plot.active, Plot.valid_to.is_(None), Plot.kind == PlotKind.vineyard)
        )
    )
    parcels: dict[uuid.UUID, list[PlotParcel]] = defaultdict(list)
    for parcel in await session.scalars(
        select(PlotParcel).where(PlotParcel.active, PlotParcel.plot_id.in_([p.id for p in current]))
    ):
        parcels[parcel.plot_id].append(parcel)
    for plot in current:
        variety = varieties.get(plot.variety_id) if plot.variety_id else None
        values: Values = {
            "name": plot.name,
            "field_name": plot.field_name,
            "variety": variety.name if variety else None,
            "rootstock": plot.rootstock,
            "planting_year": plot.planting_year,
            "row_count": plot.row_count,
            "vine_spacing_m": number(plot.vine_spacing_m),
        }
        for key, group in _group(parcels[plot.id], _parcel_key).items():
            first = group[0]
            values[key] = parcel_value(
                float(sum(p.share_m2 for p in group)),
                first.site_name,
                first.site_number,
                first.owned,
                first.cooperative_delivery,
            )
        side.rows[WeingutKind.plot][plot.id] = (plot.name, values)
    return side


def _group[T](items: list[T], key: Any) -> dict[str, list[T]]:
    out: dict[str, list[T]] = defaultdict(list)
    for item in items:
        out[key(item)].append(item)
    return out


# --- the Weingut.db side -----------------------------------------------------------


async def _labels(session: AsyncSession, rows: list[ParcelRow]) -> dict[int, str]:
    """Official parcel number per `stück` row, matched as in the takeover (ADR-022)."""
    out: dict[int, str] = {}
    cache: dict[tuple[str, str, float], str] = {}
    for row in rows:
        key = (row.district_number, row.number, row.parcel_area_m2)
        if key not in cache:
            match = await _match_parcel(session, *key)
            cache[key] = match.label if match else row.number
        out[row.id] = cache[key]
    return out


async def weingut_side(session: AsyncSession, snap: Snapshot) -> Side:
    side = Side()
    for vid, values in snap.varieties.items():
        side.rows[WeingutKind.variety][vid] = (values["name"], values)
    for mid, values in snap.machines.items():
        side.rows[WeingutKind.machine][mid] = (values["name"] or f"#{mid}", values)
    labels = await _labels(session, snap.parcels)
    by_unit = _group(snap.parcels, lambda r: str(r.unit_id))
    for uid, unit in snap.units.items():
        values = dict(unit)
        groups = _group(
            by_unit.get(str(uid), []), lambda r: parcel_field(r.district_number, labels[r.id])
        )
        for key, group in groups.items():
            first = group[0]
            values[key] = parcel_value(
                sum(r.share_m2 for r in group),
                first.site_name,
                first.site_number,
                first.owned,
                first.cooperative_delivery,
            )
        side.rows[WeingutKind.plot][uid] = (unit["name"] or f"#{uid}", values)
    return side


# --- linking -----------------------------------------------------------------------


def _parcel_keys(values: Values) -> set[str]:
    return {k for k in values if k.startswith(PARCEL_PREFIX)}


def auto_links(
    kind: WeingutKind,
    weingut: dict[Any, tuple[str, Values]],
    app: dict[Any, tuple[str, Values]],
) -> list[tuple[int, uuid.UUID]]:
    """Pairs for rows not linked yet: the same name, unique on both sides; plots
    without such a name by most shared parcels, then the same variety and planting
    year (several units on shares of one parcel), if that is clear."""
    pairs: list[tuple[int, uuid.UUID]] = []

    def unique(rows: dict[Any, tuple[str, Values]], key: Any) -> dict[Any, Any]:
        seen: dict[Any, list[Any]] = defaultdict(list)
        for rid, (_, values) in rows.items():
            seen[key(values)].append(rid)
        return {k: ids[0] for k, ids in seen.items() if len(ids) == 1 and k is not None}

    def name(values: Values) -> Any:
        return values.get("name")

    if kind == WeingutKind.machine:
        # Same name and purchase date first, as in the takeover (ADR-030).
        by_date_w = unique(weingut, lambda v: (v["name"], v["purchase_date"]))
        by_date_a = unique(app, lambda v: (v["name"], v["purchase_date"]))
        for k, wid in by_date_w.items():
            if k in by_date_a:
                pairs.append((wid, by_date_a[k]))
    taken_w = {w for w, _ in pairs}
    taken_a = {a for _, a in pairs}
    rest_w = {k: v for k, v in weingut.items() if k not in taken_w}
    rest_a = {k: v for k, v in app.items() if k not in taken_a}
    names_a = unique(rest_a, name)
    for n, wid in unique(rest_w, name).items():
        if n in names_a:
            pairs.append((wid, names_a[n]))
    if kind != WeingutKind.plot:
        return pairs
    taken_w = {w for w, _ in pairs}
    taken_a = {a for _, a in pairs}
    rest_a = {k: v for k, v in app.items() if k not in taken_a}
    for wid, (_, values) in weingut.items():
        keys = _parcel_keys(values)
        if wid in taken_w or not keys:
            continue
        scores = sorted(
            (
                (
                    len(keys & _parcel_keys(v)),
                    v.get("variety") == values.get("variety"),
                    v.get("planting_year") == values.get("planting_year"),
                    aid,
                )
                for aid, (_, v) in rest_a.items()
            ),
            key=lambda s: (-s[0], not s[1], not s[2]),
        )
        if not scores or scores[0][0] * 2 < len(keys):
            continue
        if len(scores) > 1 and scores[1][:3] == scores[0][:3]:
            continue
        aid = scores[0][3]
        pairs.append((wid, aid))
        rest_a.pop(aid)
    return pairs


async def _current_period(session: AsyncSession, plot_id: uuid.UUID) -> uuid.UUID | None:
    """The active period of a plot chain; a link follows replanting (ADR-021)."""
    seen: set[uuid.UUID] = set()
    current: uuid.UUID | None = plot_id
    while current is not None and current not in seen:
        seen.add(current)
        plot = await session.get(Plot, current)
        if plot is None or not plot.active:
            return None
        if plot.valid_to is None:
            return plot.id
        current = await session.scalar(
            select(Plot.id).where(Plot.predecessor_id == plot.id, Plot.active)
        )
    return None


# --- reconciling -------------------------------------------------------------------


def _same(a: Any, b: Any) -> bool:
    return bool(a == b)


async def reconcile(session: AsyncSession, snap: Snapshot) -> int:
    """Link new pairs, compare all linked ones and replace the open hints; returns
    the number of open hints."""
    weingut = await weingut_side(session, snap)
    app = await app_side(session)
    links = {(lk.kind, lk.weingut_id): lk for lk in await session.scalars(select(WeingutLink))}
    for lk in links.values():
        if lk.kind == WeingutKind.plot:
            lk.app_id = await _current_period(session, lk.app_id) or lk.app_id

    for kind in WeingutKind:
        linked_w = {w for (k, w) in links if k == kind}
        linked_a = {lk.app_id for lk in links.values() if lk.kind == kind}
        pairs = auto_links(
            kind,
            {k: v for k, v in weingut.rows[kind].items() if k not in linked_w},
            {k: v for k, v in app.rows[kind].items() if k not in linked_a},
        )
        for wid, aid in pairs:
            lk = WeingutLink(kind=kind, weingut_id=wid, app_id=aid, base={})
            session.add(lk)
            links[(kind, wid)] = lk

    pending_ops = list(
        await session.scalars(select(WeingutOp).where(WeingutOp.status == OpStatus.pending))
    )
    pending = {(op.kind, op.weingut_id, op.field) for op in pending_ops}
    # App rows waiting to be created in Weingut.db.
    pending_new = {
        hint.app_id
        for op in pending_ops
        if op.weingut_id is None and op.hint_id is not None
        if (hint := await session.get(WeingutHint, op.hint_id)) is not None
    }
    hints: list[WeingutHint] = []
    for kind in WeingutKind:
        wrows, arows = weingut.rows[kind], app.rows[kind]
        linked_a = set()
        for (k, wid), lk in links.items():
            if k != kind:
                continue
            linked_a.add(lk.app_id)
            w, a = wrows.get(wid), arows.get(lk.app_id)
            if w is None or a is None:
                label = (w or a or ("?", {}))[0]
                direction = Direction.gone_in_weingut if w is None else Direction.gone_in_app
                hints.append(_hint(kind, wid, lk.app_id, label, None, direction))
                continue
            changes, agreed = compare(w[1], a[1], lk.base)
            lk.base = agreed
            for c in changes:
                if (kind, wid, c.field) in pending:
                    continue
                hints.append(
                    _hint(
                        kind, wid, lk.app_id, a[0], c.field, c.direction, c.weingut, c.app, c.base
                    )
                )
        linked_w = {w for (k, w) in links if k == kind}
        for wid, (label, values) in wrows.items():
            # Units without parcels are replaced ones (`ersetzt`), skipped by the
            # takeover too (ADR-022); they are no new plot.
            if kind == WeingutKind.plot and not _parcel_keys(values):
                continue
            if wid not in linked_w:
                hints.append(
                    _hint(kind, wid, None, label, None, Direction.new_in_weingut, weingut=values)
                )
        for aid, (label, values) in arows.items():
            if aid not in linked_a and aid not in pending_new:
                hints.append(_hint(kind, None, aid, label, None, Direction.new_in_app, app=values))

    await session.execute(delete(WeingutHint).where(WeingutHint.status == HintStatus.open))
    ignored = list(
        await session.scalars(select(WeingutHint).where(WeingutHint.status == HintStatus.ignored))
    )

    def was_ignored(h: WeingutHint) -> bool:
        return any(
            i.kind == h.kind
            and i.weingut_id == h.weingut_id
            and i.app_id == h.app_id
            and i.field == h.field
            and i.direction == h.direction
            and _same(i.weingut_value, h.weingut_value)
            and _same(i.app_value, h.app_value)
            for i in ignored
        )

    fresh = [h for h in hints if not was_ignored(h)]
    session.add_all(fresh)
    await session.flush()
    return len(fresh)


def _hint(
    kind: WeingutKind,
    weingut_id: int | None,
    app_id: uuid.UUID | None,
    label: str,
    field: str | None,
    direction: Direction,
    weingut: Any = None,
    app: Any = None,
    base: Any = None,
) -> WeingutHint:
    return WeingutHint(
        kind=kind,
        weingut_id=weingut_id,
        app_id=app_id,
        label=label[:200],
        field=field,
        direction=direction.value,
        weingut_value=weingut,
        app_value=app,
        base_value=base,
        status=HintStatus.open,
    )


# --- uploads -----------------------------------------------------------------------


def _upload_path(directory: str, name: str) -> Path:
    return Path(directory) / name


async def store_upload(
    session: AsyncSession, body: bytes, user: User, directory: str, keep_days: int
) -> Summary:
    """Keep the file, then reconcile with it; old copies past `keep_days` are removed."""
    if len(body) > MAX_BYTES:
        raise ApiError(status.HTTP_413_CONTENT_TOO_LARGE, "weingut_too_large")
    if not is_sqlite(body[:16]):
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "weingut_not_sqlite")
    sha = hashlib.sha256(body).hexdigest()
    now = datetime.now(UTC)
    name = f"Weingut-{now:%Y%m%d-%H%M%S}-{sha[:8]}.db"
    target = _upload_path(directory, name)
    target.parent.mkdir(parents=True, exist_ok=True)
    partial = target.with_suffix(f".{uuid.uuid4().hex}.part")
    partial.write_bytes(body)
    try:
        snap = read_snapshot(partial)
    except Exception as e:
        partial.unlink(missing_ok=True)
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "weingut_unreadable") from e
    os.replace(partial, target)
    upload = WeingutUpload(uploaded_by=user.id, sha256=sha, size_bytes=len(body), file_name=name)
    session.add(upload)
    hints = await reconcile(session, snap)
    await _purge(session, directory, now - timedelta(days=keep_days))
    linked = len(list(await session.scalars(select(WeingutLink.id))))
    return Summary(upload_id=upload.id, linked=linked, open_hints=hints)


async def _purge(session: AsyncSession, directory: str, before: datetime) -> None:
    for old in await session.scalars(
        select(WeingutUpload).where(
            WeingutUpload.created_at < before, WeingutUpload.file_name.is_not(None)
        )
    ):
        if old.file_name:
            _upload_path(directory, old.file_name).unlink(missing_ok=True)
        old.file_name = None


async def latest_snapshot(session: AsyncSession, directory: str) -> Snapshot:
    upload = await session.scalar(
        select(WeingutUpload)
        .where(WeingutUpload.file_name.is_not(None))
        .order_by(WeingutUpload.created_at.desc())
        .limit(1)
    )
    if upload is None or upload.file_name is None:
        raise ApiError(status.HTTP_409_CONFLICT, "weingut_no_upload")
    return read_snapshot(_upload_path(directory, upload.file_name))


# --- decisions ---------------------------------------------------------------------


async def _link(session: AsyncSession, kind: WeingutKind, weingut_id: int) -> WeingutLink:
    lk = await session.scalar(
        select(WeingutLink).where(WeingutLink.kind == kind, WeingutLink.weingut_id == weingut_id)
    )
    if lk is None:
        raise ApiError(status.HTTP_409_CONFLICT, "weingut_not_linked")
    return lk


def _decide(hint: WeingutHint, user: User, outcome: HintStatus) -> None:
    hint.status = outcome
    hint.decided_at = datetime.now(UTC)
    hint.decided_by = user.id


async def ignore(session: AsyncSession, hint: WeingutHint, user: User) -> None:
    _decide(hint, user, HintStatus.ignored)


async def apply(
    session: AsyncSession, hint: WeingutHint, choice: str, user: User, directory: str
) -> None:
    """`weingut` takes the value of Weingut.db into the app; `app` queues writing the
    app's value into Weingut.db for the iMac."""
    if hint.status != HintStatus.open:
        raise ApiError(status.HTTP_409_CONFLICT, "hint_decided")
    direction = Direction(hint.direction)
    if hint.field is not None and hint.weingut_id is not None:
        lk = await _link(session, hint.kind, hint.weingut_id)
        if choice == "weingut":
            snap = await latest_snapshot(session, directory)
            await _set_app_field(session, hint, lk.app_id, snap)
            lk.base = {**lk.base, hint.field: hint.weingut_value}
        else:
            session.add(
                WeingutOp(
                    hint_id=hint.id,
                    kind=hint.kind,
                    weingut_id=hint.weingut_id,
                    field=hint.field,
                    value=hint.app_value,
                    details=await _parcel_details(session, hint.kind, lk.app_id),
                )
            )
    elif direction == Direction.new_in_weingut and choice == "weingut":
        snap = await latest_snapshot(session, directory)
        if hint.weingut_id is None:
            raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "choice_invalid")
        app_id = await _create_in_app(session, hint.kind, hint.weingut_id, snap)
        session.add(WeingutLink(kind=hint.kind, weingut_id=hint.weingut_id, app_id=app_id))
    elif direction == Direction.new_in_app and choice == "app":
        session.add(
            WeingutOp(
                hint_id=hint.id,
                kind=hint.kind,
                weingut_id=None,
                value=hint.app_value,
                details=await _parcel_details(session, hint.kind, hint.app_id),
            )
        )
    elif direction in (Direction.gone_in_weingut, Direction.gone_in_app) and choice == "unlink":
        if hint.weingut_id is None:
            raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "choice_invalid")
        await session.delete(await _link(session, hint.kind, hint.weingut_id))
    else:
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "choice_invalid")
    _decide(hint, user, HintStatus.applied)
    await session.flush()
    await refresh_field_labels(session)


async def fill_field_names(session: AsyncSession, directory: str) -> int:
    """Take the Gewanne of every linked unit into plots that have none yet (ADR-052).

    One-off after the Gewanne came into Weingut.db, so the comparison does not show
    a hint for every plot. Plots with a Gewanne of their own stay as they are.
    """
    snap = await latest_snapshot(session, directory)
    filled = 0
    for lk in await session.scalars(
        select(WeingutLink).where(WeingutLink.kind == WeingutKind.plot)
    ):
        unit = snap.units.get(lk.weingut_id)
        plot = await session.get(Plot, lk.app_id)
        if unit is None or plot is None or not unit.get("field_name") or plot.field_name:
            continue
        plot.field_name = unit["field_name"]
        lk.base = {**lk.base, "field_name": unit["field_name"]}
        filled += 1
    await session.flush()
    await refresh_field_labels(session)
    return filled


async def _parcel_details(
    session: AsyncSession, kind: WeingutKind, app_id: uuid.UUID | None
) -> dict[str, Any] | None:
    """District name and official area per parcel of a plot, for rows in `stück`."""
    if kind != WeingutKind.plot or app_id is None:
        return None
    return {
        _parcel_key(p): {"district": p.district, "parcel_area_m2": number(p.parcel_area_m2, 0)}
        for p in await plots.active_parcels(session, app_id)
    }


async def link(
    session: AsyncSession, kind: WeingutKind, weingut_id: int, app_id: uuid.UUID
) -> None:
    """Pair two rows by hand, e.g. a plot renamed on one side before the first upload."""
    taken = await session.scalar(
        select(WeingutLink).where(
            WeingutLink.kind == kind,
            (WeingutLink.weingut_id == weingut_id) | (WeingutLink.app_id == app_id),
        )
    )
    if taken is not None:
        raise ApiError(status.HTTP_409_CONFLICT, "weingut_already_linked")
    session.add(WeingutLink(kind=kind, weingut_id=weingut_id, app_id=app_id, base={}))
    await session.flush()


async def finish_op(
    session: AsyncSession, op: WeingutOp, error: str | None, new_id: int | None = None
) -> None:
    """The iMac reports an op; a written value becomes the agreed state, a created
    row is linked with its new id."""
    if op.status != OpStatus.pending:
        raise ApiError(status.HTTP_409_CONFLICT, "op_finished")
    op.finished_at = datetime.now(UTC)
    if error is not None:
        op.status = OpStatus.failed
        op.error = error[:500]
        # No longer pending, so the hint comes back on the next upload.
        return
    op.status = OpStatus.done
    if op.weingut_id is not None and op.field is not None:
        lk = await _link(session, op.kind, op.weingut_id)
        lk.base = {**lk.base, op.field: op.value}
    elif op.weingut_id is None:
        hint = await session.get(WeingutHint, op.hint_id) if op.hint_id else None
        if new_id is None or hint is None or hint.app_id is None:
            raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "new_id_required")
        op.weingut_id = new_id
        session.add(
            WeingutLink(kind=op.kind, weingut_id=new_id, app_id=hint.app_id, base=op.value or {})
        )


# --- taking values into the app ----------------------------------------------------


async def _variety_by_name(session: AsyncSession, name: str | None) -> Variety | None:
    if name is None:
        return None
    variety = await session.scalar(select(Variety).where(Variety.name == name, Variety.active))
    if variety is None:
        # Take the variety over first.
        raise ApiError(status.HTTP_409_CONFLICT, "variety_missing")
    return variety


async def _set_app_field(
    session: AsyncSession, hint: WeingutHint, app_id: uuid.UUID, snap: Snapshot
) -> None:
    value, name = hint.weingut_value, hint.field or ""
    if hint.kind == WeingutKind.variety:
        variety = await session.get(Variety, app_id)
        if variety is None:
            raise ApiError(status.HTTP_404_NOT_FOUND, "variety_not_found")
        if name == "color":
            variety.color = VarietyColor(value)
        else:
            variety.name = value
        return
    if hint.kind == WeingutKind.machine:
        machine = await session.get(Machine, app_id)
        if machine is None:
            raise ApiError(status.HTTP_404_NOT_FOUND, "machine_not_found")
        if name == "purchase_date":
            machine.purchase_date = date.fromisoformat(value) if value else None
        elif name == "purchase_price":
            machine.purchase_price = None if value is None else Decimal(str(value))
        else:
            setattr(machine, name, value)
        return
    plot = await session.get(Plot, app_id)
    if plot is None:
        raise ApiError(status.HTTP_404_NOT_FOUND, "plot_not_found")
    if name.startswith(PARCEL_PREFIX):
        await _set_parcel(session, plot, name, value, hint.weingut_id, snap)
    elif name == "variety":
        planted = await _variety_by_name(session, value)
        plot.variety_id = planted.id if planted else None
    elif name == "vine_spacing_m":
        plot.vine_spacing_m = None if value is None else Decimal(str(value))
    else:
        setattr(plot, name, value)


async def _set_parcel(
    session: AsyncSession,
    plot: Plot,
    key: str,
    value: Values | None,
    unit_id: int | None,
    snap: Snapshot,
) -> None:
    """Add, change or remove one parcel of the plot; a new set resets the outline."""
    current = await plots.active_parcels(session, plot.id)
    inputs = [
        ParcelInput(
            district_number=p.district_number,
            parcel_number=p.parcel_number,
            cadastral_parcel_id=p.cadastral_parcel_id,
            flur=p.flur,
            district=p.district,
            share_m2=p.share_m2,
            site_name=p.site_name,
            site_number=p.site_number,
            owned=p.owned,
            cooperative_delivery=p.cooperative_delivery,
        )
        for p in current
        if _parcel_key(p) != key
    ]
    added = not any(_parcel_key(p) == key for p in current)
    if value is not None:
        district_number, label = key.removeprefix(PARCEL_PREFIX).split("/", 1)
        source = next(
            (
                r
                for r in snap.parcels
                if r.unit_id == unit_id and r.district_number == district_number
            ),
            None,
        )
        old = next((p for p in current if _parcel_key(p) == key), None)
        inputs.append(
            ParcelInput(
                district_number=district_number,
                parcel_number=label,
                cadastral_parcel_id=old.cadastral_parcel_id if old else None,
                flur=old.flur if old else None,
                district=old.district if old else (source.district if source else None),
                share_m2=Decimal(str(value["share_m2"])),
                site_name=value["site_name"],
                site_number=value["site_number"],
                owned=value["owned"],
                cooperative_delivery=value["cooperative_delivery"],
            )
        )
    if not inputs:
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "plot_needs_parcel")
    await plots.replace_parcels(session, plot, inputs)
    if added or value is None:
        await plots.change_geometry(session, plot, None)


async def _create_in_app(
    session: AsyncSession, kind: WeingutKind, weingut_id: int, snap: Snapshot
) -> uuid.UUID:
    if kind == WeingutKind.variety:
        values = snap.varieties[weingut_id]
        variety = Variety(name=values["name"], color=VarietyColor(values["color"]))
        session.add(variety)
        await session.flush()
        return variety.id
    if kind == WeingutKind.machine:
        values = snap.machines[weingut_id]
        machine = Machine(
            name=values["name"],
            purchase_date=date.fromisoformat(values["purchase_date"])
            if values["purchase_date"]
            else None,
            purchase_price=None
            if values["purchase_price"] is None
            else Decimal(str(values["purchase_price"])),
            service_life_years=values["service_life_years"],
        )
        session.add(machine)
        await session.flush()
        return machine.id
    unit = snap.units[weingut_id]
    rows = [r for r in snap.parcels if r.unit_id == weingut_id]
    if not rows:
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "plot_needs_parcel")
    labels = await _labels(session, rows)
    inputs: dict[str, ParcelInput] = {}
    for r in rows:
        key = parcel_field(r.district_number, labels[r.id])
        if key in inputs:
            inputs[key].share_m2 = (inputs[key].share_m2 or Decimal(0)) + Decimal(str(r.share_m2))
            continue
        inputs[key] = ParcelInput(
            district_number=r.district_number,
            parcel_number=labels[r.id],
            district=r.district,
            share_m2=Decimal(str(r.share_m2)),
            site_name=r.site_name,
            site_number=r.site_number,
            owned=r.owned,
            cooperative_delivery=r.cooperative_delivery,
        )
    planted = await _variety_by_name(session, unit["variety"])
    year = unit["planting_year"]
    plot = Plot(
        name=unit["name"] or f"#{weingut_id}",
        field_name=unit.get("field_name"),
        kind=PlotKind.vineyard,
        variety_id=planted.id if planted else None,
        rootstock=unit["rootstock"],
        planting_year=year,
        valid_from=date(year, 1, 1) if year else datetime.now(UTC).date(),
        row_count=unit["row_count"],
        vine_spacing_m=None
        if unit["vine_spacing_m"] is None
        else Decimal(str(unit["vine_spacing_m"])),
    )
    await plots.create_plot(session, plot, list(inputs.values()), None)
    return plot.id
