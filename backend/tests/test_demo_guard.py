"""What a public demo refuses (ADR-130)."""

from collections.abc import AsyncIterator

import pytest
from httpx import ASGITransport, AsyncClient
from starlette.applications import Starlette
from starlette.requests import Request
from starlette.responses import JSONResponse
from starlette.routing import Route

from app import demo_guard
from app.config import Settings
from app.demo_guard import DemoGuard, is_locked
from app.main import create_app

ID = "01a22872-1317-7e41-8ffb-03f4313274a1"


@pytest.mark.parametrize(
    ("method", "path"),
    [
        ("POST", "/admin/users"),
        ("PATCH", f"/admin/users/{ID}"),
        ("DELETE", f"/admin/users/{ID}"),
        ("PUT", f"/admin/users/{ID}/password"),
        ("POST", f"/admin/users/{ID}/enrollment-tokens"),
        ("POST", f"/admin/devices/{ID}/revoke"),
        ("PUT", "/admin/assistant"),
        ("POST", "/assistant/chat"),
        ("PUT", "/admin/weingut/upload"),
        ("POST", "/admin/plot-import/preview"),
        ("POST", f"/admin/land/agreements/{ID}/files"),
        ("POST", "/admin/cadastre/districts/1234"),
        ("POST", "/admin/server/backup-target"),
        ("POST", "/setup/admin"),
    ],
)
def test_locked(method: str, path: str) -> None:
    assert is_locked(method, f"/api/v1{path}")
    assert is_locked(method, f"//api/v1/{path}/")


@pytest.mark.parametrize(
    ("method", "path"),
    [
        ("GET", "/admin/users"),
        ("POST", "/admin/tasks"),
        ("POST", "/admin/plots"),
        ("POST", "/admin/land/agreements"),
        ("PUT", "/admin/settings/modules"),
        ("POST", "/admin/fertilising/records"),
        ("POST", "/sync/push"),
        ("POST", "/auth/login"),
        ("POST", "/auth/enroll"),
    ],
)
def test_farm_work_stays_open(method: str, path: str) -> None:
    assert not is_locked(method, f"/api/v1{path}")


async def _login(client: AsyncClient) -> int:
    body = {"username": "nobody", "password": "wrong"}
    return (await client.post("/api/v1/auth/login", json=body)).status_code


async def test_only_the_demo_is_locked(settings: Settings) -> None:
    for demo in (True, False):
        app = create_app(settings.model_copy(update={"demo_mode": demo, "research_url": ""}))
        async with (
            app.router.lifespan_context(app),
            AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client,
        ):
            refused = await client.post("/api/v1/admin/users", json={})
            health = await client.get("/api/v1/health")
            assert await _login(client) == 401
        assert health.json()["demo"] is demo
        if demo:
            assert (refused.status_code, refused.json()) == (403, {"code": "demo_locked"})
            assert refused.headers["x-frame-options"] == "DENY"
            assert app.state.connector is None
            assert app.state.settings.cadastre_auto_fetch is False
        else:
            assert refused.status_code == 401


@pytest.fixture
async def small(monkeypatch: pytest.MonkeyPatch) -> AsyncIterator[AsyncClient]:
    """A guard that takes 100 bytes at once and 250 in all."""
    monkeypatch.setattr(demo_guard, "MAX_BODY", 100)

    async def size(request: Request) -> JSONResponse:
        return JSONResponse(len(await request.body()))

    inner = Starlette(
        routes=[Route(p, size, methods=["POST"]) for p in ("/x", "/api/v1/auth/login")]
    )
    guard = DemoGuard(inner, max_total=250)
    async with AsyncClient(transport=ASGITransport(app=guard), base_url="http://test") as c:
        yield c


async def test_large_request_is_refused(small: AsyncClient) -> None:
    async def parts() -> AsyncIterator[bytes]:
        for _ in range(5):
            yield b"x" * 40

    assert (await small.post("/x", content=b"x" * 100)).json() == 100
    for content in (b"x" * 101, parts()):
        response = await small.post("/x", content=content)
        assert (response.status_code, response.json()) == (413, {"code": "demo_too_large"})


async def test_full_demo_still_lets_people_sign_in(small: AsyncClient) -> None:
    for _ in range(2):
        assert (await small.post("/x", content=b"x" * 100)).status_code == 200
    full = await small.post("/x", content=b"x" * 100)
    assert (full.status_code, full.json()) == (503, {"code": "demo_full"})
    assert (await small.post("/api/v1/auth/login", content=b"x" * 50)).status_code == 200
