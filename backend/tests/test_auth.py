"""Enrollment, login, refresh and revocation (docs/SPEC.md §6, Phase 0 acceptance)."""

import uuid
from datetime import UTC, datetime, timedelta
from urllib.parse import parse_qs, urlparse

from httpx import AsyncClient
from sqlalchemy import select, update
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker

from app.models import AuthEvent, AuthEventKind, EnrollmentToken, User, UserRole
from tests.conftest import (
    AdminLogin,
    bearer,
    create_user,
    enroll,
    enrolled_device,
    enrollment_token,
)


async def test_enrollment_url_contains_server_and_token(
    client: AsyncClient, admin: AdminLogin, sessionmaker: async_sessionmaker[AsyncSession]
) -> None:
    user = await create_user(sessionmaker, UserRole.seasonal)

    response = await client.post(
        f"/api/v1/admin/users/{user.id}/enrollment-tokens", headers=admin.headers
    )

    body = response.json()
    url = urlparse(body["enroll_url"])
    assert (url.scheme, url.netloc) == ("schlagkartei", "enroll")
    assert parse_qs(url.query) == {
        "server": ["https://schlagkartei.test"],
        "token": [body["token"]],
    }


async def test_enroll_issues_tokens_for_device(
    client: AsyncClient, admin: AdminLogin, sessionmaker: async_sessionmaker[AsyncSession]
) -> None:
    body = await enrolled_device(client, admin, sessionmaker)

    assert body["refresh_token"]
    assert body["expires_in"] == 15 * 60
    assert body["user"]["role"] == "seasonal"
    me = await client.get("/api/v1/auth/me", headers=bearer(body["access_token"]))
    assert me.status_code == 200
    assert me.json()["id"] == body["user"]["id"]
    # For the farm switcher of the app (ADR-103); null until the farm has a name.
    assert "farm_name" in me.json()


async def test_enrollment_token_is_single_use(
    client: AsyncClient, admin: AdminLogin, sessionmaker: async_sessionmaker[AsyncSession]
) -> None:
    user = await create_user(sessionmaker, UserRole.staff)
    token = await enrollment_token(client, admin, user.id)

    assert (await enroll(client, token)).status_code == 200
    second = await enroll(client, token, platform="ios")

    assert second.status_code == 401
    assert second.json()["code"] == "invalid_enrollment_token"


async def test_expired_enrollment_token_is_rejected_and_logged(
    client: AsyncClient, admin: AdminLogin, sessionmaker: async_sessionmaker[AsyncSession]
) -> None:
    user = await create_user(sessionmaker, UserRole.staff)
    token = await enrollment_token(client, admin, user.id)
    async with sessionmaker() as session:
        await session.execute(
            update(EnrollmentToken)
            .where(EnrollmentToken.user_id == user.id)
            .values(expires_at=datetime.now(UTC) - timedelta(seconds=1))
        )
        await session.commit()

    response = await enroll(client, token)

    assert response.status_code == 401
    async with sessionmaker() as session:
        event = await session.scalar(
            select(AuthEvent).where(
                AuthEvent.user_id == user.id, AuthEvent.kind == AuthEventKind.enroll_failed
            )
        )
    assert event is not None
    assert event.detail == {"reason": "expired"}


async def test_refresh_rotates_token(
    client: AsyncClient, admin: AdminLogin, sessionmaker: async_sessionmaker[AsyncSession]
) -> None:
    device = await enrolled_device(client, admin, sessionmaker)
    t1 = device["refresh_token"]

    r2 = await client.post("/api/v1/auth/refresh", json={"refresh_token": t1})
    assert r2.status_code == 200
    t2 = r2.json()["refresh_token"]
    assert t2 != t1

    r3 = await client.post("/api/v1/auth/refresh", json={"refresh_token": t2})
    assert r3.status_code == 200
    # t1 is two rotations old and no longer valid.
    stale = await client.post("/api/v1/auth/refresh", json={"refresh_token": t1})
    assert stale.status_code == 401
    assert stale.json()["code"] == "invalid_token"


async def test_refresh_with_previous_token_after_lost_response_is_accepted(
    client: AsyncClient, admin: AdminLogin, sessionmaker: async_sessionmaker[AsyncSession]
) -> None:
    device = await enrolled_device(client, admin, sessionmaker)
    t1 = device["refresh_token"]
    lost = await client.post("/api/v1/auth/refresh", json={"refresh_token": t1})
    assert lost.status_code == 200  # the app never receives this response

    retry = await client.post("/api/v1/auth/refresh", json={"refresh_token": t1})

    assert retry.status_code == 200
    # The token from the lost response is superseded by the retry.
    lost_token = lost.json()["refresh_token"]
    assert (
        await client.post("/api/v1/auth/refresh", json={"refresh_token": lost_token})
    ).status_code == 401
    async with sessionmaker() as session:
        kinds = await session.scalars(
            select(AuthEvent.kind).where(AuthEvent.device_id == device["device_id"])
        )
        assert AuthEventKind.refresh_previous_token_used in set(kinds)


