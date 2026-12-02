"""Machine rate as in the course "Kostenrechnung" (exercises A1 to A4, ADR-077).

The expected figures are those of the published solutions.
"""

from decimal import Decimal

import pytest

from app.models import CostDefaults, Machine, MachineKind
from app.reports.machine_rate import machine_costs


def course_defaults(**changes: object) -> CostDefaults:
    values: dict[str, object] = {
        "diesel_price": Decimal("1.30"),
        "oil_share_pct": Decimal(1),
        "oil_price": Decimal(3),
        "interest_pct": Decimal(5),
        "housing_pct": Decimal(1),
        "insurance_pct": Decimal("0.5"),
        "tractor_fuel_l_per_h": Decimal(6),
        "tractor_repair_per_h": Decimal(4),
    }
    return CostDefaults(**(values | changes))


def tractor(price: int, residual: int, life: int, hours: int, **more: object) -> Machine:
    return Machine(
        name="Schlepper",
        kind=MachineKind.tractor,
        purchase_price=Decimal(price),
        residual_value=Decimal(residual),
        service_life_years=life,
        annual_hours=hours,
        **more,
    )


def test_a1_tractor_at_400_hours() -> None:
    c = machine_costs(tractor(80000, 25000, 10, 400), course_defaults())
    assert c is not None
    assert c.depreciation == 5500
    assert c.interest == 2625
    assert c.insurance == 400
    assert c.housing == 800
    assert c.fixed_per_year == 9325
    assert c.fuel_per_h == Decimal("7.98")
    assert c.running_per_h == Decimal("11.98")
    assert c.rate == pytest.approx(Decimal("35.2925"))


@pytest.mark.parametrize(("hours", "rate"), [(200, "58.605"), (600, "27.52166")])
def test_a1_the_rate_falls_with_the_hours(hours: int, rate: str) -> None:
    c = machine_costs(tractor(80000, 25000, 10, hours), course_defaults())
    assert c is not None
    assert float(c.rate) == pytest.approx(float(rate), abs=1e-4)


def test_a1_fourteen_years_and_a_lower_residual_value() -> None:
    c = machine_costs(tractor(80000, 18000, 14, 400), course_defaults())
    assert c is not None
    assert float(c.fixed_per_year) == pytest.approx(8078.5714, abs=1e-3)
    assert float(c.rate) == pytest.approx(32.1764, abs=1e-3)


def test_a2_second_tractor_of_farm_b() -> None:
    c = machine_costs(tractor(50000, 15000, 10, 300), course_defaults())
    assert c is not None
    assert c.fixed_per_year == 5875
    assert float(c.total(Decimal(300), Decimal(1))) == pytest.approx(9469)


def test_a3_old_tractor_with_fixed_housing_and_insurance() -> None:
    old = tractor(15000, 0, 10, 100, housing_per_year=Decimal(450), insurance_per_year=Decimal(200))
    c = machine_costs(old, course_defaults())
    assert c is not None
    assert c.fixed_per_year == 2525
    assert float(c.rate) == pytest.approx(37.23)


def test_a4_repaired_old_tractor() -> None:
    # Value before the repair plus the repair, written off over the three years left.
    old = tractor(
        7000,
        0,
        3,
        300,
        housing_per_year=Decimal(450),
        insurance_per_year=Decimal(225),
        repair_per_h=Decimal(3),
    )
    c = machine_costs(old, course_defaults())
    assert c is not None
    assert float(c.depreciation) == pytest.approx(2333.333, abs=1e-3)
    assert c.interest == 175
    assert float(c.total(Decimal(300), Decimal(1))) == pytest.approx(6477.333, abs=1e-3)


def test_implements_use_no_tractor_defaults() -> None:
    mulcher = Machine(
        name="Mulcher",
        kind=MachineKind.implement,
        purchase_price=Decimal(10000),
        service_life_years=10,
        annual_hours=200,
    )
    c = machine_costs(mulcher, course_defaults())
    assert c is not None
    assert c.fuel_per_h == 0
    assert c.repair_per_h == 0
    # 1000 depreciation + 250 interest + 100 housing + 50 insurance.
    assert c.rate == Decimal("7")


def test_no_rate_without_price_life_and_hours() -> None:
    assert machine_costs(Machine(name="x", kind=MachineKind.tractor), course_defaults()) is None
