"""Düngebedarfsermittlung: N-Obergrenze and P2O5 removal per hectare (ADR-091).

Each kind follows the formulas of its sheet in the N-Düngeplaner RLP, so the
results can be checked against the spreadsheet cell by cell.
"""

import math
from dataclasses import dataclass, field
from enum import StrEnum
from typing import Any

from pydantic import BaseModel, ConfigDict, Field, ValidationError, model_validator

from app.fertilising import catalog as c


class NeedKind(StrEnum):
    vineyard = "vineyard"
    arable = "arable"
    grassland = "grassland"
    field_forage = "field_forage"
    catch_crop = "catch_crop"


@dataclass
class NeedResult:
    n_limit: float
    p2o5: float
    # (code, kg N/ha): how the limit came about, in the order of the sheet.
    steps: list[tuple[str, float]] = field(default_factory=list)
    # e.g. the Nmin sampling depth of the crop
    nmin_depth_cm: int | None = None


class _Inputs(BaseModel):
    model_config = ConfigDict(extra="forbid")

    # 10 % of the total N of organic fertilisers in the previous year, kg N/ha.
    organic_prev: float = Field(default=0, ge=0, le=1000)


def _choice(table: tuple[c.Option, ...]) -> Any:
    labels = [o.label for o in table]

    def check(value: str) -> str:
        if value not in labels:
            raise ValueError(f"unknown option {value!r}")
        return value

    return check


class VineyardInputs(_Inputs):
    yield_class: str = "bis 14 t/ha"
    soil: str = "mittel-schwer, 1,8 bis 3 % Humus"
    growth: str = "mittel"
    soil_care: str = "andere"
    alleys: str = "jede zweite"
    p2o5_removal: float = Field(default=c.VINE_P2O5_REMOVAL, ge=0, le=500)

    @model_validator(mode="after")
    def _known(self) -> "VineyardInputs":
        _choice(c.VINE_YIELD)(self.yield_class)
        _choice(c.VINE_SOIL)(self.soil)
        _choice(c.VINE_GROWTH)(self.growth)
        _choice(c.VINE_SOIL_CARE)(self.soil_care)
        _choice(c.VINE_ALLEYS)(self.alleys)
        return self


class ArableInputs(_Inputs):
    crop: str
    # Average of the last five years; empty takes the base yield of the crop.
    target_yield_dt: float | None = Field(default=None, ge=0, le=2000)
    previous_crop: str = "Getreide, Mais"
    catch_crop: str = "keine"
    nmin: float = Field(default=0, ge=0, le=500)
    humus: str = "bis 4 %"

    @model_validator(mode="after")
    def _known(self) -> "ArableInputs":
        if not any(x.label == self.crop for x in c.ARABLE_CROPS):
            raise ValueError(f"unknown crop {self.crop!r}")
        _choice(c.ARABLE_PREVIOUS_CROP)(self.previous_crop)
        _choice(c.ARABLE_CATCH_CROP)(self.catch_crop)
        _choice(c.ARABLE_HUMUS)(self.humus)
        return self


class GrasslandInputs(_Inputs):
    pasture_24h_pct: float = Field(default=0, ge=0, le=100)
    pasture_12h_pct: float = Field(default=0, ge=0, le=100)
    yield_dt_dm: float = Field(default=0, ge=0, le=500)
    crude_protein_pct: float = Field(default=0, ge=0, le=40)
    legumes: str = "keine Legum."
    soil_supply: str = "bis 8 %"

    @model_validator(mode="after")
    def _known(self) -> "GrasslandInputs":
        if self.pasture_24h_pct + self.pasture_12h_pct > 100:
            raise ValueError("pasture shares exceed 100 %")
        _choice(c.LEGUMES)(self.legumes)
        _choice(c.GRASSLAND_SOIL_SUPPLY)(self.soil_supply)
        return self


class FieldForageInputs(_Inputs):
    crop: str
    target_yield_dt_dm: float | None = Field(default=None, ge=0, le=500)
    crude_protein_pct: float | None = Field(default=None, ge=0, le=40)
    legume_pct: float = Field(default=0, ge=0, le=100)
    # Pure legume stand: needs no N.
    pure_stand: bool = False

    @model_validator(mode="after")
    def _known(self) -> "FieldForageInputs":
        if not any(x.label == self.crop for x in c.FORAGE_CROPS):
            raise ValueError(f"unknown crop {self.crop!r}")
        return self


class CatchCropInputs(_Inputs):
    crop: str
    target_yield_dt: float | None = Field(default=None, ge=0, le=2000)
    legume_pct: float = Field(default=0, ge=0, le=100)

    @model_validator(mode="after")
    def _known(self) -> "CatchCropInputs":
        if not any(x.label == self.crop for x in c.CATCH_CROPS):
            raise ValueError(f"unknown crop {self.crop!r}")
        return self


