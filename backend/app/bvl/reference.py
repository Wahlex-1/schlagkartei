"""Turn the raw BVL tables into product documents and match uses to crops (ADR-024).

The BVL authorisation database (PSM-DB) is normalised into many tables with code
lists. Here each product becomes one document with its uses, codes resolved to the
German texts, so the farm's product list can carry a readable copy to the devices.

Shape of one use:
    {"id", "crops": [{"code", "name", "excluded"}], "pests": [...same...],
     "field", "area", "technique", "user_category", "bbch_from", "bbch_to",
     "applications_max", "applications_per_infestation",
     "interval_from", "interval_to", "interval_unit",
     "doses": [{"condition", "amount", "unit", "unit_code",
                "water_from", "water_to", "water_unit"}],
     "max_per_year": {"amount", "unit"} | None,
     "waiting_periods": [{"crop", "crop_name", "days", "note"}],
     "restrictions": [{"code", "distance_m", "reduced_distances", "condition"}]}
"""

from collections import defaultdict
from collections.abc import Iterable, Mapping
from dataclasses import dataclass
from datetime import UTC, date, datetime
from typing import Any
from zoneinfo import ZoneInfo

from app.models.products import ApprovalStatus, ProductUnit

BERLIN = ZoneInfo("Europe/Berlin")

# Tables read from the BVL API, see https://psm-api.bvl.bund.de/ords/psm/api-v1/
TABLES = (
    "mittel",
    "mittel_abgelaufen",
    "antrag",
    "adresse",
    "wirkstoff",
    "wirkstoff_gehalt",
    "awg",
    "awg_kultur",
    "awg_schadorg",
    "awg_aufwand",
    "awg_wartezeit",
    # Intended use of the crop a use is limited to, or excluded for (ADR-113)
    "awg_verwendungszweck",
    "auflagen",
    "kode",
    "kultur_gruppe",
    # Approved adjuvants (Zusatzstoffe), e.g. MERO (ADR-076)
    "zusatzstoff",
)

# Code lists (KODELISTE) used for the texts.
AREA = 4
FIELD = 11
FORMULATION = 22
UNIT = 25
TECHNIQUE = 27
DOSE_CONDITION = 28
INTERVAL_UNIT = 29
PURPOSE = 31
RESTRICTION = 74
WAITING_NOTE = 89
PEST = 947
CROP = 948

LIQUID_UNITS = frozenset({"LH", "LHL", "CH", "MH", "LA", "CA", "CQ", "M4"})
SOLID_UNITS = frozenset({"KH", "KHL", "GH", "GA", "GQ", "Y3"})
# Dispensers per ha, e.g. pheromones against the grape berry moth.
PIECE_UNITS = frozenset({"AD"})


@dataclass(frozen=True)
class Reference:
    products: list[dict[str, Any]]
    crops: list[dict[str, Any]]
    # Restriction code -> text (Auflagen and Anwendungsbestimmungen).
    restriction_texts: dict[str, str]


def berlin_date(value: str | None) -> date | None:
    """BVL dates are local midnight sent as UTC ("2027-12-30T23:00:00Z" is 31.12.2027)."""
    if not value:
        return None
    instant = datetime.fromisoformat(value.replace("Z", "+00:00"))
    if instant.tzinfo is None:
        instant = instant.replace(tzinfo=UTC)
    return instant.astimezone(BERLIN).date()


def _blank(value: Any) -> Any:
    return None if isinstance(value, str) and not value.strip() else value


def _grouped(rows: Iterable[dict[str, Any]], key: str) -> dict[str, list[dict[str, Any]]]:
    result: dict[str, list[dict[str, Any]]] = defaultdict(list)
    for row in rows:
        result[row[key]].append(row)
    for items in result.values():
        items.sort(key=lambda r: r.get("sortier_nr") or 0)
    return result


class _Codes:
    def __init__(self, rows: Iterable[dict[str, Any]]) -> None:
        self._texts: dict[tuple[int, str], str] = {
            (r["kodeliste"], r["kode"]): r["kodetext"] for r in rows if r["sprache"] == "DE"
        }

    def text(self, code_list: int, code: str | None) -> str | None:
        if code is None:
            return None
        return self._texts.get((code_list, code), code)

    def all(self, code_list: int) -> dict[str, str]:
        return {code: text for (cl, code), text in self._texts.items() if cl == code_list}


def unit_for(doses: Iterable[Mapping[str, Any]]) -> ProductUnit:
    """Stock unit suggested from the dose units; liquid unless doses say otherwise."""
    for dose in doses:
        if dose.get("unit_code") in SOLID_UNITS:
            return ProductUnit.kg
        if dose.get("unit_code") in LIQUID_UNITS:
            return ProductUnit.l
        if dose.get("unit_code") in PIECE_UNITS:
            return ProductUnit.pcs
    return ProductUnit.l


