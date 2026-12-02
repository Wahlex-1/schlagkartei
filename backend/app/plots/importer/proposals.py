"""Plots proposed from the FNN and the Weinbaukartei, and creating the chosen ones (ADR-057).

Arable land: one plot per FNN plot ("Schlag"), with the crop of this and the previous
year. Vineyards: one plot per vine area of the Weinbaukartei (parcel x variety x
planting); areas of the same variety, rootstock and planting year on neighbouring
parcels become one plot. Without a Weinbaukartei the vineyard plots of the FNN are
proposed, without variety. Parcels already in a current plot are left out, so a later
application only brings what is new.
"""

import uuid
from collections import Counter, defaultdict
from collections.abc import Iterable
from datetime import date
from decimal import Decimal
from typing import Literal

from fastapi import status
from pydantic import BaseModel, Field
from sqlalchemy import bindparam, select, text
from sqlalchemy.ext.asyncio import AsyncSession

from app.errors import ApiError
from app.models import CadastralParcel, District, Plot, PlotCrop, PlotParcel, Variety
from app.models.plots import PlotKind, VarietyColor
from app.plots import service
from app.plots.importer import varieties
from app.plots.importer.fnn import FnnParcel, FnnResult
from app.plots.importer.wip import WipParcel, WipResult

VINE_CODE = "843"
# Share and official area differing by up to this much are rounding, not a partial parcel.
_ROUNDING_M2 = Decimal(10)
# Parcels at most this far apart count as neighbours (EPSG:25832, metres).
_NEIGHBOUR_M = 1.0

# Crop codes of the joint application (Nutzungscodes) with the BVL crop (EPPO code).
CROPS: dict[str, tuple[str, str]] = {
    "112": ("TRZDW", "Winterhartweizen"),
    "113": ("TRZDS", "Sommerhartweizen"),
    "115": ("TRZAW", "Winterweichweizen"),
    "116": ("TRZAS", "Sommerweichweizen"),
    "121": ("SECCW", "Winterroggen"),
    "131": ("HORVW", "Wintergerste"),
    "132": ("HORVS", "Sommergerste"),
    "142": ("AVESW", "Winterhafer"),
    "143": ("AVESA", "Sommerhafer"),
    "156": ("TTLWI", "Wintertriticale"),
    "171": ("ZEAMX", "Mais"),
    "210": ("PIBST", "Erbse"),
    "220": ("VICFM", "Ackerbohne"),
    "311": ("BRSNW", "Winterraps"),
    "312": ("BRSNS", "Sommerraps"),
    "411": ("ZEAMX", "Silomais"),
    "422": ("NNKGS", "Kleegras"),
    "423": ("MEDSA", "Luzerne"),
    "451": ("NNNFW", "Wiesen"),
    "452": ("NNNFW", "Mähweiden"),
    "453": ("NNNFW", "Weiden"),
    "459": ("NNNFW", "Grünland"),
    "602": ("SOLTU", "Kartoffeln"),
    "603": ("BEAVA", "Zuckerrüben"),
}

Warning = Literal[
    "parcel_not_in_cadastre",
    "partial_parcel",
    "parcel_taken",
    "variety_new",
    "variety_colour_unknown",
    "variety_missing",
    "crop_unknown",
    "no_geometry",
    "vine_cleared",
]


class ProposedParcel(BaseModel):
    district_number: str = Field(max_length=8)
    district: str | None = Field(default=None, max_length=200)
    flur: int | None = Field(default=None, ge=0)
    parcel_number: str = Field(max_length=32)
    cadastral_parcel_id: str | None = Field(default=None, max_length=20)
    share_m2: Decimal = Field(gt=0, max_digits=12, decimal_places=1)
    parcel_area_m2: Decimal | None = None
    owned: bool | None = None
    site_name: str | None = Field(default=None, max_length=200)
    # Name of the current plot the parcel belongs to; such parcels are not created.
    taken_by: str | None = None


class ProposedCrop(BaseModel):
    season: int = Field(ge=1900, le=2100)
    crop_eppo_code: str = Field(pattern=r"^[0-9A-Z]{5,6}$")
    crop_name: str = Field(min_length=1, max_length=200)


