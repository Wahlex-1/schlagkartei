"""Three-way comparison of Weingut.db and the app against the last agreed state (ADR-045).

Every linked pair keeps a `base`: per field the value both sides last agreed on. A
field that differs only from the base on one side was changed there; differing on
both sides is a conflict. Without a base (first comparison) a difference cannot be
placed and is shown with both values.
"""

from dataclasses import dataclass
from enum import StrEnum
from typing import Any

Values = dict[str, Any]

_MISSING = object()


class Direction(StrEnum):
    # A field changed in Weingut.db: take it into the app?
    to_app = "to_app"
    # A field changed in the app: write it into Weingut.db?
    to_weingut = "to_weingut"
    # Both sides changed it differently.
    conflict = "conflict"
    # Different, but nothing tells which side changed (no agreed state yet).
    differs = "differs"
    # Only on one side so far.
    new_in_weingut = "new_in_weingut"
    new_in_app = "new_in_app"
    # Linked, but gone on one side.
    gone_in_weingut = "gone_in_weingut"
    gone_in_app = "gone_in_app"


@dataclass(frozen=True)
class FieldChange:
    field: str
    direction: Direction
    weingut: Any
    app: Any
    base: Any


def compare(weingut: Values, app: Values, base: Values) -> tuple[list[FieldChange], Values]:
    """Changes of one linked pair, and the base with the agreed fields brought up to date."""
    changes: list[FieldChange] = []
    agreed = dict(base)
    for field in sorted(weingut.keys() | app.keys()):
        w, a = weingut.get(field), app.get(field)
        b = base.get(field, _MISSING)
        if w == a:
            agreed[field] = w
            continue
        if b is _MISSING:
            direction = Direction.differs
        elif a == b:
            direction = Direction.to_app
        elif w == b:
            direction = Direction.to_weingut
        else:
            direction = Direction.conflict
        changes.append(FieldChange(field, direction, w, a, None if b is _MISSING else b))
    # Fields gone on both sides, e.g. a parcel removed everywhere, leave the base.
    for field in base.keys() - weingut.keys() - app.keys():
        del agreed[field]
    return changes, agreed