INPUTS: dict[NeedKind, type[_Inputs]] = {
    NeedKind.vineyard: VineyardInputs,
    NeedKind.arable: ArableInputs,
    NeedKind.grassland: GrasslandInputs,
    NeedKind.field_forage: FieldForageInputs,
    NeedKind.catch_crop: CatchCropInputs,
}


class InvalidInputs(ValueError):
    pass


def parse(kind: NeedKind, raw: dict[str, Any]) -> _Inputs:
    try:
        return INPUTS[kind].model_validate(raw)
    except ValidationError as exc:
        raise InvalidInputs(str(exc)) from exc


def _value(table: tuple[c.Option, ...], label: str) -> float:
    option = c.find(table, label)
    assert option is not None  # noqa: S101 - checked by the input model
    return option.value


def _r(x: float) -> float:
    return round(x, 1)


def _vineyard(i: VineyardInputs, vine_cap: float) -> NeedResult:
    steps = [
        ("base", c.VINE_BASE_N),
        ("yield", _value(c.VINE_YIELD, i.yield_class)),
        ("soil", _value(c.VINE_SOIL, i.soil)),
        ("growth", _value(c.VINE_GROWTH, i.growth)),
        ("soil_care", _value(c.VINE_SOIL_CARE, i.soil_care) * _value(c.VINE_ALLEYS, i.alleys)),
        ("organic_prev", -i.organic_prev),
    ]
    total = sum(v for _, v in steps)
    limit = min(max(total, 0.0), vine_cap)
    if limit != total:
        steps.append(("cap", limit - total))
    return NeedResult(_r(limit), _r(i.p2o5_removal), steps)


def _arable(i: ArableInputs) -> NeedResult:
    crop = next(x for x in c.ARABLE_CROPS if x.label == i.crop)
    target = crop.base_yield_dt if i.target_yield_dt is None else i.target_yield_dt
    if target <= crop.base_yield_dt:
        yield_step = -(crop.base_yield_dt - target) * crop.per_dt_less
    else:
        yield_step = (target - crop.base_yield_dt) * crop.per_dt_more
    steps = [
        ("base", crop.n_need),
        ("yield", yield_step),
        ("nmin", -i.nmin),
        ("organic_prev", -i.organic_prev),
        ("humus", -_value(c.ARABLE_HUMUS, i.humus)),
        ("previous_crop", -_value(c.ARABLE_PREVIOUS_CROP, i.previous_crop)),
        ("catch_crop", -_value(c.ARABLE_CATCH_CROP, i.catch_crop)),
    ]
    total = sum(v for _, v in steps)
    limit = max(total, 0.0)
    if limit != total:
        steps.append(("cap", limit - total))
    return NeedResult(_r(limit), _r(target * crop.p2o5_per_dt), steps, crop.nmin_depth_cm)


def _grassland(i: GrasslandInputs) -> NeedResult:
    mowing = 100 - i.pasture_24h_pct - i.pasture_12h_pct
    share = (
        mowing / 100
        + i.pasture_24h_pct * c.PASTURE_24H_FACTOR / 100
        + i.pasture_12h_pct * c.PASTURE_12H_FACTOR / 100
    )
    need = i.yield_dt_dm * share * i.crude_protein_pct / 6.25
    steps = [
        ("yield", need),
        ("soil_supply", -_value(c.GRASSLAND_SOIL_SUPPLY, i.soil_supply)),
        ("legumes", -_value(c.LEGUMES, i.legumes)),
        ("organic_prev", -i.organic_prev),
    ]
    total = sum(v for _, v in steps)
    limit = max(total, 0.0)
    if limit != total:
        steps.append(("cap", limit - total))
    p = i.crude_protein_pct
    p2o5 = (
        0.0
        if p == 0
        else i.yield_dt_dm * share * (0.3494 + 0.4695 * math.log10(p) / 6.25 * p / 6.25)
    )
    return NeedResult(_r(limit), _r(p2o5), steps)


def _field_forage(i: FieldForageInputs) -> NeedResult:
    crop = next(x for x in c.FORAGE_CROPS if x.label == i.crop)
    target = crop.base_yield_dt_dm if i.target_yield_dt_dm is None else i.target_yield_dt_dm
    protein = crop.crude_protein_pct if i.crude_protein_pct is None else i.crude_protein_pct
    need = target * protein / 6.25
    legumes = need if i.pure_stand else i.legume_pct * c.FORAGE_N_PER_LEGUME_PCT
    steps = [("yield", need), ("legumes", -legumes), ("organic_prev", -i.organic_prev)]
    total = sum(v for _, v in steps)
    limit = max(total, 0.0)
    if limit != total:
        steps.append(("cap", limit - total))
    return NeedResult(_r(limit), _r(target * crop.p2o5_per_dt), steps)


