"""Suggestions for a new Düngebedarfsermittlung from the plots' own data (ADR-109).

Crop and previous crop come from `plot_crops`, catch crop and soil care from
`plot_seasons`. The need sheets know finer or other classes than the crop list, so a
value is suggested only where exactly one option fits; otherwise the farm chooses.
"""

import uuid
from collections.abc import Callable, Mapping, Sequence
from dataclasses import dataclass, field
from enum import StrEnum
from typing import Any

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.fertilising import catalog as c
from app.fertilising.need import NeedKind
from app.models import Plot, PlotCrop, PlotKind, PlotSeason
from app.plots.purposes import crop_text, purpose_of


class SuggestionStatus(StrEnum):
    # `value` fits all plots.
    value = "value"
    # Entered, but several options of the sheet fit (`candidates`), or none.
    choose = "choose"
    # The plots differ (`found`).
    different = "different"
    # Entered for some of the plots only.
    incomplete = "incomplete"
    # Not entered at all.
    missing = "missing"


@dataclass
class Suggestion:
    status: SuggestionStatus
    value: str | None = None
    candidates: list[str] = field(default_factory=list)
    # What the plots say, in their own words.
    found: list[str] = field(default_factory=list)


@dataclass
class NeedSuggestion:
    # None when the plots belong to different sheets.
    kind: NeedKind | None
    fields: dict[str, Suggestion]


_GRAIN_LEGUME = "Körnerlegum. -Start-N (ertragsunabhängig)"
_WINTER_WHEAT = (
    "Winterweizen A,B",
    "Winterweizen C",
    "Winterweizen E",
    "Winterbrauweizen",
    "Winterweizen-GPS (35 % TM)",
)
_RYE_TRITICALE_GPS = "Wintertriticale o. -roggen-GPS (35 % TM)"
_MAIZE = (
    "Körnermais, 86 % TM",
    "Silomais, 28-30 % TM",
    "Corn-Cob-Mix (60 % TM)",
)
_DURUM = ("Durum (Hartweizen)",)
_SPELT = ("Dinkel (mit Spelzen)",)

