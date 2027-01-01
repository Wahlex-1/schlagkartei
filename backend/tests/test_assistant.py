"""KI-Assistent (ADR-095): settings, consent, permission, limit, names and suggestions.

No request ever reaches a real provider: a scripted fake stands in for the model.
"""

import json
import uuid
from collections.abc import AsyncIterator
from datetime import date
from types import SimpleNamespace
from typing import Any, cast

import pytest
from fastapi import FastAPI
from httpx import AsyncClient
from sqlalchemy import delete, func, select
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker

from app.assistant import tools
from app.assistant.people import People
from app.assistant.providers import ProviderError, RunResult, Turn
from app.assistant.secrets import decrypt_key, encrypt_key
from app.assistant.service import CONSENT_VERSION
from app.assistant.tools import Tool
from app.farm import load_modules, store_modules
from app.ids import uuid7
from app.models import (
    AssistantConfig,
    AssistantProvider,
    AssistantUsage,
    Task,
    User,
    UserRole,
    WorkRecord,
)
from tests.conftest import AdminLogin, bearer, enroll, enrollment_token
from tests.test_plots import create_plot
from tests.test_work_sessions import work_types as work_types  # fixture

ADMIN = "/api/v1/admin/assistant"
STATUS = "/api/v1/assistant/status"
CHAT = "/api/v1/assistant/chat"
KEY = "sk-test-geheim-1234567890-abcd"


class FakeProvider:
    """Runs a script of tool calls, then answers; records everything it was sent."""

    def __init__(self, script: list[tuple[str, dict[str, Any]]], answer: str) -> None:
        self.script = script
        self.answer = answer
        self.sent: list[str] = []
        self.results: list[Any] = []
        self.tools: list[str] = []

    async def run(
        self,
        *,
        system: str,
        turns: list[Turn],
        tools: list[Tool],
        call_tool: Any,
        max_calls: int,
    ) -> RunResult:
        self.tools = [t.name for t in tools]
        self.sent += [system, *(t.text for t in turns)]
        for name, args in self.script:
            result = await call_tool(name, args)
            self.results.append(result)
            self.sent.append(json.dumps(result, ensure_ascii=False, default=str))
        return RunResult(
            self.answer, input_tokens=120, output_tokens=30, calls=len(self.script) + 1
        )


class Fakes:
    def __init__(self) -> None:
        self.next: FakeProvider | Exception = FakeProvider([], "OK")
        self.made: list[tuple[AssistantProvider, str, str]] = []

    def __call__(self, provider: AssistantProvider, key: str, model: str) -> Any:
        self.made.append((provider, key, model))
        if isinstance(self.next, Exception):
            error = self.next

            class Failing:
                async def run(self, **_: Any) -> RunResult:
                    raise error

            return Failing()
        return self.next


@pytest.fixture
async def fakes(
    app: FastAPI, sessionmaker: async_sessionmaker[AsyncSession]
) -> AsyncIterator[Fakes]:
    fakes = Fakes()
    app.state.assistant_factory = fakes
    async with sessionmaker() as session:
        before, _ = await load_modules(session)
        await session.execute(delete(AssistantUsage))
        await session.execute(delete(AssistantConfig))
        await store_modules(session, before.model_copy(update={"assistant": True}))
        await session.commit()
    yield fakes
    async with sessionmaker() as session:
        await session.execute(delete(AssistantUsage))
        await session.execute(delete(AssistantConfig))
        await store_modules(session, before)
        await session.commit()


async def person(
    client: AsyncClient,
    admin: AdminLogin,
    sessionmaker: async_sessionmaker[AsyncSession],
    name: str,
    role: UserRole,
) -> dict[str, Any]:
    async with sessionmaker() as session:
        user = User(display_name=name, role=role)
        session.add(user)
        await session.commit()
    body: dict[str, Any] = (
        await enroll(client, await enrollment_token(client, admin, user.id))
    ).json()
    return {"id": str(user.id), "headers": bearer(body["access_token"])}