class Proposal(BaseModel):
    key: str
    kind: PlotKind
    name: str = Field(min_length=1, max_length=200)
    field_name: str | None = Field(default=None, max_length=200)
    variety: str | None = Field(default=None, max_length=100)
    variety_is_new: bool = False
    variety_red: bool | None = None
    rootstock: str | None = Field(default=None, max_length=100)
    planting_year: int | None = Field(default=None, ge=1900, le=2100)
    crops: list[ProposedCrop] = Field(default_factory=list, max_length=10)
    parcels: list[ProposedParcel] = Field(min_length=1, max_length=200)
    notes: str | None = Field(default=None, max_length=5000)
    warnings: list[Warning] = Field(default_factory=list)
    # False when nothing of it can be created (all parcels taken, no outline).
    creatable: bool = True

    @property
    def area_m2(self) -> Decimal:
        return sum((p.share_m2 for p in self.parcels if p.taken_by is None), Decimal(0))


class ImportPreview(BaseModel):
    fnn_year: int | None
    wip_year: int | None
    proposals: list[Proposal]
    # Uses of the FNN that do not become plots, e.g. "981 Hof-, Wege- und Gebäudefläche".
    skipped_uses: list[str]
    # Districts fetched from the WFS for this preview (names) and those that failed
    # (numbers), ADR-071.
    loaded_districts: list[str] = []
    failed_districts: list[str] = []


class _Context:
    """Cadastre, districts and current plots for the parcels of the documents."""

    def __init__(self) -> None:
        self.parcels: dict[tuple[str, str], CadastralParcel] = {}
        self.districts: dict[str, str] = {}
        self.taken: dict[tuple[str, str], str] = {}
        self.neighbours: set[tuple[str, str]] = set()
        self.varieties: list[str] = []
        self.plot_names: set[str] = set()

    @classmethod
    async def load(cls, session: AsyncSession, keys: set[tuple[str, str]]) -> "_Context":
        ctx = cls()
        by_district: dict[str, list[str]] = defaultdict(list)
        for district, label in keys:
            by_district[district].append(label)
        for district, labels in by_district.items():
            found, _ = await service.find_parcels(session, district, labels)
            for parcel in found:
                ctx.parcels[(district, parcel.label)] = parcel
        ctx.districts = {
            d.number: d.name
            for d in await session.scalars(select(District).where(District.number.in_(by_district)))
        }
        rows = await session.execute(
            select(PlotParcel.district_number, PlotParcel.parcel_number, Plot.name)
            .join(Plot, Plot.id == PlotParcel.plot_id)
            .where(PlotParcel.active, Plot.active, Plot.valid_to.is_(None))
        )
        ctx.taken = {(d, n): name for d, n, name in rows}
        ids = [p.id for p in ctx.parcels.values()]
        if ids:
            pairs = await session.execute(
                text(
                    "SELECT a.id, b.id FROM cadastral_parcels a JOIN cadastral_parcels b "
                    "ON a.id < b.id AND ST_DWithin(ST_Transform(a.geometry, 25832), "
                    "ST_Transform(b.geometry, 25832), :distance) "
                    "WHERE a.id IN :ids AND b.id IN :ids"
                ).bindparams(bindparam("ids", expanding=True)),
                {"ids": ids, "distance": _NEIGHBOUR_M},
            )
            for a, b in pairs:
                ctx.neighbours.add((a, b))
                ctx.neighbours.add((b, a))
        ctx.varieties = list(await session.scalars(select(Variety.name).where(Variety.active)))
        ctx.plot_names = set(
            await session.scalars(select(Plot.name).where(Plot.active, Plot.valid_to.is_(None)))
        )
        return ctx

    def parcel(
        self,
        district_number: str,
        flur: int,
        label: str,
        share: Decimal,
        *,
        district: str | None = None,
        owned: bool | None = None,
        site: str | None = None,
    ) -> ProposedParcel:
        found = self.parcels.get((district_number, label))
        if found is not None and abs(found.area_m2_official - share) <= _ROUNDING_M2:
            share = found.area_m2_official
        return ProposedParcel(
            district_number=district_number,
            district=self.districts.get(district_number, district),
            flur=found.flur if found else flur,
            parcel_number=label,
            cadastral_parcel_id=found.id if found else None,
            share_m2=share,
            parcel_area_m2=found.area_m2_official if found else None,
            owned=owned,
            site_name=site or None,
            taken_by=self.taken.get((district_number, label)),
        )

    def adjacent(self, a: ProposedParcel, b: ProposedParcel) -> bool:
        if (a.district_number, a.parcel_number) == (b.district_number, b.parcel_number):
            return True
        return (
            a.cadastral_parcel_id is not None
            and b.cadastral_parcel_id is not None
            and (a.cadastral_parcel_id, b.cadastral_parcel_id) in self.neighbours
        )


