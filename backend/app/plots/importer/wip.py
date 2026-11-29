"""Rebflächenverzeichnis of the EU-Weinbaukartei (WIP), Rhineland-Palatinate.

Each parcel starts with `■ <Gemarkung> (<Nr.>) <Flur>-<Zähler>/<Nenner> <Lage> <Größe> m²
<WBK-Summe> m²`, followed by one line per vine area on it: `<Rebsorte> <Unterlage>
R:<Rodung> P:<MM/JJJJ> <m²> m² [EZG/GEN] [VM] <Q-Typ> [*]`. The columns are taken from
the two header lines of each page. The extract of changed areas has the same layout;
its pages with reported clearings and plantings are skipped.
"""

import re
from dataclasses import dataclass, field
from itertools import pairwise

from app.plots.importer.pdf import Line, Page, Word

_DISTRICT = re.compile(r"^\((\d{4})\)$")
_PARCEL = re.compile(r"^(\d+)-(\d+)/(\d+)$")
_INT = re.compile(r"^\d+$")
_PLANTED = re.compile(r"^(\d{2})/(\d{4})$")
_AREA_PAGES = ("Rebflächenverzeichnis", "Auszug der geänderten Rebflächen")


@dataclass
class WipVine:
    variety: str
    rootstock: str
    planting_year: int | None
    area_m2: int
    cleared: str | None
    quality: str | None
    changed: bool


@dataclass
class WipParcel:
    district_number: str
    district: str
    flur: int
    numerator: int
    denominator: int
    site: str
    parcel_m2: int
    vineyard_m2: int
    vines: list[WipVine] = field(default_factory=list)

    @property
    def label(self) -> str:
        return f"{self.numerator}/{self.denominator}" if self.denominator else str(self.numerator)


@dataclass
class WipResult:
    year: int | None
    parcels: list[WipParcel]


@dataclass
class _Columns:
    parcel: float
    site: float
    size: float
    rootstock: float
    cleared: float
    planted: float
    area: float
    quality: float
    changed: float


def is_wip(pages: list[Page]) -> bool:
    return any(
        "EU-Weinbaukartei" in line.text and any(t in line.text for t in _AREA_PAGES)
        for page in pages
        for line in page[:3]
    )


def _columns(page: Page) -> _Columns | None:
    first = second = None
    for line in page[:20]:
        names = {w.text: w.x for w in line.words}
        if "Gemarkung" in names and "Flurstück" in names and "Lage" in names:
            first = names
        elif "Rebsorte" in names and "Unterlage" in names and "Pflanzdatum" in names:
            second = names
    if first is None or second is None:
        return None
    return _Columns(
        parcel=first["Flurstück"],
        site=first["Lage"],
        size=first.get("Größe", second.get("m²", 0)) - 20,
        rootstock=second["Unterlage"],
        cleared=second["Rodungsdatum"],
        planted=second["Pflanzdatum"],
        area=second.get("m²", first.get("Größe", 0)) - 30,
        quality=second.get("Q-Typ", 1e9),
        changed=second.get("*", 1e9),
    )


def _ints_before_m2(words: tuple[Word, ...]) -> list[int]:
    return [
        int(w.text) for w, after in pairwise(words) if _INT.match(w.text) and after.text == "m²"
    ]


def _parcel(line: Line, cols: _Columns) -> WipParcel | None:
    words = [w for w in line.words if w.text != "■"]
    at = next((i for i, w in enumerate(words) if _DISTRICT.match(w.text)), None)
    if at is None or at + 1 >= len(words):
        return None
    number = _PARCEL.match(words[at + 1].text)
    district = _DISTRICT.match(words[at].text)
    sizes = _ints_before_m2(line.words)
    if number is None or district is None or not sizes:
        return None
    site = [w.text for w in line.between(cols.site - 3, cols.size) if not _INT.match(w.text)]
    return WipParcel(
        district_number=district.group(1),
        district=" ".join(w.text for w in words[:at]),
        flur=int(number.group(1)),
        numerator=int(number.group(2)),
        denominator=int(number.group(3)),
        site=" ".join(site),
        parcel_m2=sizes[0],
        vineyard_m2=sizes[-1],
    )


def _vine(line: Line, cols: _Columns) -> WipVine | None:
    texts = [w.text for w in line.words]
    if not any(t.startswith("R:") for t in texts) or "P:" not in texts:
        return None
    areas = _ints_before_m2(line.words)
    if not areas:
        return None
    variety = " ".join(w.text for w in line.words if w.x < cols.rootstock - 3)
    rootstock = " ".join(w.text for w in line.between(cols.rootstock - 3, cols.cleared - 3))
    cleared_words = [w.text for w in line.between(cols.cleared - 3, cols.planted - 3)]
    cleared = " ".join(cleared_words).removeprefix("R:").strip()
    planted_at = texts.index("P:")
    planted = _PLANTED.match(texts[planted_at + 1]) if planted_at + 1 < len(texts) else None
    quality = [w.text for w in line.between(cols.quality - 3, cols.changed - 3)]
    return WipVine(
        variety=variety,
        rootstock=rootstock,
        planting_year=int(planted.group(2)) if planted else None,
        area_m2=areas[0],
        cleared=None if cleared in ("", "-") else cleared,
        quality=quality[0] if quality else None,
        changed=any(w.text == "*" for w in line.words if w.x >= cols.changed - 3),
    )


def parse_wip(pages: list[Page]) -> WipResult:
    year = None
    parcels: list[WipParcel] = []
    for page in pages:
        if not page or not any(t in line.text for line in page[:3] for t in _AREA_PAGES):
            continue
        if year is None:
            year = next(
                (
                    int(w.text)
                    for line in page[:4]
                    for w in line.words
                    if re.fullmatch(r"20\d\d", w.text)
                ),
                None,
            )
        cols = _columns(page)
        if cols is None:
            continue
        current: WipParcel | None = None
        for line in page:
            parcel = _parcel(line, cols)
            if parcel is not None:
                last = parcels[-1] if parcels else None
                # A parcel running over a page break is listed again on the next page.
                if last is not None and (last.district_number, last.label) == (
                    parcel.district_number,
                    parcel.label,
                ):
                    current = last
                else:
                    current = parcel
                    parcels.append(current)
                continue
            vine = _vine(line, cols) if current is not None else None
            if vine is not None and current is not None:
                current.vines.append(vine)
    return WipResult(year, parcels)
