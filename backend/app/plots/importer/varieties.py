"""Variety names of the Weinbaukartei matched to the farm's varieties.

The Weinbaukartei uses the official names ("Weißer Riesling", "Ruländer"); a farm may
have entered the common ones ("Riesling", "Grauburgunder"). Names of one group are the
same variety. A variety not yet known is created with its official name; its colour
comes from the list of red varieties below and is shown for checking.
"""

import re

_SYNONYMS = [
    ["Weißer Riesling", "Riesling"],
    ["Blauer Spätburgunder", "Spätburgunder", "Pinot Noir"],
    ["Ruländer", "Grauer Burgunder", "Grauburgunder", "Pinot Gris", "Pinot Grigio"],
    ["Weißer Burgunder", "Weißburgunder", "Pinot Blanc"],
    ["Grüner Silvaner", "Silvaner", "Sylvaner"],
    ["Blauer Portugieser", "Portugieser"],
    ["Müller-Thurgau", "Rivaner"],
    ["Gewürztraminer", "Roter Traminer", "Traminer"],
    ["Schwarzriesling", "Müllerrebe", "Pinot Meunier"],
    ["Blauer Frühburgunder", "Frühburgunder"],
    ["Blauer Lemberger", "Lemberger", "Blaufränkisch"],
    ["Blauer Trollinger", "Trollinger"],
    ["Blauer Zweigelt", "Zweigelt"],
    ["Weißer Gutedel", "Gutedel", "Chasselas"],
    ["Grüner Veltliner", "Veltliner"],
    ["Gelber Muskateller", "Muskateller"],
    ["St. Laurent", "Sankt Laurent", "Saint Laurent"],
]

_RED = {
    "acolon", "blauer frühburgunder", "blauer lemberger", "blauer portugieser",
    "blauer spätburgunder", "blauer trollinger", "blauer zweigelt", "cabernet carbon",
    "cabernet carol", "cabernet cortis", "cabernet cubin", "cabernet dorio",
    "cabernet dorsa", "cabernet franc", "cabernet mitos", "cabernet sauvignon", "cabertin",
    "dakapo", "domina", "dornfelder", "dunkelfelder", "heroldrebe", "merlot", "monarch",
    "pinotin", "prior", "regent", "rondo", "schwarzriesling", "st. laurent", "syrah",
    "tempranillo", "accent", "deckrot", "färbertraube", "helfensteiner", "sangiovese",
    "nebbiolo", "zinfandel", "piroso", "satin noir",
}  # fmt: skip

_WHITE = {
    "auxerrois", "bacchus", "cabernet blanc", "chardonnay", "ehrenfelser", "elbling",
    "faberrebe", "gelber orleans", "huxelrebe", "johanniter", "kerner", "morio-muskat",
    "muscaris", "optima", "ortega", "perle", "regner", "sauvignac", "sauvignon blanc",
    "sauvignon gris", "scheurebe", "siegerrebe", "solaris", "souvignier gris", "viognier",
    "würzer", "albalonga", "bronner", "helios", "merzling", "phoenix", "silvaner",
}  # fmt: skip

_SPACES = re.compile(r"\s+")


def normalise(name: str) -> str:
    return _SPACES.sub(" ", name.strip()).casefold()


_GROUP = {normalise(n): i for i, group in enumerate(_SYNONYMS) for n in group}


def canonical(name: str) -> str:
    """One key for all names of a variety."""
    n = normalise(name)
    return f"#{_GROUP[n]}" if n in _GROUP else n


def same_variety(a: str, b: str) -> bool:
    na, nb = normalise(a), normalise(b)
    return na == nb or (na in _GROUP and _GROUP.get(nb) == _GROUP[na])


def match(name: str, known: list[str]) -> str | None:
    """The farm's name for [name], if it has the variety already."""
    return next((k for k in known if same_variety(name, k)), None)


def is_red(name: str) -> bool | None:
    """Colour by the list; None when the variety is not on it."""
    n = normalise(name)
    if n in _RED or any(same_variety(name, red) for red in _RED):
        return True
    if n in _GROUP or n in _WHITE:
        return False  # all other synonym groups are white varieties
    return None


def catalogue() -> list[tuple[str, bool, list[str]]]:
    """All varieties known here as (name, red, other names), sorted by name; the
    first name of a synonym group is the official one."""
    entries = [(group[0], bool(is_red(group[0])), group[1:]) for group in _SYNONYMS]
    for name in sorted(_RED | _WHITE):
        if name not in _GROUP:
            entries.append((name.title(), name in _RED, []))  # "gelber orleans"
    return sorted(entries, key=lambda e: normalise(e[0]))