def settings_body(**extra: Any) -> dict[str, Any]:
    return {
        "provider": "anthropic",
        "model": "claude-haiku-5-5",
        "api_key": KEY,
        "allow_staff": True,
        "allow_seasonal": False,
        "monthly_limit": 500,
        "accepted_notice": CONSENT_VERSION,
    } | extra


async def configure(client: AsyncClient, admin: AdminLogin, **extra: Any) -> Any:
    response = await client.put(ADMIN, json=settings_body(**extra), headers=admin.headers)
    assert response.status_code == 200, response.text
    return response.json()


async def test_module_off_hides_everything(
    client: AsyncClient, admin: AdminLogin, sessionmaker: async_sessionmaker[AsyncSession]
) -> None:
    async with sessionmaker() as session:
        modules, _ = await load_modules(session)
    assert modules.assistant is False  # off for new installations
    assert (await client.get(ADMIN, headers=admin.headers)).json()["code"] == "module_off"
    status = (await client.get(STATUS, headers=admin.headers)).json()
    assert status == {
        "available": False,
        "reason": "module_off",
        "remaining": None,
        "connector": False,
        "connector_url": None,
    }
    chat = await client.post(
        CHAT, json={"turns": [{"role": "user", "text": "Hallo"}]}, headers=admin.headers
    )
    assert chat.status_code == 404


async def test_key_needs_the_notice_and_never_comes_back(
    client: AsyncClient, admin: AdminLogin, fakes: Fakes
) -> None:
    fresh = (await client.get(ADMIN, headers=admin.headers)).json()
    assert fresh["configured"] is False
    assert fresh["monthly_limit"] == 500
    assert (await client.get(STATUS, headers=admin.headers)).json()["reason"] == "not_configured"

    no_notice = await client.put(
        ADMIN, json=settings_body(accepted_notice=None), headers=admin.headers
    )
    assert no_notice.status_code == 409
    assert no_notice.json()["code"] == "notice_required"
    old = await client.put(ADMIN, json=settings_body(accepted_notice="0"), headers=admin.headers)
    assert old.json()["code"] == "notice_outdated"

    out = await configure(client, admin, monthly_limit=50)
    assert out["has_key"] is True
    assert out["key_hint"] == "…abcd"
    assert out["consented"] is True
    assert out["monthly_limit"] == 50
    assert KEY not in json.dumps(out)
    assert KEY not in (await client.get(ADMIN, headers=admin.headers)).text

    # Another provider gets the data: confirm again.
    switched = await client.put(
        ADMIN,
        json=settings_body(
            provider="openai", model="gpt-5-mini", api_key=None, accepted_notice=None
        ),
        headers=admin.headers,
    )
    assert switched.json()["code"] == "notice_required"

    # Removing the key needs no notice.
    removed = await client.put(
        ADMIN, json=settings_body(api_key="", accepted_notice=None), headers=admin.headers
    )
    assert removed.json()["has_key"] is False


async def test_settings_are_for_the_farm_manager_only(
    client: AsyncClient,
    admin: AdminLogin,
    sessionmaker: async_sessionmaker[AsyncSession],
    fakes: Fakes,
) -> None:
    staff = await person(client, admin, sessionmaker, "Karl Kellermann", UserRole.staff)
    assert (await client.get(ADMIN, headers=staff["headers"])).status_code == 403
    assert (
        await client.put(ADMIN, json=settings_body(), headers=staff["headers"])
    ).status_code == 403


