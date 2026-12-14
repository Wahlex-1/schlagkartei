"""Connector for Claude and ChatGPT (ADR-098): OAuth with a code confirmed in the app,
the MCP endpoint, hidden names, links instead of saving, revoking.

The client side is played by the test exactly as Claude or ChatGPT do it: register,
send the browser to /authorize with PKCE, exchange the code, call /mcp.
"""

import base64
import hashlib
import json
import re
import secrets
from collections.abc import AsyncIterator
from typing import Any
from urllib.parse import parse_qs, urlsplit

import pytest
from fastapi import FastAPI
from httpx import AsyncClient
from sqlalchemy import delete, func, select
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker

from app.assistant import connector
from app.farm import load_modules, store_modules
from app.models import (
    AssistantConfig,
    AssistantUsage,
    McpAuthRequest,
    McpClient,
    McpGrant,
    McpToken,
    UserRole,
    WorkRecord,
)
from tests.conftest import AdminLogin
from tests.test_assistant import person
from tests.test_plots import create_plot
from tests.test_work_sessions import work_types as work_types  # fixture

ADMIN = "/api/v1/admin/assistant"
API = "/api/v1/assistant"
CALLBACK = "https://claude.ai/api/mcp/auth_callback"
MCP_HEADERS = {"Accept": "application/json, text/event-stream"}


async def _clear(session: AsyncSession) -> None:
    for table in (McpToken, McpGrant, McpAuthRequest, McpClient, AssistantUsage, AssistantConfig):
        await session.execute(delete(table))


@pytest.fixture
async def module_on(
    app: FastAPI, sessionmaker: async_sessionmaker[AsyncSession]
) -> AsyncIterator[None]:
    async with sessionmaker() as session:
        before, _ = await load_modules(session)
        await _clear(session)
        await store_modules(session, before.model_copy(update={"assistant": True}))
        await session.commit()
    yield
    async with sessionmaker() as session:
        await _clear(session)
        await store_modules(session, before)
        await session.commit()


def connector_settings(**extra: Any) -> dict[str, Any]:
    return {
        "provider": "anthropic",
        "model": "claude-haiku-5-5",
        "allow_staff": True,
        "allow_seasonal": False,
        "monthly_limit": 500,
        "mcp_enabled": True,
        "accepted_mcp_notice": connector.CONSENT_VERSION,
    } | extra


@pytest.fixture
async def switched_on(client: AsyncClient, admin: AdminLogin, module_on: None) -> None:
    response = await client.put(ADMIN, json=connector_settings(), headers=admin.headers)
    assert response.status_code == 200, response.text


async def register(client: AsyncClient) -> str:
    response = await client.post(
        "/register",
        json={
            "redirect_uris": [CALLBACK],
            "client_name": "Claude",
            "token_endpoint_auth_method": "none",
            "grant_types": ["authorization_code", "refresh_token"],
            "response_types": ["code"],
        },
    )
    assert response.status_code == 201, response.text
    client_id: str = response.json()["client_id"]
    return client_id


def pkce() -> tuple[str, str]:
    verifier = secrets.token_urlsafe(48)
    challenge = (
        base64.urlsafe_b64encode(hashlib.sha256(verifier.encode()).digest()).decode().rstrip("=")
    )
    return verifier, challenge


async def start(client: AsyncClient, client_id: str, challenge: str) -> tuple[str, str]:
    """Browser at /authorize: lands on the waiting page; returns its path and the code."""
    response = await client.get(
        "/authorize",
        params={
            "response_type": "code",
            "client_id": client_id,
            "redirect_uri": CALLBACK,
            "code_challenge": challenge,
            "code_challenge_method": "S256",
            "state": "zustand-1",
        },
    )
    assert response.status_code == 302, response.text
    location = urlsplit(response.headers["location"])
    assert location.netloc == "schlagkartei.test"
    page = await client.get(f"{location.path}?{location.query}")
    assert page.status_code == 200
    assert "Claude" in page.text
    code = re.search(r'class="code">([A-Z0-9-]+)<', page.text)
    assert code is not None
    return f"{location.path}?{location.query}", code.group(1)


async def connect(client: AsyncClient, who: dict[str, Any]) -> dict[str, Any]:
    """The whole flow for one person; returns the token answer and the client id."""
    client_id = await register(client)
    verifier, challenge = pkce()
    waiting, code = await start(client, client_id, challenge)
    check = await client.post(f"{API}/connect/check", json={"code": code}, headers=who["headers"])
    assert check.status_code == 200, check.text
    assert check.json() == {"client_name": "Claude", "redirect_host": "claude.ai"}
    decided = await client.post(
        f"{API}/connect/decide", json={"code": code.lower(), "allow": True}, headers=who["headers"]
    )
    assert decided.status_code == 204, decided.text
    back = await client.get(waiting)
    assert back.status_code == 302
    query = parse_qs(urlsplit(back.headers["location"]).query)
    assert back.headers["location"].startswith(CALLBACK)
    assert query["state"] == ["zustand-1"]
    token = await client.post(
        "/token",
        data={
            "grant_type": "authorization_code",
            "code": query["code"][0],
            "redirect_uri": CALLBACK,
            "client_id": client_id,
            "code_verifier": verifier,
        },
    )
    assert token.status_code == 200, token.text
    return token.json() | {"client_id": client_id}


