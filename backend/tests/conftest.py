"""Test fixtures: a real PostGIS instance via Testcontainers, migrated with Alembic."""

import os
import uuid
from collections.abc import AsyncIterator, Iterator
from dataclasses import dataclass
from pathlib import Path
from typing import Any

import pytest
from alembic import command
from alembic.config import Config
from fastapi import FastAPI
from httpx import ASGITransport, AsyncClient
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker
from testcontainers.community.postgres import PostgresContainer

from app.auth.security import hash_password
from app.cadastre.importer import import_cadastre
from app.config import Settings
from app.db import create_engine
from app.main import create_app
from app.models import User, UserRole
from tests.cadastre_data import parcel, write_cadastre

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
def settings(database_url: str, tmp_path_factory: pytest.TempPathFactory) -> Settings:
    return Settings(
        database_url=database_url,
        photo_dir=str(tmp_path_factory.mktemp("photos")),
        weingut_dir=str(tmp_path_factory.mktemp("weingut")),
        document_dir=str(tmp_path_factory.mktemp("documents")),
        jwt_secret="test-secret-" + "x" * 32,
        public_base_url="https://schlagkartei.test",
        bvl_sync_enabled=False,
        # No WFS calls from tests; test_plot_import switches it on with a fake WFS.
        cadastre_auto_fetch=False,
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


@pytest.fixture
def sessionmaker(app: FastAPI) -> async_sessionmaker[AsyncSession]:
    maker: async_sessionmaker[AsyncSession] = app.state.sessionmaker
    return maker


@dataclass
class AdminLogin:
    user_id: uuid.UUID
    username: str
    password: str
    access_token: str

    @property
    def headers(self) -> dict[str, str]:
        return {"Authorization": f"Bearer {self.access_token}"}


async def create_user(
    sessionmaker: async_sessionmaker[AsyncSession],
    role: UserRole,
    *,
    password: str | None = None,
) -> User:
    username = f"{role.value}-{uuid.uuid4().hex[:8]}"
    async with sessionmaker() as session:
        user = User(
            username=username,
            display_name=username.title(),
            role=role,
            password_hash=hash_password(password) if password else None,
        )
        session.add(user)
        await session.commit()
        return user


@pytest.fixture
async def admin(client: AsyncClient, sessionmaker: async_sessionmaker[AsyncSession]) -> AdminLogin:
    password = "admin-password-123"
    user = await create_user(sessionmaker, UserRole.admin, password=password)
    assert user.username is not None
    response = await client.post(
        "/api/v1/auth/login", json={"username": user.username, "password": password}
    )
    assert response.status_code == 200, response.text
    return AdminLogin(user.id, user.username, password, response.json()["access_token"])


def bearer(token: str) -> dict[str, str]:
    return {"Authorization": f"Bearer {token}"}


async def enrollment_token(client: AsyncClient, admin: AdminLogin, user_id: object) -> str:
    response = await client.post(
        f"/api/v1/admin/users/{user_id}/enrollment-tokens", headers=admin.headers
    )
    assert response.status_code == 201, response.text
    return str(response.json()["token"])


async def enroll(client: AsyncClient, token: str, platform: str = "android") -> Any:
    return await client.post(
        "/api/v1/auth/enroll",
        json={"token": token, "device_name": "Pixel 7", "platform": platform},
    )


async def enrolled_device(
    client: AsyncClient,
    admin: AdminLogin,
    sessionmaker: async_sessionmaker[AsyncSession],
    role: UserRole = UserRole.seasonal,
) -> dict[str, Any]:
    user = await create_user(sessionmaker, role)
    response = await enroll(client, await enrollment_token(client, admin, user.id))
    assert response.status_code == 200, response.text
    body: dict[str, Any] = response.json()
    return body


# --- cadastre ------------------------------------------------------------------

DISTRICT = "9001"


async def import_cadastre_dir(
    settings: Settings, source: Path, wanted: tuple[str, ...] = ()
) -> Any:
    engine = create_engine(settings.database_url)
    try:
        async with engine.begin() as conn:
            return await import_cadastre(conn, source, wanted)
    finally:
        await engine.dispose()


@pytest.fixture(scope="module")
async def cadastre(settings: Settings, tmp_path_factory: pytest.TempPathFactory) -> None:
    source = write_cadastre(
        tmp_path_factory.mktemp("cadastre"),
        DISTRICT,
        "Testdorf",
        [
            parcel(DISTRICT, 100, None, 0),
            parcel(DISTRICT, 101, None, 1),
            parcel(DISTRICT, 102, 1, 2),
            parcel(DISTRICT, 103, None, 3),
        ],
    )
    await import_cadastre_dir(settings, source)
