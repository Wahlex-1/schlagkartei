"""When a farm sends its quarterly dataset (ADR-058).

Every farm gets a fixed day within the first six weeks of a quarter and a fixed
time between 01:00 and 05:00, both derived from its participant id, so the
datasets of many farms arrive spread out. A failed attempt is repeated the next
day at the same time.
"""

import hashlib
import uuid
from datetime import date, datetime, time, timedelta
from zoneinfo import ZoneInfo

BERLIN = ZoneInfo("Europe/Berlin")
SPREAD_DAYS = 42
SPREAD_MINUTES = 4 * 60
FIRST_HOUR = 1

Quarter = tuple[int, int]


def quarter_of(day: date) -> Quarter:
    return day.year, (day.month - 1) // 3 + 1


def label(quarter: Quarter) -> str:
    return f"{quarter[0]}-Q{quarter[1]}"


def first_day(quarter: Quarter) -> date:
    return date(quarter[0], 3 * quarter[1] - 2, 1)


def next_quarter(quarter: Quarter) -> Quarter:
    year, q = quarter
    return (year + 1, 1) if q == 4 else (year, q + 1)


def previous_quarter(quarter: Quarter) -> Quarter:
    year, q = quarter
    return (year - 1, 4) if q == 1 else (year, q - 1)


def quarters_between(first: Quarter, last: Quarter) -> list[Quarter]:
    """Both included; empty if `first` is after `last`."""
    out = []
    while first <= last:
        out.append(first)
        first = next_quarter(first)
    return out


def _hash(participant_id: uuid.UUID) -> int:
    return int.from_bytes(hashlib.sha256(participant_id.bytes).digest()[:8], "big")


def slot_offset(participant_id: uuid.UUID) -> tuple[int, time]:
    """Day within the quarter (0-based) and time of day of this farm."""
    h = _hash(participant_id)
    minutes = (h >> 16) % SPREAD_MINUTES
    return h % SPREAD_DAYS, time(FIRST_HOUR + minutes // 60, minutes % 60)


def slot(participant_id: uuid.UUID, quarter: Quarter) -> datetime:
    """The moment this farm sends the dataset of the quarter before `quarter`."""
    days, clock = slot_offset(participant_id)
    return datetime.combine(first_day(quarter) + timedelta(days=days), clock, tzinfo=BERLIN)


def is_due(participant_id: uuid.UUID, now: datetime, last_attempt: datetime | None) -> bool:
    """Whether to try sending now; the caller checks that something is still unsent."""
    local = now.astimezone(BERLIN)
    _, clock = slot_offset(participant_id)
    today = datetime.combine(local.date(), clock, tzinfo=BERLIN)
    start = max(slot(participant_id, quarter_of(local.date())), today)
    return local >= start and (last_attempt is None or last_attempt < today)


def next_send(participant_id: uuid.UUID, now: datetime) -> datetime:
    """The regular slot of the next quarter, for display."""
    local = now.astimezone(BERLIN)
    current = slot(participant_id, quarter_of(local.date()))
    return (
        current if current > local else slot(participant_id, next_quarter(quarter_of(local.date())))
    )
