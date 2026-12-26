"""Intended use (Verwendungszweck) of an arable crop (ADR-113).

A plot's crop of a season may say what it is grown for. Where it says nothing, the
entered name may (Körnermais, Silomais). The keys are shared with the app
(`app/lib/plots/crop_purpose.dart`), which also decides what is offered per crop; the
server takes any key, so a newer app is not turned away.
"""

from typing import Protocol

PURPOSE_PATTERN = r"^[a-z][a-z_]{0,29}$"

LABELS = {
    "grain": "Körnernutzung",
    "silage": "Silage",
    "ccm": "Corn-Cob-Mix",
    "feed": "Futter",
    "biofuel": "Biokraftstoff",
    "seed": "Saatguterzeugung",
    "ware": "Speisekartoffel",
    "processing": "Wirtschafts-/Industriekartoffel",
    "starch": "Stärkekartoffel",
    "quality_ab": "A-/B-Weizen",
    "quality_c": "C-Weizen",
    "quality_e": "E-Weizen",
    "brewing": "Brauzwecke",
    "wholecrop": "Ganzpflanzensilage",
    "oil": "Samen-/Ölnutzung",
    "fibre": "Fasernutzung",
    "forage": "Futter",
}
_CROP_LABELS = {
    ("ZEAMX", "grain"): "Körnermais",
    ("ZEAMX", "silage"): "Silomais",
    ("ZEAMX", "feed"): "Futtermais",
    ("SOLTU", "seed"): "Pflanzkartoffel",
}
# What a name already says. Names of the crop list and the usual ones of own entries.
_BY_NAME = {
    ("ZEAMX", "körnermais"): "grain",
    ("ZEAMX", "silomais"): "silage",
    ("ZEAMX", "futtermais"): "feed",
    ("ZEAMX", "ccm"): "ccm",
    ("ZEAMX", "corn-cob-mix"): "ccm",
    ("SOLTU", "speisekartoffel"): "ware",
    ("SOLTU", "speisekartoffeln"): "ware",
    ("SOLTU", "stärkekartoffel"): "starch",
    ("SOLTU", "stärkekartoffeln"): "starch",
    ("SOLTU", "pflanzkartoffel"): "seed",
    ("SOLTU", "pflanzkartoffeln"): "seed",
    ("LIUUT", "öllein"): "oil",
    ("LIUUT", "faserlein"): "fibre",
    ("HORVS", "braugerste"): "brewing",
    ("HORVS", "sommerbraugerste"): "brewing",
    ("HORVW", "winterbraugerste"): "brewing",
}
# Names of crops that share a code, without the use one of them stands for.
_PLAIN_NAMES = {"ZEAMX": "Mais", "SOLTU": "Kartoffel", "LIUUT": "Lein"}


class _Crop(Protocol):
    @property
    def crop_eppo_code(self) -> str: ...
    @property
    def crop_name(self) -> str: ...
    @property
    def purpose(self) -> str | None: ...


def purpose_of_name(code: str, name: str) -> str | None:
    return _BY_NAME.get((code, name.strip().lower()))


def purpose_of(crop: _Crop) -> str | None:
    """What the crop is grown for: as entered, else what its name says."""
    return crop.purpose or purpose_of_name(crop.crop_eppo_code, crop.crop_name)


def purpose_label(code: str, purpose: str) -> str:
    return _CROP_LABELS.get((code, purpose)) or LABELS.get(purpose, purpose)


def crop_text(code: str, name: str, purpose: str | None) -> str:
    """Crop with its use, e.g. "Mais, Körnermais"; the name alone where it says it."""
    named = purpose_of_name(code, name)
    if purpose is None or purpose == named:
        return name
    if named is not None:
        # The name stands for another use than the one recorded.
        name = _PLAIN_NAMES.get(code, name)
    return ", ".join(t for t in (name, purpose_label(code, purpose)) if t)