def _finish(p: Proposal) -> Proposal:
    """Warnings and whether it can be created, from its parcels."""
    free = [x for x in p.parcels if x.taken_by is None]
    warnings = set(p.warnings)
    if any(x.taken_by for x in p.parcels):
        warnings.add("parcel_taken")
    if any(x.cadastral_parcel_id is None for x in free):
        warnings.add("parcel_not_in_cadastre")
    if any(x.parcel_area_m2 is not None and x.share_m2 < x.parcel_area_m2 - 1 for x in free):
        warnings.add("partial_parcel")
    if free and not any(x.cadastral_parcel_id for x in free):
        warnings.add("no_geometry")
    p.warnings = sorted(warnings)
    p.creatable = bool(free) and any(x.cadastral_parcel_id for x in free)
    return p


def _main_field(parcels: Iterable[tuple[str | None, Decimal]]) -> str | None:
    weight: Counter[str] = Counter()
    for name, share in parcels:
        if name:
            weight[name] += int(share)
    return weight.most_common(1)[0][0] if weight else None


def _crop(code: str, season: int) -> ProposedCrop | None:
    known = CROPS.get(code)
    if known is None:
        return None
    return ProposedCrop(season=season, crop_eppo_code=known[0], crop_name=known[1])


def _arable(fnn: FnnResult, ctx: _Context) -> tuple[list[Proposal], list[str]]:
    proposals, skipped = [], []
    year = fnn.year or date.today().year
    for plot in fnn.plots:
        code = int(plot.crop_code) if plot.crop_code.isdigit() else 0
        if plot.crop_code == VINE_CODE or not plot.parcels:
            continue
        if not 100 <= code < 800:
            skipped.append(f"{plot.crop_code} {plot.crop_name}")
            continue
        parcels = [
            ctx.parcel(f.district_number, f.flur, f.label, f.claimed_m2, owned=f.owned, site=None)
            for f in plot.parcels
        ]
        crops = [
            c
            for c in (
                _crop(plot.crop_code_prev, year - 1),
                _crop(plot.crop_code, year),
            )
            if c is not None
        ]
        field_name = _main_field((f.site, f.claimed_m2) for f in plot.parcels)
        p = Proposal(
            key=f"fnn-{plot.number}",
            kind=PlotKind.arable,
            name=field_name or f"Schlag {plot.number}",
            field_name=field_name,
            crops=crops,
            parcels=parcels,
            notes=f"Aus dem FNN {fnn.year}, Schlag {plot.number}" if fnn.year else None,
            warnings=["crop_unknown"] if len(crops) < 2 else [],
        )
        proposals.append(_finish(p))
    return proposals, sorted(set(skipped))


def _fnn_vineyards(fnn: FnnResult, ctx: _Context) -> list[Proposal]:
    out = []
    for plot in fnn.plots:
        if plot.crop_code != VINE_CODE or not plot.parcels:
            continue
        field_name = _main_field((f.site, f.claimed_m2) for f in plot.parcels)
        out.append(
            _finish(
                Proposal(
                    key=f"fnn-{plot.number}",
                    kind=PlotKind.vineyard,
                    name=field_name or f"Schlag {plot.number}",
                    field_name=field_name,
                    parcels=[
                        ctx.parcel(f.district_number, f.flur, f.label, f.claimed_m2, owned=f.owned)
                        for f in plot.parcels
                    ],
                    notes=f"Aus dem FNN {fnn.year}, Schlag {plot.number}" if fnn.year else None,
                    warnings=["variety_missing"],
                )
            )
        )
    return out