# EPPO code -> options of the sheet "Ackerbau" that name the crop. The collective
# options for whole-crop silage and mixtures ("Sommergetreide-GPS", "WiGetreide mit
# 25% Legum.-GPS") are not listed: they describe a use no crop list tells.
ARABLE_OPTIONS: dict[str, tuple[str, ...]] = {
    "TRZAW": _WINTER_WHEAT,
    "TRZAS": ("Sommerweizen",),
    "TRZDW": _DURUM,
    "TRZDS": _DURUM,
    "TRZDU": _DURUM,
    "TRZSP": _SPELT,
    "3SPWC": _SPELT,
    "3SPSC": _SPELT,
    "TRZDI": ("Emmer (Einkorn)",),
    "TRZMO": ("Emmer (Einkorn)",),
    "HORVW": ("Wintergerste",),
    "HORVS": ("Sommergerste",),
    "SECCW": ("Winterroggen", _RYE_TRITICALE_GPS),
    "SECCS": ("Sommerroggen",),
    "TTLWI": ("Wintertriticale", _RYE_TRITICALE_GPS),
    "TTLSO": ("Sommertriticale",),
    "AVESA": ("Hafer",),
    "AVESW": ("Hafer",),
    "ZEAMX": _MAIZE,
    "SORSS": ("Körnerhirse", "Sorghum/Sudangras-Ganzpfl. (28 % TM)"),
    "PANMI": ("Körnerhirse",),
    "BEAVA": ("Zuckerrüben",),
    "BEAVC": ("Gehalts-Futterrüben (15 % TM)", "Massen-Futterrrüben, 12 % TM"),
    "SOLTU": ("Kartoffel", "Frühkartoffel"),
    "BRSNW": ("Winterraps, 91 % TM",),
    "BRSNS": ("Sommerraps o. Rübsen, 91 % TM",),
    "HELAN": ("Sonnenblumen, 91 % TM", "Sonnenblumen-GPS (35 % TM)"),
    "LIUUT": ("Öllein, 91 % TM", "Flachs = Faserlein-Ganzpfl., 86 % TM"),
    "CMASA": ("Leindotter, 91 % TM",),
    "SINAL": ("Senf-Körner, 91 % TM",),
    "PIBST": (_GRAIN_LEGUME,),
    "VICFM": (_GRAIN_LEGUME,),
    "GLXMA": (_GRAIN_LEGUME,),
    "LUPAN": (_GRAIN_LEGUME,),
    "LUPLU": (_GRAIN_LEGUME,),
    "LUPAL": (_GRAIN_LEGUME,),
    "LENCU": (_GRAIN_LEGUME,),
    "CIEAR": (_GRAIN_LEGUME,),
    "FAGES": ("Buchweizen",),
    "NIOTA": ("Tabak, Virgin lufttr., 86 % TM", "Tabak, Geudertheimer lufttr., 78 % TM"),
    "SIPPE": ("Silphium = Durchwachsene Silphie, 28 % TM",),
    "MISSS": ("Miscanthus Chinaschilf Ganzpfl., 80 % TM",),
}
# One code, but the entered name tells the crop apart.
ARABLE_BY_NAME: dict[tuple[str, str], str] = {("SOLTU", "frühkartoffel"): "Frühkartoffel"}
_CLOVER_LUCERNE = ("Klee-/Luzerne",)
_GRASS = (
    "Ackergras, 5 Schnitte",
    "Ackergras, 3-4 Schnitte",
    "Grassamen + mind. 2 Aufwüchse",
    "Grassamen + 1 Aufwuchs (65dt TM/16,2% RP)",
)
FORAGE_OPTIONS: dict[str, tuple[str, ...]] = {
    "NNKGS": ("Klee-/Luz.gras, 3-4 Schn.",),
    "MEDSA": _CLOVER_LUCERNE,
    "TRFPR": _CLOVER_LUCERNE,
    "TRFRE": _CLOVER_LUCERNE,
    "TRFIN": _CLOVER_LUCERNE,
    "LOLMU": (*_GRASS, "Grassamen (Welsch.Weidel) + 1 Aufwuchs (75dt TM/16,2% RP)"),
    "LOLMG": _GRASS,
    "LOLPE": _GRASS,
}
GRASSLAND_CODE = "NNNFW"
_GRASS_SEED = tuple(o for o in FORAGE_OPTIONS["LOLMU"] if o.startswith("Grassamen"))
# The intended use tells the options of a crop apart (ADR-113). Uses not listed here
# (e.g. maize for biofuel or any crop for seed) leave the choice open.
BY_PURPOSE: dict[tuple[str, str], tuple[str, ...]] = {
    ("ZEAMX", "grain"): ("Körnermais, 86 % TM",),
    ("ZEAMX", "silage"): ("Silomais, 28-30 % TM",),
    ("ZEAMX", "ccm"): ("Corn-Cob-Mix (60 % TM)",),
    ("TRZAW", "quality_ab"): ("Winterweizen A,B",),
    ("TRZAW", "quality_c"): ("Winterweizen C",),
    ("TRZAW", "quality_e"): ("Winterweizen E",),
    ("TRZAW", "brewing"): ("Winterbrauweizen",),
    ("TRZAW", "wholecrop"): ("Winterweizen-GPS (35 % TM)",),
    ("SECCW", "grain"): ("Winterroggen",),
    ("SECCW", "wholecrop"): (_RYE_TRITICALE_GPS,),
    ("TTLWI", "grain"): ("Wintertriticale",),
    ("TTLWI", "wholecrop"): (_RYE_TRITICALE_GPS,),
    ("SORSS", "grain"): ("Körnerhirse",),
    ("SORSS", "wholecrop"): ("Sorghum/Sudangras-Ganzpfl. (28 % TM)",),
    ("HELAN", "grain"): ("Sonnenblumen, 91 % TM",),
    ("HELAN", "wholecrop"): ("Sonnenblumen-GPS (35 % TM)",),
    ("LIUUT", "oil"): ("Öllein, 91 % TM",),
    ("LIUUT", "fibre"): ("Flachs = Faserlein-Ganzpfl., 86 % TM",),
    **{
        (code, purpose): tuple(
            o for o in FORAGE_OPTIONS[code] if (o in _GRASS_SEED) == (purpose == "seed")
        )
        for code in ("LOLMU", "LOLMG", "LOLPE")
        for purpose in ("forage", "seed")
    },
}

