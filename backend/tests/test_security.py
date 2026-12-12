import uuid
from datetime import UTC, datetime, timedelta

import pytest
from httpx import AsyncClient
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker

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
from tests.conftest import AdminLogin, bearer, create_user, enroll, enrollment_token
from tests.test_weingut_sync import weingut_module_on  # noqa: F401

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


def test_rate_limiter_forgets_idle_clients() -> None:
    limiter = RateLimiter(limit=2, window_s=60)
    for i in range(RateLimiter.SWEEP_EVERY - 1):
        assert limiter.allow(f"ip-{i}", now=0.0)
    # The sweep runs on the next call; everyone above is idle by then.
    assert limiter.allow("late", now=120.0)
    assert set(limiter._hits) == {"late"}


async def test_the_imac_device_reads_but_only_writes_the_weingut_sync(
    client: AsyncClient, admin: AdminLogin, sessionmaker: async_sessionmaker[AsyncSession]
) -> None:
    """A copied settings file of the iMac must not create users or devices (ADR-064)."""
    user = await create_user(sessionmaker, UserRole.admin)
    enrolled = await enroll(client, await enrollment_token(client, admin, user.id), "macos")
    assert enrolled.status_code == 200, enrolled.text
    headers = bearer(enrolled.json()["access_token"])

    assert (await client.get("/api/v1/admin/users", headers=headers)).status_code == 200
    assert (await client.get("/api/v1/admin/weingut/status", headers=headers)).status_code == 200
    created = await client.post(
        "/api/v1/admin/users",
        json={"username": "eindringling", "display_name": "X", "role": "admin"},
        headers=headers,
    )
    assert created.status_code == 403
    assert created.json()["code"] == "device_read_only"
    token = await client.post(f"/api/v1/admin/users/{user.id}/enrollment-tokens", headers=headers)
    assert token.status_code == 403
    pushed = await client.post("/api/v1/sync/push", json={"changes": []}, headers=headers)
    assert pushed.status_code == 403