def _wip_vineyards(
    wip: WipResult, fnn_parcels: dict[tuple[str, str], FnnParcel], ctx: _Context
) -> list[Proposal]:
    # One unit per vine area; units of one kind on neighbouring parcels are joined.
    units: list[tuple[WipParcel, int]] = [
        (parcel, i) for parcel in wip.parcels for i in range(len(parcel.vines))
    ]
    owned = {
        id(parcel): f.owned
        for parcel in wip.parcels
        if (f := fnn_parcels.get((parcel.district_number, parcel.label)))
    }
    proposed = {
        id(parcel): ctx.parcel(parcel.district_number, parcel.flur, parcel.label, Decimal(1))
        for parcel in wip.parcels
    }

    def kind(unit: tuple[WipParcel, int]) -> tuple[str, str, int | None]:
        vine = unit[0].vines[unit[1]]
        return (
            varieties.canonical(vine.variety),
            varieties.normalise(vine.rootstock),
            vine.planting_year,
        )

    root = list(range(len(units)))

    def find(i: int) -> int:
        while root[i] != i:
            root[i] = root[root[i]]
            i = root[i]
        return i

    by_kind: dict[tuple[str, str, int | None], list[int]] = defaultdict(list)
    for i, unit in enumerate(units):
        by_kind[kind(unit)].append(i)
    for members in by_kind.values():
        for a_at, a in enumerate(members):
            for b in members[a_at + 1 :]:
                pa, pb = proposed[id(units[a][0])], proposed[id(units[b][0])]
                if ctx.adjacent(pa, pb):
                    root[find(a)] = find(b)
    groups: dict[int, list[int]] = defaultdict(list)
    for i in range(len(units)):
        groups[find(i)].append(i)

    out = []
    for n, members in enumerate(sorted(groups.values(), key=min), start=1):
        first, at = units[members[0]]
        vine = first.vines[at]
        shares: dict[int, Decimal] = defaultdict(Decimal)
        order: list[WipParcel] = []
        for i in members:
            parcel, k = units[i]
            if id(parcel) not in shares:
                order.append(parcel)
            shares[id(parcel)] += Decimal(parcel.vines[k].area_m2)
        parcels = [
            ctx.parcel(
                parcel.district_number,
                parcel.flur,
                parcel.label,
                shares[id(parcel)],
                district=parcel.district,
                site=parcel.site,
                owned=owned.get(id(parcel)),
            )
            for parcel in order
        ]
        gewann = _main_field(
            (
                f.site if (f := fnn_parcels.get((p.district_number, p.parcel_number))) else None,
                p.share_m2,
            )
            for p in parcels
        )
        site = _main_field((p.site_name, p.share_m2) for p in parcels)
        field_name = gewann or site
        known = varieties.match(vine.variety, ctx.varieties)
        variety = known or vine.variety
        warnings: list[Warning] = []
        red = None
        if known is None:
            warnings.append("variety_new")
            red = varieties.is_red(vine.variety)
            if red is None:
                warnings.append("variety_colour_unknown")
        if any(units[i][0].vines[units[i][1]].cleared for i in members):
            warnings.append("vine_cleared")
        out.append(
            _finish(
                Proposal(
                    key=f"wip-{n}",
                    kind=PlotKind.vineyard,
                    name=f"{field_name} {variety}" if field_name else variety,
                    field_name=field_name,
                    variety=variety,
                    variety_is_new=known is None,
                    variety_red=red,
                    rootstock=vine.rootstock or None,
                    planting_year=vine.planting_year,
                    parcels=parcels,
                    notes=f"Aus der Weinbaukartei {wip.year}" if wip.year else None,
                    warnings=warnings,
                )
            )
        )
    return out