_CEREALS = (
    "TRZAW", "TRZAS", "TRZDW", "TRZDS", "TRZDU", "TRZSP", "3SPWC", "3SPSC", "TRZDI", "TRZMO",
    "HORVW", "HORVS", "SECCW", "SECCS", "TTLWI", "TTLSO", "AVESA", "AVESW", "ZEAMX",
)  # fmt: skip
_GRAIN_LEGUMES = tuple(code for code, o in ARABLE_OPTIONS.items() if o == (_GRAIN_LEGUME,))
PREVIOUS_OPTIONS: dict[str, tuple[str, ...]] = {
    **dict.fromkeys(_CEREALS, ("Getreide, Mais",)),
    **dict.fromkeys(("BRSNW", "BRSNS", *_GRAIN_LEGUMES), ("Raps, Körnerlegumin.",)),
    "BEAVA": ("Z´Rüben ohne Blatternte", "Z´rüben mit Blatternte"),  # noqa: RUF001 - as in the sheet
    "SOLTU": ("Kartoffeln, Nicht-Kohl-Gemüse",),
    **dict.fromkeys(("NNKGS", "MEDSA", "TRFPR", "TRFRE", "TRFIN"), ("Luzerne, Klee, Kleegras",)),
    **dict.fromkeys(("LOLMU", "LOLMG", "LOLPE"), ("Feldgras",)),
    GRASSLAND_CODE: ("Grünland, Dauerbrache",),
    "YSTIL": ("Rot.brache mit Legumin.", "Rot.brache ohne Legumin.", "Grünland, Dauerbrache"),
}

# An entry: what the plot says, what it stands for when comparing plots, and the
# options of the sheet that fit it.
type _Entry = tuple[str, str, tuple[str, ...]]


def need_kind(crop: PlotCrop) -> NeedKind:
    if crop.crop_eppo_code == GRASSLAND_CODE:
        return NeedKind.grassland
    if crop.crop_eppo_code in FORAGE_OPTIONS:
        return NeedKind.field_forage
    return NeedKind.arable


def _crop_entry(crop: PlotCrop) -> _Entry:
    code = crop.crop_eppo_code
    named = ARABLE_BY_NAME.get((code, crop.crop_name.strip().lower()))
    purpose = purpose_of(crop)
    options = (
        ((named,) if named else BY_PURPOSE.get((code, purpose or "")))
        or ARABLE_OPTIONS.get(code)
        or FORAGE_OPTIONS.get(code, ())
    )
    # Other uses of one crop are a difference only where the sheet knows them apart.
    return crop_text(code, crop.crop_name, purpose), f"{code}/{'|'.join(options)}", options


def _previous_entry(crop: PlotCrop) -> _Entry:
    options = PREVIOUS_OPTIONS.get(crop.crop_eppo_code, ())
    # Different crops with the same effect are no difference here.
    text = crop_text(crop.crop_eppo_code, crop.crop_name, purpose_of(crop))
    return text, "|".join(options) or crop.crop_eppo_code, options


def _catch_entry(season: PlotSeason) -> _Entry | None:
    text = (season.catch_crop or "").strip()
    if not text:
        return None
    option = next(
        (o.label for o in c.ARABLE_CATCH_CROP if o.label.lower() == text.lower()),
        None,
    )
    return text, option or text, (option,) if option else ()


def combine(entries: Sequence[_Entry | None]) -> Suggestion:
    """One suggestion for all plots; `None` marks a plot without an entry."""
    known = [e for e in entries if e is not None]
    found = list(dict.fromkeys(text for text, _, _ in known))
    if not known:
        return Suggestion(SuggestionStatus.missing)
    if len({key for _, key, _ in known}) > 1:
        return Suggestion(SuggestionStatus.different, found=found)
    options = list(known[0][2])
    if len(known) < len(entries):
        return Suggestion(SuggestionStatus.incomplete, candidates=options, found=found)
    if len(options) == 1:
        return Suggestion(SuggestionStatus.value, value=options[0], found=found)
    return Suggestion(SuggestionStatus.choose, candidates=options, found=found)


# What stays true for another crop on the same land, and what only for the same crop.
_SOIL_INPUTS = ("humus",)
_CROP_INPUTS = {
    NeedKind.arable: ("target_yield_dt",),
    NeedKind.field_forage: (
        "target_yield_dt_dm",
        "crude_protein_pct",
        "legume_pct",
        "pure_stand",
    ),
}


