"""Products (Mittelstamm) and BVL search for `admin` (docs/SPEC.md §4, §8, ADR-024).

Master data is edited online only (CLAUDE.md rule 4); clients receive it via pull.
"""

import uuid
from datetime import date, datetime
from decimal import Decimal
from typing import Annotated, Any

from fastapi import APIRouter, Query, status
from pydantic import BaseModel, Field, model_validator
from sqlalchemy import func, or_, select
from sqlalchemy.exc import IntegrityError

from app.api.v1.plots import EPPO_PATTERN
from app.auth.deps import AdminDep, SessionDep
from app.bvl import reference, service
from app.errors import ApiError
from app.models import (
    ApprovalStatus,
    BvlCrop,
    BvlProduct,
    BvlState,
    Product,
    ProductKind,
    ProductSource,
    ProductUnit,
)

router = APIRouter(prefix="/admin", tags=["products"])

SEARCH_LIMIT = 50

# Usual package in the product's unit, e.g. 5 for a 5 l can.
PackageSize = Annotated[Decimal, Field(gt=0, max_digits=10, decimal_places=3)]
# kg per litre of a fertiliser kept in litres (ADR-110); beyond 0.1 to 10 it is a typo.
Density = Annotated[Decimal, Field(ge=Decimal("0.1"), le=10, max_digits=6, decimal_places=3)]


# --- BVL reference data ---------------------------------------------------------


class BvlStatusOut(BaseModel):
    data_as_of: datetime
    synced_at: datetime
    products: int


class BvlProductOut(BaseModel):
    registration_number: str
    name: str
    formulation: str | None
    manufacturer: str | None
    status: ApprovalStatus
    status_note: str | None
    authorized_until: date | None
    use_by: date | None
    active_substances: list[dict[str, Any]]
    # Number of uses for the farm's crops; 0 means not authorised for them.
    farm_use_count: int
    # Set when the product is already in the farm's list.
    product_id: uuid.UUID | None


class BvlProductDetailOut(BvlProductOut):
    restrictions: list[dict[str, Any]]
    farm_uses: list[dict[str, Any]]


@router.get("/bvl/status")
async def bvl_status(_: AdminDep, session: SessionDep) -> BvlStatusOut | None:
    state = await session.get(BvlState, service.STATE_ID)
    if state is None:
        return None
    return BvlStatusOut(
        data_as_of=state.data_as_of, synced_at=state.synced_at, products=state.products
    )


async def _farm_product_ids(session: SessionDep, numbers: list[str]) -> dict[str, uuid.UUID]:
    rows = await session.execute(
        select(Product.registration_number, Product.id).where(
            Product.active, Product.registration_number.in_(numbers)
        )
    )
    return {number: product_id for number, product_id in rows if number}


def _bvl_out(
    bvl: BvlProduct, ctx: service.FarmContext, product_id: uuid.UUID | None
) -> BvlProductOut:
    return BvlProductOut(
        registration_number=bvl.registration_number,
        name=bvl.name,
        formulation=bvl.formulation,
        manufacturer=bvl.manufacturer,
        status=bvl.status,
        status_note=bvl.status_note,
        authorized_until=bvl.authorized_until,
        use_by=bvl.use_by,
        active_substances=bvl.active_substances,
        farm_use_count=len(service.farm_uses(bvl, ctx)),
        product_id=product_id,
    )


@router.get("/bvl/products")
async def search_bvl_products(
    _: AdminDep,
    session: SessionDep,
    q: Annotated[str, Query(min_length=2, max_length=100)],
) -> list[BvlProductOut]:
    """Search by name or registration number; current authorisations first."""
    term = q.strip()
    rows = list(
        await session.scalars(
            select(BvlProduct)
            .where(
                or_(
                    func.lower(BvlProduct.name).contains(term.lower(), autoescape=True),
                    BvlProduct.registration_number.startswith(term.upper(), autoescape=True),
                )
            )
            .order_by(
                (BvlProduct.status != ApprovalStatus.authorized),
                func.lower(BvlProduct.name),
            )
            .limit(SEARCH_LIMIT)
        )
    )
    ctx = await service.farm_context(session)
    ids = await _farm_product_ids(session, [r.registration_number for r in rows])
    return [_bvl_out(r, ctx, ids.get(r.registration_number)) for r in rows]


@router.get("/bvl/products/{registration_number}")
async def get_bvl_product(
    registration_number: str, _: AdminDep, session: SessionDep
) -> BvlProductDetailOut:
    bvl = await session.get(BvlProduct, registration_number)
    if bvl is None:
        raise ApiError(status.HTTP_404_NOT_FOUND, "bvl_product_not_found")
    ctx = await service.farm_context(session)
    ids = await _farm_product_ids(session, [registration_number])
    values = service.product_values(bvl, ctx)
    return BvlProductDetailOut(
        **_bvl_out(bvl, ctx, ids.get(registration_number)).model_dump(),
        restrictions=values["restrictions"],
        farm_uses=values["uses"],
    )


class BvlCropOut(BaseModel):
    code: str
    name: str


@router.get("/bvl/crops")
async def search_bvl_crops(
    _: AdminDep,
    session: SessionDep,
    q: Annotated[str, Query(min_length=2, max_length=100)],
) -> list[BvlCropOut]:
    """Crops by German name or EPPO code; names starting with the term first (ADR-109)."""
    term = q.strip()
    name = func.lower(BvlCrop.name)
    rows = await session.scalars(
        select(BvlCrop)
        .where(
            or_(
                name.contains(term.lower(), autoescape=True),
                BvlCrop.code.startswith(term.upper(), autoescape=True),
            ),
            # The list also holds placeholders that no plot could carry.
            BvlCrop.code.regexp_match(EPPO_PATTERN),
        )
        .order_by(name.startswith(term.lower(), autoescape=True).desc(), name)
        .limit(SEARCH_LIMIT)
    )
    return [BvlCropOut(code=c.code, name=c.name) for c in rows]


