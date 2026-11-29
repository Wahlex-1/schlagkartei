"""Fixed comparison values in AKh/ha per pass, field time without travel (ADR-059).

thesis: measured means of two farms in the Southern Palatinate over one vegetation
period (Masterarbeit „Digitale Schlagkarteisysteme im Weinbau als Grundlage für
belastbare betriebliche Kennzahlen“, Weincampus Neustadt 2026, table 11).
ktbl: KTBL-Datensammlung Weinbau und Kellerwirtschaft (Becker et al., 2017) as
quoted there, for standard conditions: row length 100 m, plot 0.2 ha, vine
spacing 1 m, 1 km from the yard.
"""

from dataclasses import dataclass


@dataclass(frozen=True)
class Reference:
    # Means of farm a and farm c; None where the farm did not record the work.
    thesis: tuple[float | None, float | None]
    ktbl_min: float | None = None
    ktbl_max: float | None = None
    # What the KTBL value assumes, in German (shown as written).
    ktbl_note: str | None = None


REFERENCES: dict[str, Reference] = {
    "plant_protection": Reference(
        (0.36, 0.44), 1.5, 1.5, "Überzeilen-/Recyclinggerät, 4 Teilbreiten"
    ),
    "tillage": Reference((3.39, 0.66), 4.0, 4.0, "Kreiselegge, eine Durchfahrt, 2 m Gasse"),
    "hedging": Reference((0.66, 0.58), 2.5, 2.5, "Laubschneidegerät zweiseitig"),
    "leaf_removal_machine": Reference((1.12, 1.80), 4.0, 4.0, "Entblätterer zweiseitig"),
    "rotary_tillage": Reference((None, 0.65)),
    "mulching": Reference((0.56, 0.71)),
    # KTBL 15-20 AKh/ha for three passes by hand.
    "tucking": Reference((4.91, 6.13), 5.0, 6.7, "Handverfahren, je Durchgang"),
    "pruning": Reference((13.38, 9.98), 25.0, 40.0, "Anschneiden mit Elektro-/Druckluftschere"),
    "wood_removal": Reference((19.29, None), 30.0, 50.0, "Ausheben von Hand"),
    "tying": Reference((12.94, None), 20.0, 40.0, "Biegen"),
    "trunk_cleaning": Reference((1.53, 1.73)),
    "shoot_thinning": Reference((None, 4.66), 10.0, 25.0, "Ausbrechen, je nach Sorte"),
}
