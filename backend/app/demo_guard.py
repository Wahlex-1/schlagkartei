"""What visitors of a public demo server may not do (ADR-130).

The demo hands its `admin` login to strangers. They may try everything that belongs to
farm work, but not lock each other out, spend a key somebody else entered, make the
server parse prepared files or fill the disk it shares with other services. Only active
with DEMO_MODE; a nightly reset of the database undoes the rest.
"""

import contextlib

from starlette.responses import JSONResponse
from starlette.types import ASGIApp, Message, Receive, Scope, Send

API = "/api/v1"
READ_METHODS = frozenset({"GET", "HEAD", "OPTIONS"})

# Writing below these paths is refused with `demo_locked`.
LOCKED = tuple(
    API + path
    for path in (
        # Accounts, passwords, sign-in links and devices
        "/admin/users",
        "/admin/devices",
        # Assistant and connector: a visitor's key could be spent by the next one
        "/admin/assistant",
        "/assistant",
        # Files the server has to parse or keep
        "/admin/weingut/upload",
        "/admin/plot-import",
        "/admin/land/agreements/{id}/files",
        # Requests to public authorities from this server's address
        "/admin/cadastre",
        "/admin/fertilising/zones/refresh",
        # The server itself and the data donation
        "/admin/server",
        "/setup",
        "/admin/research",
    )
)

# One request; photos have their own, larger limit (PHOTO_MAX_BYTES).
MAX_BODY = 5 * 1024 * 1024
MAX_PHOTO_BODY = 10 * 1024 * 1024
# Everything all visitors may send until the next restart, i.e. the nightly reset.
MAX_TOTAL = 500 * 1024 * 1024


def _parts(path: str) -> list[str]:
    return [part for part in path.split("/") if part]


_LOCKED_PARTS = [_parts(path) for path in LOCKED]


def is_locked(method: str, path: str) -> bool:
    if method in READ_METHODS:
        return False
    parts = _parts(path)
    return any(
        len(parts) >= len(locked)
        and all(want in ("{id}", got) for want, got in zip(locked, parts, strict=False))
        for locked in _LOCKED_PARTS
    )


class _TooMuch(Exception):
    def __init__(self, status: int, code: str) -> None:
        super().__init__(code)
        self.status = status
        self.code = code


class DemoGuard:
    """Refuses locked actions and counts what is sent, before anything is parsed."""

    def __init__(self, app: ASGIApp, max_total: int = MAX_TOTAL) -> None:
        self.app = app
        self.max_total = max_total
        self.received = 0

    async def __call__(self, scope: Scope, receive: Receive, send: Send) -> None:
        if scope["type"] != "http":
            await self.app(scope, receive, send)
            return
        path: str = scope["path"]
        if is_locked(scope["method"], path):
            await JSONResponse({"code": "demo_locked"}, 403)(scope, receive, send)
            return
        limit = MAX_PHOTO_BODY if path.endswith("/content") else MAX_BODY
        # Signing in stays possible when the day's allowance is used up.
        counted = not path.startswith(f"{API}/auth/")
        size = 0
        started = False
        refused: _TooMuch | None = None

        async def limited() -> Message:
            nonlocal size, refused
            message = await receive()
            if message["type"] == "http.request":
                got = len(message.get("body", b""))
                size += got
                if size > limit:
                    refused = _TooMuch(413, "demo_too_large")
                elif counted and got:
                    self.received += got
                    if self.received > self.max_total:
                        # 503, so phones keep their entries and send them again later.
                        refused = _TooMuch(503, "demo_full")
                if refused is not None:
                    raise refused
            return message

        async def tracked(message: Message) -> None:
            nonlocal started
            # The framework may turn our exception into an answer of its own.
            if refused is not None and not started:
                return
            started = True
            await send(message)

        with contextlib.suppress(_TooMuch):
            await self.app(scope, limited, tracked)
        if refused is not None and not started:
            await JSONResponse({"code": refused.code}, refused.status)(scope, receive, send)
