"""Test fixtures: a real PostGIS instance via Testcontainers, migrated with Alembic."""

import os
from collections.abc import AsyncIterator, Iterator
from pathlib import Path

import pytest
from alembic import command
from alembic.config import Config
from fastapi import FastAPI
from httpx import ASGITransport, AsyncClient
from testcontainers.community.postgres import PostgresContainer

from app.config import Settings
from app.main import create_app

POSTGIS_IMAGE = "postgis/postgis:18-3.6"  # keep in sync with infra/docker-compose.yml
BACKEND_DIR = Path(__file__).resolve().parent.parent


def _configure_docker_host() -> None:
    """Docker Desktop on macOS exposes its socket under ~/.docker, not /var/run."""
    if "DOCKER_HOST" in os.environ:
        return
    socket = Path.home() / ".docker" / "run" / "docker.sock"
    if socket.exists():
        os.environ["DOCKER_HOST"] = f"unix://{socket}"
        # Ryuk runs inside the Docker VM, where the socket has the usual path.
        os.environ.setdefault("TESTCONTAINERS_DOCKER_SOCKET_OVERRIDE", "/var/run/docker.sock")


@pytest.fixture(scope="session")
def database_url() -> Iterator[str]:
    _configure_docker_host()
    with PostgresContainer(POSTGIS_IMAGE, driver="asyncpg") as postgres:
        url = postgres.get_connection_url()
        alembic_cfg = Config(BACKEND_DIR / "alembic.ini")
        alembic_cfg.set_main_option("sqlalchemy.url", url)
        alembic_cfg.attributes["configure_logger"] = False
        command.upgrade(alembic_cfg, "head")
        yield url


@pytest.fixture(scope="session")
def settings(database_url: str) -> Settings:
    return Settings(
        database_url=database_url,
        jwt_secret="test-secret-" + "x" * 32,
        public_base_url="https://schlagkartei.test",
    )


@pytest.fixture
async def app(settings: Settings) -> AsyncIterator[FastAPI]:
    app = create_app(settings)
    async with app.router.lifespan_context(app):
        yield app


@pytest.fixture
async def client(app: FastAPI) -> AsyncIterator[AsyncClient]:
    transport = ASGITransport(app=app)
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        yield client
