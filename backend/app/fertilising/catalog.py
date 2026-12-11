"""Tables of the N-Düngeplaner RLP (version 2.0, DLR Rheinhessen-Nahe-Hunsrück, 2021),
the state's spreadsheet for the Düngebedarfsermittlung after the DüV 2020 (ADR-091).

The option texts are kept exactly as in the spreadsheet: they are stored in the
inputs of a need and appear unchanged in the export, so an authority recognises them.
Values are kg N/ha unless noted.
"""

from dataclasses import dataclass


@dataclass(frozen=True)
class Option:
    label: str
    value: float


# --- Weinbau (sheet "N-Weinbau") --------------------------------------------------

VINE_BASE_N = 40.0
VINE_YIELD = (Option("bis 14 t/ha", 0), Option("über 14 t/ha", 10))
VINE_SOIL = (
    Option("leicht, unter 1,5 % Humus", 20),
    Option("leicht, 1,5 bis 2,5  % Humus", 0),
    Option("leicht, über 2,5  % Humus", -40),
    Option("mittel-schwer, unter 1,8 % Humus", 20),
    Option("mittel-schwer, 1,8 bis 3 % Humus", 0),
    Option("mittel-schwer, über 3 % Humus", -40),
    Option("steinhaltig, unter 4 % Humus", 0),
    Option("steinhaltig, ab 4 % Humus", -40),
    Option("skelettreich, unter 7 % Humus", 0),
    Option("skelettreich, ab 7 % Humus", -40),
)
VINE_GROWTH = (Option("schwach", 30), Option("mittel", 0), Option("stark", -30))
VINE_SOIL_CARE = (
    Option("Einsaat Dauerbegrünung (Gräser, Nichtlegum.) auf offengehaltenen Boden", 20),
    Option("Einsaat Dauerbegrünung (Gräser, Nichtlegum.) nach Begrünungsumbruch", 0),
    Option("etablierte Dauerbegrünung (Gräser, Nichtlegum.)", 0),
    Option("Stören einer Dauerbegrünung (Gräser, Nichtlegum.)", -15),
    Option("Umbruch einer Dauerbegrünung (Gräser, Nichtlegum.)  nach 5 Jahren", -20),
    Option("Umbruch einer Dauerbegrünung (Gräser, Nichtlegum.)  nach 10 Jahren", -40),
    Option("Walzen/Mulchen einer Dauerbegrünung ab 50 % Legum. ", -10),
    Option("Umbruch einer Dauerbegrünung bis 50 % Legum. ", -25),
    Option("Umbruch einer Dauerbegrünung ab 50 % Legum. ", -50),
    Option("Offenhalten über Sommer", -10),
    Option("Abdeckung mit Rinde, Stroh, Holzhäcksel etc. (Schonung des Bodenwassers)", -10),
    Option("andere", 0),
)
# The soil care correction counts once for every second alley and twice for every alley.
VINE_ALLEYS = (Option("jede zweite", 1), Option("jede", 2))
VINE_P2O5_REMOVAL = 10.0


# --- Ackerbau (sheet "DüV-N-Ackerbau") --------------------------------------------


@dataclass(frozen=True)
class ArableCrop:
    label: str
    base_yield_dt: float
    n_need: float
    per_dt_more: float
    per_dt_less: float
    nmin_depth_cm: int
    p2o5_per_dt: float


