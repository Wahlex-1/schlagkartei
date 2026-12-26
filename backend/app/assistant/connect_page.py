"""Waiting page of the connector (ADR-098): shows the code to confirm in the app.

Plain HTML without scripts; it reloads itself every three seconds and sends the browser
back to Claude or ChatGPT once the person has decided in the app.
"""

from html import escape

from fastapi import APIRouter, Query
from fastapi.responses import HTMLResponse, RedirectResponse, Response

from app.assistant.connector import waiting
from app.auth.deps import SessionDep

router = APIRouter(include_in_schema=False)

STYLE = """
body{font-family:system-ui,sans-serif;background:#f4f1ea;color:#1f2a14;margin:0}
main{max-width:30rem;margin:3rem auto;padding:2rem;background:#fff;border-radius:12px}
h1{font-size:1.4rem;margin-top:0;color:#4f7a22}
.code{font-size:2.4rem;font-weight:700;letter-spacing:.2rem;text-align:center;
padding:1rem;margin:1.5rem 0;background:#eef3e6;border-radius:8px;font-family:monospace}
ol{padding-left:1.2rem;line-height:1.6}.muted{color:#5d6653;font-size:.9rem}
"""


def _page(title: str, body: str, refresh: bool) -> HTMLResponse:
    meta = '<meta http-equiv="refresh" content="3">' if refresh else ""
    html = (
        '<!DOCTYPE html><html lang="de"><head><meta charset="utf-8">'
        '<meta name="viewport" content="width=device-width,initial-scale=1">'
        f'<meta name="robots" content="noindex">{meta}<title>{escape(title)}</title>'
        f"<style>{STYLE}</style></head><body><main>{body}</main></body></html>"
    )
    return HTMLResponse(html, headers={"Cache-Control": "no-store"})


@router.get("/connect")
async def connect_page(session: SessionDep, r: str = Query(default="", max_length=100)) -> Response:
    state = await waiting(session, r)
    if state.state == "redirect" and state.redirect:
        return RedirectResponse(state.redirect, status_code=302)
    if state.state == "missing":
        return _page(
            "Anmeldung abgelaufen",
            "<h1>Anmeldung abgelaufen</h1><p>Diese Anmeldung gilt nicht mehr. Bitte in Claude "
            "oder ChatGPT die Verbindung zur Schlagkartei neu starten.</p>",
            refresh=False,
        )
    name = escape(state.client_name or "")
    return _page(
        "Mit der Schlagkartei verbinden",
        "<h1>Mit der Schlagkartei verbinden</h1>"
        f"<p><strong>{name}</strong> möchte mit Ihren Rechten auf die Schlagkartei "
        "zugreifen.</p>"
        f'<div class="code">{escape(state.code or "")}</div>'
        "<ol><li>Schlagkartei-App oder Web-Oberfläche öffnen und anmelden.</li>"
        "<li><strong>Einstellungen → KI-Verbindungen → Code eingeben</strong>.</li>"
        "<li>Diesen Code eingeben und <strong>Zulassen</strong> wählen.</li></ol>"
        '<p class="muted">Diese Seite geht danach von selbst weiter. Der Code gilt 10 Minuten. '
        "Haben Sie die Verbindung nicht selbst gestartet, geben Sie den Code nirgends ein.</p>",
        refresh=True,
    )
