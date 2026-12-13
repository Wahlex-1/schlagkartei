"""work types in groups for vineyards and arable land (ADR-097)

Every work type gets a group (soil, canopy, …) and a branch (vineyard, arable or
both), and the start list grows by the usual work of both branches. An own work
type of the same German name gets the fixed key instead of a second entry, so its
history stays with it (as in 0024). Renamed are only names nobody has changed.

Revision ID: 0035
Revises: 0034
Create Date: 2026-12-13
"""

import json
from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

from app.ids import uuid7

revision: str = "0035"
down_revision: str | None = "0034"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None

GROUPS = (
    "pruning", "canopy", "vintage", "soil", "sowing", "protection",
    "fertilising", "establishment", "harvest", "general",
)  # fmt: skip
BRANCHES = ("vineyard", "arable")
V, A, B = "vineyard", "arable", None

# Fixed work types so far: (group, branch).
EXISTING = {
    "pre_pruning": ("pruning", V),
    "pruning": ("pruning", V),
    "wood_removal": ("pruning", V),
    "tying": ("pruning", V),
    "trunk_cleaning": ("pruning", V),
    "shoot_thinning": ("canopy", V),
    "tucking": ("canopy", V),
    "hedging": ("canopy", V),
    "leaf_removal_hand": ("canopy", V),
    "leaf_removal_machine": ("canopy", V),
    "crop_thinning": ("vintage", V),
    "hand_harvest": ("vintage", V),
    "machine_harvest": ("vintage", V),
    "mulching": ("soil", B),
    "rotary_tillage": ("soil", B),
    "tillage": ("soil", B),
    "under_vine": ("soil", V),
    "sowing": ("sowing", A),
    "plant_protection": ("protection", B),
    "herbicide": ("protection", B),
    "fertilising": ("fertilising", B),
    "planting": ("establishment", V),
    "trellis": ("establishment", V),
    "arable_harvest": ("harvest", A),
    "transport": ("general", B),
    "workshop": ("general", B),
}

# (key, category, group, branch, German, English, Polish, Romanian)
NEW = [
    ("lateral_removal", "manual", "canopy", V,
     "Ausgeizen", "Lateral shoot removal", "Usuwanie pasierbów", "Copilit"),
    ("selective_harvest", "harvest", "vintage", V,
     "Vorlese/Selektion", "Pre-harvest/selection", "Zbiór wstępny/selekcja", "Cules selectiv"),
    ("green_cover_sowing", "machine", "soil", V,
     "Begrünung einsäen", "Sowing cover crop", "Wysiew okrywy zielonej",
     "Semănarea înierbării"),
    ("rotary_harrowing", "machine", "soil", B,
     "Kreiseln", "Rotary harrowing", "Bronowanie aktywne", "Grăpare rotativă"),
    ("cultivating", "machine", "soil", B,
     "Grubbern", "Cultivating", "Kultywatorowanie", "Cultivare"),
    ("disc_harrowing", "machine", "soil", B,
     "Scheibenegge", "Disc harrowing", "Talerzowanie", "Discuire"),
    ("subsoiling", "machine", "soil", B,
     "Tiefenlockern", "Subsoiling", "Głęboszowanie", "Scarificare adâncă"),
    ("rolling", "machine", "soil", B,
     "Walzen", "Rolling", "Wałowanie", "Tăvălugire"),
    ("ploughing", "machine", "soil", A,
     "Pflügen", "Ploughing", "Orka", "Arat"),
    ("seedbed_preparation", "machine", "soil", A,
     "Saatbettbereitung", "Seedbed preparation", "Przygotowanie łoża siewnego",
     "Pregătirea patului germinativ"),
    ("stubble_cultivation", "machine", "soil", A,
     "Stoppelbearbeitung", "Stubble cultivation", "Uprawa pożniwna", "Lucrarea miriștii"),
    ("catch_crop_sowing", "machine", "sowing", A,
     "Zwischenfrucht säen", "Sowing catch crop", "Wysiew międzyplonu",
     "Semănarea culturii intermediare"),
    ("potato_planting", "machine", "sowing", A,
     "Legen (Kartoffeln)", "Planting potatoes", "Sadzenie ziemniaków", "Plantarea cartofilor"),
    ("weed_harrowing", "machine", "sowing", A,
     "Striegeln", "Weed harrowing", "Bronowanie chwastownikiem", "Grăpare cu colți elastici"),
    ("hoeing", "machine", "sowing", A,
     "Hacken", "Hoeing", "Pielenie międzyrzędzi", "Prășit"),
    ("mating_disruption", "manual", "protection", V,
     "Pheromon-Dispenser ausbringen", "Placing pheromone dispensers",
     "Rozwieszanie dyspenserów feromonowych", "Amplasarea dispenserelor cu feromoni"),
    ("bird_nets", "manual", "protection", V,
     "Vogelschutznetze", "Bird nets", "Siatki przeciw ptakom", "Plase anti-păsări"),
    ("manure_spreading", "machine", "fertilising", B,
     "Kompost/Mist ausbringen", "Spreading compost/manure", "Rozrzucanie kompostu/obornika",
     "Împrăștierea compostului/gunoiului"),
    ("liming", "machine", "fertilising", B,
     "Kalken", "Liming", "Wapnowanie", "Amendare cu var"),
    ("slurry_spreading", "machine", "fertilising", A,
     "Gülle/Gärrest ausbringen", "Spreading slurry/digestate", "Wywóz gnojowicy/pofermentu",
     "Împrăștierea dejecțiilor lichide/digestatului"),
    ("vine_uprooting", "machine", "establishment", V,
     "Roden", "Uprooting vines", "Karczowanie winnicy", "Defrișarea viei"),
    ("chopping", "harvest", "harvest", A,
     "Häckseln", "Forage chopping", "Sieczkowanie", "Tocare"),
    ("mowing", "harvest", "harvest", A,
     "Mähen", "Mowing", "Koszenie", "Cosit"),
    ("tedding_raking", "machine", "harvest", A,
     "Wenden/Schwaden", "Tedding/raking", "Przetrząsanie/zgrabianie", "Întoarcere/greblare"),
    ("baling", "machine", "harvest", A,
     "Pressen", "Baling", "Prasowanie", "Balotare"),
    ("root_crop_lifting", "harvest", "harvest", A,
     "Roden (Kartoffeln/Rüben)", "Lifting potatoes/beet", "Wykopywanie ziemniaków/buraków",
     "Recoltarea cartofilor/sfeclei"),
    ("straw_collection", "machine", "harvest", A,
     "Stroh bergen", "Collecting straw", "Zbiór słomy", "Strângerea paielor"),
    ("irrigation", "other", "general", B,
     "Bewässerung", "Irrigation", "Nawadnianie", "Irigare"),
    ("scouting", "manual", "general", B,
     "Kontrolle/Bonitur", "Scouting", "Lustracja/ocena", "Monitorizare"),
]  # fmt: skip

