"""Emergency sheet with the backup password, to print and keep in the office (ADR-092)."""

import io
from datetime import datetime
from zoneinfo import ZoneInfo

from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import getSampleStyleSheet
from reportlab.lib.units import mm
from reportlab.platypus import Paragraph, SimpleDocTemplate, Spacer, Table, TableStyle

from app.setup.helper import Emergency

BERLIN = ZoneInfo("Europe/Berlin")


def _escape(text: str) -> str:
    return text.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")


def to_pdf(emergency: Emergency, farm: str, created: datetime) -> bytes:
    styles = getSampleStyleSheet()
    out = io.BytesIO()
    doc = SimpleDocTemplate(out, pagesize=A4, leftMargin=20 * mm, rightMargin=20 * mm)
    mono = styles["Code"].clone("mono", fontSize=12, leading=16)
    rows = [
        ["Betrieb", Paragraph(_escape(farm or "-"), styles["Normal"])],
        ["Adresse", Paragraph(_escape(emergency.address or "-"), styles["Normal"])],
        ["Sicherungsziel", Paragraph(_escape(emergency.repository or "noch keins"), mono)],
        ["Sicherungspasswort", Paragraph(_escape(emergency.restic_password), mono)],
    ]
    table = Table(rows, colWidths=[45 * mm, 125 * mm])
    table.setStyle(
        TableStyle(
            [
                ("VALIGN", (0, 0), (-1, -1), "TOP"),
                ("FONTNAME", (0, 0), (0, -1), "Helvetica-Bold"),
                ("GRID", (0, 0), (-1, -1), 0.5, "#999999"),
                ("BOTTOMPADDING", (0, 0), (-1, -1), 6),
            ]
        )
    )
    story = [
        Paragraph("Schlagkartei - Notfallblatt", styles["Title"]),
        Paragraph(
            "Ausdrucken und im Büro aufbewahren, nicht auf dem Server. Ohne das "
            "Sicherungspasswort lässt sich keine Sicherung wiederherstellen.",
            styles["Normal"],
        ),
        Spacer(1, 8 * mm),
        table,
        Spacer(1, 8 * mm),
        Paragraph(
            "Wiederherstellen: docs/BETRIEB.md, Abschnitt 8, im Programmordner "
            "/opt/schlagkartei oder auf github.com/Wahlex-1/schlagkartei.",
            styles["Normal"],
        ),
        Spacer(1, 4 * mm),
        Paragraph(
            f"Erstellt am {created.astimezone(BERLIN):%d.%m.%Y um %H:%M} Uhr.", styles["Normal"]
        ),
    ]
    doc.build(story)
    return out.getvalue()
