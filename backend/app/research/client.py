"""HTTP calls to the research inbox (ADR-058)."""

import uuid
from typing import Any

import httpx

TIMEOUT_S = 60.0
# The web page waits for this one.
INFO_TIMEOUT_S = 5.0


class InboxError(Exception):
    pass


class InboxClient:
    def __init__(self, base_url: str, transport: httpx.AsyncBaseTransport | None = None) -> None:
        self.base_url = base_url.rstrip("/")
        self.transport = transport

    def _client(self) -> httpx.AsyncClient:
        return httpx.AsyncClient(
            base_url=self.base_url, timeout=TIMEOUT_S, transport=self.transport
        )

    async def _call(self, method: str, path: str, **kwargs: Any) -> httpx.Response:
        try:
            async with self._client() as client:
                response = await client.request(method, path, **kwargs)
        except httpx.HTTPError as e:
            raise InboxError(f"{type(e).__name__}: {e}") from e
        if response.status_code >= 400 and response.status_code != 404:
            raise InboxError(f"HTTP {response.status_code}: {response.text[:200]}")
        return response

    async def info(self) -> dict[str, Any]:
        response = await self._call("GET", "/v1/info", timeout=INFO_TIMEOUT_S)
        if response.status_code == 404:
            raise InboxError("HTTP 404")
        data = response.json()
        return data if isinstance(data, dict) else {}

    async def benchmarks(self, participant_id: uuid.UUID, secret: str) -> dict[str, Any]:
        response = await self._call(
            "GET",
            "/v1/benchmarks",
            params={"participant": str(participant_id)},
            headers={"Authorization": f"Bearer {secret}"},
            timeout=INFO_TIMEOUT_S,
        )
        if response.status_code == 404:
            raise InboxError("HTTP 404")
        data = response.json()
        return data if isinstance(data, dict) else {}

    async def register(self, participant_id: uuid.UUID, secret: str) -> None:
        response = await self._call(
            "POST",
            "/v1/participants",
            json={"participant_id": str(participant_id), "secret": secret},
        )
        if response.status_code == 404:
            raise InboxError("HTTP 404")

    async def upload(
        self, participant_id: uuid.UUID, secret: str, quarter: str, data: bytes
    ) -> None:
        response = await self._call(
            "PUT",
            f"/v1/participants/{participant_id}/datasets/{quarter}",
            content=data,
            headers={"Authorization": f"Bearer {secret}", "Content-Type": "application/zip"},
        )
        if response.status_code == 404:
            raise InboxError("HTTP 404")

    async def delete(self, participant_id: uuid.UUID, secret: str) -> None:
        """A participant the inbox does not know counts as deleted."""
        await self._call(
            "DELETE",
            f"/v1/participants/{participant_id}",
            headers={"Authorization": f"Bearer {secret}"},
        )
