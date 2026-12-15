"""Security review of 29.11.2026: headers, API docs, login lockout, inbox limits."""

import io
import uuid
import zipfile
from datetime import date

from fastapi import FastAPI
from httpx import ASGITransport, AsyncClient
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker

from app.auth.security import hash_password
from app.auth.service import LOGIN_MAX_FAILURES, LOGIN_MAX_FAILURES_ALL
from app.models import User, UserRole
from app.research_inbox.main import MAX_DATASET_BYTES, MAX_UNPACKED_BYTES, InboxSettings
from app.research_inbox.main import create_app as create_inbox
from tests.conftest import AdminLogin


async def test_security_headers_and_no_api_docs(client: AsyncClient) -> None:
    response = await client.get("/api/v1/health")

    assert response.headers["x-frame-options"] == "DENY"
    assert response.headers["x-content-type-options"] == "nosniff"
    assert "max-age=" in response.headers["strict-transport-security"]
    assert "frame-ancestors 'none'" in response.headers["content-security-policy"]
    for path in ("/docs", "/redoc", "/openapi.json"):
        assert (await client.get(path)).status_code == 404, path


async def test_failed_logins_lock_the_address_and_only_then_the_name(
    client: AsyncClient, sessionmaker: async_sessionmaker[AsyncSession]
) -> None:
    name = f"lock-{uuid.uuid4().hex[:8]}"
    async with sessionmaker() as session:
        session.add(User(username=name, display_name="Lock", role=UserRole.admin,
                         password_hash=hash_password("richtig-und-lang")))  # fmt: skip
        await session.commit()

    def login(password: str) -> dict[str, str]:
        return {"username": name, "password": password}

    def ip(address: str) -> dict[str, str]:
        return {"cf-connecting-ip": address}

    # Ten failures from one address lock that address only.
    for _ in range(LOGIN_MAX_FAILURES):
        r = await client.post("/api/v1/auth/login", json=login("falsch"), headers=ip("10.0.0.1"))
        assert r.status_code == 401
    here = await client.post(
        "/api/v1/auth/login", json=login("richtig-und-lang"), headers=ip("10.0.0.1")
    )
    assert here.status_code == 429
    assert here.json()["code"] == "login_locked"
    # The farm manager elsewhere still gets in, and that resets the count.
    elsewhere = await client.post(
        "/api/v1/auth/login", json=login("richtig-und-lang"), headers=ip("10.0.9.9")
    )
    assert elsewhere.status_code == 200

    # Spread over many addresses the name is locked everywhere after many more.
    for i in range(LOGIN_MAX_FAILURES_ALL):
        r = await client.post(
            "/api/v1/auth/login", json=login("falsch"), headers=ip(f"10.1.{i // 200}.{i % 200}")
        )
        assert r.status_code == 401
    locked = await client.post(
        "/api/v1/auth/login", json=login("richtig-und-lang"), headers=ip("10.0.9.9")
    )
    assert locked.status_code == 429


async def test_inbox_refuses_impossible_quarters(tmp_path: object) -> None:
    app: FastAPI = create_inbox(InboxSettings(inbox_dir=str(tmp_path)))
    farm, secret = uuid.uuid4(), "s" * 40
    good = io.BytesIO()
    with zipfile.ZipFile(good, "w") as archive:
        archive.writestr("meta.json", "{}")
    auth = {"Authorization": f"Bearer {secret}"}
    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://i") as c:
        await c.post("/v1/participants", json={"participant_id": str(farm), "secret": secret})
        url = f"/v1/participants/{farm}/datasets"
        future = await c.put(
            f"{url}/{date.today().year + 1}-Q1", content=good.getvalue(), headers=auth
        )
        ancient = await c.put(f"{url}/1990-Q1", content=good.getvalue(), headers=auth)
        ok = await c.put(f"{url}/{date.today().year}-Q1", content=good.getvalue(), headers=auth)
        assert "x-frame-options" in (await c.get("/health")).headers
    assert (future.status_code, ancient.status_code, ok.status_code) == (422, 422, 204)


async def test_inbox_refuses_a_zip_bomb(tmp_path: object) -> None:
    app: FastAPI = create_inbox(InboxSettings(inbox_dir=str(tmp_path)))
    farm, secret = uuid.uuid4(), "s" * 40
    bomb = io.BytesIO()
    with zipfile.ZipFile(bomb, "w", zipfile.ZIP_DEFLATED) as archive:
        archive.writestr("meta.json", "{}")
        archive.writestr("work.csv", b"0" * (MAX_UNPACKED_BYTES + 1))
    assert len(bomb.getvalue()) < MAX_DATASET_BYTES
    auth = {"Authorization": f"Bearer {secret}"}
    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://i") as c:
        await c.post("/v1/participants", json={"participant_id": str(farm), "secret": secret})
        url = f"/v1/participants/{farm}/datasets/{date.today().year}-Q1"
        response = await c.put(url, content=bomb.getvalue(), headers=auth)
    assert response.status_code == 413


async def test_values_the_database_refuses_are_422_not_500(
    client: AsyncClient, admin: AdminLogin
) -> None:
    # PostgreSQL text cannot hold U+0000, e.g. pasted from a PDF.
    response = await client.post(
        "/api/v1/admin/varieties",
        json={"name": "Riesling\u0000", "color": "white"},
        headers=admin.headers,
    )

    assert response.status_code == 422, response.text
    assert response.json() == {"code": "invalid_value"}