ARABLE_CROPS = (
    ArableCrop("Buchweizen", 20, 80, 1, 1.5, 60, 2),
    ArableCrop("Corn-Cob-Mix (60 % TM)", 120, 200, 0.5, 0.75, 90, 0.5),
    ArableCrop("Dinkel (mit Spelzen)", 60, 200, 1, 1.5, 90, 0.8),
    ArableCrop("Durum (Hartweizen)", 55, 200, 1, 1.5, 60, 0.8),
    ArableCrop("Emmer (Einkorn)", 40, 115, 1, 1.5, 90, 0.8),
    ArableCrop("Faserhanf-Ganzpfl., 40 % TM", 150, 160, 0.2, 0.3, 60, 0.32),
    ArableCrop("Flachs = Faserlein-Ganzpfl., 86 % TM", 80, 100, 1, 1.5, 60, 0.64),
    ArableCrop("Frühkartoffel", 400, 220, 0.2, 0.2, 60, 0.14),
    ArableCrop("Futterraps/-rübsen-Ganzpfl., 35 % TM", 350, 190, 0.2, 0.3, 90, 0.28),
    ArableCrop("Ganzpfl.-Gemenge 50 % Legum., 15 % TM", 350, 100, 0.2, 0.3, 60, 0.15),
    ArableCrop("Ganzpfl.-Gemenge ohne Legum., 15 % TM", 350, 180, 0.2, 0.3, 60, 0.15),
    ArableCrop("Gehalts-Futterrüben (15 % TM)", 650, 190, 0.2, 0.24, 90, 0.09),
    ArableCrop("Hafer", 55, 130, 1, 1.5, 60, 0.8),
    ArableCrop("Igniscum, 28 % TM", 550, 200, 0.2, 0.3, 60, 0.12),
    ArableCrop("Kartoffel", 450, 180, 0.2, 0.2, 60, 0.14),
    ArableCrop("Kenaf-Ganzpfl., 28 % TM", 250, 185, 0.2, 0.3, 60, 0.2),
    ArableCrop("Körnerhirse", 50, 130, 1, 1.5, 60, 0.8),
    ArableCrop("Körnerlegum. -Start-N (ertragsunabhängig)", 40, 60, 0, 0, 30, 1.2),
    ArableCrop("Körnermais, 86 % TM", 90, 200, 1, 1.5, 90, 0.8),
    ArableCrop("Leindotter, 91 % TM", 20, 110, 2, 3, 60, 2),
    ArableCrop("Massen-Futterrrüben, 12 % TM", 850, 220, 0.18, 0.22, 90, 0.07),
    ArableCrop("Miscanthus Chinaschilf Ganzpfl., 80 % TM", 200, 100, 0.2, 0.3, 60, 0.24),
    ArableCrop("Öllein, 91 % TM", 20, 100, 2, 3, 60, 1.2),
    ArableCrop("Senf-Körner, 91 % TM", 25, 160, 2, 3, 60, 1.77),
    ArableCrop("Silphium = Durchwachsene Silphie, 28 % TM", 500, 140, 0.2, 0.3, 60, 0.14),
    ArableCrop("Silomais, 28-30 % TM", 450, 200, 0.2, 0.3, 90, 0.16),
    ArableCrop("Sommergerste", 50, 140, 1, 1.5, 60, 0.8),
    ArableCrop("Sommergetreide-GPS (35 % TM)", 350, 180, 0.2, 0.3, 60, 0.23),
    ArableCrop("SoGetreide mit 25% Legum.-GPS (35 % TM)", 350, 140, 0.15, 0.23, 60, 0.23),
    ArableCrop("SoGetreide mit 50% Legum.-GPS (35 % TM)", 350, 100, 0.1, 0.15, 60, 0.23),
    ArableCrop("Sommerraps o. Rübsen, 91 % TM", 30, 190, 2, 3, 60, 1.8),
    ArableCrop("Sommerroggen", 60, 160, 1, 1.5, 60, 0.8),
    ArableCrop("Sommertriticale", 60, 180, 1, 1.5, 60, 0.8),
    ArableCrop("Sommerweizen", 70, 220, 1, 1.5, 60, 0.8),
    ArableCrop("Sonnenblumen, 91 % TM", 30, 120, 2, 3, 90, 1.6),
    ArableCrop("Sonnenblumen-GPS (35 % TM)", 400, 140, 0.2, 0.3, 60, 0.2),
    ArableCrop("Sorghum/Sudangras-Ganzpfl. (28 % TM)", 450, 200, 0.2, 0.3, 60, 0.18),
    ArableCrop("Szarvasi-Riesenweizengras, 28 % TM", 450, 180, 0.2, 0.3, 90, 0.18),
    ArableCrop("Tabak, Virgin lufttr., 86 % TM", 30, 100, 2, 3, 60, 1.3),
    ArableCrop("Tabak, Geudertheimer lufttr., 78 % TM", 30, 260, 5, 7.5, 60, 1.3),
    ArableCrop("Topinambur-Ganzpfl., 22 % TM", 500, 150, 0.2, 0.3, 90, 0.1),
    ArableCrop("Wintergerste", 70, 180, 1, 1.5, 90, 0.8),
    ArableCrop("Winterweizen-GPS (35 % TM)", 350, 210, 0.2, 0.3, 90, 0.23),
    ArableCrop("Wintertriticale o. -roggen-GPS (35 % TM)", 350, 180, 0.2, 0.3, 90, 0.23),
    ArableCrop("WiGetreide mit 25% Legum.-GPS (35 % TM)", 350, 140, 0.15, 0.23, 90, 0.23),
    ArableCrop("WiGetreide mit 50% Legum.-GPS (35 % TM)", 350, 100, 0.1, 0.15, 90, 0.23),
    ArableCrop("Winterraps, 91 % TM", 40, 200, 2, 3, 90, 1.8),
    ArableCrop("Winterroggen", 70, 170, 1, 1.5, 90, 0.8),
    ArableCrop("Wintertriticale", 70, 190, 1, 1.5, 90, 0.8),
    ArableCrop("Winterweizen A,B", 80, 230, 1, 1.5, 90, 0.8),
    ArableCrop("Winterweizen C", 80, 210, 1, 1.5, 90, 0.8),
    ArableCrop("Winterweizen E", 80, 260, 1, 1.5, 90, 0.8),
    ArableCrop("Winterbrauweizen", 80, 180, 1, 1.5, 90, 0.8),
    ArableCrop("Zuckerrüben", 650, 170, 0.1, 0.15, 90, 0.1),
)
ARABLE_PREVIOUS_CROP = (
    Option("Getreide, Mais", 0),
    Option("Raps, Körnerlegumin.", 10),
    Option("Z´Rüben ohne Blatternte", 10),  # noqa: RUF001 - as in the sheet
    Option("Feldgras", 10),
    Option("Luzerne, Klee, Kleegras", 20),
    Option("Kartoffeln, Nicht-Kohl-Gemüse", 0),
    Option("Rot.brache mit Legumin.", 20),
    Option("Rot.brache ohne Legumin.", 10),
    Option("Z´rüben mit Blatternte", 0),  # noqa: RUF001 - as in the sheet
    Option("Kohlgemüse", 10),
    Option("Grünland, Dauerbrache", 20),
)
ARABLE_CATCH_CROP = (
    Option("keine", 0),
    Option("abgefrorene Nichtleguminose", 0),
    Option("Herbst-eingearb. Nichtlegumin.", 0),
    Option("Frühjahr-eingearb. Nichtlegumin.", 20),
    Option("abgefrorene Leguminose", 10),
    Option("Herbst-eingearb. Leguminose", 10),
    Option("Frühjahr-eingearb. 50%-Leguminose", 30),
    Option("Frühjahr-eingearb. Leguminose", 40),
    Option("Futter-Nichtleguminose", 0),
    Option("Futterleguminose", 10),
)
ARABLE_HUMUS = (Option("bis 4 %", 0), Option("ab 4 %", 20))


