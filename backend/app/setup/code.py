"""One-time setup code for the first farm manager (ADR-092).

infra/install.sh creates it at the end and shows a link with it; cloud-init can bring
its own. Only its hash is stored, it expires after a week (ADR-100) and is deleted as soon as a
farm manager exists.
"""

import hmac
import secrets
from datetime import UTC, datetime, timedelta

from pydantic import BaseModel
from sqlalchemy import delete, func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.auth.security import hash_token
from app.models import FarmSetting, User, UserRole

SETUP_CODE_KEY = "setup_code"
VALID_FOR = timedelta(days=7)
# A code chosen by hand (cloud-init) must be at least this long.
MIN_LENGTH = 12


class StoredCode(BaseModel):
    hash: str
    expires_at: datetime


class SetupClosed(Exception):
    """A farm manager exists already; setup codes are no longer accepted."""


async def has_admin(session: AsyncSession) -> bool:
    count = await session.scalar(
        select(func.count()).select_from(User).where(User.role == UserRole.admin)
    )
    return bool(count)


async def create(
    session: AsyncSession, code: str | None = None, now: datetime | None = None
) -> tuple[str, datetime]:
    """Stores a new code, replacing an older one; the caller commits."""
    if await has_admin(session):
        raise SetupClosed
    code = code or secrets.token_urlsafe(18)
    if len(code) < MIN_LENGTH:
        raise ValueError(f"code shorter than {MIN_LENGTH} characters")
    expires_at = (now or datetime.now(UTC)) + VALID_FOR
    value = StoredCode(hash=hash_token(code), expires_at=expires_at).model_dump(mode="json")
    row = await session.scalar(select(FarmSetting).where(FarmSetting.key == SETUP_CODE_KEY))
    if row is None:
        session.add(FarmSetting(key=SETUP_CODE_KEY, value=value))
    else:
        row.value = value
    return code, expires_at


async def check(session: AsyncSession, code: str, now: datetime | None = None) -> bool:
    row = await session.scalar(select(FarmSetting).where(FarmSetting.key == SETUP_CODE_KEY))
    if row is None:
        return False
    stored = StoredCode.model_validate(row.value)
    if stored.expires_at <= (now or datetime.now(UTC)):
        return False
    return hmac.compare_digest(stored.hash, hash_token(code))


async def remove(session: AsyncSession) -> None:
    await session.execute(delete(FarmSetting).where(FarmSetting.key == SETUP_CODE_KEY))
