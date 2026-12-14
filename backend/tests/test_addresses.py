"""Address service: free names for farms without a domain (ADR-101)."""

from collections.abc import AsyncIterator
from datetime import timedelta

import pytest
from httpx import ASGITransport, AsyncClient

from app.addresses import names
from app.addresses.dns import MemoryDns
from app.addresses.main import AddressSettings, create_app
from app.addresses.store import now

# Public addresses; no request leaves the test.
SERVER = {"cf-connecting-ip": "5.75.0.25"}
OTHER = {"cf-connecting-ip": "49.12.0.7"}


@pytest.fixture
def dns() -> MemoryDns:
    return MemoryDns(foreign={"mail.open-schlagkartei.de", "hof.open-schlagkartei.de"})


@pytest.fixture
async def client(dns: MemoryDns, monkeypatch: pytest.MonkeyPatch) -> AsyncIterator[AsyncClient]:
    # 203.0.113.0/24 and 198.51.100.0/24 are documentation ranges, not global.
    import ipaddress

    monkeypatch.setattr(
        ipaddress.IPv4Address,
        "is_global",
        property(lambda self: not self.is_private or str(self).startswith(("203.", "198."))),
    )
    app = create_app(AddressSettings(db_path=":memory:"), dns=dns)
    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as c:
        c.app = app  # type: ignore[attr-defined]
        yield c


def test_names_are_normalised_and_checked() -> None:
    assert names.normalise(" Weingut Müller ") == "weingut-mueller"
    assert names.check("weingut-mueller") is None
    assert names.check("a") is names.Refusal.invalid
    assert names.check("-hof") is names.Refusal.invalid
    assert names.check("xn--mller-kva") is names.Refusal.invalid
    assert names.check("www") is names.Refusal.reserved
    assert names.check("de-mo") is names.Refusal.reserved
    assert names.check("sparkasse-login") is names.Refusal.reserved


async def test_reserve_then_the_server_takes_the_name(client: AsyncClient, dns: MemoryDns) -> None:
    free = await client.get("/v1/names/Weingut Müller")
    reserved = await client.post("/v1/reservations", json={"name": "Weingut Müller"})
    claim = reserved.json()["claim"]
    # Someone else, also spelt without the hyphen, gets nothing.
    again = await client.get("/v1/names/weingutmueller")
    stolen = await client.post("/v1/names", json={"name": "weingutmueller"}, headers=OTHER)
    wrong = await client.post(
        "/v1/names", json={"name": "weingut-mueller", "claim": "falsch"}, headers=OTHER
    )
    taken = await client.post(
        "/v1/names", json={"name": "weingut-mueller", "claim": claim}, headers=SERVER
    )

    assert free.json() == {
        "name": "weingut-mueller",
        "host": "weingut-mueller.open-schlagkartei.de",
        "available": True,
        "reason": None,
    }
    assert reserved.status_code == 201
    assert again.json()["available"] is False
    assert again.json()["reason"] == "taken"
    assert stolen.status_code == 409
    assert wrong.status_code == 409
    assert taken.status_code == 201, taken.text
    assert taken.json()["host"] == "weingut-mueller.open-schlagkartei.de"
    assert dns.records == {("weingut-mueller.open-schlagkartei.de", "A"): "5.75.0.25"}
    # The claim works only once.
    twice = await client.post(
        "/v1/names", json={"name": "weingut-mueller", "claim": claim}, headers=OTHER
    )
    assert twice.status_code == 409