def _catch_crop(i: CatchCropInputs) -> NeedResult:
    crop = next(x for x in c.CATCH_CROPS if x.label == i.crop)
    need = (
        crop.n_need
        if crop.n_need is not None
        else crop.base_yield_dt * crop.crude_protein_pct / 6.25
    )
    target = crop.base_yield_dt if i.target_yield_dt is None else i.target_yield_dt
    steps = [
        ("base", need),
        ("legumes", -i.legume_pct * need / 100),
        ("organic_prev", -i.organic_prev),
    ]
    total = sum(v for _, v in steps)
    limit = max(total, 0.0)
    if limit != total:
        steps.append(("cap", limit - total))
    return NeedResult(_r(limit), _r(target * crop.p2o5_per_dt), steps)


def compute(kind: NeedKind, raw: dict[str, Any], vine_cap: float = 80.0) -> NeedResult:
    """N-Obergrenze and P2O5 removal per ha; raises InvalidInputs."""
    inputs = parse(kind, raw)
    match inputs:
        case VineyardInputs():
            return _vineyard(inputs, vine_cap)
        case ArableInputs():
            return _arable(inputs)
        case GrasslandInputs():
            return _grassland(inputs)
        case FieldForageInputs():
            return _field_forage(inputs)
        case CatchCropInputs():
            return _catch_crop(inputs)
    raise InvalidInputs(kind)


def catalog() -> dict[str, Any]:
    """Every field and option the app offers, per kind, with the defaults."""

    def choice(key: str, table: tuple[c.Option, ...], default: str) -> dict[str, Any]:
        return {"key": key, "type": "choice", "options": c.options(table), "default": default}

    def number(key: str, unit: str, default: float | None = 0) -> dict[str, Any]:
        return {"key": key, "type": "number", "unit": unit, "default": default}

    organic = number("organic_prev", "kg N/ha")
    return {
        NeedKind.vineyard: [
            choice("yield_class", c.VINE_YIELD, "bis 14 t/ha"),
            choice("soil", c.VINE_SOIL, "mittel-schwer, 1,8 bis 3 % Humus"),
            choice("growth", c.VINE_GROWTH, "mittel"),
            choice("soil_care", c.VINE_SOIL_CARE, "andere"),
            choice("alleys", c.VINE_ALLEYS, "jede zweite"),
            organic,
            number("p2o5_removal", "kg P2O5/ha", c.VINE_P2O5_REMOVAL),
        ],
        NeedKind.arable: [
            {
                "key": "crop",
                "type": "choice",
                "options": [
                    {
                        "label": x.label,
                        "value": x.n_need,
                        "base_yield": x.base_yield_dt,
                        "nmin_depth_cm": x.nmin_depth_cm,
                    }
                    for x in c.ARABLE_CROPS
                ],
                "default": None,
            },
            number("target_yield_dt", "dt/ha", None),
            choice("previous_crop", c.ARABLE_PREVIOUS_CROP, "Getreide, Mais"),
            choice("catch_crop", c.ARABLE_CATCH_CROP, "keine"),
            number("nmin", "kg N/ha"),
            choice("humus", c.ARABLE_HUMUS, "bis 4 %"),
            organic,
        ],
        NeedKind.grassland: [
            number("pasture_24h_pct", "%"),
            number("pasture_12h_pct", "%"),
            number("yield_dt_dm", "dt TM/ha"),
            number("crude_protein_pct", "%"),
            choice("legumes", c.LEGUMES, "keine Legum."),
            choice("soil_supply", c.GRASSLAND_SOIL_SUPPLY, "bis 8 %"),
            organic,
        ],
        NeedKind.field_forage: [
            {
                "key": "crop",
                "type": "choice",
                "options": [
                    {
                        "label": x.label,
                        "value": 0,
                        "base_yield": x.base_yield_dt_dm,
                        "crude_protein_pct": x.crude_protein_pct,
                    }
                    for x in c.FORAGE_CROPS
                ],
                "default": None,
            },
            number("target_yield_dt_dm", "dt TM/ha", None),
            number("crude_protein_pct", "%", None),
            number("legume_pct", "%"),
            {"key": "pure_stand", "type": "bool", "default": False},
            organic,
        ],
        NeedKind.catch_crop: [
            {
                "key": "crop",
                "type": "choice",
                "options": [
                    {"label": x.label, "value": x.n_need or 0, "base_yield": x.base_yield_dt}
                    for x in c.CATCH_CROPS
                ],
                "default": None,
            },
            number("target_yield_dt", "dt/ha", None),
            number("legume_pct", "%"),
            organic,
        ],
    }