# --- Grünland (sheet "DüV-N-Grünland") --------------------------------------------

GRASSLAND_SOIL_SUPPLY = (
    Option("bis 8 %", 10),
    Option("8 bis 15 %", 30),
    Option(" 15 bis 30 %", 50),
    Option("Hochmoor", 50),
    Option("Niedermoor", 80),
)
LEGUMES = (
    Option("keine Legum.", 0),
    Option("5 bis 10 % Legum.", 20),
    Option("10 bis 20 % Legum.", 40),
    Option("mehr als 20 % Legum.", 60),
)
# Share of the yield that counts on pastures: 24-hour 50 %, 12-hour 75 %.
PASTURE_24H_FACTOR = 0.5
PASTURE_12H_FACTOR = 0.75


# --- Feldfutter (sheet "DüV-N-Feldfutter") ----------------------------------------


@dataclass(frozen=True)
class ForageCrop:
    label: str
    base_yield_dt_dm: float
    crude_protein_pct: float
    p2o5_per_dt: float


FORAGE_CROPS = (
    ForageCrop("Ackergras, 5 Schnitte", 150, 16.6, 0.8),
    ForageCrop("Ackergras, 3-4 Schnitte", 120, 16.2, 0.8),
    ForageCrop("Grassamen + mind. 2 Aufwüchse", 120, 16.2, 0.8),
    ForageCrop("Grassamen + 1 Aufwuchs (65dt TM/16,2% RP)", 65, 16.2, 0.8),
    ForageCrop("Grassamen (Welsch.Weidel) + 1 Aufwuchs (75dt TM/16,2% RP)", 75, 16.2, 0.8),
    ForageCrop("Klee-/Luz.gras, 3-4 Schn.", 120, 18.2, 0.75),
    ForageCrop("Klee-/Luzerne", 110, 20.5, 0.7),
)
# kg N/ha per percent legumes in the stand; a pure stand needs no N at all.
FORAGE_N_PER_LEGUME_PCT = 3.0


