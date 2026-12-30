import asyncio
import contextlib
import gc
import logging
import mimetypes
import stat
from collections.abc import AsyncIterator
from contextlib import asynccontextmanager
from pathlib import Path

import anyio
from fastapi import FastAPI
from fastapi.middleware.gzip import GZipMiddleware
from fastapi.staticfiles import StaticFiles
from starlette.datastructures import Headers
from starlette.exceptions import HTTPException
from starlette.responses import Response
from starlette.types import Scope

from app.api.v1 import router as v1_router
from app.assistant import connect_page, mcp_server
from app.assistant.providers import make_provider
from app.auth.rate_limit import RateLimiter
from app.bvl.scheduler import run_nightly
from app.config import Settings, get_settings
from app.db import create_engine, create_sessionmaker
from app.demo_guard import DemoGuard
from app.errors import register_error_handlers
from app.research.service import inbox_for, run_loop
from app.security_headers import SecurityHeaders
from app.work.gps import run_retention_nightly


class WebFiles(StaticFiles):
    """Flutter web build. The image keeps the large files under v/<hash>/
    (infra/version_web.py): their address changes with the content, so browsers and
    Cloudflare may keep them and the home upload carries them once (ADR-128). Everything
    else has a fixed name and must be revalidated every time.

    Where the image build left a Brotli copy (`<file>.br`, infra/Dockerfile.prod) and the
    browser accepts br, that copy goes out instead; the gzip middleware leaves it alone."""

    async def get_response(self, path: str, scope: Scope) -> Response:
        cache = "no-cache"
        if path.startswith("v/"):
            cache = "public, max-age=31536000, immutable"
            if not await self._exists(path):
                # A page opened before the update asks for a file of the old version: give it
                # today's, but let nobody remember that under the old address.
                cache = "no-store"
                path = await self._current(path) or path
        try:
            response = await self._brotli(path, scope) or await super().get_response(path, scope)
        except HTTPException as error:
            if cache != "no-cache":
                error.headers = {"Cache-Control": "no-store"}
            raise
        if path.endswith(".wasm.bin"):
            response.headers["Content-Type"] = "application/wasm"
        response.headers["Cache-Control"] = cache
        response.headers.add_vary_header("Accept-Encoding")
        return response

    async def _exists(self, path: str) -> bool:
        _, found = await anyio.to_thread.run_sync(self.lookup_path, path)
        return found is not None and stat.S_ISREG(found.st_mode)

    async def _current(self, path: str) -> str | None:
        """The same file in the version served now."""
        name = path.split("/", 2)[-1]
        folders = await anyio.to_thread.run_sync(
            lambda: [p.name for p in Path(str(self.directory), "v").glob("*")]
        )
        for folder in folders:
            if await self._exists(f"v/{folder}/{name}"):
                return f"v/{folder}/{name}"
        return None

    async def _brotli(self, path: str, scope: Scope) -> Response | None:
        accepted = Headers(scope=scope).get("accept-encoding", "")
        if "br" not in accepted or scope["method"] not in ("GET", "HEAD") or not path:
            return None
        full_path, stat_result = await anyio.to_thread.run_sync(self.lookup_path, path + ".br")
        if stat_result is None or not stat.S_ISREG(stat_result.st_mode):
            return None
        # A copy older than its file is left over from an earlier build: not that one.
        _, original = await anyio.to_thread.run_sync(self.lookup_path, path)
        if original is None or original.st_mtime > stat_result.st_mtime:
            return None
        response = self.file_response(full_path, stat_result, scope)
        response.headers["Content-Type"] = (
            mimetypes.guess_type(path)[0] or "application/octet-stream"
        )
        response.headers["Content-Encoding"] = "br"
        return response


_memory_settled = False


def _settle_memory() -> None:
    """Take everything loaded at start out of the garbage collector's sight (ADR-123).

    With the default settings a request that reads a few thousand rows had the whole
    program searched for garbage several times over. Once per process: tests start the
    app many times.
    """
    global _memory_settled
    if _memory_settled:
        return
    _memory_settled = True
    gc.collect()
    gc.freeze()
    gc.set_threshold(10_000, 10, 10)


def create_app(settings: Settings | None = None) -> FastAPI:
    settings = settings or get_settings()
    if settings.demo_mode:
        # Visitors must not have the state's WFS queried from here (ADR-130).
        settings = settings.model_copy(update={"cadastre_auto_fetch": False})
    logging.basicConfig(level=settings.log_level.upper())

    @asynccontextmanager
    async def lifespan(app: FastAPI) -> AsyncIterator[None]:
        engine = create_engine(settings.database_url)
        app.state.sessionmaker = create_sessionmaker(engine)
        bvl_task = (
            asyncio.create_task(run_nightly(app.state.sessionmaker, settings))
            if settings.bvl_sync_enabled
            else None
        )
        retention_task = asyncio.create_task(
            run_retention_nightly(
                app.state.sessionmaker, settings.track_retention_days, settings.bvl_sync_hour
            )
        )
        connector_task = (
            asyncio.create_task(app.state.connector.serve())
            if app.state.connector is not None
            else None
        )
        if app.state.connector is not None:
            await app.state.connector.ready.wait()
        inbox = inbox_for(settings, None)
        research_task = (
            asyncio.create_task(run_loop(app.state.sessionmaker, inbox)) if inbox else None
        )
        _settle_memory()
        yield
        if research_task is not None:
            research_task.cancel()
            with contextlib.suppress(asyncio.CancelledError):
                await research_task
        retention_task.cancel()
        with contextlib.suppress(asyncio.CancelledError):
            await retention_task
        if bvl_task is not None:
            bvl_task.cancel()
            with contextlib.suppress(asyncio.CancelledError):
                await bvl_task
        if connector_task is not None:
            app.state.connector.stop.set()
            await connector_task
        await engine.dispose()

    app = FastAPI(
        title="Schlagkartei",
        version="0.1.0",
        lifespan=lifespan,
        docs_url="/docs" if settings.api_docs else None,
        redoc_url="/redoc" if settings.api_docs else None,
        openapi_url="/openapi.json" if settings.api_docs else None,
    )
    app.state.settings = settings
    # Tests replace the connection to the research inbox (ADR-058).
    app.state.research_transport = None
    # Tests put a fake WFS here (ADR-071); None is the real one.
    app.state.cadastre_transport = None
    # Tests put a fake model provider here (ADR-095).
    app.state.assistant_factory = make_provider
    app.state.auth_rate_limiter = RateLimiter(settings.auth_rate_limit_per_minute)
    if settings.demo_mode:
        app.add_middleware(DemoGuard)
    app.add_middleware(SecurityHeaders)
    # The home upload is the bottleneck behind the tunnel; compress web build and sync JSON.
    # Level 6 instead of 9: a third of the time for some 5 % more bytes (ADR-123).
    app.add_middleware(GZipMiddleware, minimum_size=1024, compresslevel=6)
    register_error_handlers(app)
    app.include_router(v1_router)
    # Connector for Claude and ChatGPT (ADR-098); off until switched on in the module.
    app.include_router(connect_page.router)
    # Not on the demo: strangers would register connections there (ADR-130).
    app.state.connector = (
        None if settings.demo_mode else mcp_server.mount(app, settings.public_base_url)
    )
    if settings.web_dir and Path(settings.web_dir).is_dir():
        # Mounted last, so /api/* keeps precedence.
        app.mount("/", WebFiles(directory=settings.web_dir, html=True), name="web")
    return app
