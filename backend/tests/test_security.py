import uuid
from datetime import UTC, datetime, timedelta

import pytest

from app.auth.rate_limit import RateLimiter
from app.auth.security import (
    AccessClaims,
    TokenExpiredError,
    TokenInvalidError,
    create_access_token,
    decode_access_token,
    hash_password,
    make_refresh_token,
    parse_refresh_token,
    verify_password,
)
from app.ids import is_uuid7, uuid7
from app.models import UserRole

SECRET = "s" * 32


def test_uuid7_has_version_and_sorts_by_time() -> None:
    first = uuid7()
    later = [uuid7() for _ in range(5)]

    assert is_uuid7(first)
    assert not is_uuid7(uuid.uuid4())
    # Millisecond prefix: ids created later never sort before the first one.
    assert all(u.int >> 80 >= first.int >> 80 for u in later)


def test_password_hash_is_argon2id_and_verifies() -> None:
    hashed = hash_password("correct horse battery")

    assert hashed.startswith("$argon2id$")
    assert verify_password(hashed, "correct horse battery")
    assert not verify_password(hashed, "wrong")
    assert not verify_password(None, "anything")


def test_refresh_token_roundtrip() -> None:
    device_id = uuid7()
    token, token_hash = make_refresh_token(device_id)

    assert parse_refresh_token(token) == (device_id, token_hash)
    assert parse_refresh_token("not-a-token") is None


def test_access_token_roundtrip_and_expiry() -> None:
    claims = AccessClaims(user_id=uuid7(), device_id=uuid7(), role=UserRole.staff)

    assert decode_access_token(create_access_token(claims, SECRET, 60), SECRET) == claims

    expired = create_access_token(claims, SECRET, 60, now=datetime.now(UTC) - timedelta(hours=1))
    with pytest.raises(TokenExpiredError):
        decode_access_token(expired, SECRET)
    with pytest.raises(TokenInvalidError):
        decode_access_token(create_access_token(claims, "o" * 32, 60), SECRET)


def test_rate_limiter_sliding_window() -> None:
    limiter = RateLimiter(limit=2, window_s=60)

    assert limiter.allow("a", now=0)
    assert limiter.allow("a", now=1)
    assert not limiter.allow("a", now=2)
    assert limiter.allow("b", now=2)
    assert limiter.allow("a", now=61)
