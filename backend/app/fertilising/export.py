"""Export of a harvest year for the authority: PDF and Excel (ADR-091).

Same content as the sheets of the N-Düngeplaner RLP: Düngebedarfsermittlung per
unit, Aufzeichnung per dose, Auswertung with the nitrate area rules. Texts are
German, as the record is kept for the German authority.
"""

import io
from datetime import date, datetime
from typing import Any
from zoneinfo import ZoneInfo

from openpyxl import Workbook
from openpyxl.styles import Alignment, Font, PatternFill
from openpyxl.utils import get_column_letter
from reportlab.lib import colors
from reportlab.lib.pagesizes import A4, landscape
from reportlab.lib.styles import ParagraphStyle, getSampleStyleSheet
from reportlab.lib.units import mm
from reportlab.pdfgen.canvas import Canvas
from reportlab.platypus import PageBreak, Paragraph, SimpleDocTemplate, Spacer, Table, TableStyle

from app.farm import FarmDetails
from app.fertilising.evaluation import Evaluation, Warning, per_ha, plot_area
from app.fertilising.need import NeedKind

BERLIN = ZoneInfo("Europe/Berlin")

KIND_NAMES = {
    NeedKind.vineyard: "Weinbau",
    NeedKind.arable: "Ackerbau",
    NeedKind.grassland: "Grünland",
    NeedKind.field_forage: "Feldfutter",
    NeedKind.catch_crop: "Zweit-/Zwischenfrucht",
}

INPUT_NAMES = {
    "yield_class": "Traubenertrag",
    "soil": "Bodenart und Humusgehalt",
    "growth": "Rebenwachstum",
    "soil_care": "Bodenpflege",
    "alleys": "Gassen",
    "organic_prev": "N aus org. Düngung Vorjahr (kg N/ha)",
    "p2o5_removal": "P2O5-Abfuhr (kg/ha)",
    "crop": "Kultur",
    "target_yield_dt": "Ertragsziel (dt/ha)",
    "previous_crop": "Vorfrucht",
    "catch_crop": "Zwischenfrucht",
    "nmin": "Nmin (kg N/ha)",
    "humus": "Humusgehalt",
    "pasture_24h_pct": "24-Std.-Weide (%)",
    "pasture_12h_pct": "12-Std.-Weide (%)",
    "yield_dt_dm": "Ertrag (dt TM/ha)",
    "crude_protein_pct": "Rohprotein in der TM (%)",
    "legumes": "Leguminosen",
    "soil_supply": "Nachlieferung Boden",
    "target_yield_dt_dm": "Ertragsziel (dt TM/ha)",
    "legume_pct": "Ertragsanteil Leguminosen (%)",
    "pure_stand": "Reinbestand",
}

WARNING_TEXTS = {
    "inputs_invalid": "Eingaben unvollständig",
    "unit_partly_red": "Nur teilweise im roten Gebiet",
    "n_limit_exceeded": "N-Obergrenze überschritten: {applied} von {limit} kg N/ha",
    "p2o5_exceeded": "P2O5-Abfuhr überschritten: {applied} von {limit} kg/ha",
    "need_undated": "Datum der Bedarfsermittlung fehlt",
    "need_after_deadline": "Bedarfsermittlung nach dem {deadline}",
    "need_after_first_dose": "Bedarfsermittlung nach der ersten Düngung am {first}",
    "need_missing_deadline": "Bedarfsermittlung fehlt, Frist war der {deadline}",
    "organic_plot_exceeded": "{plot}: {applied} kg N/ha aus org. Düngern, erlaubt {limit}",
    "recorded_late": "{days} Tage nach der Düngung aufgezeichnet",
    "closed_period": "In der Sperrfrist ({start} bis {end})",
    "no_need": "Ohne Bedarfsermittlung",
    "records_without_need": "Gedüngt ohne Bedarfsermittlung: {plots}",
    "plots_without_need": "Schläge ohne Bedarfsermittlung: {plots}",
    "zones_unchecked": "{count} Schläge nicht auf rote/gelbe Gebiete geprüft",
    "plot_in_two_units": "{plot} steht in zwei Einheiten: {units}",
    "red_exceeded": (
        "Rote Gebiete: {applied} kg verfügbarer N gedüngt, erlaubt {allowed} kg (minus 20 %); "
        "im Schnitt {mineral_avg} kg Mineral-N und {total_avg} kg Gesamt-N je ha"
    ),
    "organic_farm_exceeded": "{applied} kg N/ha aus org. Düngern im Betrieb, erlaubt {limit}",
}


