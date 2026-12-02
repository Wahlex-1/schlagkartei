"""All districts (Gemarkungen) of RLP for searching by name (ADR-071).

`gemarkungen_rlp.csv` lists number, name, municipality and county of every district,
taken once from the ALKIS WFS of LVermGeo RLP with `tools/gemarkungen_rlp.py`
(© GeoBasis-DE / LVermGeoRP, dl-de/by-2.0). New districts are rare; the list is
refreshed with that script when one is missing.
"""

import csv
import unicodedata
from dataclasses import dataclass
from functools import cache
from pathlib import Path

_FILE = Path(__file__).with_name("gemarkungen_rlp.csv")
_SPELLINGS = str.maketrans({"ä": "ae", "ö": "oe", "ü": "ue"})


@dataclass(frozen=True)
class DistrictEntry:
    number: str
    name: str
    municipality: str
    county: str


def _fold(text: str, umlauts: bool = True) -> str:
    """Lower case, umlauts as ae/oe/ue (or plain vowels), accents and hyphens dropped."""
    text = text.casefold()
    if umlauts:
        text = text.translate(_SPELLINGS)
    text = unicodedata.normalize("NFKD", text.replace("ß", "ss"))
    text = "".join(c for c in text if not unicodedata.combining(c))
    return " ".join(text.replace("-", " ").split())


def _forms(text: str) -> tuple[str, str]:
    """ "Mühlhofen" as "muehlhofen" and "muhlhofen", so both spellings find it."""
    return _fold(text), _fold(text, umlauts=False)


@cache
def _entries() -> list[tuple[DistrictEntry, tuple[str, str], tuple[str, str]]]:
    with _FILE.open(encoding="utf-8", newline="") as f:
        rows = [
            DistrictEntry(r["nummer"], r["gemarkung"], r["gemeinde"], r["kreis"])
            for r in csv.DictReader(f)
        ]
    return [(e, _forms(e.name), _forms(e.municipality)) for e in rows]


def search(query: str, limit: int = 20) -> list[DistrictEntry]:
    """Districts whose name or municipality contains the query, best matches first.

    A four-digit number finds that district. Name prefixes rank before name matches
    anywhere, which rank before matches of the municipality only.
    """
    q = _forms(query)
    if not q[0]:
        return []
    if q[0].isdigit():
        return [e for e, _, _ in _entries() if e.number == q[0].zfill(4)]

    def contains(text: tuple[str, str]) -> bool:
        return q[0] in text[0] or q[1] in text[1]

    ranked: list[tuple[int, str, DistrictEntry]] = []
    for entry, name, municipality in _entries():
        if name[0].startswith(q[0]) or name[1].startswith(q[1]):
            rank = 0
        elif contains(name):
            rank = 1
        elif contains(municipality):
            rank = 2
        else:
            continue
        ranked.append((rank, name[0], entry))
    ranked.sort(key=lambda r: (r[0], r[1]))
    return [entry for _, _, entry in ranked[:limit]]