# --- Zweit- und Zwischenfrüchte (sheet "DüV-N-Zweit-Zwischenfrucht") --------------


@dataclass(frozen=True)
class CatchCrop:
    label: str
    base_yield_dt: float
    # Fixed need; None means base yield x crude protein / 6.25.
    n_need: float | None
    p2o5_per_dt: float
    crude_protein_pct: float


CATCH_CROPS = (
    CatchCrop("Zweitfrucht-Ackergras", 40, None, 0.8, 16.6),
    CatchCrop("Zweitfrucht-Kleegras", 40, None, 0.75, 18.2),
    CatchCrop("Zweitfrucht-Klee", 40, None, 0.7, 20.5),
    CatchCrop("Zweitfrucht-Mais", 90, None, 0.51, 7),
    CatchCrop("Zweitfrucht-Hirse", 90, None, 0.51, 7),
    CatchCrop("Zweitfrucht-Grassamen (Einj. W-gras)", 45, None, 0.8, 15),
    CatchCrop("Zwischenfrucht ohne Ernte", 30, 30, 0, 16),
    CatchCrop("Zwischenfrucht mit Ernte", 30, 30, 0.75, 16),
)


# --- Düngemittel (sheet "Düngemittel") --------------------------------------------


@dataclass(frozen=True)
class Fertiliser:
    """Content in kg per dt (= %); N effect in % (100 = mineral)."""

    name: str
    n: float
    n_effect_pct: float
    p2o5: float
    k2o: float
    # Festmist or compost: its own closed period in winter.
    solid: bool = False