def _fmt(value: Any) -> str:
    if isinstance(value, date):
        return f"{value:%d.%m.%Y}"
    if isinstance(value, list):
        return ", ".join(map(str, value))
    if isinstance(value, float):
        return _de(value, 1)
    return str(value)


def warning_text(w: Warning) -> str:
    template = WARNING_TEXTS.get(w.code, w.code)
    params = {k: _fmt(v) for k, v in w.params.items()}
    try:
        return template.format(**params)
    except (KeyError, IndexError):
        return template


def _de(value: float, digits: int) -> str:
    text = f"{value:,.{digits}f}"
    return text.translate(str.maketrans(",.", ".,"))


def _inputs(inputs: dict[str, Any]) -> str:
    parts = []
    for key, value in inputs.items():
        if value is None:
            continue
        if isinstance(value, bool):
            value = "ja" if value else "nein"
        parts.append(f"{INPUT_NAMES.get(key, key)}: {value}")
    return "; ".join(parts)


def _red(ev: Evaluation, unit: Any) -> str:
    if unit.red_area_m2 <= 0:
        return "nein"
    return "ja" if unit.red_area_m2 >= unit.area_m2 else "teilweise"


def _plot_names(ev: Evaluation, ids: Any) -> str:
    return ", ".join(sorted(ev.plots[p].name for p in ids if p in ev.plots))


def need_rows(ev: Evaluation) -> list[list[Any]]:
    rows = []
    for u in ev.units:
        n = u.need
        ha = u.area_m2 / 10_000
        hand = []
        if n.n_limit_override is not None:
            hand.append("N-Obergrenze von Hand")
        if n.p2o5_override is not None:
            hand.append("P2O5 von Hand")
        rows.append(
            [
                n.name,
                KIND_NAMES[NeedKind(n.kind)],
                _plot_names(ev, n.plot_ids),
                round(ha, 4),
                _red(ev, u),
                _inputs(n.inputs),
                u.n_limit,
                None if u.n_limit is None else round(u.n_limit * ha, 1),
                u.p2o5_limit,
                None if u.p2o5_limit is None else round(u.p2o5_limit * ha, 1),
                n.determined_on,
                "; ".join(hand + ([n.notes] if n.notes else [])),
            ]
        )
    return rows


NEED_HEADER = [
    "Bewirtschaftungseinheit / Schlag",
    "Nutzung",
    "Schläge",
    "Fläche ha",
    "Rotes Gebiet",
    "Angaben",
    "N-Obergrenze kg/ha",
    "N-Obergrenze kg",
    "P2O5-Abfuhr kg/ha",
    "P2O5-Abfuhr kg",
    "Ermittelt am",
    "Hinweis",
]

RECORD_HEADER = [
    "Datum",
    "Erntejahr",
    "Einheit",
    "Schlag",
    "Fläche ha",
    "Düngemittel",
    "kg/ha",
    "dt/ha",
    "Nges kg/ha",
    "Nverf kg/ha",
    "P2O5 kg/ha",
    "K2O kg/ha",
    "Nges kg",
    "Nverf kg",
    "P2O5 kg",
    "Ausgebracht von",
    "Hinweise",
]


def record_rows(ev: Evaluation, users: dict[Any, str]) -> list[list[Any]]:
    rows = []
    for x in ev.records:
        n = per_ha(x)
        ha = float(x.area_m2) / 10_000
        unit = ev.unit_of.get(x.plot_id)
        plot = ev.plots.get(x.plot_id)
        notes = [warning_text(w) for w in ev.record_warnings.get(x.id, [])]
        if x.notes:
            notes.append(x.notes)
        rows.append(
            [
                x.applied_on,
                x.season,
                unit.name if unit else "",
                plot.name if plot else "",
                round(ha, 4),
                x.product_name,
                float(x.amount_kg_per_ha),
                round(float(x.amount_kg_per_ha) / 100, 2),
                round(n.n_total, 1),
                round(n.n_available, 1),
                round(n.p2o5, 1),
                round(n.k2o, 1),
                round(n.n_total * ha, 1),
                round(n.n_available * ha, 1),
                round(n.p2o5 * ha, 1),
                users.get(x.applicator_user_id, ""),
                "; ".join(notes),
            ]
        )
    return rows