async def rpc(
    client: AsyncClient, token: str | None, method: str, params: dict[str, Any] | None = None
) -> Any:
    headers = dict(MCP_HEADERS)
    if token:
        headers["Authorization"] = f"Bearer {token}"
    body = {"jsonrpc": "2.0", "id": 1, "method": method, "params": params or {}}
    return await client.post("/mcp", json=body, headers=headers)


async def initialize(client: AsyncClient, token: str) -> None:
    response = await rpc(
        client,
        token,
        "initialize",
        {
            "protocolVersion": "2025-06-18",
            "capabilities": {},
            "clientInfo": {"name": "test", "version": "1"},
        },
    )
    assert response.status_code == 200, response.text
    assert response.json()["result"]["serverInfo"]["name"] == "schlagkartei"


async def call(client: AsyncClient, token: str, name: str, args: dict[str, Any]) -> Any:
    response = await rpc(client, token, "tools/call", {"name": name, "arguments": args})
    assert response.status_code == 200, response.text
    result = response.json()["result"]
    return json.loads(result["content"][0]["text"]), result.get("isError", False)


async def test_metadata_points_clients_to_the_login(client: AsyncClient) -> None:
    resource = await client.get("/.well-known/oauth-protected-resource/mcp")
    assert resource.status_code == 200
    assert resource.json()["resource"] == "https://schlagkartei.test/mcp"
    assert resource.json()["authorization_servers"] == ["https://schlagkartei.test/"]
    server = (await client.get("/.well-known/oauth-authorization-server")).json()
    assert server["authorization_endpoint"] == "https://schlagkartei.test/authorize"
    assert server["registration_endpoint"] == "https://schlagkartei.test/register"
    assert server["code_challenge_methods_supported"] == ["S256"]
    unauthenticated = await rpc(client, None, "tools/list")
    assert unauthenticated.status_code == 401
    assert "oauth-protected-resource/mcp" in unauthenticated.headers["www-authenticate"]


async def test_registration_needs_the_switch(
    client: AsyncClient, admin: AdminLogin, module_on: None
) -> None:
    response = await client.post("/register", json={"redirect_uris": [CALLBACK]})
    assert response.status_code == 400
    # Switching on needs the notice on the subscriptions of Claude and ChatGPT.
    refused = await client.put(
        ADMIN, json=connector_settings(accepted_mcp_notice=None), headers=admin.headers
    )
    assert refused.status_code == 409
    assert refused.json()["code"] == "mcp_notice_required"
    on = await client.put(ADMIN, json=connector_settings(), headers=admin.headers)
    assert on.json()["mcp_enabled"] is True
    assert on.json()["mcp_url"] == "https://schlagkartei.test/mcp"
    assert on.json()["has_key"] is False  # no API key needed for the connector


async def test_connect_and_read_with_hidden_names(
    client: AsyncClient,
    admin: AdminLogin,
    sessionmaker: async_sessionmaker[AsyncSession],
    switched_on: None,
    work_types: dict[str, Any],
    cadastre: None,
) -> None:
    staff = await person(client, admin, sessionmaker, "Käthe Rebmann", UserRole.staff)
    status = (await client.get(f"{API}/status", headers=staff["headers"])).json()
    assert status["connector"] is True
    assert status["connector_url"] == "https://schlagkartei.test/mcp"
    token = await connect(client, staff)
    access = token["access_token"]
    await initialize(client, access)

    listed = (await rpc(client, access, "tools/list")).json()["result"]["tools"]
    names = {t["name"] for t in listed}
    assert {"about_farm", "list_plots", "list_people", "propose_work_entry"} <= names
    assert "propose_task" not in names  # admin only, as in the app
    assert all(t["annotations"]["readOnlyHint"] for t in listed)

    about, _ = await call(client, access, "about_farm", {})
    me = about["es_fragt"]
    assert re.fullmatch(r"Person \d+", me)
    people, _ = await call(client, access, "list_people", {})
    assert me in {p["ref"] for p in people}

    plot = await create_plot(client, admin, "100", name="Kirchberg")
    suggestion, error = await call(
        client,
        access,
        "propose_work_entry",
        {
            "work_type_id": next(iter(work_types.values())),
            "plot_ids": [plot["id"]],
            "hours": 3,
            "people": [me],
            "note": "mit Käthe Rebmann gemulcht",
        },
    )
    assert not error
    link = suggestion["link"]
    assert link.startswith("https://schlagkartei.test/#/assistant/draft?d=")
    encoded = link.split("d=", 1)[1]
    draft = json.loads(base64.urlsafe_b64decode(encoded + "=" * (-len(encoded) % 4)))
    assert draft["kind"] == "work_entry"
    assert draft["data"]["people"][0]["name"] == me
    # Nothing that went to Claude carries the name, and nothing was saved.
    assert "Käthe" not in json.dumps(suggestion, ensure_ascii=False)
    assert "Rebmann" not in json.dumps(people, ensure_ascii=False)
    async with sessionmaker() as session:
        saved = await session.scalar(
            select(func.count()).select_from(WorkRecord).where(WorkRecord.plot_id == plot["id"])
        )
    assert saved == 0

    # The app shows who is who.
    refs = (await client.get(f"{API}/people", headers=staff["headers"])).json()
    assert {"ref": me, "name": "Käthe Rebmann", "active": True} in refs


