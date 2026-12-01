"""In-memory sliding-window rate limit for /auth/* (one api instance, docs/SPEC.md §6)."""

import time
from collections import defaultdict, deque

from fastapi import Request, status

from app.errors import ApiError


class RateLimiter:
    # Keys without hits in the window are dropped every this many calls, so many
    # different client addresses cannot fill the memory.
    SWEEP_EVERY = 1000

    def __init__(self, limit: int, window_s: float = 60.0) -> None:
        self.limit = limit
        self.window_s = window_s
        self._hits: defaultdict[str, deque[float]] = defaultdict(deque)
        self._calls = 0

    def _sweep(self, now: float) -> None:
        cutoff = now - self.window_s
        for key in [k for k, hits in self._hits.items() if not hits or hits[-1] <= cutoff]:
            del self._hits[key]

    def allow(self, key: str, now: float | None = None) -> bool:
        now = time.monotonic() if now is None else now
        self._calls += 1
        if self._calls % self.SWEEP_EVERY == 0:
            self._sweep(now)
        hits = self._hits[key]
        while hits and hits[0] <= now - self.window_s:
            hits.popleft()
        if len(hits) >= self.limit:
            return False
        hits.append(now)
        return True


def client_ip(request: Request) -> str:
    """Behind cloudflared the real client address is in CF-Connecting-IP.

    The api is only reachable through the tunnel, through caddy, which sets the
    header itself (ADR-072), or from localhost (ADR-004), so the header cannot be
    set by arbitrary clients.
    """
    forwarded = request.headers.get("cf-connecting-ip")
    if forwarded:
        return forwarded
    return request.client.host if request.client else "unknown"


async def limit_auth_requests(request: Request) -> None:
    limiter: RateLimiter = request.app.state.auth_rate_limiter
    if not limiter.allow(f"{client_ip(request)}:{request.url.path}"):
        raise ApiError(status.HTTP_429_TOO_MANY_REQUESTS, "rate_limited")