async def test_who_may_ask(
    client: AsyncClient,
    admin: AdminLogin,
    sessionmaker: async_sessionmaker[AsyncSession],
    fakes: Fakes,
) -> None:
    staff = await person(client, admin, sessionmaker, "Karl Kellermann", UserRole.staff)
    seasonal = await person(client, admin, sessionmaker, "Ana Popescu", UserRole.seasonal)
    await configure(client, admin)
    assert (await client.get(STATUS, headers=admin.headers)).json()["available"] is True
    assert (await client.get(STATUS, headers=staff["headers"])).json() == {
        "available": True,
        "reason": None,
        "remaining": 500,
        "connector": False,
        "connector_url": None,
    }
    assert (await client.get(STATUS, headers=seasonal["headers"])).json()["reason"] == "not_allowed"
    denied = await client.post(
        CHAT, json={"turns": [{"role": "user", "text": "Hallo"}]}, headers=seasonal["headers"]
    )
    assert denied.status_code == 403

    await configure(client, admin, allow_staff=False, allow_seasonal=True, api_key=None)
    assert (await client.get(STATUS, headers=staff["headers"])).json()["reason"] == "not_allowed"
    assert (await client.get(STATUS, headers=seasonal["headers"])).json()["available"] is True


async def test_chat_hides_names_and_only_suggests(
    client: AsyncClient,
    admin: AdminLogin,
    sessionmaker: async_sessionmaker[AsyncSession],
    fakes: Fakes,
    work_types: dict[str, str],
    cadastre: None,
) -> None:
    staff = await person(client, admin, sessionmaker, "Hans Müller", UserRole.staff)
    await person(client, admin, sessionmaker, "Bogdan Ionescu", UserRole.seasonal)
    plot = await create_plot(client, admin, "100", name="Bannäcker")
    await configure(client, admin)
    async with sessionmaker() as session:
        records_before = await session.scalar(select(func.count()).select_from(WorkRecord))

    work_type_id = next(iter(work_types.values()))
    fake = FakeProvider([], "")
    fakes.next = fake
    # The model looks up the people, then suggests the entry for Hans.
    async with sessionmaker() as session:
        everyone = list(await session.scalars(select(User)))
    hans = People(everyone, uuid.UUID(staff["id"])).ref(uuid.UUID(staff["id"]))
    fake.script = [
        ("list_people", {}),
        ("list_plots", {}),
        (
            "propose_work_entry",
            {
                "work_type_id": work_type_id,
                "plot_ids": [plot["id"]],
                "date": "2026-12-01",
                "hours": 3,
                "people": [hans],
                "note": f"mit {hans}",
            },
        ),
    ]
    fake.answer = f"Ich habe den Eintrag für {hans} vorbereitet."
    response = await client.post(
        CHAT,
        json={
            "turns": [
                {"role": "user", "text": "Was hat Bogdan gemacht?"},
                {"role": "assistant", "text": "Bogdan hat gelesen."},
                {"role": "user", "text": "Hans Müller hat heute 3 Stunden die Bannäcker gemulcht"},
            ],
            "context": {"page": "overview"},
        },
        headers=staff["headers"],
    )
    assert response.status_code == 200, response.text
    body = response.json()
    assert body["text"] == "Ich habe den Eintrag für Hans Müller vorbereitet."
    assert body["remaining"] == 499
    [proposal] = body["proposals"]
    assert proposal["kind"] == "work_entry"
    assert proposal["data"]["plots"] == [{"id": plot["id"], "name": "Bannäcker"}]
    assert proposal["data"]["hours"] == 3
    assert proposal["data"]["people"] == [{"id": staff["id"], "name": "Hans Müller"}]
    assert proposal["data"]["note"] == "mit Hans Müller"

    sent = "\n".join(fake.sent)
    for name in ("Hans", "Müller", "Bogdan", "Ionescu", KEY):
        assert name not in sent
    assert "Bannäcker" in sent  # plot names are farm data, not personal data

    async with sessionmaker() as session:
        assert await session.scalar(select(func.count()).select_from(WorkRecord)) == records_before
        [usage] = list(await session.scalars(select(AssistantUsage)))
    assert (usage.input_tokens, usage.output_tokens, usage.error) == (120, 30, None)
    assert fakes.made[-1] == (AssistantProvider.anthropic, KEY, "claude-haiku-5-5")


