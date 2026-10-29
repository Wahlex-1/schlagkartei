from pathlib import Path

from httpx import ASGITransport, AsyncClient

from app.config import Settings
from app.main import create_app


async def test_health_reports_database_ok(client: AsyncClient) -> None:
    response = await client.get("/api/v1/health")

    assert response.status_code == 200
    assert response.json() == {"status": "ok", "database": "ok"}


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
