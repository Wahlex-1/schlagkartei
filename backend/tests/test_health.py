import os
from pathlib import Path

from httpx import ASGITransport, AsyncClient

from app.config import Settings
from app.main import create_app


async def test_health_reports_database_ok(client: AsyncClient) -> None:
    response = await client.get("/api/v1/health")

    assert response.status_code == 200
    assert response.json() == {"status": "ok", "database": "ok", "demo": False}


async def test_web_build_is_served_next_to_api(settings: Settings, tmp_path: Path) -> None:
    (tmp_path / "index.html").write_text("<title>Schlagkartei</title>")
    (tmp_path / "main.dart.js").write_text("var x = 1;\n" * 2000)
    app = create_app(settings.model_copy(update={"web_dir": str(tmp_path)}))

    async with (
        app.router.lifespan_context(app),
        AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client,
    ):
        page = await client.get("/")
        health = await client.get("/api/v1/health")
        script = await client.get("/main.dart.js", headers={"Accept-Encoding": "gzip"})

    assert "Schlagkartei" in page.text
    assert health.json()["status"] == "ok"
    assert script.headers["content-encoding"] == "gzip"
    assert page.headers["cache-control"] == "no-cache"
    assert script.headers["cache-control"] == "no-cache"


async def test_brotli_copies_go_to_browsers_that_accept_them(
    settings: Settings, tmp_path: Path
) -> None:
    body = b"\x00asm" + bytes(range(256)) * 40
    packed = b"stands in for the brotli copy"
    (tmp_path / "index.html").write_text("<title>Schlagkartei</title>")
    (tmp_path / "canvaskit").mkdir()
    (tmp_path / "canvaskit" / "canvaskit.wasm").write_bytes(body)
    (tmp_path / "canvaskit" / "canvaskit.wasm.br").write_bytes(packed)
    (tmp_path / "main.dart.js").write_text("new")
    (tmp_path / "main.dart.js.br").write_bytes(b"left over")
    old = (tmp_path / "main.dart.js").stat().st_mtime - 60
    os.utime(tmp_path / "main.dart.js.br", (old, old))
    app = create_app(settings.model_copy(update={"web_dir": str(tmp_path)}))

    async with (
        app.router.lifespan_context(app),
        AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client,
    ):
        async with client.stream(
            "GET", "/canvaskit/canvaskit.wasm", headers={"Accept-Encoding": "gzip, br"}
        ) as br:
            raw = b"".join([part async for part in br.aiter_raw()])
        plain = await client.get("/canvaskit/canvaskit.wasm", headers={"Accept-Encoding": "gzip"})
        stale = await client.get("/main.dart.js", headers={"Accept-Encoding": "br"})
        again = await client.get(
            "/canvaskit/canvaskit.wasm",
            headers={"Accept-Encoding": "br", "If-None-Match": br.headers["etag"]},
        )

    assert br.headers["content-encoding"] == "br"
    assert br.headers["content-type"] == "application/wasm"
    assert raw == packed
    assert "Accept-Encoding" in br.headers["vary"]
    assert br.headers["cache-control"] == "no-cache"
    assert plain.headers.get("content-encoding") == "gzip"
    assert plain.content == body
    assert again.status_code == 304
    assert stale.text == "new"
    assert "content-encoding" not in stale.headers