async def test_tools_follow_role_and_modules(
    client: AsyncClient,
    admin: AdminLogin,
    sessionmaker: async_sessionmaker[AsyncSession],
    fakes: Fakes,
) -> None:
    seasonal = await person(client, admin, sessionmaker, "Ana Popescu", UserRole.seasonal)
    await configure(client, admin, allow_seasonal=True)
    fake = FakeProvider([], "ok")
    fakes.next = fake
    await client.post(CHAT, json={"turns": [{"role": "user", "text": "Hi"}]}, headers=admin.headers)
    assert {"spray_history", "stock_levels", "propose_task"} <= set(fake.tools)

    fake = FakeProvider([], "ok")
    fakes.next = fake
    await client.post(
        CHAT, json={"turns": [{"role": "user", "text": "Hi"}]}, headers=seasonal["headers"]
    )
    assert not {"spray_history", "stock_levels", "propose_task"} & set(fake.tools)
    assert "propose_work_entry" in fake.tools

    async with sessionmaker() as session:
        modules, _ = await load_modules(session)
        await store_modules(session, modules.model_copy(update={"spray": False, "alerts": False}))
        await session.commit()
    fake = FakeProvider([], "ok")
    fakes.next = fake
    await client.post(CHAT, json={"turns": [{"role": "user", "text": "Hi"}]}, headers=admin.headers)
    assert not {"spray_history", "recent_alerts", "propose_alert"} & set(fake.tools)


async def test_monthly_limit(client: AsyncClient, admin: AdminLogin, fakes: Fakes) -> None:
    await configure(client, admin, monthly_limit=1)
    ok = await client.post(
        CHAT, json={"turns": [{"role": "user", "text": "Hi"}]}, headers=admin.headers
    )
    assert ok.json()["remaining"] == 0
    assert (await client.get(STATUS, headers=admin.headers)).json() == {
        "available": False,
        "reason": "limit_reached",
        "remaining": 0,
        "connector": False,
        "connector_url": None,
    }
    again = await client.post(
        CHAT, json={"turns": [{"role": "user", "text": "Hi"}]}, headers=admin.headers
    )
    assert again.status_code == 429
    assert again.json()["code"] == "limit_reached"
    # The farm manager raises it.
    await configure(client, admin, monthly_limit=2, api_key=None, accepted_notice=None)
    assert (await client.get(STATUS, headers=admin.headers)).json()["remaining"] == 1


async def test_provider_errors_are_counted_and_shown(
    client: AsyncClient,
    admin: AdminLogin,
    sessionmaker: async_sessionmaker[AsyncSession],
    fakes: Fakes,
) -> None:
    await configure(client, admin)
    fakes.next = ProviderError("assistant_key_invalid", "401")
    response = await client.post(
        CHAT, json={"turns": [{"role": "user", "text": "Hi"}]}, headers=admin.headers
    )
    assert response.status_code == 502
    assert response.json()["code"] == "assistant_key_invalid"
    async with sessionmaker() as session:
        [usage] = list(await session.scalars(select(AssistantUsage)))
    assert usage.error == "assistant_key_invalid"

    test = await client.post(f"{ADMIN}/test", headers=admin.headers)
    assert test.json() == {"ok": False, "code": "assistant_key_invalid"}
    fakes.next = FakeProvider([], "OK")
    assert (await client.post(f"{ADMIN}/test", headers=admin.headers)).json() == {
        "ok": True,
        "code": None,
    }


async def test_last_turn_must_be_the_question(
    client: AsyncClient, admin: AdminLogin, fakes: Fakes
) -> None:
    await configure(client, admin)
    response = await client.post(
        CHAT,
        json={"turns": [{"role": "user", "text": "a"}, {"role": "assistant", "text": "b"}]},
        headers=admin.headers,
    )
    assert response.status_code == 422


def test_key_is_encrypted_with_the_jwt_secret() -> None:
    token = encrypt_key(KEY, "a" * 40)
    assert KEY not in token
    assert decrypt_key(token, "a" * 40) == KEY
    assert decrypt_key(token, "b" * 40) is None


