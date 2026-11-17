"""Export of the plant protection record (docs/SPEC.md §8, ADR-029).

One row per application, plot and product. Reversed applications and their
reversals are left out: the export shows what was actually applied. The quantity
is the share of the plot, the bee classification comes from the BVL restrictions
(ADR-041).
"""

import csv
import io
import json
import re
import uuid
from collections.abc import Iterable
from dataclasses import asdict, dataclass
from datetime import date, datetime, time, timedelta
from decimal import Decimal
from enum import StrEnum
from typing import Any
from zoneinfo import ZoneInfo

from reportlab.lib import colors
from reportlab.lib.pagesizes import A4, landscape
from reportlab.lib.styles import ParagraphStyle, getSampleStyleSheet
from reportlab.lib.units import mm
from reportlab.pdfgen.canvas import Canvas
from reportlab.platypus import Paragraph, SimpleDocTemplate, Spacer, Table, TableStyle
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.farm import FarmDetails
from app.models import (
    Plot,
    PlotCrop,
    PlotParcel,
    Product,
    SprayApplication,
    User,
)
from app.plots.naming import plot_label

BERLIN = ZoneInfo("Europe/Berlin")
# Vineyards carry no crop rows; their crop is always the grapevine.
CROP_NAMES = {"VITVI": "Weinrebe"}
# All uses of the farm are outdoors.
AREA_OF_USE = "Freiland"
# "… eingestuft (B1)." in the texts of NB661x, NB662x, NB663 and NB664x.
BEE_CLASS = re.compile(r"\((B[1-4])\)")


class ExportFormat(StrEnum):
    csv = "csv"
    json = "json"
    pdf = "pdf"


class ExportOrder(StrEnum):
    date = "date"
    plot = "plot"


@dataclass(frozen=True)
class ExportRow:
    application_id: uuid.UUID
    started_at: datetime
    ended_at: datetime | None
    applicator: str
    plot_id: uuid.UUID
    plot_name: str
    parcels: str
    treated_area_m2: Decimal
    crop_eppo_code: str
    crop_name: str
    bbch_stage: str
    product_name: str
    registration_number: str | None
    active_substances: str
    bee_hazard: str
    dose_per_ha: Decimal
    unit: str
    # Share of the plot in the quantity of the whole application.
    quantity: Decimal
    target: str | None
    weather_note: str | None
    notes: str | None


def _berlin_start(day: date) -> datetime:
    return datetime.combine(day, time(), tzinfo=BERLIN)


def _with_predecessors(
    selected: set[uuid.UUID], predecessor: dict[uuid.UUID, Any]
) -> set[uuid.UUID]:
    """A chosen plot also covers its earlier periods (ADR-021)."""
    result = set(selected)
    for plot_id in selected:
        current = predecessor.get(plot_id)
        while current is not None and current not in result:
            result.add(current)
            current = predecessor.get(current)
    return result


def _number(value: object) -> str:
    text = str(value)
    return text.rstrip("0").rstrip(".").replace(".", ",") if "." in text else text


def _substances(product: Product | None) -> str:
    """ "Schwefel 800 g/kg, Kupfer 250 g/l" from the BVL data of the product."""
    if product is None:
        return ""
    parts = []
    for s in product.active_substances:
        amount = " ".join(
            t
            for t in (_number(s["content"]) if s.get("content") is not None else "", s.get("unit"))
            if t
        )
        parts.append(f"{s['name']} {amount}".strip())
    return ", ".join(parts)


def _bee_hazard(product: Product | None) -> str:
    """B1 to B4 from the restrictions of the product and its uses, e.g. "B4"."""
    if product is None:
        return ""
    restrictions = [*product.restrictions, *(r for u in product.uses for r in u["restrictions"])]
    found = {m for r in restrictions for m in BEE_CLASS.findall(r.get("text") or "")}
    return ", ".join(sorted(found))


def _share(total: Decimal, area_m2: Decimal, all_m2: Decimal) -> Decimal:
    """The plot's part of the quantity, in proportion to the treated areas."""
    return total * area_m2 / all_m2 if all_m2 > 0 else Decimal(0)


