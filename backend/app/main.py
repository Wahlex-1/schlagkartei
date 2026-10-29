import asyncio
import contextlib
import logging
from collections.abc import AsyncIterator
from contextlib import asynccontextmanager
from pathlib import Path

from fastapi import FastAPI
from fastapi.middleware.gzip import GZipMiddleware
from fastapi.staticfiles import StaticFiles

from app.api.v1 import router as v1_router
from app.auth.rate_limit import RateLimiter
from app.bvl.scheduler import run_nightly
from app.config import Settings, get_settings
from app.db import create_engine, create_sessionmaker
from app.errors import register_error_handlers


def create_app(settings: Settings | None = None) -> FastAPI:
    settings = settings or get_settings()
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
        yield
        if bvl_task is not None:
            bvl_task.cancel()
            with contextlib.suppress(asyncio.CancelledError):
                await bvl_task
        await engine.dispose()

    app = FastAPI(title="Schlagkartei", version="0.1.0", lifespan=lifespan)
    app.state.settings = settings
    app.state.auth_rate_limiter = RateLimiter(settings.auth_rate_limit_per_minute)
    # The home upload is the bottleneck behind the tunnel; compress web build and sync JSON.
    app.add_middleware(GZipMiddleware, minimum_size=1024)
    register_error_handlers(app)
    app.include_router(v1_router)
    if settings.web_dir and Path(settings.web_dir).is_dir():
        # Mounted last, so /api/* keeps precedence.
        app.mount("/", StaticFiles(directory=settings.web_dir, html=True), name="web")
    return app