async def test_a_free_name_can_be_taken_without_reservation(
    client: AsyncClient, dns: MemoryDns
) -> None:
    response = await client.post("/v1/names", json={"name": "hof-sonnenberg"}, headers=SERVER)
    assert response.status_code == 201
    token = response.json()["token"]
    auth = {"authorization": f"Bearer {token}"}

    moved = await client.put("/v1/names/hof-sonnenberg", headers={**OTHER, **auth})
    v6 = await client.put(
        "/v1/names/hof-sonnenberg", headers={"cf-connecting-ip": "2a01:4f8::1", **auth}
    )
    foreign = await client.put("/v1/names/hof-sonnenberg", headers={**OTHER, "authorization": "x"})

    assert moved.json()["address"] == "49.12.0.7"
    assert v6.status_code == 200
    assert dns.records == {
        ("hof-sonnenberg.open-schlagkartei.de", "A"): "49.12.0.7",
        ("hof-sonnenberg.open-schlagkartei.de", "AAAA"): "2a01:4f8::1",
    }
    assert foreign.status_code == 403

    gone = await client.delete("/v1/names/hof-sonnenberg", headers=auth)
    assert gone.status_code == 204
    assert dns.records == {}
    assert (await client.get("/v1/names/hof-sonnenberg")).json()["available"] is True


async def test_names_in_use_elsewhere_and_private_addresses_are_refused(
    client: AsyncClient,
) -> None:
    hof = await client.get("/v1/names/hof")
    mail = await client.post("/v1/reservations", json={"name": "mail"})
    private = await client.post(
        "/v1/names", json={"name": "privat-hof"}, headers={"cf-connecting-ip": "192.168.1.5"}
    )
    assert hof.json()["reason"] == "taken"  # a record not made by the service
    assert mail.status_code == 409
    assert mail.json()["detail"] == "reserved"
    assert private.status_code == 400


async def test_reservations_expire(client: AsyncClient) -> None:
    await client.post("/v1/reservations", json={"name": "weingut-alt"})
    store = client.app.state.store  # type: ignore[attr-defined]
    entry = store.by_key("weingutalt")
    entry.reserved_until = now() - timedelta(minutes=1)
    store.put(entry)
    assert (await client.get("/v1/names/weingut-alt")).json()["available"] is True


async def test_the_website_may_ask(client: AsyncClient) -> None:
    response = await client.options(
        "/v1/reservations",
        headers={
            "origin": "https://open-schlagkartei.de",
            "access-control-request-method": "POST",
            "access-control-request-headers": "content-type",
        },
    )
    assert response.headers["access-control-allow-origin"] == "https://open-schlagkartei.de"


async def test_cloudflare_records_are_created_updated_and_only_own_ones_deleted() -> None:
    import httpx

    from app.addresses.dns import COMMENT, Cloudflare

    records = [
        {"id": "r1", "type": "A", "name": "x.open-schlagkartei.de", "comment": COMMENT},
        {"id": "r2", "type": "TXT", "name": "x.open-schlagkartei.de", "comment": None},
    ]
    seen: list[tuple[str, str]] = []

    def handle(request: httpx.Request) -> httpx.Response:
        seen.append((request.method, request.url.path))
        assert request.headers["authorization"] == "Bearer tok"
        if request.method == "GET":
            return httpx.Response(200, json={"result": records})
        return httpx.Response(200, json={"result": {}})

    cf = Cloudflare("tok", "zone", transport=httpx.MockTransport(handle))
    assert await cf.foreign("x.open-schlagkartei.de") is True
    await cf.set("x.open-schlagkartei.de", "A", "5.75.0.25")
    await cf.set("x.open-schlagkartei.de", "AAAA", "2a01:4f8::1")
    await cf.delete("x.open-schlagkartei.de")

    writes = [s for s in seen if s[0] != "GET"]
    assert writes == [
        ("PUT", "/client/v4/zones/zone/dns_records/r1"),
        ("POST", "/client/v4/zones/zone/dns_records"),
        ("DELETE", "/client/v4/zones/zone/dns_records/r1"),
    ]


async def test_without_cloudflare_nothing_is_promised() -> None:
    app = create_app(AddressSettings(db_path=":memory:"))
    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as c:
        check = await c.get("/v1/names/weingut-x")
        reserve = await c.post("/v1/reservations", json={"name": "weingut-x"})
    assert check.status_code == 502
    assert reserve.status_code == 502
