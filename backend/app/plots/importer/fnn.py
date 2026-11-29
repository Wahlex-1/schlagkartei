"""Flächen- und Nutzungsnachweis (FNN) of the joint application, Rhineland-Palatinate.

Each plot ("Schlag") starts with a line `<Nr> <code previous year> <code> <crop> <area>`,
followed by its parcels: `<Flurstückskennzeichen> <Lage> <FS-Größe> <beantragte Fläche>
<KTA-Fläche> … <NB> <FLIK> <Besitz> …`. Long names of the Lage wrap into the lines
just above and below the parcel line. Areas are in hectares with four decimals.
"""

import re
from dataclasses import dataclass, field
from decimal import Decimal

from app.plots.importer.pdf import Line, Page

# 0107-5383-000-00827/000: country and district, Flur, numerator, denominator.
_KEY = re.compile(r"^\d{4}-(\d{4})-(\d{3})-(\d{5})/(\d{3})$")
_HA = re.compile(r"^\d+\.\d{4}$")
_CODE = re.compile(r"^\d{3}$")
_FLIK = re.compile(r"^DE[A-Z]{2}LI\d+$")
_TITLE = re.compile(r"Flächen- und Nutzungsnachweis (\d{4})")
# Lage fragments of a wrapped name sit within this many points above or below.
_WRAP = 8.0


@dataclass
class FnnParcel:
    district_number: str
    flur: int
    numerator: int
    denominator: int
    site: str
    parcel_m2: Decimal
    claimed_m2: Decimal
    flik: str | None
    owned: bool | None

    @property
    def label(self) -> str:
        return f"{self.numerator}/{self.denominator}" if self.denominator else str(self.numerator)


@dataclass
class FnnPlot:
    number: int
    crop_code_prev: str
    crop_code: str
    crop_name: str
    area_m2: Decimal
    parcels: list[FnnParcel] = field(default_factory=list)


@dataclass
class FnnResult:
    year: int | None
    plots: list[FnnPlot]


def is_fnn(pages: list[Page]) -> bool:
    return (
        any("Flächen- und Nutzungsnachweis" in line.text for line in pages[0][:8])
        if pages
        else False
    )


def _m2(hectares: str) -> Decimal:
    return (Decimal(hectares) * 10000).quantize(Decimal(1))


def _plot_head(line: Line) -> FnnPlot | None:
    w = [x.text for x in line.words]
    if len(w) < 5 or not w[0].isdigit() or not _CODE.match(w[1]) or not _CODE.match(w[2]):
        return None
    for i in range(3, len(w)):
        if _HA.match(w[i]):
            name = " ".join(w[3:i])
            return FnnPlot(int(w[0]), w[1], w[2], name, _m2(w[i])) if name else None
    return None


def _columns(page: Page) -> tuple[float, float] | None:
    """x of the columns Lage and FS-Größe from the parcel header of the page."""
    for line in page:
        texts = {w.text: w.x for w in line.words}
        if "Flurstücknummer" in texts and "Lage" in texts and "FS-Größe" in texts:
            return texts["Lage"], texts["FS-Größe"]
    return None


def parse_fnn(pages: list[Page]) -> FnnResult:
    year = None
    for line in pages[0][:8] if pages else []:
        if m := _TITLE.search(line.text):
            year = int(m.group(1))
    plots: list[FnnPlot] = []
    current: FnnPlot | None = None
    for page in pages:
        cols = _columns(page)
        keyed = [i for i, line in enumerate(page) if any(_KEY.match(w.text) for w in line.words)]
        # A wrapped Lage belongs to the nearest parcel line.
        fragments: dict[int, list[Line]] = {i: [] for i in keyed}
        if cols is not None and keyed:
            for line in page:
                if line in (page[i] for i in keyed) or _plot_head(line) is not None:
                    continue
                if not line.between(cols[0] - 3, cols[1]) or len(line.words) != len(
                    line.between(cols[0] - 3, cols[1])
                ):
                    continue
                nearest = min(keyed, key=lambda i: abs(page[i].y - line.y))
                if abs(page[nearest].y - line.y) <= _WRAP:
                    fragments[nearest].append(line)
        for i, line in enumerate(page):
            head = _plot_head(line)
            if head is not None:
                current = head
                plots.append(current)
                continue
            if i not in fragments or current is None or cols is None:
                continue
            key = next(m for w in line.words if (m := _KEY.match(w.text)))
            numbers = [w.text for w in line.words if _HA.match(w.text)]
            if len(numbers) < 2:
                continue
            site_words = [
                w
                for other in [line, *fragments[i]]
                for w in other.between(cols[0] - 3, cols[1])
                if not _HA.match(w.text)
            ]
            site_words.sort(key=lambda w: (w.y, w.x))
            texts = [w.text for w in line.words]
            flik_at = next((j for j, t in enumerate(texts) if _FLIK.match(t)), None)
            holding = texts[flik_at + 1] if flik_at is not None and flik_at + 1 < len(texts) else ""
            current.parcels.append(
                FnnParcel(
                    district_number=key.group(1),
                    flur=int(key.group(2)),
                    numerator=int(key.group(3)),
                    denominator=int(key.group(4)),
                    site=" ".join(w.text for w in site_words),
                    parcel_m2=_m2(numbers[0]),
                    claimed_m2=_m2(numbers[1]),
                    flik=texts[flik_at] if flik_at is not None else None,
                    owned=True
                    if holding == "Eigentum"
                    else (False if holding.startswith("Pacht") else None),
                )
            )
    return FnnResult(year, plots)