async def test_revoked_device_loses_access_immediately(
    client: AsyncClient, admin: AdminLogin, sessionmaker: async_sessionmaker[AsyncSession]
) -> None:
    device = await enrolled_device(client, admin, sessionmaker)

    revoke = await client.post(
        f"/api/v1/admin/devices/{device['device_id']}/revoke", headers=admin.headers
    )
    assert revoke.status_code == 200
    assert revoke.json()["revoked_at"] is not None

    me = await client.get("/api/v1/auth/me", headers=bearer(device["access_token"]))
    assert me.status_code == 401
    assert me.json() == {"code": "device_revoked"}
    refreshed = await client.post(
        "/api/v1/auth/refresh", json={"refresh_token": device["refresh_token"]}
    )
    assert refreshed.json() == {"code": "device_revoked"}


async def test_deactivating_user_revokes_all_devices(
    client: AsyncClient, admin: AdminLogin, sessionmaker: async_sessionmaker[AsyncSession]
) -> None:
    device = await enrolled_device(client, admin, sessionmaker)
    user_id = device["user"]["id"]
    users = (await client.get("/api/v1/admin/users", headers=admin.headers)).json()
    version = next(u["version"] for u in users if u["id"] == user_id)

    off = await client.patch(
        f"/api/v1/admin/users/{user_id}",
        json={"version": version, "active": False},
        headers=admin.headers,
    )
    assert off.status_code == 200
    on = await client.patch(
        f"/api/v1/admin/users/{user_id}",
        json={"version": off.json()["version"], "active": True},
        headers=admin.headers,
    )
    assert on.status_code == 200

    # Reactivation does not revive old devices; the person needs a new QR code.
    me = await client.get("/api/v1/auth/me", headers=bearer(device["access_token"]))
    assert me.json() == {"code": "device_revoked"}


async def test_deleting_user_hides_them_and_keeps_the_row(
    client: AsyncClient, admin: AdminLogin, sessionmaker: async_sessionmaker[AsyncSession]
) -> None:
    device = await enrolled_device(client, admin, sessionmaker)
    user_id = device["user"]["id"]

    deleted = await client.delete(f"/api/v1/admin/users/{user_id}", headers=admin.headers)
    assert deleted.status_code == 204

    users = (await client.get("/api/v1/admin/users", headers=admin.headers)).json()
    assert user_id not in {u["id"] for u in users}
    me = await client.get("/api/v1/auth/me", headers=bearer(device["access_token"]))
    assert me.json() == {"code": "device_revoked"}
    again = await client.delete(f"/api/v1/admin/users/{user_id}", headers=admin.headers)
    assert again.status_code == 404
    async with sessionmaker() as session:
        # Old records keep their name; the audit log tells who deleted.
        user = await session.get(User, uuid.UUID(user_id))
        assert user is not None
        assert user.deleted_at is not None
        assert not user.active
        kinds = await session.scalars(select(AuthEvent.kind).where(AuthEvent.user_id == user.id))
        assert AuthEventKind.user_deleted in set(kinds)


async def test_admin_cannot_delete_themselves(client: AsyncClient, admin: AdminLogin) -> None:
    response = await client.delete(f"/api/v1/admin/users/{admin.user_id}", headers=admin.headers)
    assert response.status_code == 409


async def test_logout_revokes_own_device(
    client: AsyncClient, admin: AdminLogin, sessionmaker: async_sessionmaker[AsyncSession]
) -> None:
    device = await enrolled_device(client, admin, sessionmaker)
    headers = bearer(device["access_token"])

    assert (await client.post("/api/v1/auth/logout", headers=headers)).status_code == 204
    assert (await client.get("/api/v1/auth/me", headers=headers)).status_code == 401


async def test_web_login_uses_http_only_refresh_cookie(
    client: AsyncClient, admin: AdminLogin
) -> None:
    response = await client.post(
        "/api/v1/auth/login", json={"username": admin.username, "password": admin.password}
    )

    assert response.json()["refresh_token"] is None
    cookie = response.headers["set-cookie"]
    assert "sk_refresh=" in cookie
    assert "HttpOnly" in cookie
    assert "SameSite=strict" in cookie
    assert "Path=/api/v1/auth" in cookie

    # httpx only sends Secure cookies over https, so send the header explicitly.
    token = response.cookies["sk_refresh"]
    refreshed = await client.post("/api/v1/auth/refresh", headers={"Cookie": f"sk_refresh={token}"})
    assert refreshed.status_code == 200
    assert refreshed.json()["refresh_token"] is None
    assert refreshed.cookies["sk_refresh"] != token