EVAL_HEADER = [
    "Einheit",
    "Fläche ha",
    "Rotes Gebiet",
    "N-Obergrenze kg/ha",
    "Nverf kg/ha",
    "Mineral-N kg/ha",
    "Ges.-N org. kg/ha",
    "Nges kg/ha",
    "P2O5 kg/ha",
    "Hinweise",
]


def eval_rows(ev: Evaluation) -> list[list[Any]]:
    return [
        [
            u.need.name,
            round(u.area_m2 / 10_000, 4),
            _red(ev, u),
            u.n_limit,
            round(u.applied.n_available, 1),
            round(u.applied.n_mineral, 1),
            round(u.applied.n_organic, 1),
            round(u.applied.n_total, 1),
            round(u.applied.p2o5, 1),
            "; ".join(warning_text(w) for w in u.warnings),
        ]
        for u in ev.units
    ]


def summary_lines(ev: Evaluation) -> list[tuple[str, str]]:
    red = ev.red
    rules = ev.rules
    lines = [
        ("Fläche mit Bedarfsermittlung", f"{_de(ev.farm['area_ha'], 4)} ha"),
        (
            "Ges.-N aus org. Düngern im Betriebsschnitt",
            f"{_de(ev.farm['organic_avg'], 1)} kg/ha (höchstens {_de(rules.organic_n_max, 0)})",
        ),
    ]
    if red["area_ha"]:
        lines += [
            ("Rote Gebiete: Fläche", f"{_de(red['area_ha'], 4)} ha"),
            ("Summe N-Obergrenzen", f"{_de(red['limit_kg'], 1)} kg"),
            (
                f"Zulässig (minus {_de(rules.red_reduction_pct, 0)} %)",
                f"{_de(red['allowed_kg'], 1)} kg verfügbarer N",
            ),
            ("Gedüngt", f"{_de(red['applied']['n_available'], 1)} kg verfügbarer N"),
            (
                f"oder im Schnitt höchstens {_de(rules.red_alt_mineral_max, 0)} kg Mineral-N "
                f"von {_de(rules.red_alt_total_max, 0)} kg Gesamt-N je ha",
                f"{_de(red['mineral_avg'], 1)} kg Mineral-N, {_de(red['total_avg'], 1)} kg "
                "Gesamt-N je ha",
            ),
            ("Ergebnis rote Gebiete", "eingehalten" if red["ok"] else "nicht eingehalten"),
        ]
    lines.append(
        (
            "Jahressumme aufzuzeichnen bis",
            f"{ev.farm['summary_deadline']:%d.%m.%Y}",
        )
    )
    return lines


def _local(ts: datetime) -> str:
    return f"{ts.astimezone(BERLIN):%d.%m.%Y %H:%M}"


def to_xlsx(ev: Evaluation, farm: FarmDetails, users: dict[Any, str], created: datetime) -> bytes:
    wb = Workbook()
    bold = Font(bold=True)
    fill = PatternFill("solid", fgColor="E8EEF4")

    def sheet(title: str, header: list[str], rows: list[list[Any]], first: bool = False) -> Any:
        ws = wb.active if first else wb.create_sheet()
        ws.title = title
        ws.append(
            [farm.name, farm.address, f"Erntejahr {ev.season}", f"erstellt {_local(created)}"]
        )
        ws.append([])
        ws.append(header)
        for cell in ws[3]:
            cell.font = bold
            cell.fill = fill
            cell.alignment = Alignment(wrap_text=True, vertical="top")
        for row in rows:
            ws.append(row)
        for i, name in enumerate(header, start=1):
            width = max([len(name)] + [len(_fmt(r[i - 1])) for r in rows if r[i - 1] is not None])
            ws.column_dimensions[get_column_letter(i)].width = min(max(width + 2, 10), 60)
        for row in ws.iter_rows(min_row=4):
            for cell in row:
                if isinstance(cell.value, date):
                    cell.number_format = "DD.MM.YYYY"
        ws.freeze_panes = "A4"
        return ws

    sheet("Bedarfsermittlung", NEED_HEADER, need_rows(ev), first=True)
    sheet("Aufzeichnung", RECORD_HEADER, record_rows(ev, users))
    ws = sheet("Auswertung", EVAL_HEADER, eval_rows(ev))
    ws.append([])
    for label, value in summary_lines(ev):
        ws.append([label, value])
    if ev.warnings:
        ws.append([])
        ws.append(["Hinweise"])
        for w in ev.warnings:
            ws.append([warning_text(w)])
    buffer = io.BytesIO()
    wb.save(buffer)
    return buffer.getvalue()