def build_reference(tables: Mapping[str, list[dict[str, Any]]]) -> Reference:
    codes = _Codes(tables["kode"])
    addresses = {a["adresse_nr"]: a for a in tables["adresse"]}
    applicants: dict[str, dict[str, Any]] = {}
    for row in sorted(tables["antrag"], key=lambda r: r["antragnr"]):
        applicants[row["kennr"]] = row  # the latest application wins
    substances = {w["wirknr"]: w["wirkstoffname"] for w in tables["wirkstoff"]}
    contents = _grouped(tables["wirkstoff_gehalt"], "kennr")
    crops_by_use = _grouped(tables["awg_kultur"], "awg_id")
    pests_by_use = _grouped(tables["awg_schadorg"], "awg_id")
    doses_by_use = _grouped(tables["awg_aufwand"], "awg_id")
    waiting_by_use = _grouped(tables["awg_wartezeit"], "awg_id")
    purposes_by_use = _grouped(tables["awg_verwendungszweck"], "awg_id")
    restrictions_by_level = _grouped(tables["auflagen"], "ebene")

    def restrictions(level: str) -> list[dict[str, Any]]:
        return [
            {
                "code": r["auflage"],
                "distance_m": r["abstand"],
                "reduced_distances": _blank(r["redu_abstand"]),
                "condition": r["anwendbest"] == "J",
            }
            for r in restrictions_by_level.get(level, [])
        ]

    def manufacturer(kennr: str) -> str | None:
        applicant = applicants.get(kennr)
        if applicant is None:
            return None
        address = addresses.get(applicant["antragsteller_nr"])
        name: str | None = (address or {}).get("firmenname") or applicant["antragsteller"]
        return name

    def use_doc(awg: dict[str, Any]) -> dict[str, Any]:
        use_id = awg["awg_id"]
        max_amount = awg["mittelaufwand"]
        return {
            "id": use_id,
            "crops": [
                {
                    "code": c["kultur"],
                    "name": codes.text(CROP, c["kultur"]),
                    "excluded": c["ausgenommen"] == "J",
                }
                for c in crops_by_use.get(use_id, [])
            ],
            "pests": [
                {
                    "code": p["schadorg"],
                    "name": codes.text(PEST, p["schadorg"]),
                    "excluded": p["ausgenommen"] == "J",
                }
                for p in pests_by_use.get(use_id, [])
            ],
            **(
                {
                    "purposes": [
                        {
                            "code": p["verwendungszweck"],
                            "name": codes.text(PURPOSE, p["verwendungszweck"]),
                        }
                        for p in purposes_by_use.get(use_id, [])
                    ]
                }
                # An empty table is a fault of the source, not "no restriction".
                if purposes_by_use
                else {}
            ),
            "field": codes.text(FIELD, awg["einsatzgebiet"]),
            "area": codes.text(AREA, awg["anwendungsbereich"]),
            "technique": codes.text(TECHNIQUE, awg["anwendungstechnik"]),
            "user_category": awg["anwenderkategorie"],
            "bbch_from": awg["stadium_kultur_von"],
            "bbch_to": awg["stadium_kultur_bis"],
            "applications_max": awg["anwendungen_max_je_vegetation"],
            "applications_per_infestation": awg["anwendungen_anz_je_befall"],
            "interval_from": awg["aw_abstand_von"],
            "interval_to": awg["aw_abstand_bis"],
            "interval_unit": codes.text(INTERVAL_UNIT, awg["aw_abstand_einheit"]),
            "doses": [
                {
                    "condition": codes.text(DOSE_CONDITION, _blank(d["aufwandbedingung"])),
                    "amount": d["m_aufwand"],
                    "unit": codes.text(UNIT, d["m_aufwand_einheit"]),
                    "unit_code": d["m_aufwand_einheit"],
                    "water_from": d["w_aufwand_von"],
                    "water_to": d["w_aufwand_bis"],
                    "water_unit": codes.text(UNIT, d["w_aufwand_einheit"]),
                }
                for d in doses_by_use.get(use_id, [])
            ],
            "max_per_year": None
            if max_amount is None
            else {"amount": max_amount, "unit": codes.text(UNIT, awg["aufwand_pro_jahr_einheit"])},
            "waiting_periods": [
                {
                    "crop": w["kultur"],
                    "crop_name": codes.text(CROP, w["kultur"]),
                    "days": w["gesetzt_wartezeit"],
                    "note": codes.text(WAITING_NOTE, w["gesetzt_wartezeit_bem"]),
                }
                for w in waiting_by_use.get(use_id, [])
            ],
            "restrictions": restrictions(use_id),
        }

    uses_by_product: dict[str, list[dict[str, Any]]] = defaultdict(list)
    for awg in sorted(tables["awg"], key=lambda a: a["awg_id"]):
        uses_by_product[awg["kennr"]].append(use_doc(awg))

    def substances_of(kennr: str) -> list[dict[str, Any]]:
        return [
            {
                "name": substances.get(g["wirknr"], g["wirknr"]),
                "content": g["gehalt_rein_grundstruktur"] or g["gehalt_rein"],
                "unit": codes.text(UNIT, g["gehalt_einheit"]),
            }
            for g in contents.get(kennr, [])
        ]

    products: list[dict[str, Any]] = []
    for m in tables["mittel"]:
        kennr = m["kennr"]
        products.append(
            {
                "registration_number": kennr,
                "name": m["mittelname"],
                "formulation": codes.text(FORMULATION, m["formulierung_art"]),
                "manufacturer": manufacturer(kennr),
                "status": ApprovalStatus.authorized,
                "status_note": None,
                "first_authorized": berlin_date(m["zul_erstmalig_am"]),
                "authorized_until": berlin_date(m["zul_ende"]),
                "use_by": None,
                "low_risk": m["mittel_mit_geringem_risiko"] == "J",
                "adjuvant": False,
                "active_substances": substances_of(kennr),
                "restrictions": restrictions(kennr),
                "uses": uses_by_product.get(kennr, []),
            }
        )
    current = {p["registration_number"] for p in products}
    for m in tables["mittel_abgelaufen"]:
        kennr = m["kennr"]
        if kennr in current:
            continue
        products.append(
            {
                "registration_number": kennr,
                "name": m["mittelname"],
                "formulation": codes.text(FORMULATION, m["formulierung_art"]),
                "manufacturer": manufacturer(kennr),
                "status": ApprovalStatus.expired,
                "status_note": _blank(m["status"]),
                "first_authorized": berlin_date(m["zul_erstmalig_am"]),
                "authorized_until": berlin_date(m["zul_ende"]),
                "use_by": berlin_date(m["aufbrauchfrist"]),
                "low_risk": False,
                "adjuvant": False,
                "active_substances": substances_of(kennr),
                "restrictions": [],
                "uses": [],
            }
        )
        current.add(kennr)
    today = datetime.now(BERLIN).date()
    for z in tables.get("zusatzstoff", []):
        kennr = z["kennr"]
        if kennr in current:
            continue
        until = berlin_date(z["genehmigungsende"])
        products.append(
            {
                "registration_number": kennr,
                "name": z["mittelname"],
                "formulation": None,
                "manufacturer": manufacturer(kennr) or z.get("antragsteller"),
                "status": ApprovalStatus.expired
                if until is not None and until < today
                else ApprovalStatus.authorized,
                "status_note": None,
                "first_authorized": berlin_date(z["genehmigung_am"]),
                "authorized_until": until,
                "use_by": None,
                "low_risk": False,
                "adjuvant": True,
                "active_substances": [],
                "restrictions": [],
                "uses": [],
            }
        )
        current.add(kennr)

    groups: dict[str, list[str]] = defaultdict(list)
    for g in tables["kultur_gruppe"]:
        groups[g["kultur"]].append(g["kultur_gruppe"])
    crops = [
        {"code": code, "name": name, "groups": sorted(groups.get(code, []))}
        for code, name in sorted(codes.all(CROP).items())
    ]
    return Reference(products, crops, codes.all(RESTRICTION))


def with_ancestors(crop: str, groups: Mapping[str, Iterable[str]]) -> set[str]:
    """The crop and every group it belongs to, transitively."""
    seen: set[str] = set()
    stack = [crop]
    while stack:
        code = stack.pop()
        if code in seen:
            continue
        seen.add(code)
        stack.extend(groups.get(code, ()))
    return seen


def matched_crops(
    use: Mapping[str, Any], farm_crops: Iterable[str], groups: Mapping[str, Iterable[str]]
) -> list[str]:
    """Farm crops a use is authorised for, e.g. TRZAW for a use on Weichweizen (TRZAX)."""
    included = {c["code"] for c in use["crops"] if not c["excluded"]}
    excluded = {c["code"] for c in use["crops"] if c["excluded"]}
    result = []
    for crop in sorted(set(farm_crops)):
        lineage = with_ancestors(crop, groups)
        if lineage & included and not lineage & excluded:
            result.append(crop)
    return result