def _plot_name(plot: Plot, user: User | None) -> str:
    return plot.name if user is None else plot_label(plot, user)


def _parcel_text(p: PlotParcel) -> str:
    flur = f" Flur {p.flur}" if p.flur else ""
    return f"{p.district}{flur} Nr. {p.parcel_number}"


async def export_rows(
    session: AsyncSession,
    first_day: date,
    last_day: date,
    plot_ids: Iterable[uuid.UUID] | None,
    order: ExportOrder,
    user: User | None = None,
) -> list[ExportRow]:
    """Rows of the record; plot names as `user` chose to see them (ADR-052)."""
    reversed_ids = select(SprayApplication.corrects_id).where(SprayApplication.is_reversal)
    applications = list(
        await session.scalars(
            select(SprayApplication).where(
                SprayApplication.started_at >= _berlin_start(first_day),
                SprayApplication.started_at < _berlin_start(last_day + timedelta(days=1)),
                SprayApplication.is_reversal.is_(False),
                SprayApplication.id.not_in(reversed_ids),
            )
        )
    )
    plots = {p.id: p for p in await session.scalars(select(Plot))}
    wanted = (
        None
        if plot_ids is None
        else _with_predecessors(set(plot_ids), {p.id: p.predecessor_id for p in plots.values()})
    )
    parcels: dict[uuid.UUID, list[PlotParcel]] = {}
    for parcel in await session.scalars(
        select(PlotParcel).where(PlotParcel.active).order_by(PlotParcel.parcel_number)
    ):
        parcels.setdefault(parcel.plot_id, []).append(parcel)
    crops: dict[tuple[uuid.UUID, str], str] = {
        (c.plot_id, c.crop_eppo_code): c.crop_name
        for c in await session.scalars(select(PlotCrop).where(PlotCrop.active))
    }
    users = {u.id: u.display_name for u in await session.scalars(select(User))}
    products = {p.id: p for p in await session.scalars(select(Product))}

    rows = [
        ExportRow(
            application_id=a.id,
            started_at=a.started_at,
            ended_at=a.ended_at,
            applicator=users.get(a.applicator_user_id, ""),
            plot_id=ap.plot_id,
            plot_name=_plot_name(plots[ap.plot_id], user) if ap.plot_id in plots else "",
            parcels=", ".join(_parcel_text(p) for p in parcels.get(ap.plot_id, [])),
            treated_area_m2=ap.treated_area_m2,
            crop_eppo_code=ap.crop_eppo_code,
            crop_name=crops.get((ap.plot_id, ap.crop_eppo_code))
            or CROP_NAMES.get(ap.crop_eppo_code, ""),
            bbch_stage=a.bbch_stage,
            product_name=item.product_name,
            registration_number=item.registration_number,
            active_substances=_substances(products.get(item.product_id)),
            bee_hazard=_bee_hazard(products.get(item.product_id)),
            dose_per_ha=item.dose_per_ha,
            unit=p.unit.value if (p := products.get(item.product_id)) else "",
            quantity=_share(
                item.total_quantity,
                ap.treated_area_m2,
                sum((x.treated_area_m2 for x in a.plots), Decimal(0)),
            ),
            target=a.target,
            weather_note=a.weather_note,
            notes=a.notes,
        )
        for a in applications
        for ap in a.plots
        if wanted is None or ap.plot_id in wanted
        for item in a.items
    ]
    if order == ExportOrder.plot:
        rows.sort(key=lambda r: (r.plot_name.lower(), r.started_at, r.product_name.lower()))
    else:
        rows.sort(key=lambda r: (r.started_at, r.plot_name.lower(), r.product_name.lower()))
    return rows


# --- formatting ---------------------------------------------------------------


def _local(ts: datetime | None) -> str:
    return "" if ts is None else ts.astimezone(BERLIN).strftime("%d.%m.%Y %H:%M")


def _period(start: datetime, end: datetime | None) -> str:
    """ "02.06.2026 07:30-09:00" on one day, both full times otherwise."""
    if end is None:
        return _local(start)
    if start.astimezone(BERLIN).date() == end.astimezone(BERLIN).date():
        return f"{_local(start)}-{end.astimezone(BERLIN):%H:%M}"
    return f"{_local(start)}-<br/>{_local(end)}"


