"""Machine rate per hour from fixed and running costs (docs/SPEC.md §9, ADR-077).

As taught in farm cost accounting:

    depreciation   = (A - RV) / n
    interest       = (A + RV) / 2 * i          (average capital tied up)
    housing        = housing % of A, or a fixed amount per year
    insurance      = insurance % of A, or a fixed amount per year
    fixed per year = sum of the above

    running per h  = repairs + l/h * diesel + l/h * oil share * oil price
    rate per h     = fixed per year / planned hours per year + running per h

A purchase price, a service life and the planned hours are needed; without them
there is no rate. Values the machine leaves empty come from the farm's defaults;
fuel and repairs only have defaults for tractors.
"""

from dataclasses import dataclass
from decimal import Decimal

from app.models import CostDefaults, Machine, MachineKind

HUNDRED = Decimal(100)


@dataclass(frozen=True)
class MachineCosts:
    depreciation: Decimal
    interest: Decimal
    housing: Decimal
    insurance: Decimal
    repair_per_h: Decimal
    fuel_l_per_h: Decimal
    # Diesel and lubricating oil per hour.
    fuel_per_h: Decimal
    annual_hours: int

    @property
    def fixed_per_year(self) -> Decimal:
        return self.depreciation + self.interest + self.housing + self.insurance

    @property
    def running_per_h(self) -> Decimal:
        return self.repair_per_h + self.fuel_per_h

    @property
    def rate(self) -> Decimal:
        return self.fixed_per_year / self.annual_hours + self.running_per_h

    def total(self, hours: Decimal, share_of_year: Decimal) -> Decimal:
        """Fixed costs of the part of the year plus running costs of the hours worked."""
        return self.fixed_per_year * share_of_year + self.running_per_h * hours


def machine_costs(m: Machine, d: CostDefaults) -> MachineCosts | None:
    price, life, hours = m.purchase_price, m.service_life_years, m.annual_hours
    if price is None or not life or not hours:
        return None
    residual = m.residual_value or Decimal(0)
    tractor = m.kind == MachineKind.tractor
    fuel = m.fuel_l_per_h
    if fuel is None:
        fuel = d.tractor_fuel_l_per_h if tractor else Decimal(0)
    repair = m.repair_per_h
    if repair is None:
        repair = d.tractor_repair_per_h if tractor else Decimal(0)
    return MachineCosts(
        depreciation=(price - residual) / life,
        interest=(price + residual) / 2 * d.interest_pct / HUNDRED,
        housing=(
            m.housing_per_year
            if m.housing_per_year is not None
            else price * d.housing_pct / HUNDRED
        ),
        insurance=(
            m.insurance_per_year
            if m.insurance_per_year is not None
            else price * d.insurance_pct / HUNDRED
        ),
        repair_per_h=repair,
        fuel_l_per_h=fuel,
        fuel_per_h=fuel * d.diesel_price + fuel * d.oil_share_pct / HUNDRED * d.oil_price,
        annual_hours=hours,
    )
