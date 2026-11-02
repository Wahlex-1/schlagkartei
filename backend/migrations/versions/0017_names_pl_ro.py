"""Polish and Romanian names for the start lists of work types and alert subtypes

Revision ID: 0017
Revises: 0016
Create Date: 2026-11-02
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "0017"
down_revision: str | None = "0016"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None

# (German as in the start list, Polish, Romanian); ADR-040.
WORK_TYPES = [
    ("Rebschnitt", "Cięcie winorośli", "Tăierea viței"),
    ("Rebholz ausräumen", "Usuwanie ściętych pędów", "Scoaterea coardelor tăiate"),
    ("Biegen/Anbinden", "Wyginanie/przywiązywanie", "Îndoirea/legarea coardelor"),
    ("Ausbrechen", "Wyłamywanie pędów", "Plivitul lăstarilor"),
    ("Heften", "Wplatanie pędów", "Dirijarea lăstarilor"),
    ("Entblättern (Hand)", "Odlistnianie (ręczne)", "Desfrunzire (manual)"),
    ("Ertragsregulierung", "Regulacja plonu", "Rărirea strugurilor"),
    ("Pflanzen/Nachpflanzen", "Sadzenie/dosadzanie", "Plantare/completarea golurilor"),
    ("Drahtrahmen", "Prace przy rusztowaniu", "Lucrări la spalier"),
    ("Vorschneiden", "Cięcie wstępne", "Tăiere preliminară"),
    ("Mulchen", "Mulczowanie", "Mulcire"),
    ("Bodenbearbeitung", "Uprawa gleby", "Lucrarea solului"),
    ("Unterstockpflege", "Pielęgnacja pod krzewami", "Întreținerea sub butuci"),
    ("Laubschneiden", "Ogławianie", "Cârnit"),
    ("Entblättern (Maschine)", "Odlistnianie (maszynowe)", "Desfrunzire (mecanică)"),
    ("Düngung", "Nawożenie", "Fertilizare"),
    ("Aussaat", "Siew", "Semănat"),
    ("Pflanzenschutz", "Ochrona roślin", "Protecția plantelor"),
    ("Herbizid", "Herbicyd", "Erbicidare"),
    ("Handlese", "Zbiór ręczny", "Cules manual"),
    ("Maschinenlese", "Zbiór maszynowy", "Cules mecanizat"),
    ("Ernte (Acker)", "Zbiór (pole)", "Recoltare (câmp)"),
    ("Transport", "Transport", "Transport"),
    ("Werkstatt", "Warsztat", "Atelier"),
]

ALERT_SUBTYPES = [
    ("Peronospora", "Mączniak rzekomy", "Mană"),
    ("Oidium", "Mączniak prawdziwy", "Făinare"),
    ("Botrytis", "Szara pleśń", "Putregai cenușiu"),
    ("Schwarzfäule", "Czarna zgnilizna", "Putregai negru"),
    ("Esca/Holzkrankheiten", "Esca/choroby drewna", "Esca/bolile lemnului"),
    ("Roter Brenner", "Czerwona plamistość liści", "Arsura roșie"),
    ("Schwarzholzkrankheit", "Czarne drewno (Bois noir)", "Lemnul negru (Bois noir)"),
    ("Traubenwickler", "Owocówki winogronowe", "Molia strugurilor"),
    ("Kirschessigfliege", "Muszka plamoskrzydła", "Musca de oțet a cireșelor"),
    ("Spinnmilben", "Przędziorki", "Acarieni păianjeni"),
    ("Kräuselmilbe", "Pordzewiacz winorośli", "Acarianul încrețirii frunzelor"),
    ("Pockenmilbe", "Szpeciel winoroślowy", "Acarianul erinozei"),
    ("Rhombenspanner", "Miernikowiec", "Cotarul viței"),
    ("Zikaden", "Skoczki", "Cicade"),
    ("Wespen", "Osy", "Viespi"),
    ("Hagel", "Grad", "Grindină"),
    ("Frost", "Przymrozek", "Îngheț"),
    ("Sturm", "Wichura", "Furtună"),
    ("Wildschaden", "Szkody od zwierzyny", "Pagube de la vânat"),
    ("Vogelfraß", "Szkody od ptaków", "Pagube de la păsări"),
    ("Sonnenbrand", "Oparzenia słoneczne", "Arsuri solare"),
    ("Trockenstress", "Stres suszy", "Stres hidric"),
    ("Pfahl", "Słupek", "Stâlp"),
    ("Draht", "Drut", "Sârmă"),
    ("Anker", "Kotwa", "Ancoră"),
    ("Zaun/Netz", "Ogrodzenie/siatka", "Gard/plasă"),
    ("Bewässerung", "Nawadnianie", "Irigație"),
    ("Weg", "Droga", "Drum"),
]


def _add_names(table: str, rows: list[tuple[str, str, str]]) -> None:
    # Only rows still named as in the start list and without own names in these
    # languages; a new version and server_seq so that devices pull them again.
    statement = sa.text(
        f"UPDATE {table} SET "
        "name_l10n = jsonb_build_object('pl', CAST(:pl AS text), 'ro', CAST(:ro AS text))"
        " || name_l10n, "
        "version = version + 1, updated_at = now(), server_seq = nextval('server_seq') "
        "WHERE name_l10n->>'de' = :de AND NOT (name_l10n ?| array['pl', 'ro'])"
    )
    for de, pl, ro in rows:
        op.execute(statement.bindparams(de=de, pl=pl, ro=ro))


def upgrade() -> None:
    _add_names("work_types", WORK_TYPES)
    _add_names("alert_subtypes", ALERT_SUBTYPES)


def downgrade() -> None:
    # Data only; the names do no harm in an older schema.
    pass