async def inputs_for_season(
    session: AsyncSession,
    season: int,
    kind: NeedKind,
    old: Mapping[str, Any],
    plots: Sequence[Plot],
    chosen: Mapping[str, str] | None = None,
) -> tuple[dict[str, Any], list[str], dict[str, Suggestion]]:
    """Inputs of last year's need for `season`, or why it cannot be taken over.

    What follows the rotation comes from the plots' data of the new season. Unless every
    such value is unambiguous the reasons come back ("crop_choose", "kind_changed", ...)
    and the need has to be entered anew. Nmin and last year's organic fertiliser are
    never taken over.

    Where nothing but the choice between several fitting options is missing, those fields
    come back as well; `chosen` answers them and counts only for such options (ADR-111).
    """
    kept = {k: v for k, v in old.items() if k not in ("nmin", "organic_prev")}
    if kind == NeedKind.vineyard:
        return kept, [], {}
    if kind == NeedKind.catch_crop:
        # A second or catch crop is another one each year and not known from the plots.
        return {}, ["catch_crop_yearly"], {}
    suggestion = await suggest(session, season, plots)
    crop = suggestion.fields.get("crop")
    if kind == NeedKind.grassland:
        # Permanent; only a crop entered since then speaks against it.
        nothing_entered = crop is not None and crop.status == SuggestionStatus.missing
        if suggestion.kind == NeedKind.grassland or nothing_entered:
            return kept, [], {}
        return {}, ["kind_changed"], {}
    if crop is not None and crop.status == SuggestionStatus.missing:
        return {}, ["crop_missing"], {}
    if suggestion.kind is None and crop is not None:
        return {}, [f"crop_{crop.status}"], {}
    if suggestion.kind != kind:
        return {}, ["kind_changed"], {}
    values = {
        key: s.value if s.status == SuggestionStatus.value else _answer(s, (chosen or {}).get(key))
        for key, s in suggestion.fields.items()
    }
    open_fields = {key: s for key, s in suggestion.fields.items() if values[key] is None}
    if open_fields:
        only_choices = all(
            s.status == SuggestionStatus.choose and s.candidates for s in open_fields.values()
        )
        reasons = [f"{key}_{s.status}" for key, s in open_fields.items()]
        return {}, reasons, open_fields if only_choices else {}
    same_crop = values["crop"] == old.get("crop")
    keep = (*_SOIL_INPUTS, *(_CROP_INPUTS[kind] if same_crop else ()))
    return {**{k: old[k] for k in keep if k in old}, **values}, [], {}


def _answer(suggestion: Suggestion, chosen: str | None) -> str | None:
    fits = suggestion.status == SuggestionStatus.choose and chosen in suggestion.candidates
    return chosen if fits else None


async def suggest(session: AsyncSession, season: int, plots: Sequence[Plot]) -> NeedSuggestion:
    kinds = {p.kind for p in plots}
    if len(kinds) != 1:
        return NeedSuggestion(None, {})
    ids = [p.id for p in plots]
    seasons = {
        s.plot_id: s
        for s in await session.scalars(
            select(PlotSeason).where(
                PlotSeason.active, PlotSeason.season == season, PlotSeason.plot_id.in_(ids)
            )
        )
    }
    if kinds == {PlotKind.vineyard}:
        # Only this follows from the soil care: whatever is done to the cover crop or
        # to the open soil concerns every second alley.
        alternate = all(
            (s := seasons.get(i)) is not None and s.soil == "alternate_green" for i in ids
        )
        fields = (
            {"alleys": Suggestion(SuggestionStatus.value, value="jede zweite")} if alternate else {}
        )
        return NeedSuggestion(NeedKind.vineyard, fields)

    predecessor = {
        i: before
        for i, before in await session.execute(
            select(Plot.id, Plot.predecessor_id).where(Plot.predecessor_id.is_not(None))
        )
    }
    crops = {
        (crop.plot_id, crop.season): crop
        for crop in await session.scalars(
            select(PlotCrop).where(PlotCrop.active, PlotCrop.season.in_([season, season - 1]))
        )
    }

    def previous(plot_id: uuid.UUID) -> PlotCrop | None:
        seen: set[uuid.UUID] = set()
        current: uuid.UUID | None = plot_id
        while current is not None and current not in seen:
            if crop := crops.get((current, season - 1)):
                return crop
            seen.add(current)
            current = predecessor.get(current)
        return None

    def entry[T](row: T | None, read: Callable[[T], _Entry | None]) -> _Entry | None:
        return None if row is None else read(row)

    current = [crops.get((i, season)) for i in ids]
    crop = combine([entry(x, _crop_entry) for x in current])
    sheets = {need_kind(x) for x in current if x is not None}
    if not sheets:
        kind: NeedKind | None = NeedKind.arable
    else:
        kind = sheets.pop() if len(sheets) == 1 else None
    if kind in (NeedKind.grassland, None):
        return NeedSuggestion(kind, {} if kind else {"crop": crop})
    if kind == NeedKind.field_forage:
        return NeedSuggestion(kind, {"crop": crop})
    return NeedSuggestion(
        NeedKind.arable,
        {
            "crop": crop,
            "previous_crop": combine([entry(previous(i), _previous_entry) for i in ids]),
            "catch_crop": combine([entry(seasons.get(i), _catch_entry) for i in ids]),
        },
    )
