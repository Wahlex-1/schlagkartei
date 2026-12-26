"""A tiny BVL data set in the shape of the PSM API tables (ADR-024).

Crop codes are made up (ZZ...), so plots and crops of other tests cannot match them.
"""

import copy
from typing import Any

VINE = "000001-00"  # vine and apple uses
ADJUVANT = "024716-00"
CEREAL = "000002-00"  # wheat via crop group, excluding oats
APPLE = "000003-00"  # apple only
EXPIRED = "000009-00"

WINTER_WHEAT = "ZZWHW"
WHEAT = "ZZWHX"
CEREALS = "ZZCER"
OATS = "ZZOAT"


def _use(kennr: str, nr: str, **extra: Any) -> dict[str, Any]:
    return {
        "awg_id": f"{kennr}/00-{nr}",
        "kennr": kennr,
        "antragnr": "00",
        "awgnr": nr,
        "anwendungen_anz_je_befall": 1,
        "anwendungen_max_je_vegetation": 3,
        "anwendungsbereich": "FX",
        "anwendungstechnik": "SXX",
        "aw_abstand_von": 10,
        "aw_abstand_bis": 14,
        "aw_abstand_einheit": "T",
        "einsatzgebiet": "W",
        "stadium_kultur_von": "13",
        "stadium_kultur_bis": "81",
        "anwenderkategorie": "Beruflich",
        "mittelaufwand": None,
        "aufwand_pro_jahr_einheit": None,
        **extra,
    }


def _crop(awg_id: str, code: str, excluded: bool = False) -> dict[str, Any]:
    return {"awg_id": awg_id, "kultur": code, "ausgenommen": "J" if excluded else "N"}


def _dose(awg_id: str, condition: str, amount: float, sort: int) -> dict[str, Any]:
    return {
        "awg_id": awg_id,
        "aufwandbedingung": condition,
        "sortier_nr": sort,
        "m_aufwand": amount,
        "m_aufwand_einheit": "LH",
        "w_aufwand_von": 400,
        "w_aufwand_bis": 1600,
        "w_aufwand_einheit": "LH",
    }


def _code(code_list: int, code: str, text: str) -> dict[str, Any]:
    return {"kodeliste": code_list, "kode": code, "sprache": "DE", "kodetext": text}