async def test_refresh_rotates_and_revoking_ends_access(
    client: AsyncClient,
    admin: AdminLogin,
    sessionmaker: async_sessionmaker[AsyncSession],
    switched_on: None,
) -> None:
    staff = await person(client, admin, sessionmaker, "Max Muster", UserRole.staff)
    token = await connect(client, staff)
    refreshed = await client.post(
        "/token",
        data={
            "grant_type": "refresh_token",
            "refresh_token": token["refresh_token"],
            "client_id": token["client_id"],
        },
    )
    assert refreshed.status_code == 200, refreshed.text
    again = await client.post(
        "/token",
        data={
            "grant_type": "refresh_token",
            "refresh_token": token["refresh_token"],
            "client_id": token["client_id"],
        },
    )
    assert again.status_code == 400  # the old refresh token was used up
    access = refreshed.json()["access_token"]
    assert (await rpc(client, access, "tools/list")).status_code == 200

    mine = (await client.get(f"{API}/connections", headers=staff["headers"])).json()
    assert [c["client_name"] for c in mine] == ["Claude"]
    everyone = (await client.get(f"{API}/connections?everyone=true", headers=admin.headers)).json()
    assert mine[0]["id"] in {c["id"] for c in everyone}
    # The farm manager may end anyone's connection.
    gone = await client.delete(f"{API}/connections/{mine[0]['id']}", headers=admin.headers)
    assert gone.status_code == 204
    assert (await rpc(client, access, "tools/list")).status_code == 401
    assert (await client.get(f"{API}/connections", headers=staff["headers"])).json() == []


async def test_refused_or_wrong_codes_give_no_access(
    client: AsyncClient,
    admin: AdminLogin,
    sessionmaker: async_sessionmaker[AsyncSession],
    switched_on: None,
) -> None:
    staff = await person(client, admin, sessionmaker, "Erna Probe", UserRole.staff)
    client_id = await register(client)
    _, challenge = pkce()
    waiting, code = await start(client, client_id, challenge)
    wrong = await client.post(
        f"{API}/connect/check", json={"code": "AAAA-AAAA"}, headers=staff["headers"]
    )
    assert wrong.status_code == 404
    refused = await client.post(
        f"{API}/connect/decide", json={"code": code, "allow": False}, headers=staff["headers"]
    )
    assert refused.status_code == 204
    back = await client.get(waiting)
    assert parse_qs(urlsplit(back.headers["location"]).query)["error"] == ["access_denied"]
    # The waiting page works once; afterwards it only says the login expired.
    assert "abgelaufen" in (await client.get(waiting)).text


async def test_switching_off_or_disallowing_stops_the_tools(
    client: AsyncClient,
    admin: AdminLogin,
    sessionmaker: async_sessionmaker[AsyncSession],
    switched_on: None,
) -> None:
    seasonal = await person(client, admin, sessionmaker, "Saison Kraft", UserRole.seasonal)
    # Seasonal workers only once the farm manager allows them.
    status = (await client.get(f"{API}/status", headers=seasonal["headers"])).json()
    assert status["connector"] is False
    assert (await client.get(f"{API}/people", headers=seasonal["headers"])).status_code == 403
    await client.put(ADMIN, json=connector_settings(allow_seasonal=True), headers=admin.headers)
    token = await connect(client, seasonal)
    access = token["access_token"]
    tools = (await rpc(client, access, "tools/list")).json()["result"]["tools"]
    assert "spray_history" not in {t["name"] for t in tools}

    await client.put(ADMIN, json=connector_settings(mcp_enabled=False), headers=admin.headers)
    assert (await rpc(client, access, "tools/list")).json()["result"]["tools"] == []
    result, error = await call(client, access, "list_plots", {})
    assert error
    assert "ausgeschaltet" in result["error"]
    # Not reachable for new connections either.
    assert (await client.post("/register", json={"redirect_uris": [CALLBACK]})).status_code == 400