FERTILISERS = (
    Fertiliser("Kalksalpeter", 15.5, 100, 0, 0),
    Fertiliser("KAS", 27, 100, 0, 0),
    Fertiliser("Amm.nitrat m. Schwefel 24", 24, 100, 0, 0),
    Fertiliser("Stickstoffmagnesia", 24, 100, 0, 0),
    Fertiliser("ASS", 26, 100, 0, 0),
    Fertiliser("Ammoniumsulfat AS", 21, 100, 0, 0),
    Fertiliser("AS-Harnstoff 33", 33, 100, 0, 0),
    Fertiliser("AS-Harnstoff 38", 38, 100, 0, 0),
    Fertiliser("Harnstoff (Urea)", 46, 100, 0, 0),
    Fertiliser("AHL 28", 28, 100, 0, 0),
    Fertiliser("AHL 30", 30, 100, 0, 0),
    Fertiliser("Ammonsulfatlösung ASL", 8, 100, 0, 0),
    Fertiliser("N-Düngerlösung", 15, 100, 0, 0),
    Fertiliser("Kalkstickstoff", 19.8, 100, 0, 0),
    Fertiliser("NP 20/20", 20, 100, 20, 0),
    Fertiliser("NP-Lösung 10/34", 10, 100, 34, 0),
    Fertiliser("DAP", 18, 100, 46, 0),
    Fertiliser("NPK 15+15+15", 15, 100, 15, 15),
    Fertiliser("NPK 13+13+21", 13, 100, 13, 21),
    Fertiliser("NPK 20+8+8", 20, 100, 8, 8),
    Fertiliser("Superphosphat", 0, 100, 18, 0),
    Fertiliser("Triplephosphat", 0, 100, 46, 0),
    Fertiliser("Rindergülle 7,5% TM", 0.36, 60, 0.15, 0.47),
    Fertiliser("Schweinegülle 5% TM", 0.47, 70, 0.17, 0.31),
    Fertiliser("Rinder-Festmist 25% TM", 0.61, 25, 0.33, 1, solid=True),
    Fertiliser("Rinder-Jauche 2% TM", 0.26, 90, 0.02, 0.79),
    Fertiliser("Schweine-Festmist 25% TM", 0.76, 30, 0.66, 0.65, solid=True),
    Fertiliser("Pferde-Festmist 30% TM", 0.45, 25, 0.3, 0.72, solid=True),
    Fertiliser("Schaf-, Ziegenmist 30% TM", 0.83, 25, 0.43, 1.34, solid=True),
    Fertiliser("Geflügelmist 50% TM", 2, 30, 1.62, 1.8, solid=True),
    Fertiliser("Hühnertrockenkot 40% TM", 2, 60, 1.65, 1.4),
    Fertiliser("Hühnertrockenkot 55% TM", 2.6, 60, 2.1, 1.8),
    Fertiliser("Hühnertrockenkot 70% TM", 3, 60, 2.5, 2.2),
    Fertiliser("Haarmehlpellets 94% TM", 12.8, 70, 1.1, 0.31),
    Fertiliser("Hornspäne 88% TM", 13, 70, 0.77, 0.3),
    Fertiliser("Fleischknochenmehl 92% TM", 9.2, 70, 7.5, 0.7),
    Fertiliser("Kartoffelschlempe 5% TM", 0.25, 30, 0.07, 0.48),
    Fertiliser("Ackerbohnenschrot 88% TM", 4.2, 40, 1.4, 1.5),
    Fertiliser("Rapsextraktionsschrot", 5.43, 40, 2.45, 1.37),
    Fertiliser("Vinasse 66% TM", 3.8, 70, 0.21, 5.8),
    Fertiliser("Bioabfall-Kompost 61% TM", 0.91, 5, 0.48, 0.79, solid=True),
    Fertiliser("Grüngut-Kompost 59% TM", 0.68, 3, 0.3, 0.51, solid=True),
    Fertiliser("Champignonerde 33% TM", 0.86, 10, 0.4, 0.6, solid=True),
    Fertiliser("Trester frisch 40% TM, 1 m³ = 5 dt", 0.74, 10, 0.23, 0.78, solid=True),
    Fertiliser("Trester kompostiert 40% TM", 1.2, 10, 0.5, 1.7, solid=True),
    Fertiliser("Mosttrub flüssig (1 hl = 1 dt)", 0.5, 80, 0.03, 0.3),
    Fertiliser("Weinhefe flüssig 20% TM (1 hl = 1 dt)", 0.8, 80, 0.3, 1.2),
    Fertiliser("Weinhefe filtriert 40% TM (1 hl = 0,7 dt)", 1.6, 80, 0.6, 2.4),
)


def options(table: tuple[Option, ...]) -> list[dict[str, object]]:
    return [{"label": o.label, "value": o.value} for o in table]


def find(table: tuple[Option, ...], label: str | None) -> Option | None:
    return next((o for o in table if o.label == label), None)
