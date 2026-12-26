"""Setup in the browser (ADR-092): setup link, checklist and the server helper bridge."""

import importlib.util
import json
import subprocess
from collections.abc import AsyncIterator
from datetime import UTC, datetime, timedelta
from pathlib import Path
from types import ModuleType
from typing import Any

import pytest
from fastapi import FastAPI
from httpx import AsyncClient
from sqlalchemy import delete, select, update
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker

from app.models import AuthEvent, AuthEventKind, FarmSetting, User, UserRole
from app.setup import code
from tests.conftest import AdminLogin

REPO = Path(__file__).resolve().parents[2]
PASSWORD = "ein-langes-passwort"


@pytest.fixture
async def no_admin(sessionmaker: async_sessionmaker[AsyncSession]) -> AsyncIterator[None]:
    """Other tests leave farm managers behind; hide them while a test needs none."""
    async with sessionmaker() as session:
        ids = list(await session.scalars(select(User.id).where(User.role == UserRole.admin)))
        await session.execute(update(User).where(User.id.in_(ids)).values(role=UserRole.staff))
        await session.commit()
    yield
    async with sessionmaker() as session:
        await session.execute(update(User).where(User.id.in_(ids)).values(role=UserRole.admin))
        await session.execute(delete(AuthEvent).where(AuthEvent.kind == AuthEventKind.setup_failed))
        await session.execute(delete(FarmSetting).where(FarmSetting.key == code.SETUP_CODE_KEY))
        await session.commit()


async def _new_code(
    sessionmaker: async_sessionmaker[AsyncSession], own: str | None = None, **kw: datetime
) -> str:
    async with sessionmaker() as session:
        value, _ = await code.create(session, own, **kw)
        await session.commit()
    return value


def _body(setup_code: str, username: str = "chefin") -> dict[str, str]:
    return {
        "code": setup_code,
        "username": username,
        "display_name": "Erika Muster",
        "password": PASSWORD,
    }


@pytest.mark.usefixtures("no_admin")
async def test_setup_link_creates_the_first_farm_manager(
    client: AsyncClient, sessionmaker: async_sessionmaker[AsyncSession]
) -> None:
    assert (await client.get("/api/v1/setup/status")).json() == {"open": True}
    setup_code = await _new_code(sessionmaker)

    wrong = await client.post("/api/v1/setup/admin", json=_body("falsch-falsch-falsch"))
    assert wrong.status_code == 403
    assert wrong.json()["code"] == "setup_code_invalid"

    response = await client.post("/api/v1/setup/admin", json=_body(setup_code))
    assert response.status_code == 200, response.text
    token = response.json()["access_token"]
    assert response.json()["user"]["role"] == "admin"
    assert "sk_refresh" in response.headers["set-cookie"]
    me = await client.get("/api/v1/auth/me", headers={"Authorization": f"Bearer {token}"})
    assert me.json()["display_name"] == "Erika Muster"

    assert (await client.get("/api/v1/setup/status")).json() == {"open": False}
    again = await client.post("/api/v1/setup/admin", json=_body(setup_code, "zweite"))
    assert again.status_code == 409
    async with sessionmaker() as session:
        stored = select(FarmSetting).where(FarmSetting.key == code.SETUP_CODE_KEY)
        assert await session.scalar(stored) is None
        await session.execute(
            update(User).where(User.username == "chefin").values(role=UserRole.staff)
        )
        await session.commit()


@pytest.mark.usefixtures("no_admin")
async def test_setup_code_expires_after_a_week(
    client: AsyncClient, sessionmaker: async_sessionmaker[AsyncSession]
) -> None:
    old = await _new_code(sessionmaker, now=datetime.now(UTC) - timedelta(days=7, minutes=1))
    response = await client.post("/api/v1/setup/admin", json=_body(old, "spaet"))
    assert response.status_code == 403


