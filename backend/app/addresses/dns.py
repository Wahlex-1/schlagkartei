"""The DNS records of the farms' names, at Cloudflare (ADR-101)."""

import logging
from typing import Protocol

import httpx

logger = logging.getLogger(__name__)

API = "https://api.cloudflare.com/client/v4"
COMMENT = "schlagkartei-adressen"


class Dns(Protocol):
    async def foreign(self, host: str) -> bool:
        """Whether the zone has records for the host that this service did not make."""
        ...

    async def set(self, host: str, record_type: str, address: str) -> None: ...

    async def delete(self, host: str) -> None: ...


class Cloudflare:
    def __init__(
        self, token: str, zone_id: str, transport: httpx.AsyncBaseTransport | None = None
    ) -> None:
        self._zone = zone_id
        self._client = httpx.AsyncClient(
            base_url=API,
            headers={"Authorization": f"Bearer {token}"},
            timeout=20,
            transport=transport,
        )

    async def _records(self, host: str) -> list[dict[str, object]]:
        response = await self._client.get(
            f"/zones/{self._zone}/dns_records", params={"name": host, "per_page": 100}
        )
        response.raise_for_status()
        records: list[dict[str, object]] = response.json()["result"]
        return records

    async def foreign(self, host: str) -> bool:
        return any(r.get("comment") != COMMENT for r in await self._records(host))

    async def set(self, host: str, record_type: str, address: str) -> None:
        body = {
            "type": record_type,
            "name": host,
            "content": address,
            "ttl": 300,
            "proxied": False,
            "comment": COMMENT,
        }
        same = [r for r in await self._records(host) if r.get("type") == record_type]
        if same:
            response = await self._client.put(
                f"/zones/{self._zone}/dns_records/{same[0]['id']}", json=body
            )
        else:
            response = await self._client.post(f"/zones/{self._zone}/dns_records", json=body)
        response.raise_for_status()
        logger.info("%s %s -> %s", host, record_type, address)

    async def delete(self, host: str) -> None:
        for record in await self._records(host):
            if record.get("comment") == COMMENT:
                response = await self._client.delete(
                    f"/zones/{self._zone}/dns_records/{record['id']}"
                )
                response.raise_for_status()


class MemoryDns:
    """For tests and for trying the service without a Cloudflare token."""

    def __init__(self, foreign: set[str] | None = None) -> None:
        self.records: dict[tuple[str, str], str] = {}
        self.foreign_hosts = foreign or set()

    async def foreign(self, host: str) -> bool:
        return host in self.foreign_hosts

    async def set(self, host: str, record_type: str, address: str) -> None:
        self.records[(host, record_type)] = address

    async def delete(self, host: str) -> None:
        for k in [k for k in self.records if k[0] == host]:
            del self.records[k]


class Unconfigured:
    """Without a Cloudflare token nothing is reserved or registered."""

    async def foreign(self, host: str) -> bool:
        raise httpx.HTTPError("no Cloudflare token")

    async def set(self, host: str, record_type: str, address: str) -> None:
        raise httpx.HTTPError("no Cloudflare token")

    async def delete(self, host: str) -> None:
        raise httpx.HTTPError("no Cloudflare token")