# --- farm products ------------------------------------------------------------------


class ProductOut(BaseModel):
    id: uuid.UUID
    kind: ProductKind
    name: str
    registration_number: str | None
    manufacturer: str | None
    unit: ProductUnit
    package_size: float | None
    density_kg_per_l: float | None
    source: ProductSource
    approval_status: ApprovalStatus | None
    authorized_until: date | None
    use_by: date | None
    active_substances: list[dict[str, Any]]
    restrictions: list[dict[str, Any]]
    uses: list[dict[str, Any]]
    bvl_synced_at: datetime | None
    notes: str | None
    active: bool
    version: int
    updated_at: datetime


class ProductFromBvl(BaseModel):
    registration_number: str = Field(min_length=1, max_length=16)
    # Defaults: the BVL name and the unit of the doses.
    name: str | None = Field(default=None, min_length=1, max_length=200)
    unit: ProductUnit | None = None
    package_size: PackageSize | None = None
    notes: str | None = Field(default=None, max_length=5000)


class ProductCreate(BaseModel):
    kind: ProductKind
    name: str = Field(min_length=1, max_length=200)
    unit: ProductUnit
    package_size: PackageSize | None = None
    density_kg_per_l: Density | None = None
    registration_number: str | None = Field(default=None, min_length=1, max_length=16)
    manufacturer: str | None = Field(default=None, max_length=200)
    notes: str | None = Field(default=None, max_length=5000)

    @model_validator(mode="after")
    def _ppp_needs_registration(self) -> "ProductCreate":
        # Mandatory record field for plant protection (docs/SPEC.md §8, rule 8).
        if self.kind == ProductKind.ppp and not self.registration_number:
            raise ValueError("registration_number is required for plant protection products")
        return self


class ProductUpdate(BaseModel):
    version: int
    name: str | None = Field(default=None, min_length=1, max_length=200)
    unit: ProductUnit | None = None
    package_size: PackageSize | None = None
    density_kg_per_l: Density | None = None
    manufacturer: str | None = Field(default=None, max_length=200)
    notes: str | None = Field(default=None, max_length=5000)
    active: bool | None = None


def _product_out(p: Product) -> ProductOut:
    return ProductOut.model_validate(p, from_attributes=True)


async def _commit_product(session: SessionDep, product: Product) -> ProductOut:
    try:
        await session.commit()
    except IntegrityError as exc:
        await session.rollback()
        raise ApiError(status.HTTP_409_CONFLICT, "product_exists") from exc
    await session.refresh(product)
    return _product_out(product)


@router.get("/products")
async def list_products(
    _: AdminDep, session: SessionDep, include_inactive: bool = False
) -> list[ProductOut]:
    query = select(Product).order_by(func.lower(Product.name))
    if not include_inactive:
        query = query.where(Product.active)
    return [_product_out(p) for p in await session.scalars(query)]


@router.post("/products/from-bvl", status_code=status.HTTP_201_CREATED)
async def add_bvl_product(body: ProductFromBvl, _: AdminDep, session: SessionDep) -> ProductOut:
    bvl = await session.get(BvlProduct, body.registration_number)
    if bvl is None:
        raise ApiError(status.HTTP_422_UNPROCESSABLE_CONTENT, "bvl_product_not_found")
    ctx = await service.farm_context(session)
    values = service.product_values(bvl, ctx)
    product = Product(
        # Adjuvants are no plant protection products; "other" keeps older apps working (ADR-076).
        kind=ProductKind.other if bvl.adjuvant else ProductKind.ppp,
        name=body.name or bvl.name,
        registration_number=bvl.registration_number,
        manufacturer=bvl.manufacturer,
        unit=body.unit
        or reference.unit_for(d for u in values["uses"] or bvl.uses for d in u["doses"]),
        source=ProductSource.bvl,
        package_size=body.package_size,
        notes=body.notes,
    )
    service.apply_values(product, values)
    session.add(product)
    return await _commit_product(session, product)


@router.post("/products", status_code=status.HTTP_201_CREATED)
async def create_product(body: ProductCreate, _: AdminDep, session: SessionDep) -> ProductOut:
    product = Product(**body.model_dump(), source=ProductSource.manual)
    session.add(product)
    return await _commit_product(session, product)


@router.patch("/products/{product_id}")
async def update_product(
    product_id: uuid.UUID, body: ProductUpdate, _: AdminDep, session: SessionDep
) -> ProductOut:
    product = await session.get(Product, product_id)
    if product is None:
        raise ApiError(status.HTTP_404_NOT_FOUND, "product_not_found")
    if product.version != body.version:
        raise ApiError(status.HTTP_409_CONFLICT, "version_conflict")
    for field in ("name", "unit", "active"):
        value = getattr(body, field)
        if value is not None:
            setattr(product, field, value)
    for field in ("package_size", "density_kg_per_l", "manufacturer", "notes"):
        if field in body.model_fields_set:
            setattr(product, field, getattr(body, field))
    if body.active and product.source == ProductSource.bvl:
        # Reactivated: catch up with the BVL data of the time it was inactive.
        await session.flush()
        bvl = await session.get(BvlProduct, product.registration_number)
        service.apply_values(
            product, service.product_values(bvl, await service.farm_context(session))
        )
    return await _commit_product(session, product)