def tables(
    *, as_of: str = "2026-10-01T08:40:57Z", vine_until: str = "2027-12-30T23:00:00Z"
) -> dict[str, list[dict[str, Any]]]:
    vine_1, vine_2 = f"{VINE}/00-001", f"{VINE}/00-002"
    cereal_1 = f"{CEREAL}/00-001"
    apple_1 = f"{APPLE}/00-001"
    data: dict[str, list[dict[str, Any]]] = {
        "stand": [{"datum": as_of}],
        "mittel": [
            {
                "kennr": VINE,
                "mittelname": "Rebschutz Test",
                "formulierung_art": "SC",
                "zul_erstmalig_am": "2020-02-29T23:00:00Z",
                "zul_ende": vine_until,
                "mittel_mit_geringem_risiko": None,
            },
            {
                "kennr": CEREAL,
                "mittelname": "Getreide Test",
                "formulierung_art": "WG",
                "zul_erstmalig_am": "2021-01-01T00:00:00Z",
                "zul_ende": "2028-06-30T22:00:00Z",
                "mittel_mit_geringem_risiko": "J",
            },
            {
                "kennr": APPLE,
                "mittelname": "Apfel Test",
                "formulierung_art": "SC",
                "zul_erstmalig_am": None,
                "zul_ende": "2029-12-30T23:00:00Z",
                "mittel_mit_geringem_risiko": None,
            },
        ],
        "mittel_abgelaufen": [
            {
                "kennr": EXPIRED,
                "mittelname": "Alt Test",
                "formulierung_art": "EC",
                "zul_erstmalig_am": "2010-01-01T00:00:00Z",
                "zul_ende": "2025-12-30T23:00:00Z",
                "status": "Zeitablauf",
                "aufbrauchfrist": "2027-06-29T22:00:00Z",
            }
        ],
        "antrag": [
            {"kennr": VINE, "antragnr": "00", "antragsteller": "OLD", "antragsteller_nr": 1},
            {"kennr": VINE, "antragnr": "01", "antragsteller": "TST", "antragsteller_nr": 2},
        ],
        "adresse": [
            {"adresse_nr": 1, "firmenname": "Alte Firma GmbH"},
            {"adresse_nr": 2, "firmenname": "Test Agrar GmbH"},
        ],
        "wirkstoff": [{"wirknr": "0001", "wirkstoffname": "Testazol"}],
        "wirkstoff_gehalt": [
            {
                "kennr": VINE,
                "wirknr": "0001",
                "gehalt_rein": 0,
                "gehalt_rein_grundstruktur": 250,
                "gehalt_einheit": "GL",
            }
        ],
        "awg": [
            _use(VINE, "001"),
            _use(VINE, "002", einsatzgebiet="O"),
            _use(
                CEREAL, "001", einsatzgebiet="A", stadium_kultur_von="21", stadium_kultur_bis="39"
            ),
            _use(APPLE, "001", einsatzgebiet="O"),
        ],
        "awg_kultur": [
            _crop(vine_1, "VITVI"),
            _crop(vine_2, "MABSD"),
            _crop(cereal_1, CEREALS),
            _crop(cereal_1, OATS, excluded=True),
            _crop(apple_1, "MABSD"),
        ],
        "awg_schadorg": [
            {"awg_id": vine_1, "schadorg": "PLASVI", "ausgenommen": "N", "sortier_nr": 1},
        ],
        "awg_aufwand": [
            _dose(vine_1, "ES61", 0.4, 2),
            _dose(vine_1, "BAW", 0.2, 1),
            _dose(cereal_1, " ", 1.0, 1) | {"m_aufwand_einheit": "KH"},
        ],
        "awg_wartezeit": [
            {
                "awg_id": vine_1,
                "kultur": "VITVI",
                "gesetzt_wartezeit": 35,
                "gesetzt_wartezeit_bem": None,
                "sortier_nr": 1,
            }
        ],
        "awg_verwendungszweck": [
            {"awg_id": vine_1, "verwendungszweck": "NPAWK"},
        ],
        "auflagen": [
            {
                "auflage": "NW605",
                "ebene": VINE,
                "abstand": None,
                "redu_abstand": None,
                "anwendbest": "N",
            },
            {
                "auflage": "NW606",
                "ebene": vine_1,
                "abstand": 5,
                "redu_abstand": "50%  5,75%  5",
                "anwendbest": "J",
            },
        ],
        "kode": [
            _code(4, "FX", "Freiland"),
            _code(11, "W", "Weinbau"),
            _code(11, "A", "Ackerbau"),
            _code(11, "O", "Obstbau"),
            _code(22, "SC", "Suspensionskonzentrat"),
            _code(25, "LH", "l/ha"),
            _code(25, "KH", "kg/ha"),
            _code(25, "GL", "g/l"),
            _code(27, "SXX", "spritzen"),
            _code(28, "ES61", "ES 61:"),
            _code(28, "BAW", "Basisaufwand:"),
            _code(29, "T", "Tage"),
            _code(31, "NPAWK", "Nutzung als Tafel- und Keltertraube"),
            # The same code in another list.
            _code(4, "NPAWK", "falsche Liste"),
            _code(74, "NW605", "Abstand zu Oberflächengewässern einhalten."),
            _code(74, "NW606", "Mindestabstand 5 m."),
            _code(947, "PLASVI", "Rebenperonospora"),
            _code(948, "VITVI", "Weinrebe"),
            _code(948, "MABSD", "Apfel"),
            _code(948, WINTER_WHEAT, "Winterweichweizen"),
            _code(948, WHEAT, "Weichweizen"),
            _code(948, CEREALS, "Getreide"),
            _code(948, OATS, "Hafer"),
            {"kodeliste": 948, "kode": "VITVI", "sprache": "GB", "kodetext": "grapevine"},
        ],
        "kultur_gruppe": [
            {"kultur": WINTER_WHEAT, "kultur_gruppe": WHEAT},
            {"kultur": WHEAT, "kultur_gruppe": CEREALS},
            {"kultur": OATS, "kultur_gruppe": CEREALS},
        ],
        "zusatzstoff": [
            {
                "kennr": ADJUVANT,
                "mittelname": "MERO",
                "antragsteller": "BAY",
                "antragsteller_nr": 99,
                "genehmigung_am": "2021-10-03T22:00:00Z",
                "genehmigungsende": "2031-10-02T22:00:00Z",
            },
            {
                "kennr": "008282-00",
                "mittelname": "DustDown",
                "antragsteller": "ING",
                "antragsteller_nr": 98,
                "genehmigung_am": "2015-08-26T22:00:00Z",
                "genehmigungsende": "2025-08-25T22:00:00Z",
            },
        ],
    }
    return data


class FakeFetcher:
    """Serves `tables()` and counts the requests per table."""

    def __init__(self, data: dict[str, list[dict[str, Any]]] | None = None) -> None:
        self.data = data or tables()
        self.calls: list[str] = []

    async def fetch(self, table: str) -> list[dict[str, Any]]:
        self.calls.append(table)
        return copy.deepcopy(self.data[table])
