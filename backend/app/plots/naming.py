"""Plot names after the Gewanne instead of the unit name (ADR-052).

The label is worked out once on the server and synced with the plot, so the app,
the web client, reports and exports all show the same name. Each person picks in
their profile whether they see the unit name (`name`) or this label.
"""

import re
from collections import Counter, defaultdict
from collections.abc import Iterable
from dataclasses import dataclass

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.auth import PlotNaming, User
from app.models.plots import Plot, Variety

# Words in front of the actual name of a Gewanne ("Beim Bierkeller", "Südlich vom …").
_LEADING = frozenset(
    {
        "am",
        "an",
        "auf",
        "aufm",
        "aufs",
        "außer",
        "bei",
        "beim",
        "das",
        "dem",
        "den",
        "der",
        "die",
        "hinter",
        "im",
        "in",
        "nördlich",
        "ober",
        "oberhalb",
        "östlich",
        "südlich",
        "über",
        "unter",
        "unterhalb",
        "vom",
        "von",
        "vor",
        "vorm",
        "westlich",
        "zum",
        "zur",
    }
)
_ABBREVIATED_DIRECTION = re.compile(r"(?i)(?<!\w)(nördl|südl|östl|westl)\.\s*")
_NUMBERED_GEWANNE = re.compile(r"(?<!\w)([IVX]+)\.\s*Gewanne(?!\w)")
_GEWANNE = re.compile(r"(?i)(?<!\w)gewanne(?!\w)")

# "Weißer Riesling" → "Riesling", "Weißer Burgunder" → "Weißburgunder".
_COLOUR_WORDS = {
    "weißer": "Weiß",
    "weisser": "Weiß",
    "blauer": "Blau",
    "grauer": "Grau",
    "roter": "Rot",
    "grüner": "Grün",
    "gelber": "Gelb",
}


def short_field_name(field_name: str) -> str:
    """The Gewanne without filler words: "Südlich vom Münsterlinger Weg III.Gewanne"
    becomes "Münsterlinger Weg III"."""
    text = _ABBREVIATED_DIRECTION.sub(" ", field_name)
    text = _NUMBERED_GEWANNE.sub(r"\1", text)
    text = _GEWANNE.sub(" ", text)
    words = text.split()
    while len(words) > 1 and words[0].lower() in _LEADING:
        words.pop(0)
    if not words:
        return " ".join(field_name.split())
    first = words[0]
    words[0] = first[:1].upper() + first[1:]
    return " ".join(words)


def short_variety(name: str) -> str:
    words = name.split()
    if len(words) >= 2 and words[0].lower() in _COLOUR_WORDS:
        rest = " ".join(words[1:])
        if rest.lower() == "burgunder":
            return f"{_COLOUR_WORDS[words[0].lower()]}burgunder"
        return rest
    return name


@dataclass(frozen=True)
class LabelInput:
    key: object
    field_name: str | None
    variety: str | None
    row_count: int | None
    planting_year: int | None
    name: str


def field_labels(items: Iterable[LabelInput]) -> dict[object, str | None]:
    """Gewanne first; for equal names the variety, then the rows, then a number."""
    items = list(items)
    out: dict[object, str | None] = {i.key: None for i in items}
    by_base: dict[str, list[LabelInput]] = defaultdict(list)
    for item in items:
        if item.field_name and item.field_name.strip():
            by_base[short_field_name(item.field_name)].append(item)
    labels: dict[object, str] = {}
    for base, group in by_base.items():
        if len(group) == 1:
            labels[group[0].key] = base
            continue
        by_variety: dict[str, list[LabelInput]] = defaultdict(list)
        for item in group:
            by_variety[short_variety(item.variety) if item.variety else ""].append(item)
        for variety, same in by_variety.items():
            label = f"{base} {variety}".strip()
            for item in same:
                labels[item.key] = (
                    f"{label} {item.row_count}Z" if len(same) > 1 and item.row_count else label
                )
    counts = Counter(labels.values())
    numbered: dict[str, list[LabelInput]] = defaultdict(list)
    for item in items:
        if item.key in labels and counts[labels[item.key]] > 1:
            numbered[labels[item.key]].append(item)
    for twin, same in numbered.items():
        same.sort(key=lambda i: (i.planting_year or 9999, i.name.lower(), str(i.key)))
        for n, item in enumerate(same, start=1):
            labels[item.key] = f"{twin} ({n})"
    out.update(labels)
    return out


async def refresh_field_labels(session: AsyncSession) -> None:
    """Bring the labels of all current plots up to date; call before commit after
    any change to plots or varieties. Closed periods keep their last label."""
    plots = list(await session.scalars(select(Plot).where(Plot.active, Plot.valid_to.is_(None))))
    varieties = {v.id: v.name for v in await session.scalars(select(Variety))}
    labels = field_labels(
        LabelInput(
            key=p.id,
            field_name=p.field_name,
            variety=varieties.get(p.variety_id) if p.variety_id else None,
            row_count=p.row_count,
            planting_year=p.planting_year,
            name=p.name,
        )
        for p in plots
    )
    for plot in plots:
        if plot.field_label != labels[plot.id]:
            plot.field_label = labels[plot.id]


def plot_label(plot: Plot, user: User) -> str:
    """The name this person wants to see for the plot."""
    if user.plot_naming == PlotNaming.field and plot.field_label:
        return plot.field_label
    return plot.name