def _unique_names(proposals: list[Proposal], taken: set[str]) -> None:
    """Names unique among the current plots and each other: year, then a number."""
    count = Counter(p.name for p in proposals if p.creatable)
    for p in proposals:
        if count[p.name] > 1 and p.planting_year:
            p.name = f"{p.name} {p.planting_year}"
    used = set(taken)
    for p in proposals:
        if not p.creatable:
            continue
        base, n = p.name, 2
        while p.name in used:
            p.name = f"{base} ({n})"
            n += 1
        used.add(p.name)


async def build_preview(
    session: AsyncSession, fnn: FnnResult | None, wip: WipResult | None
) -> ImportPreview:
    keys: set[tuple[str, str]] = set()
    fnn_parcels: dict[tuple[str, str], FnnParcel] = {}
    for plot in fnn.plots if fnn else []:
        for f in plot.parcels:
            keys.add((f.district_number, f.label))
            fnn_parcels.setdefault((f.district_number, f.label), f)
    for parcel in wip.parcels if wip else []:
        keys.add((parcel.district_number, parcel.label))
    ctx = await _Context.load(session, keys)

    proposals: list[Proposal] = []
    skipped: list[str] = []
    if fnn is not None:
        arable, skipped = _arable(fnn, ctx)
        proposals += arable
    if wip is not None:
        proposals += _wip_vineyards(wip, fnn_parcels, ctx)
    elif fnn is not None:
        proposals += _fnn_vineyards(fnn, ctx)
    _unique_names(proposals, ctx.plot_names)
    return ImportPreview(
        fnn_year=fnn.year if fnn else None,
        wip_year=wip.year if wip else None,
        proposals=proposals,
        skipped_uses=skipped,
    )


async def apply(
    session: AsyncSession, proposals: list[Proposal], valid_from: date
) -> list[uuid.UUID]:
    """Create the chosen plots in one transaction; the caller commits."""
    known = {v.name: v for v in await session.scalars(select(Variety).where(Variety.active))}
    # Parcels of plots that existed before; several varieties on one parcel are
    # several plots of this import.
    taken = {
        (d, n)
        for d, n in await session.execute(
            select(PlotParcel.district_number, PlotParcel.parcel_number)
            .join(Plot, Plot.id == PlotParcel.plot_id)
            .where(PlotParcel.active, Plot.active, Plot.valid_to.is_(None))
        )
    }
    created = []
    for proposal in proposals:
        parcels = [p for p in proposal.parcels if p.taken_by is None]
        if any((p.district_number, p.parcel_number) in taken for p in parcels):
            raise ApiError(status.HTTP_409_CONFLICT, "parcel_taken")
        variety_id = None
        if proposal.kind == PlotKind.vineyard and proposal.variety:
            name = varieties.match(proposal.variety, list(known)) or proposal.variety
            variety = known.get(name)
            if variety is None:
                variety = Variety(
                    name=name,
                    color=VarietyColor.red if proposal.variety_red else VarietyColor.white,
                )
                session.add(variety)
                await session.flush()
                known[name] = variety
            variety_id = variety.id
        plot = Plot(
            name=proposal.name,
            field_name=proposal.field_name,
            kind=proposal.kind,
            variety_id=variety_id,
            rootstock=proposal.rootstock,
            planting_year=proposal.planting_year,
            crop_eppo_code=proposal.crops[-1].crop_eppo_code if proposal.crops else None,
            notes=proposal.notes,
            valid_from=min([valid_from, *(date(c.season, 1, 1) for c in proposal.crops)]),
        )
        await service.create_plot(
            session,
            plot,
            [
                service.ParcelInput(
                    district_number=p.district_number,
                    parcel_number=p.parcel_number,
                    cadastral_parcel_id=p.cadastral_parcel_id,
                    flur=p.flur,
                    district=p.district,
                    share_m2=p.share_m2,
                    site_name=p.site_name,
                    owned=p.owned,
                )
                for p in parcels
            ],
            None,
        )
        for crop in proposal.crops:
            session.add(
                PlotCrop(
                    plot_id=plot.id,
                    season=crop.season,
                    crop_eppo_code=crop.crop_eppo_code,
                    crop_name=crop.crop_name,
                )
            )
        created.append(plot.id)
    await session.flush()
    return created