def _de(value: Decimal | float | None, digits: int) -> str:
    if value is None:
        return ""
    text = f"{float(value):,.{digits}f}"
    return text.replace(",", " ").replace(".", ",").replace(" ", ".")


def _ha(m2: Decimal) -> Decimal:
    return m2 / Decimal(10000)


CSV_COLUMNS = (
    "Beginn",
    "Ende",
    "Anwender",
    "Schlag",
    "Flurstücke",
    "Behandelte Fläche (ha)",
    "Kultur (EPPO)",
    "Kultur",
    "BBCH",
    "Anwendungsbereich",
    "Mittel",
    "Zulassungsnummer",
    "Wirkstoffe",
    "Bienengefährdung",
    "Aufwandmenge je ha",
    "Einheit je ha",
    "Menge",
    "Einheit",
    "Schaderreger",
    "Wetter",
    "Bemerkung",
    "Betrieb",
    "Anschrift",
    "Betriebsnummer",
    "Anwendungs-ID",
)


def to_csv(rows: list[ExportRow], farm: FarmDetails) -> bytes:
    """Semicolon and decimal comma with BOM, so German Excel opens it directly."""
    out = io.StringIO()
    writer = csv.writer(out, delimiter=";", lineterminator="\r\n")
    writer.writerow(CSV_COLUMNS)
    for r in rows:
        writer.writerow(
            (
                _local(r.started_at),
                _local(r.ended_at),
                r.applicator,
                r.plot_name,
                r.parcels,
                _de(_ha(r.treated_area_m2), 4),
                r.crop_eppo_code,
                r.crop_name,
                r.bbch_stage,
                AREA_OF_USE,
                r.product_name,
                r.registration_number or "",
                r.active_substances,
                r.bee_hazard,
                _de(r.dose_per_ha, 4).rstrip("0").rstrip(","),
                f"{r.unit}/ha",
                _de(r.quantity, 3),
                r.unit,
                r.target or "",
                r.weather_note or "",
                r.notes or "",
                farm.name,
                _one_line(farm.address),
                farm.farm_number,
                str(r.application_id),
            )
        )
    return ("﻿" + out.getvalue()).encode("utf-8")


def _one_line(address: str) -> str:
    return ", ".join(line.strip() for line in address.splitlines() if line.strip())


def _json_value(value: Any) -> Any:
    if isinstance(value, Decimal):
        return float(value)
    if isinstance(value, datetime):
        return value.isoformat()
    if isinstance(value, uuid.UUID):
        return str(value)
    return value


def to_json(
    rows: list[ExportRow], farm: FarmDetails, first_day: date, last_day: date, created: datetime
) -> bytes:
    """Machine-readable: UTC times (ISO 8601), numbers as numbers, areas in m²."""
    body = {
        "farm": farm.model_dump(),
        "area_of_use": AREA_OF_USE,
        "from": first_day.isoformat(),
        "to": last_day.isoformat(),
        "created_at": created.isoformat(),
        "rows": [{k: _json_value(v) for k, v in asdict(r).items()} for r in rows],
    }
    return json.dumps(body, ensure_ascii=False, indent=2).encode("utf-8")


