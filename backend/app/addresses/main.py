"""Address service: free names under the project's domain for farms (ADR-101).

A farm without a domain of its own picks a name on the website. The website checks it
and reserves it for a week with a claim code that goes into the cloud-init text. On
its first start the farm's server takes the name with that code; the service points
the name at the address the request came from and hands out a token. With the token
the server later moves the name to a new address or gives it up.

The farm's data never pass through this service: it only sets DNS records.

Run as its own container on the project's server:
    uvicorn app.addresses.main:create_app --factory
"""

import hmac
import ipaddress
import logging
import secrets
from datetime import timedelta
from functools import lru_cache
from typing import Annotated

import httpx
from fastapi import FastAPI, Header, HTTPException, Request, status
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field
from pydantic_settings import BaseSettings, SettingsConfigDict

from app.addresses import names
from app.addresses.dns import Cloudflare, Dns, Unconfigured
from app.addresses.store import Entry, Store, digest, now
from app.auth.rate_limit import RateLimiter, client_ip
from app.security_headers import SecurityHeaders

logger = logging.getLogger(__name__)


class AddressSettings(BaseSettings):
    model_config = SettingsConfigDict(env_prefix="ADDRESSES_", extra="ignore")

    zone: str = "open-schlagkartei.de"
    db_path: str = "/srv/addresses/names.sqlite3"
    cloudflare_token: str = ""
    cloudflare_zone_id: str = ""
    # The website that checks and reserves names from the browser.
    site_origin: str = "https://open-schlagkartei.de"
    reservation_days: int = 7
    reservations_per_hour: int = 10
    registrations_per_hour: int = 10
    checks_per_minute: int = 60
    max_names: int = 5000


@lru_cache
def get_address_settings() -> AddressSettings:
    return AddressSettings()


Name = Annotated[str, Field(min_length=1, max_length=60)]


class NameIn(BaseModel):
    name: Name


class Registration(BaseModel):
    name: Name
    # From the reservation on the website; without one only a free name can be taken.
    claim: str | None = Field(default=None, max_length=100)


class Availability(BaseModel):
    name: str
    host: str
    available: bool
    reason: names.Refusal | None = None


class Reservation(BaseModel):
    name: str
    host: str
    claim: str
    valid_until: str


class Registered(BaseModel):
    name: str
    host: str
    token: str


class Updated(BaseModel):
    name: str
    host: str
    address: str


def _record(address: str) -> tuple[str, str]:
    """Record type and address of the caller; only public addresses."""
    try:
        ip = ipaddress.ip_address(address)
    except ValueError as exc:
        raise HTTPException(status.HTTP_400_BAD_REQUEST, "no_public_address") from exc
    if isinstance(ip, ipaddress.IPv6Address) and ip.ipv4_mapped:
        ip = ip.ipv4_mapped
    if not ip.is_global:
        raise HTTPException(status.HTTP_400_BAD_REQUEST, "no_public_address")
    return ("A" if ip.version == 4 else "AAAA"), str(ip)


