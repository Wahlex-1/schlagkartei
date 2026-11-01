"""Farm-wide settings, e.g. the GPS assignment parameters (docs/SPEC.md §7, ADR-035).

Master data of `admin`; every device receives them by pull. One row per key with
a JSON value validated by the API of that key.
"""

from typing import Any

from sqlalchemy import String
from sqlalchemy.dialects.postgresql import JSONB
from sqlalchemy.orm import Mapped, mapped_column

from app.models.base import Base, MasterDataMixin


class FarmSetting(MasterDataMixin, Base):
    __tablename__ = "farm_settings"

    key: Mapped[str] = mapped_column(String(64), unique=True)
    value: Mapped[dict[str, Any]] = mapped_column(JSONB)