@pytest.mark.usefixtures("no_admin")
async def test_own_code_needs_twelve_characters(
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    with pytest.raises(ValueError, match="shorter"):
        await _new_code(sessionmaker, "kurz")
    assert await _new_code(sessionmaker, "unser-hof-2026") == "unser-hof-2026"


@pytest.mark.usefixtures("no_admin")
async def test_too_many_wrong_codes_lock_the_setup(
    client: AsyncClient, sessionmaker: async_sessionmaker[AsyncSession]
) -> None:
    setup_code = await _new_code(sessionmaker)
    async with sessionmaker() as session:
        session.add_all(AuthEvent(kind=AuthEventKind.setup_failed) for _ in range(10))
        await session.commit()
    response = await client.post("/api/v1/setup/admin", json=_body(setup_code, "gesperrt"))
    assert response.status_code == 429


async def test_no_setup_code_while_a_farm_manager_exists(
    admin: AdminLogin, sessionmaker: async_sessionmaker[AsyncSession]
) -> None:
    with pytest.raises(code.SetupClosed):
        await _new_code(sessionmaker)


CHECKLIST_KEYS = ("setup_checklist", "modules")


@pytest.fixture
async def fresh_checklist(sessionmaker: async_sessionmaker[AsyncSession]) -> AsyncIterator[None]:
    """The database is shared: other test files leave their modules stored, and this
    test needs a farm that has not chosen any. Theirs come back afterwards."""
    mine = FarmSetting.key.in_(CHECKLIST_KEYS)
    async with sessionmaker() as session:
        rows = await session.scalars(select(FarmSetting).where(mine))
        before = {row.key: row.value for row in rows}
        await session.execute(delete(FarmSetting).where(mine))
        await session.commit()
    yield
    async with sessionmaker() as session:
        await session.execute(delete(FarmSetting).where(mine))
        session.add_all(FarmSetting(key=k, value=v) for k, v in before.items())
        await session.commit()


@pytest.mark.usefixtures("fresh_checklist")
async def test_checklist_follows_the_data_and_the_modules(
    client: AsyncClient, admin: AdminLogin
) -> None:
    response = await client.get("/api/v1/admin/setup/checklist", headers=admin.headers)
    assert response.status_code == 200, response.text
    items = {i["key"]: i for i in response.json()["items"]}
    assert list(items) == [
        "farm",
        "plots",
        "outlines",
        "products",
        "machines",
        "devices",
        "backup",
    ]
    assert items["backup"]["done"] is False

    bad = await client.put(
        "/api/v1/admin/setup/checklist", json={"ticked": {"plots": True}}, headers=admin.headers
    )
    assert bad.status_code == 422
    hidden = await client.put(
        "/api/v1/admin/setup/checklist", json={"hidden": True}, headers=admin.headers
    )
    assert hidden.json()["hidden"] is True

    # Switched-off modules take their steps with them (ADR-093).
    switched = await client.put(
        "/api/v1/admin/settings/modules",
        json={"version": None, "spray": False, "stock": False, "machines": False},
        headers=admin.headers,
    )
    assert switched.status_code == 200, switched.text
    keys = [
        i["key"]
        for i in (await client.get("/api/v1/admin/setup/checklist", headers=admin.headers)).json()[
            "items"
        ]
    ]
    assert "products" not in keys
    assert "machines" not in keys


@pytest.fixture
def helper_dirs(app: FastAPI, tmp_path: Path) -> Path:
    state = tmp_path / "state"
    (state / "auftraege").mkdir(parents=True)
    app.state.settings = app.state.settings.model_copy(
        update={
            "helper_request_dir": str(state / "auftraege"),
            "helper_state_file": str(state / "helfer.json"),
            "helper_emergency_file": str(state / "notfall.json"),
            "backup_status_file": str(state / "backup.json"),
        }
    )
    return state


async def test_server_without_helper_answers_503(
    client: AsyncClient, admin: AdminLogin, app: FastAPI, tmp_path: Path
) -> None:
    app.state.settings = app.state.settings.model_copy(
        update={"helper_request_dir": str(tmp_path / "fehlt")}
    )
    status = await client.get("/api/v1/admin/server", headers=admin.headers)
    assert status.json()["installed"] is False
    assert status.json()["available"] is False
    response = await client.post("/api/v1/admin/server/backup-test", headers=admin.headers)
    assert response.status_code == 503
    assert response.json()["code"] == "helper_unavailable"


async def test_backup_target_needs_the_password_and_lands_as_request(
    client: AsyncClient,
    admin: AdminLogin,
    helper_dirs: Path,
    sessionmaker: async_sessionmaker[AsyncSession],
) -> None:
    target = {"repository": "sftp:u1@u1.your-storagebox.de:23//schlagkartei"}
    wrong = await client.post(
        "/api/v1/admin/server/backup-target",
        json={**target, "password": "nicht-meins"},
        headers=admin.headers,
    )
    assert wrong.status_code == 403
    bad = await client.post(
        "/api/v1/admin/server/backup-target",
        json={"repository": "sftp:x;rm -rf /", "password": admin.password},
        headers=admin.headers,
    )
    assert bad.status_code == 422

    response = await client.post(
        "/api/v1/admin/server/backup-target",
        json={**target, "password": admin.password},
        headers=admin.headers,
    )
    assert response.status_code == 200, response.text
    request_id = response.json()["request_id"]
    written = json.loads((helper_dirs / "auftraege" / f"{request_id}.json").read_text())
    assert written["action"] == "backup_target"
    assert written["params"] == target  # never the password

    status = (await client.get("/api/v1/admin/server", headers=admin.headers)).json()
    assert status["available"] is True
    assert status["requests"][request_id]["state"] == "waiting"
    async with sessionmaker() as session:
        event = await session.scalar(
            select(AuthEvent).where(AuthEvent.kind == AuthEventKind.backup_target_changed)
        )
        assert event is not None
        assert event.detail == {"repository": target["repository"]}


async def test_helper_state_and_emergency_sheet(
    client: AsyncClient, admin: AdminLogin, helper_dirs: Path
) -> None:
    missing = await client.get("/api/v1/admin/server/emergency.pdf", headers=admin.headers)
    assert missing.status_code == 404

    (helper_dirs / "helfer.json").write_text(
        json.dumps(
            {
                "updated_at": "2026-12-12T10:00:00Z",
                "backup": {"repository": "b2:eimer:sk", "public_key": ""},
                "auto_update": True,
                "requests": {
                    "abc": {"state": "done", "message": "ok", "at": "2026-12-12T10:00:00Z"}
                },
            }
        )
    )
    (helper_dirs / "notfall.json").write_text(
        json.dumps(
            {"restic_password": "geheim", "address": "https://x.test", "repository": "b2:eimer:sk"}
        )
    )
    status = (await client.get("/api/v1/admin/server", headers=admin.headers)).json()
    assert status["installed"] is True
    assert status["auto_update"] is True
    assert status["repository"] == "b2:eimer:sk"
    assert status["requests"]["abc"]["state"] == "done"
    assert status["emergency"]["restic_password"] == "geheim"

    pdf = await client.get("/api/v1/admin/server/emergency.pdf", headers=admin.headers)
    assert pdf.status_code == 200
    assert pdf.content.startswith(b"%PDF")


# --- infra/helfer.py ------------------------------------------------------------------------


@pytest.fixture
def helfer(tmp_path: Path, monkeypatch: pytest.MonkeyPatch) -> ModuleType:
    spec = importlib.util.spec_from_file_location("helfer", REPO / "infra" / "helfer.py")
    assert spec is not None
    assert spec.loader is not None
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    state = tmp_path / "state"
    (state / "auftraege").mkdir(parents=True)
    env = tmp_path / ".env"
    env.write_text("RESTIC_PASSWORD=pw\nRESTIC_REPOSITORY=\nAUTO_UPDATE=ja\n")
    for name, value in {
        "INFRA": tmp_path,
        "ENV_FILE": env,
        "STATE": state,
        "REQUESTS": state / "auftraege",
        "STATE_FILE": state / "helfer.json",
        "EMERGENCY": state / "notfall.json",
        "CRON_BACKUP": tmp_path / "cron-backup",
        "CRON_UPDATE": tmp_path / "cron-update",
        "BACKUP_LOG": tmp_path / "backup.log",
        "UPDATE_LOG": tmp_path / "update.log",
    }.items():
        monkeypatch.setattr(module, name, value)
    return module


def _request(helfer: ModuleType, request_id: str, action: str, **params: object) -> None:
    path = helfer.REQUESTS / f"{request_id}.json"
    path.write_text(json.dumps({"id": request_id, "action": action, "params": params}))


ID1 = "0193b000-0000-7000-8000-000000000001"
ID2 = "0193b000-0000-7000-8000-000000000002"
ID3 = "0193b000-0000-7000-8000-000000000003"


def test_helper_sets_an_s3_target_and_switches_updates(helfer: ModuleType) -> None:
    _request(
        helfer,
        ID1,
        "backup_target",
        repository="s3:https://s3.example.de/eimer/sk",
        aws_access_key_id="AKIA123",
        aws_secret_access_key="geheim/+=",
    )
    _request(helfer, ID2, "auto_update", on=False)
    helfer.process()

    env = helfer.ENV_FILE.read_text()
    assert "RESTIC_REPOSITORY=s3:https://s3.example.de/eimer/sk\n" in env
    assert "AWS_SECRET_ACCESS_KEY=geheim/+=\n" in env
    assert "AUTO_UPDATE=nein\n" in env
    assert helfer.CRON_BACKUP.exists()
    assert not helfer.CRON_UPDATE.exists()
    assert list(helfer.REQUESTS.iterdir()) == []
    state = json.loads(helfer.STATE_FILE.read_text())
    assert state["requests"][ID1]["state"] == "done"
    assert state["requests"][ID2]["state"] == "done"
    assert state["backup"]["repository"] == "s3:https://s3.example.de/eimer/sk"
    assert state["auto_update"] is False


def test_helper_refuses_bad_values(helfer: ModuleType) -> None:
    _request(helfer, ID1, "backup_target", repository="sftp:host\nEVIL=1")
    _request(helfer, ID2, "backup_target", repository="b2:e:sk", b2_account_key="a b")
    _request(helfer, ID3, "rm_everything")
    before = helfer.ENV_FILE.read_text()
    helfer.process()
    assert helfer.ENV_FILE.read_text() == before
    state = json.loads(helfer.STATE_FILE.read_text())
    assert {r["state"] for r in state["requests"].values()} == {"failed"}


def test_helper_hands_out_the_password_until_noted(
    helfer: ModuleType, monkeypatch: pytest.MonkeyPatch
) -> None:
    monkeypatch.setattr(helfer.os, "chown", lambda *_: None)
    helfer.write_emergency()
    assert json.loads(helfer.EMERGENCY.read_text())["restic_password"] == "pw"
    _request(helfer, ID1, "password_noted")
    helfer.process()
    assert not helfer.EMERGENCY.exists()


async def test_storage_box_lands_with_its_password_for_the_helper_only(
    client: AsyncClient, admin: AdminLogin, helper_dirs: Path
) -> None:
    url = "/api/v1/admin/server/storage-box"
    box = {"user": "u12345-sub1", "box_password": "Box Pass;'\"$x"}
    wrong = await client.post(url, json={**box, "password": "nicht-meins"}, headers=admin.headers)
    bad = await client.post(
        url,
        json={"user": "root", "box_password": "x", "password": admin.password},
        headers=admin.headers,
    )
    response = await client.post(
        url, json={**box, "password": admin.password}, headers=admin.headers
    )

    assert wrong.status_code == 403
    assert bad.status_code == 422
    assert response.status_code == 200, response.text
    request_id = response.json()["request_id"]
    path = helper_dirs / "auftraege" / f"{request_id}.json"
    written = json.loads(path.read_text())
    assert written["action"] == "storage_box"
    assert written["params"] == box  # never the farm manager's own password
    assert path.stat().st_mode & 0o077 == 0


def test_helper_installs_the_key_on_a_storage_box(
    helfer: ModuleType, monkeypatch: pytest.MonkeyPatch, tmp_path: Path
) -> None:
    ssh_dir = tmp_path / "ssh"
    monkeypatch.setattr(helfer, "SSH_DIR", ssh_dir)
    calls: list[list[str]] = []
    key_installed = False
    real_run = subprocess.run

    def run(cmd: list[str], **kwargs: Any) -> subprocess.CompletedProcess[str]:
        nonlocal key_installed
        calls.append(cmd)
        out, code = "", 0
        if cmd[0] == "ssh-keygen" and "-f" in cmd and "-t" in cmd:
            Path(cmd[-1]).write_text("private")
            Path(cmd[-1] + ".pub").write_text("ssh-ed25519 AAAA schlagkartei-sicherung\n")
        elif cmd[0] == "ssh-keygen":
            code = 1  # host not known yet
        elif cmd[0] == "ssh-keyscan":
            out = "[u12345.your-storagebox.de]:23 ssh-ed25519 AAAAhost\n"
        elif cmd[0] == "ssh" and cmd[-1] == "ls":
            code = 0 if key_installed else 255
        elif cmd[0] == "ssh" and cmd[-1] == "install-ssh-key":
            # The askpass script hands over exactly the password from the request.
            asked = real_run(
                [kwargs["env"]["SSH_ASKPASS"]],
                env=kwargs["env"],
                capture_output=True,
                text=True,
                check=True,
            )
            assert asked.stdout == "Box Pass;'\"$x\n"
            assert kwargs["input"].startswith("ssh-ed25519 AAAA")
            key_installed = True
        elif cmd[0].endswith("backup.sh"):
            out = "fertig\n"
        return subprocess.CompletedProcess(cmd, code, out, "")

    monkeypatch.setattr(helfer.subprocess, "run", run)
    _request(helfer, ID1, "storage_box", user="u12345-sub1", box_password="Box Pass;'\"$x")
    _request(helfer, ID2, "storage_box", user="u1; rm -rf /", box_password="x")
    helfer.process()

    state = json.loads(helfer.STATE_FILE.read_text())
    assert state["requests"][ID1]["state"] == "done", state["requests"][ID1]
    assert state["requests"][ID2]["state"] == "failed"
    assert (
        "RESTIC_REPOSITORY=sftp://u12345-sub1@u12345.your-storagebox.de:23//schlagkartei\n"
        in helfer.ENV_FILE.read_text()
    )
    assert "Box Pass" not in helfer.ENV_FILE.read_text() + helfer.STATE_FILE.read_text()
    assert any(c[-1] == "install-ssh-key" for c in calls)


def test_helper_explains_a_refused_storage_box_login(
    helfer: ModuleType, monkeypatch: pytest.MonkeyPatch, tmp_path: Path
) -> None:
    ssh_dir = tmp_path / "ssh"
    ssh_dir.mkdir()
    (ssh_dir / "id_ed25519").write_text("private")
    (ssh_dir / "id_ed25519.pub").write_text("ssh-ed25519 AAAA\n")
    monkeypatch.setattr(helfer, "SSH_DIR", ssh_dir)

    def run(cmd: list[str], **_: Any) -> subprocess.CompletedProcess[str]:
        if cmd[0] == "ssh-keyscan":
            return subprocess.CompletedProcess(cmd, 0, "[h]:23 ssh-ed25519 AAAAhost\n", "")
        refused = cmd[0] == "ssh"
        return subprocess.CompletedProcess(cmd, 255 if refused else 1, "", "Permission denied")

    monkeypatch.setattr(helfer.subprocess, "run", run)
    _request(helfer, ID1, "storage_box", user="u12345", box_password="falsch")
    helfer.process()

    message = json.loads(helfer.STATE_FILE.read_text())["requests"][ID1]["message"]
    assert "SSH-Unterstützung" in message