# key: (German before, German, English, Polish, Romanian); only if still unchanged.
RENAMED = {
    "tillage": ("Bodenbearbeitung", "Bodenbearbeitung (sonstige)", "Tillage (other)",
                "Uprawa gleby (inna)", "Lucrarea solului (altele)"),
    "arable_harvest": ("Ernte (Acker)", "Mähdrusch", "Combining", "Zbiór kombajnem",
                       "Recoltare cu combina"),
}  # fmt: skip

BUMP = "version = version + 1, server_seq = nextval('server_seq'), updated_at = now()"


def upgrade() -> None:
    op.add_column(
        "work_types",
        sa.Column(
            "work_group",
            sa.Enum(*GROUPS, name="work_group", native_enum=False, create_constraint=True),
            nullable=True,
        ),
    )
    op.add_column(
        "work_types",
        sa.Column(
            "branch",
            sa.Enum(*BRANCHES, name="work_branch", native_enum=False, create_constraint=True),
            nullable=True,
        ),
    )
    conn = op.get_bind()
    # version and server_seq move on, so the devices pull the change.
    for key, (group, branch) in EXISTING.items():
        conn.execute(
            sa.text(
                f"UPDATE work_types SET work_group = :group, branch = :branch, {BUMP} "
                "WHERE key = :key"
            ),
            {"group": group, "branch": branch, "key": key},
        )
    for key, (before, de, en, pl, ro) in RENAMED.items():
        conn.execute(
            sa.text(
                f"UPDATE work_types SET name_l10n = CAST(:names AS jsonb), {BUMP} "
                "WHERE key = :key AND name_l10n->>'de' = :before"
            ),
            {
                "key": key,
                "before": before,
                "names": json.dumps({"de": de, "en": en, "pl": pl, "ro": ro}),
            },
        )
    for key, category, group, branch, de, en, pl, ro in NEW:
        if conn.execute(sa.text("SELECT 1 FROM work_types WHERE key = :key"), {"key": key}).first():
            continue
        own = conn.execute(
            sa.text(
                "SELECT id FROM work_types WHERE key IS NULL "
                "AND lower(name_l10n->>'de') = lower(:de) ORDER BY active DESC, created_at LIMIT 1"
            ),
            {"de": de},
        ).scalar()
        if own is not None:
            conn.execute(
                sa.text(
                    "UPDATE work_types SET key = :key, work_group = :group, branch = :branch, "
                    f"{BUMP} WHERE id = :id"
                ),
                {"key": key, "group": group, "branch": branch, "id": own},
            )
            continue
        conn.execute(
            sa.text(
                "INSERT INTO work_types "
                "(id, key, category, counts_area, name_l10n, work_group, branch) "
                "VALUES (:id, :key, :category, true, CAST(:names AS jsonb), :group, :branch)"
            ),
            {
                "id": uuid7(),
                "key": key,
                "category": category,
                "names": json.dumps({"de": de, "en": en, "pl": pl, "ro": ro}),
                "group": group,
                "branch": branch,
            },
        )


def downgrade() -> None:
    # The added work types stay: work may already be recorded with them.
    op.drop_column("work_types", "branch")
    op.drop_column("work_types", "work_group")
