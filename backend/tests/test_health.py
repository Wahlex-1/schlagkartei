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
    app = create_app(settings.model_copy(update={"web_dir": str(tmp_path)}))

    async with (
        app.router.lifespan_context(app),
        AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client,
    ):
        page = await client.get("/")
        health = await client.get("/api/v1/health")

    assert "Schlagkartei" in page.text
    assert health.json()["status"] == "ok"