def create_app(settings: AddressSettings | None = None, dns: Dns | None = None) -> FastAPI:
    settings = settings or get_address_settings()
    if dns is None:
        if settings.cloudflare_token and settings.cloudflare_zone_id:
            dns = Cloudflare(settings.cloudflare_token, settings.cloudflare_zone_id)
        else:
            logger.warning("no Cloudflare token: names cannot be reserved")
            dns = Unconfigured()
    store = Store(settings.db_path)
    reservations = RateLimiter(settings.reservations_per_hour, window_s=3600)
    registrations = RateLimiter(settings.registrations_per_hour, window_s=3600)
    checks = RateLimiter(settings.checks_per_minute, window_s=60)

    app = FastAPI(title="Adressdienst", docs_url=None, redoc_url=None, openapi_url=None)
    app.add_middleware(SecurityHeaders)
    app.add_middleware(
        CORSMiddleware,
        allow_origins=[settings.site_origin],
        allow_methods=["GET", "POST"],
        allow_headers=["Content-Type"],
        max_age=3600,
    )
    app.state.store = store
    app.state.dns = dns

    def host(name: str) -> str:
        return f"{name}.{settings.zone}"

    async def refusal(name: str, claim: str | None = None) -> names.Refusal | None:
        """Why the name cannot be taken now; a matching claim code takes a reservation."""
        if reason := names.check(name):
            return reason
        store.drop_expired(now())
        entry = store.by_key(names.key(name))
        if entry is not None:
            claimed = (
                entry.state == "reserved"
                and claim is not None
                and entry.claim_hash is not None
                and hmac.compare_digest(entry.claim_hash, digest(claim))
            )
            if not claimed:
                return names.Refusal.taken
        try:
            if await dns.foreign(host(name)):
                return names.Refusal.taken
        except httpx.HTTPError as exc:
            raise HTTPException(status.HTTP_502_BAD_GATEWAY, "dns_unavailable") from exc
        return None

    def authorise(name: str, authorization: str | None) -> Entry:
        entry = store.by_key(names.key(names.normalise(name)))
        given = (authorization or "").removeprefix("Bearer ").strip()
        if (
            entry is None
            or entry.state != "active"
            or entry.token_hash is None
            or not hmac.compare_digest(entry.token_hash, digest(given))
        ):
            raise HTTPException(status.HTTP_403_FORBIDDEN, "wrong_token")
        return entry

    @app.get("/health")
    async def health() -> dict[str, str]:
        return {"status": "ok"}

    @app.get("/v1/names/{name}")
    async def availability(name: str, request: Request) -> Availability:
        if not checks.allow(client_ip(request)):
            raise HTTPException(status.HTTP_429_TOO_MANY_REQUESTS, "rate_limited")
        name = names.normalise(name)[:60]
        reason = await refusal(name)
        return Availability(name=name, host=host(name), available=reason is None, reason=reason)

    @app.post("/v1/reservations", status_code=status.HTTP_201_CREATED)
    async def reserve(body: NameIn, request: Request) -> Reservation:
        name = names.normalise(body.name)
        if reason := await refusal(name):
            raise HTTPException(status.HTTP_409_CONFLICT, reason.value)
        if not reservations.allow(client_ip(request)):
            raise HTTPException(status.HTTP_429_TOO_MANY_REQUESTS, "rate_limited")
        if store.count() >= settings.max_names:
            raise HTTPException(status.HTTP_503_SERVICE_UNAVAILABLE, "full")
        claim = secrets.token_urlsafe(18)
        stamp = now()
        until = stamp + timedelta(days=settings.reservation_days)
        store.put(
            Entry(
                name=name,
                key=names.key(name),
                state="reserved",
                claim_hash=digest(claim),
                token_hash=None,
                reserved_until=until,
                ipv4=None,
                ipv6=None,
                created_at=stamp,
                updated_at=stamp,
            )
        )
        return Reservation(name=name, host=host(name), claim=claim, valid_until=until.isoformat())

    @app.post("/v1/names", status_code=status.HTTP_201_CREATED)
    async def register(body: Registration, request: Request) -> Registered:
        """The farm's server takes the name and points it at its own address."""
        name = names.normalise(body.name)
        record_type, address = _record(client_ip(request))
        if reason := await refusal(name, body.claim):
            raise HTTPException(status.HTTP_409_CONFLICT, reason.value)
        if not registrations.allow(client_ip(request)):
            raise HTTPException(status.HTTP_429_TOO_MANY_REQUESTS, "rate_limited")
        if store.count() >= settings.max_names and store.by_key(names.key(name)) is None:
            raise HTTPException(status.HTTP_503_SERVICE_UNAVAILABLE, "full")
        try:
            await dns.set(host(name), record_type, address)
        except httpx.HTTPError as exc:
            raise HTTPException(status.HTTP_502_BAD_GATEWAY, "dns_unavailable") from exc
        token = secrets.token_urlsafe(32)
        stamp = now()
        store.put(
            Entry(
                name=name,
                key=names.key(name),
                state="active",
                claim_hash=None,
                token_hash=digest(token),
                reserved_until=None,
                ipv4=address if record_type == "A" else None,
                ipv6=address if record_type == "AAAA" else None,
                created_at=stamp,
                updated_at=stamp,
            )
        )
        logger.info("registered %s", name)
        return Registered(name=name, host=host(name), token=token)

    @app.put("/v1/names/{name}")
    async def update(
        name: str, request: Request, authorization: Annotated[str | None, Header()] = None
    ) -> Updated:
        """Point the name at the caller's address, e.g. after a move or for IPv6."""
        entry = authorise(name, authorization)
        record_type, address = _record(client_ip(request))
        if address != (entry.ipv4 if record_type == "A" else entry.ipv6):
            try:
                await dns.set(host(entry.name), record_type, address)
            except httpx.HTTPError as exc:
                raise HTTPException(status.HTTP_502_BAD_GATEWAY, "dns_unavailable") from exc
            if record_type == "A":
                entry.ipv4 = address
            else:
                entry.ipv6 = address
            entry.updated_at = now()
            store.put(entry)
        return Updated(name=entry.name, host=host(entry.name), address=address)

    @app.delete("/v1/names/{name}", status_code=status.HTTP_204_NO_CONTENT)
    async def give_up(name: str, authorization: Annotated[str | None, Header()] = None) -> None:
        entry = authorise(name, authorization)
        try:
            await dns.delete(host(entry.name))
        except httpx.HTTPError as exc:
            raise HTTPException(status.HTTP_502_BAD_GATEWAY, "dns_unavailable") from exc
        store.delete(entry.key)

    return app
