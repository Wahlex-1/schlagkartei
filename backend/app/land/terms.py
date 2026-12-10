"""Running time and rent of a lease (ADR-089); derived, never stored."""

from dataclasses import dataclass
from datetime import date, timedelta
from decimal import Decimal
from enum import StrEnum

from app.models import Lease

# Ends within this many days: shown as running out.
SOON_DAYS = 365
# Rent is paid on Martini, 11 November, in most of the region.
PAYDAY = (11, 11)


class LeaseStatus(StrEnum):
    # Starts later.
    upcoming = "upcoming"
    running = "running"
    # Ends within a year and does not renew by itself.
    ending = "ending"
    # The agreed end has passed and it renewed silently.
    renewed = "renewed"
    ended = "ended"


@dataclass(frozen=True)
class Terms:
    status: LeaseStatus
    # Current end after silent renewals; null without an end.
    end: date | None
    # Last day to give notice before [end]; null without a notice period.
    notice_by: date | None


def _add_years(day: date, years: int) -> date:
    try:
        return day.replace(year=day.year + years)
    except ValueError:  # 29 February
        return day.replace(year=day.year + years, day=28)


def _sub_months(day: date, months: int) -> date:
    total = day.year * 12 + day.month - 1 - months
    year, month = divmod(total, 12)
    for d in (day.day, 30, 29, 28):
        try:
            return date(year, month + 1, d)
        except ValueError:
            continue
    raise AssertionError  # pragma: no cover


def terms(lease: Lease, today: date) -> Terms:
    end = lease.ends_on
    renewed = False
    if end is not None and end < today and lease.renews_years:
        while end < today:
            end = _add_years(end, lease.renews_years)
        renewed = True
    notice_by = _sub_months(end, lease.notice_months) if end and lease.notice_months else None
    if lease.starts_on is not None and lease.starts_on > today:
        status = LeaseStatus.upcoming
    elif end is not None and end < today:
        status = LeaseStatus.ended
    elif renewed:
        status = LeaseStatus.renewed
    elif end is not None and not lease.renews_years and end <= today + timedelta(days=SOON_DAYS):
        status = LeaseStatus.ending
    else:
        status = LeaseStatus.running
    return Terms(status=status, end=end, notice_by=notice_by)


def yearly_rent(lease: Lease, parcel_area_m2: Decimal | None) -> Decimal | None:
    """Rent per year: as agreed, else the rate per Ar times the leased area."""
    if lease.rent_per_year is not None:
        return lease.rent_per_year
    area = lease.leased_area_m2 if lease.leased_area_m2 is not None else parcel_area_m2
    if lease.rent_per_a is None or area is None:
        return None
    return (lease.rent_per_a * area / 100).quantize(Decimal("0.01"))


def next_payday(today: date) -> date:
    month, day = PAYDAY
    this_year = date(today.year, month, day)
    return this_year if this_year >= today else date(today.year + 1, month, day)


def due_on(lease: Lease, payday: date) -> bool:
    """Whether the lease runs on [payday], so its rent is owed then."""
    if lease.starts_on is not None and lease.starts_on > payday:
        return False
    return terms(lease, payday).status != LeaseStatus.ended