def test_people_hide_and_reveal() -> None:
    hans = User(id=uuid7(), display_name="Hans Müller", username="hans", role=UserRole.staff)
    hanna = User(id=uuid7(), display_name="Hanna Müller", role=UserRole.admin)
    people = People([hanna, hans], uuid.uuid4())
    h, a = people.ref(hans.id), people.ref(hanna.id)
    assert {h, a} == {"Person 1", "Person 2"}
    hidden = people.hide("Hans und Hanna Müller, dann hans; Hansen bleibt")
    assert hidden == f"{h} und {a}, dann {h}; Hansen bleibt"
    # "Müller" alone belongs to two people and stays.
    assert people.hide("Frau Müller") == "Frau Müller"
    assert people.reveal(f"{h} und {a}") == "Hans Müller und Hanna Müller"
    assert people.resolve(str(a)) == hanna.id


@pytest.mark.usefixtures("cadastre")
async def test_list_plots_names_the_crop_of_the_farm_year(
    client: AsyncClient,
    admin: AdminLogin,
    sessionmaker: async_sessionmaker[AsyncSession],
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    field = await create_plot(client, admin, "103", kind="arable", name="Fruchtfolge")
    for season, name in ((2041, "Zuckerrübe"), (2042, "Winterweizen")):
        response = await client.post(
            f"/api/v1/admin/plots/{field['id']}/crops",
            json={"season": season, "crop_eppo_code": "ZZTST", "crop_name": name},
            headers=admin.headers,
        )
        assert response.status_code == 201, response.text

    async def crop(today: date) -> str:
        monkeypatch.setattr(tools, "_today", lambda: today)
        async with sessionmaker() as session:
            context = cast(tools.ToolContext, SimpleNamespace(session=session, user=User()))
            result = await tools.list_plots(context, {})
        return str(next(r for r in result["rows"] if r["id"] == field["id"])["crop_this_season"])

    assert await crop(date(2041, 10, 31)) == "Zuckerrübe"
    assert await crop(date(2041, 11, 1)) == "Winterweizen"


async def test_open_tasks_name_the_products_and_drafts_only_to_admin(
    client: AsyncClient,
    admin: AdminLogin,
    sessionmaker: async_sessionmaker[AsyncSession],
    work_types: dict[str, str],
    fakes: Fakes,
) -> None:
    """ADR-124."""
    staff = await person(client, admin, sessionmaker, "Max Beispiel", UserRole.staff)
    await configure(client, admin)
    mark = uuid.uuid4().hex[:8]
    async with sessionmaker() as session, session.begin():
        product = {"product_id": str(uuid.uuid4()), "use_ids": []}
        for title, released in ((f"Spritzen {mark}", True), (f"Entwurf {mark}", False)):
            session.add(
                Task(
                    title=title,
                    work_type_id=uuid.UUID(work_types["plant_protection"]),
                    plot_ids=[],
                    due_date=date(2000, 1, 1),
                    released=released,
                    materials=[
                        {**product, "amount_per_ha": 3.2, "product_name": "Schwefel", "unit": "kg"}
                    ],
                )
            )

    async def found(headers: dict[str, str]) -> dict[str, Any]:
        fake = FakeProvider([("open_tasks", {})], "ok")
        fakes.next = fake
        response = await client.post(
            CHAT, json={"turns": [{"role": "user", "text": "Was steht an?"}]}, headers=headers
        )
        assert response.status_code == 200, response.text
        [result] = fake.results
        rows = result["rows"]
        return {t["title"]: t for t in rows if mark in (t["title"] or "")}

    tasks = await found(admin.headers)
    assert tasks[f"Spritzen {mark}"]["materials"] == [
        {"name": "Schwefel", "per_ha": 3.2, "unit": "kg"}
    ]
    assert "draft" not in tasks[f"Spritzen {mark}"]
    assert tasks[f"Entwurf {mark}"]["draft"] is True
    assert set(await found(staff["headers"])) == {f"Spritzen {mark}"}