def to_pdf(ev: Evaluation, farm: FarmDetails, users: dict[Any, str], created: datetime) -> bytes:
    buffer = io.BytesIO()
    styles = getSampleStyleSheet()
    cell = ParagraphStyle("cell", parent=styles["BodyText"], fontSize=7, leading=8.5)
    head = ParagraphStyle("head", parent=cell, fontName="Helvetica-Bold")
    title = ParagraphStyle("title", parent=styles["Heading2"], fontSize=12)
    footer = f"{farm.name} · Düngung Erntejahr {ev.season} · erstellt {_local(created)}".lstrip(
        " ·"
    )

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

    def text(value: Any) -> str:
        if value is None:
            return ""
        if isinstance(value, float):
            return _de(value, 4 if value != round(value, 1) else 1)
        return esc(_fmt(value))

    def table(header: list[str], rows: list[list[Any]], widths: list[float]) -> Table:
        data = [[Paragraph(h, head) for h in header]]
        data += [[Paragraph(text(v), cell) for v in r] for r in rows]
        t = Table(data, colWidths=[w * mm for w in widths], repeatRows=1)
        t.setStyle(
            TableStyle(
                [
                    ("GRID", (0, 0), (-1, -1), 0.3, colors.grey),
                    ("BACKGROUND", (0, 0), (-1, 0), colors.HexColor("#E8EEF4")),
                    ("VALIGN", (0, 0), (-1, -1), "TOP"),
                ]
            )
        )
        return t

    heading = f"{esc(farm.name)} · {esc(farm.address)}".strip(" ·")
    story: list[Any] = [
        Paragraph(f"Düngebedarfsermittlung Erntejahr {ev.season}", title),
        Paragraph(heading, cell),
        Spacer(1, 4 * mm),
        table(NEED_HEADER, need_rows(ev), [30, 18, 34, 14, 13, 70, 15, 15, 15, 15, 16, 22]),
        PageBreak(),
        Paragraph(f"Düngeaufzeichnung Erntejahr {ev.season}", title),
        Spacer(1, 2 * mm),
        table(
            RECORD_HEADER,
            record_rows(ev, users),
            [15, 11, 20, 22, 12, 26, 11, 10, 12, 12, 12, 11, 13, 13, 13, 18, 36],
        ),
        PageBreak(),
        Paragraph(f"Auswertung Erntejahr {ev.season}", title),
        Spacer(1, 2 * mm),
        table(EVAL_HEADER, eval_rows(ev), [34, 15, 14, 18, 16, 18, 18, 16, 16, 105]),
        Spacer(1, 4 * mm),
        table(["", ""], [list(x) for x in summary_lines(ev)], [110, 160]),
    ]
    if ev.warnings:
        story += [
            Spacer(1, 4 * mm),
            Paragraph("Hinweise", head),
            *[Paragraph("• " + esc(warning_text(w)), cell) for w in ev.warnings],
        ]
    doc = SimpleDocTemplate(
        buffer,
        pagesize=landscape(A4),
        leftMargin=10 * mm,
        rightMargin=10 * mm,
        topMargin=10 * mm,
        bottomMargin=14 * mm,
        title=f"Düngung {ev.season}",
    )
    doc.build(story, onFirstPage=on_page, onLaterPages=on_page)
    return buffer.getvalue()


__all__ = ["plot_area", "to_pdf", "to_xlsx", "warning_text"]