def to_pdf(
    rows: list[ExportRow],
    farm: FarmDetails,
    first_day: date,
    last_day: date,
    created: datetime,
    order: ExportOrder,
) -> bytes:
    """Landscape table for inspections, by date or one section per plot."""
    buffer = io.BytesIO()
    styles = getSampleStyleSheet()
    cell = ParagraphStyle("cell", parent=styles["BodyText"], fontSize=7.5, leading=9)
    head = ParagraphStyle("head", parent=cell, fontName="Helvetica-Bold")
    period = f"{first_day:%d.%m.%Y} bis {last_day:%d.%m.%Y}"
    footer = f"{farm.name} · Pflanzenschutz {period} · erstellt {_local(created)}".lstrip(" ·")

    def on_page(canvas: Canvas, doc: Any) -> None:
        canvas.saveState()
        canvas.setFont("Helvetica", 7)
        canvas.drawString(doc.leftMargin, 8 * mm, footer)
        canvas.drawRightString(
            doc.pagesize[0] - doc.rightMargin, 8 * mm, f"Seite {canvas.getPageNumber()}"
        )
        canvas.restoreState()

    def esc(text: str) -> str:
        return text.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")

    def table(part: list[ExportRow], with_plot: bool) -> Table:
        header = [
            "Beginn / Ende",
            *(["Schlag / Flurstücke"] if with_plot else []),
            "Fläche ha",
            "Kultur / BBCH",
            "Mittel / Zul.-Nr. / Wirkstoffe",
            "Bienen",
            "Aufwand je ha",
            "Menge",
            "Anwender",
            "Schaderreger / Wetter",
        ]
        data = [[Paragraph(h, head) for h in header]]
        for r in part:
            values = [
                _period(r.started_at, r.ended_at),
                *([f"<b>{esc(r.plot_name)}</b><br/>{esc(r.parcels)}"] if with_plot else []),
                _de(_ha(r.treated_area_m2), 4),
                f"{esc(r.crop_name or r.crop_eppo_code)} ({r.crop_eppo_code})"
                f"<br/>BBCH {r.bbch_stage}",
                "<br/>".join(
                    esc(t)
                    for t in (r.product_name, r.registration_number, r.active_substances)
                    if t
                ),
                esc(r.bee_hazard),
                f"{_de(r.dose_per_ha, 4).rstrip('0').rstrip(',')} {r.unit}/ha",
                f"{_de(r.quantity, 3)} {r.unit}",
                esc(r.applicator),
                "<br/>".join(esc(t) for t in (r.target, r.weather_note) if t),
            ]
            data.append([Paragraph(v, cell) for v in values])
        widths = [24, *([55] if with_plot else []), 15, 30, 44, 14, 20, 18, 26, 30]
        if not with_plot:
            widths[-1] += 55
        result = Table(data, colWidths=[w * mm for w in widths], repeatRows=1)
        result.setStyle(
            TableStyle(
                [
                    ("GRID", (0, 0), (-1, -1), 0.3, colors.grey),
                    ("BACKGROUND", (0, 0), (-1, 0), colors.HexColor("#E6EDDC")),
                    ("VALIGN", (0, 0), (-1, -1), "TOP"),
                ]
            )
        )
        return result

    business = [
        f"<b>{esc(farm.name)}</b>" if farm.name else "",
        "<br/>".join(esc(line) for line in farm.address.splitlines() if line.strip()),
        f"Betriebsnummer {esc(farm.farm_number)}" if farm.farm_number else "",
    ]
    story: list[Any] = [
        Paragraph("Pflanzenschutz-Aufzeichnungen", styles["Title"]),
        *(Paragraph(t, styles["Normal"]) for t in business if t),
        Spacer(1, 2 * mm),
        Paragraph(
            f"Zeitraum {period} · Anwendungsbereich {AREA_OF_USE} · {len(rows)} Zeilen",
            styles["Normal"],
        ),
        Spacer(1, 4 * mm),
    ]
    if not rows:
        story.append(Paragraph("Keine Anwendungen im Zeitraum.", styles["Normal"]))
    elif order == ExportOrder.plot:
        by_plot: dict[uuid.UUID, list[ExportRow]] = {}
        for r in rows:
            by_plot.setdefault(r.plot_id, []).append(r)
        for part in by_plot.values():
            first = part[0]
            story += [
                Paragraph(esc(first.plot_name), styles["Heading3"]),
                Paragraph(esc(first.parcels), cell),
                Spacer(1, 2 * mm),
                table(part, with_plot=False),
                Spacer(1, 4 * mm),
            ]
    else:
        story.append(table(rows, with_plot=True))

    doc = SimpleDocTemplate(
        buffer,
        pagesize=landscape(A4),
        leftMargin=10 * mm,
        rightMargin=10 * mm,
        topMargin=10 * mm,
        bottomMargin=14 * mm,
        title="Pflanzenschutz-Aufzeichnungen",
        author=farm.name,
    )
    doc.build(story, onFirstPage=on_page, onLaterPages=on_page)
    return buffer.getvalue()
