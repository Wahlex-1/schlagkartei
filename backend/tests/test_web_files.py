"""Addresses that change with the content, and who may keep them (ADR-128)."""

import importlib.util
import re
from pathlib import Path
from types import ModuleType

import httpx
import pytest
from httpx import ASGITransport, AsyncClient

from app.config import Settings
from app.main import create_app
from app.warm_web import warm

REPO = Path(__file__).parents[2]
FOREVER = "public, max-age=31536000, immutable"


def _version_web() -> ModuleType:
    spec = importlib.util.spec_from_file_location("version_web", REPO / "infra/version_web.py")
    assert spec is not None
    assert spec.loader is not None
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def _build(root: Path, app: str = "app", engine: bytes = b"\x00asm") -> Path:
    """What `flutter build web` leaves behind, with our own index.html and bootstrap."""
    (root / "canvaskit/chromium").mkdir(parents=True)
    (root / "assets/fonts").mkdir(parents=True)
    for folder in ("canvaskit", "canvaskit/chromium"):
        (root / folder / "canvaskit.js").write_text("engine")
        (root / folder / "canvaskit.wasm").write_bytes(engine)
    (root / "assets/fonts/Inter.ttf").write_text("font")
    (root / "main.dart.js").write_text(app)
    (root / "index.html").write_text((REPO / "app/web/index.html").read_text())
    loader = 'p=b(m(c,"canvaskit.wasm"),l)\n'
    (root / "flutter_bootstrap.js").write_text(
        loader + (REPO / "app/web/flutter_bootstrap.js").read_text()
    )
    return root


def _addresses(root: Path) -> dict[str, str]:
    files = [p.relative_to(root).as_posix() for p in (root / "v").rglob("*") if p.is_file()]
    return {file.split("/", 2)[2]: file for file in files}


def test_only_what_changed_gets_a_new_address(tmp_path: Path) -> None:
    tool = _version_web()
    before, after = _build(tmp_path / "a"), _build(tmp_path / "b", app="newer")
    tool.version(before)
    tool.version(after)
    old, new = _addresses(before), _addresses(after)

    assert old["main.dart.js"] != new["main.dart.js"]
    assert old["canvaskit/canvaskit.wasm.bin"] == new["canvaskit/canvaskit.wasm.bin"]
    assert old["assets/fonts/Inter.ttf"] == new["assets/fonts/Inter.ttf"]

    page = (after / "index.html").read_text()
    assert f'href="{new["main.dart.js"]}"' in page
    assert f'src="{new["flutter_bootstrap.js"]}"' in page
    script = (after / new["flutter_bootstrap.js"]).read_text()
    assert 'm(c,"canvaskit.wasm.bin")' in script
    engine = new["canvaskit/canvaskit.js"].removesuffix("canvaskit/canvaskit.js")
    assert f'const engineBase = "{engine}";' in script


def test_a_new_engine_changes_the_address_of_the_app_too(tmp_path: Path) -> None:
    """The bootstrap names the engine, so it must not be remembered with the old one."""
    tool = _version_web()
    before, after = _build(tmp_path / "a"), _build(tmp_path / "b", engine=b"\x00asm2")
    tool.version(before)
    tool.version(after)

    name = "flutter_bootstrap.js"
    assert _addresses(before)[name] != _addresses(after)[name]


def test_an_unexpected_build_stops_the_image(tmp_path: Path) -> None:
    root = _build(tmp_path / "a")
    (root / "flutter_bootstrap.js").write_text("a loader that looks different")
    with pytest.raises(SystemExit):
        _version_web().version(root)


async def test_versioned_files_may_be_kept_and_the_page_may_not(
    settings: Settings, tmp_path: Path
) -> None:
    root = _build(tmp_path / "a")
    _version_web().version(root)
    files = _addresses(root)
    app = create_app(settings.model_copy(update={"web_dir": str(root)}))

    async with (
        app.router.lifespan_context(app),
        AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client,
    ):
        page = await client.get("/")
        script = await client.get("/" + files["main.dart.js"])
        wasm = await client.get("/" + files["canvaskit/canvaskit.wasm.bin"])
        old = await client.get("/v/0123456789abcdef/assets/fonts/Inter.ttf")
        missing = await client.get("/v/0123456789abcdef/assets/none.ttf")
        outside = await client.get("/v/x/%2e%2e/%2e%2e/%2e%2e/secret")

    assert page.headers["cache-control"] == "no-cache"
    assert script.headers["cache-control"] == FOREVER
    assert wasm.headers["cache-control"] == FOREVER
    assert wasm.headers["content-type"] == "application/wasm"
    # Open since before the update: today's file, remembered by nobody.
    assert old.text == "font"
    assert old.headers["cache-control"] == "no-store"
    assert missing.status_code == 404
    assert missing.headers["cache-control"] == "no-store"
    assert outside.status_code == 404


def test_warming_asks_for_every_start_file_behind_cloudflare_only(tmp_path: Path) -> None:
    root = _build(tmp_path / "a")
    _version_web().version(root)
    asked: list[str] = []

    def client(headers: dict[str, str]) -> httpx.Client:
        def answer(request: httpx.Request) -> httpx.Response:
            path = request.url.path.lstrip("/") or "index.html"
            asked.append(path)
            return httpx.Response(200, content=(root / path).read_bytes(), headers=headers)

        return httpx.Client(transport=httpx.MockTransport(answer))

    assert warm("https://farm.example", client({})) == 0
    assert asked == ["index.html"]

    assert warm("https://farm.example", client({"cf-ray": "1-FRA"})) == 6

    (root / "index.html").write_text("something unreadable")
    with pytest.raises(ValueError, match="Startseite"):
        warm("https://farm.example", client({"cf-ray": "1-FRA"}))
    names = {re.sub(r"^v/\w+/", "", path) for path in asked}
    assert {
        "main.dart.js",
        "canvaskit/canvaskit.wasm.bin",
        "canvaskit/chromium/canvaskit.wasm.bin",
    } <= names
