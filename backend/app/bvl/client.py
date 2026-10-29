"""Read tables from the BVL PSM API (Oracle REST Data Services, paged JSON)."""

import asyncio
import logging
from typing import Any

import httpx

logger = logging.getLogger(__name__)
# One line per page request would flood the log during the nightly refresh.
logging.getLogger("httpx").setLevel(logging.WARNING)

PAGE_SIZE = 10_000
RETRIES = 3


class HttpBvlFetcher:
    def __init__(self, base_url: str, *, timeout_s: float = 180) -> None:
        self._base_url = base_url.rstrip("/")
        self._timeout = httpx.Timeout(timeout_s)

    async def fetch(self, table: str) -> list[dict[str, Any]]:
        rows: list[dict[str, Any]] = []
        async with httpx.AsyncClient(timeout=self._timeout) as client:
            offset = 0
            while True:
                page = await self._page(client, table, offset)
                rows += [
                    {k: v for k, v in item.items() if k != "m_row$$"} for item in page["items"]
                ]
                if not page.get("hasMore"):
                    return rows
                offset += PAGE_SIZE

    async def _page(self, client: httpx.AsyncClient, table: str, offset: int) -> dict[str, Any]:
        url = f"{self._base_url}/{table}/"
        for attempt in range(1, RETRIES + 1):
            try:
                response = await client.get(url, params={"limit": PAGE_SIZE, "offset": offset})
                response.raise_for_status()
                result: dict[str, Any] = response.json()
                return result
            except httpx.HTTPError:
                if attempt == RETRIES:
                    raise
                logger.warning(
                    "BVL %s offset %d: Versuch %d fehlgeschlagen", table, offset, attempt
                )
                await asyncio.sleep(10 * attempt)
        raise AssertionError("unreachable")
