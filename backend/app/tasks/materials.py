"""Products and treatment kept with a task (ADR-124).

Product name and unit are copies set here, because seasonal workers get no products but
see what their task needs. Amounts are per hectare, for plant protection in the unit of
the product and for fertilising always in kg.
"""

import uuid
from collections.abc import Iterable
from decimal import Decimal
from typing import Annotated, Any

from fastapi import status
from pydantic import BaseModel, Field, field_validator
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.errors import ApiError
from app.models import Product, ProductKind, ProductUnit, WorkType

Positive = Annotated[Decimal, Field(gt=0, max_digits=7, decimal_places=1)]


class TaskMaterialIn(BaseModel):
    product_id: uuid.UUID
    amount_per_ha: Annotated[Decimal, Field(gt=0, max_digits=10, decimal_places=4)]
    # Authorised uses (BVL awg_id) the product is applied for, at most one per crop.
    use_ids: list[Annotated[str, Field(min_length=1, max_length=32)]] = Field(
        default_factory=list, max_length=20
    )


class TaskMaterialOut(BaseModel):
    product_id: uuid.UUID
    amount_per_ha: float
    use_ids: list[str]
    product_name: str
    unit: ProductUnit


def _unique_products(value: list[TaskMaterialIn]) -> list[TaskMaterialIn]:
    if len({m.product_id for m in value}) != len(value):
        raise ValueError("products must be unique")
    return value


class PlotCropIn(BaseModel):
    plot_id: uuid.UUID
    season: int = Field(ge=2000, le=2100)
    crop_eppo_code: str = Field(min_length=1, max_length=8)


class TaskTreatmentIn(BaseModel):
    treated_share_pct: Annotated[Decimal, Field(gt=0, le=100, decimal_places=2)] = Decimal(100)
    water_l_per_ha: Positive | None = None
    tank_volume_l: Positive | None = None
    # Expected BBCH code, two digits; the record needs its own (rule 8).
    bbch_stage: str | None = Field(default=None, pattern=r"^[0-9]{2}$")
    # Crop each arable plot is treated for (ADR-111).
    plot_crops: list[PlotCropIn] = Field(default_factory=list, max_length=1000)

    @field_validator("plot_crops")
    @classmethod
    def _one_crop_per_plot(cls, v: list[PlotCropIn]) -> list[PlotCropIn]:
        if len({c.plot_id for c in v}) != len(v):
            raise ValueError("plots must be unique")
        return v


class TaskTreatmentOut(BaseModel):
    treated_share_pct: float
    water_l_per_ha: float | None
    tank_volume_l: float | None
    bbch_stage: str | None
    plot_crops: list[PlotCropIn]


class MaterialsIn(BaseModel):
    """The part of a task request that names products; older apps send neither field."""

    materials: list[TaskMaterialIn] = Field(default_factory=list, max_length=50)
    treatment: TaskTreatmentIn | None = None

    _products_unique = field_validator("materials")(_unique_products)


def _refused(code: str) -> ApiError:
    return ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, code)


def material_row(
    product: Product, amount: Decimal, use_ids: Iterable[str] = (), *, fertilising: bool = False
) -> dict[str, Any]:
    """One entry of `tasks.materials`."""
    unit = ProductUnit.kg if fertilising else product.unit
    return {
        "product_id": str(product.id),
        "amount_per_ha": float(amount),
        "use_ids": list(use_ids),
        "product_name": product.name,
        "unit": unit.value,
    }


def treatment_row(treatment: TaskTreatmentIn) -> dict[str, Any]:
    """The value of `tasks.treatment`."""

    def number(value: Decimal | None) -> float | None:
        return None if value is None else float(value)

    return {
        "treated_share_pct": float(treatment.treated_share_pct),
        "water_l_per_ha": number(treatment.water_l_per_ha),
        "tank_volume_l": number(treatment.tank_volume_l),
        "bbch_stage": treatment.bbch_stage,
        "plot_crops": [c.model_dump(mode="json") for c in treatment.plot_crops],
    }


async def check_materials(
    session: AsyncSession,
    work_type: WorkType,
    materials: list[TaskMaterialIn],
    known: Iterable[str] = (),
) -> list[dict[str, Any]]:
    """The entries as they are stored. `known` are products the task has already: they
    stay allowed when they are no longer active."""
    if not materials:
        return []
    if not (work_type.is_plant_protection or work_type.is_fertilising):
        raise _refused("materials_not_allowed")
    products = {
        p.id: p
        for p in await session.scalars(
            select(Product).where(Product.id.in_([m.product_id for m in materials]))
        )
    }
    kept = set(known)
    rows = []
    for m in materials:
        product = products.get(m.product_id)
        if product is None or not (product.active or str(product.id) in kept):
            raise _refused("product_not_found")
        if work_type.is_fertilising and product.kind != ProductKind.fertilizer:
            raise _refused("product_not_fertiliser")
        rows.append(
            material_row(product, m.amount_per_ha, m.use_ids, fertilising=work_type.is_fertilising)
        )
    return rows


def check_treatment(
    work_type: WorkType, treatment: TaskTreatmentIn | None
) -> dict[str, Any] | None:
    if treatment is None:
        return None
    if not work_type.is_plant_protection:
        raise _refused("treatment_not_allowed")
    return treatment_row(treatment)


def crops_of(treatment: dict[str, Any] | None, plot_ids: Iterable[uuid.UUID]) -> Any:
    """The treatment without crops of plots the task does not have."""
    if treatment is None:
        return None
    plots = {str(p) for p in plot_ids}
    return {
        **treatment,
        "plot_crops": [c for c in treatment["plot_crops"] if c["plot_id"] in plots],
    }


def same_materials(a: list[dict[str, Any]], b: list[dict[str, Any]]) -> bool:
    """The same choice; name and unit are copies that follow the product."""
    fields = ("product_id", "amount_per_ha", "use_ids")
    return [[m[f] for f in fields] for m in a] == [[m[f] for f in fields] for m in b]


def fits(old: WorkType, new: WorkType) -> bool:
    """Whether products chosen for one work type hold for another as well."""
    return (old.is_plant_protection and new.is_plant_protection) or (
        old.is_fertilising and new.is_fertilising
    )