async def test_login_rejects_wrong_password_and_seasonal_role(
    client: AsyncClient, admin: AdminLogin, sessionmaker: async_sessionmaker[AsyncSession]
) -> None:
    wrong = await client.post(
        "/api/v1/auth/login", json={"username": admin.username, "password": "nope"}
    )
    seasonal = await create_user(sessionmaker, UserRole.seasonal, password="seasonal-pass-123")
    not_allowed = await client.post(
        "/api/v1/auth/login",
        json={"username": seasonal.username, "password": "seasonal-pass-123"},
    )

    assert wrong.status_code == not_allowed.status_code == 401
    assert wrong.json()["code"] == not_allowed.json()["code"] == "invalid_credentials"


async def test_admin_endpoints_require_admin_role(
    client: AsyncClient, admin: AdminLogin, sessionmaker: async_sessionmaker[AsyncSession]
) -> None:
    device = await enrolled_device(client, admin, sessionmaker, role=UserRole.staff)

    response = await client.get("/api/v1/admin/users", headers=bearer(device["access_token"]))
    anonymous = await client.get("/api/v1/admin/users")

    assert response.status_code == 403
    assert anonymous.status_code == 401


async def test_user_update_detects_version_conflict(client: AsyncClient, admin: AdminLogin) -> None:
    created = await client.post(
        "/api/v1/admin/users",
        json={"display_name": "Saisonkraft A", "role": "seasonal", "language": "ro"},
        headers=admin.headers,
    )
    user = created.json()
    path = f"/api/v1/admin/users/{user['id']}"

    first = await client.patch(
        path, json={"version": user["version"], "display_name": "B"}, headers=admin.headers
    )
    stale = await client.patch(
        path, json={"version": user["version"], "display_name": "C"}, headers=admin.headers
    )

    assert first.status_code == 200
    assert first.json()["version"] == user["version"] + 1
    assert stale.status_code == 409
    assert stale.json()["code"] == "version_conflict"


async def test_admin_cannot_deactivate_self(client: AsyncClient, admin: AdminLogin) -> None:
    users = (await client.get("/api/v1/admin/users", headers=admin.headers)).json()
    me = next(u for u in users if u["id"] == str(admin.user_id))

    response = await client.patch(
        f"/api/v1/admin/users/{me['id']}",
        json={"version": me["version"], "active": False},
        headers=admin.headers,
    )

    assert response.status_code == 409


async def test_auth_endpoints_are_rate_limited(client: AsyncClient) -> None:
    statuses = [
        (
            # A new name each time, so the per-name lock does not answer first.
            await client.post("/api/v1/auth/login", json={"username": f"x{i}", "password": "y"})
        ).status_code
        for i in range(21)
    ]

    assert statuses[:20] == [401] * 20
    assert statuses[20] == 429


async def test_seasonal_worker_switches_own_language(
    client: AsyncClient, admin: AdminLogin, sessionmaker: async_sessionmaker[AsyncSession]
) -> None:
    device = await enrolled_device(client, admin, sessionmaker)
    headers = bearer(device["access_token"])

    response = await client.put(
        "/api/v1/auth/me/language", json={"language": "ro"}, headers=headers
    )

    assert response.status_code == 200
    assert response.json()["language"] == "ro"
    assert (await client.get("/api/v1/auth/me", headers=headers)).json()["language"] == "ro"
    unknown = await client.put("/api/v1/auth/me/language", json={"language": "xx"}, headers=headers)
    assert unknown.status_code == 422


async def test_admin_sets_only_supported_languages(client: AsyncClient, admin: AdminLogin) -> None:
    ok = await client.post(
        "/api/v1/admin/users",
        json={"display_name": "Ana", "role": "seasonal", "language": "pl"},
        headers=admin.headers,
    )
    bad = await client.post(
        "/api/v1/admin/users",
        json={"display_name": "Ion", "role": "seasonal", "language": "fr"},
        headers=admin.headers,
    )

    assert ok.json()["language"] == "pl"
    assert bad.status_code == 422


async def test_an_outdated_refresh_token_is_logged_and_shown_at_the_device(
    client: AsyncClient, admin: AdminLogin, sessionmaker: async_sessionmaker[AsyncSession]
) -> None:
    """Someone with a copy of an old token: warn the admin, do not wipe the device (ADR-065)."""
    device = await enrolled_device(client, admin, sessionmaker)
    t1 = device["refresh_token"]
    t2 = (await client.post("/api/v1/auth/refresh", json={"refresh_token": t1})).json()
    t3 = (
        await client.post("/api/v1/auth/refresh", json={"refresh_token": t2["refresh_token"]})
    ).json()

    stolen = await client.post("/api/v1/auth/refresh", json={"refresh_token": t1})

    assert stolen.status_code == 401
    assert stolen.json()["code"] == "invalid_token"
    devices = (await client.get("/api/v1/admin/devices", headers=admin.headers)).json()
    [shown] = [d for d in devices if d["id"] == device["device_id"]]
    assert shown["token_reused_at"] is not None
    assert shown["revoked_at"] is None
    # The device itself keeps working with its current token.
    ok = await client.post("/api/v1/auth/refresh", json={"refresh_token": t3["refresh_token"]})
    assert ok.status_code == 200
