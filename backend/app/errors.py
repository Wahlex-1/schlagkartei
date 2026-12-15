"""API errors with a stable machine-readable `code` the app can react to."""

import logging

import asyncpg.exceptions  # type: ignore[import-untyped]
from asyncpg.exceptions import _base as asyncpg_base
from fastapi import FastAPI, Request
from fastapi.responses import JSONResponse
from sqlalchemy.exc import DBAPIError

logger = logging.getLogger(__name__)


class ApiError(Exception):
    def __init__(self, status_code: int, code: str, message: str | None = None) -> None:
        super().__init__(code)
        self.status_code = status_code
        self.code = code
        self.message = message


async def _handle_api_error(_: Request, exc: Exception) -> JSONResponse:
    if not isinstance(exc, ApiError):
        raise exc
    body: dict[str, str] = {"code": exc.code}
    if exc.message:
        body["message"] = exc.message
    return JSONResponse(status_code=exc.status_code, content=body)


def is_refused_value(exc: DBAPIError) -> bool:
    """The database refused a value itself (a NUL character in text, a number
    beyond the column, a date out of range): bad input, not a server fault."""
    cause: BaseException | None = exc.orig
    while cause is not None:
        if isinstance(cause, (asyncpg.exceptions.DataError, asyncpg_base.DataError)):
            return True
        cause = cause.__cause__
    return False


async def _handle_db_error(request: Request, exc: Exception) -> JSONResponse:
    if not isinstance(exc, DBAPIError) or not is_refused_value(exc):
        raise exc
    logger.info("refused value %s %s: %s", request.method, request.url.path, exc.orig)
    return JSONResponse(status_code=422, content={"code": "invalid_value"})


def register_error_handlers(app: FastAPI) -> None:
    app.add_exception_handler(ApiError, _handle_api_error)
    app.add_exception_handler(DBAPIError, _handle_db_error)
