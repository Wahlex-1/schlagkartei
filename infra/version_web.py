"""Give the large files of the Flutter web build addresses that change with their content.

    python infra/version_web.py app/build/web

Flutter names its files the same in every build, so browsers and Cloudflare had to ask the
server each time. Here they move to v/<hash>/…, which app/main.py (WebFiles) lets everyone
keep for a year (ADR-128). Only index.html stays behind and names the current addresses.
The engine and the assets get a hash of their own: they stay the same in most updates.

Stops with an error if the build does not look as expected, rather than ship a broken page.
"""

import hashlib
import shutil
import sys
from pathlib import Path

# Cloudflare caches by file extension, and "wasm" is not among those it caches; "bin" is.
WASM = ("canvaskit.wasm", "canvaskit.wasm.bin")


def replace_once(text: str, old: str, new: str) -> str:
    if text.count(old) != 1:
        raise SystemExit(f"version_web: expected {old!r} once, found it {text.count(old)} times")
    return text.replace(old, new)


def digest(root: Path, names: list[str]) -> str:
    total = hashlib.sha256()
    for name in names:
        top = root / name
        files = sorted(p for p in top.rglob("*") if p.is_file()) if top.is_dir() else [top]
        for file in files:
            total.update(f"{file.relative_to(root)}\0{file.stat().st_size}\0".encode())
            total.update(file.read_bytes())
    return total.hexdigest()[:16]


def move(root: Path, names: list[str]) -> str:
    """Moves files that belong together into one folder; returns its address."""
    base = f"v/{digest(root, names)}/"
    (root / base).mkdir(parents=True)
    for name in names:
        # Not rename(): Docker refuses that for folders from an earlier image layer.
        shutil.move(root / name, root / base / name)
    return base


def version(root: Path) -> None:
    if (root / "v").exists():
        raise SystemExit("version_web: this build has been through here already")
    for wasm in [root / "canvaskit" / WASM[0], root / "canvaskit" / "chromium" / WASM[0]]:
        wasm.rename(wasm.with_name(WASM[1]))
    engine = move(root, ["canvaskit"])
    assets = move(root, ["assets"])

    bootstrap = root / "flutter_bootstrap.js"
    text = bootstrap.read_text()
    text = replace_once(text, 'const engineBase = "";', f'const engineBase = "{engine}";')
    text = replace_once(text, 'const assetBase = "";', f'const assetBase = "{assets}";')
    # The address the loader fetches (flutter_js/src/canvaskit_loader.js).
    text = replace_once(text, f'(c,"{WASM[0]}")', f'(c,"{WASM[1]}")')
    bootstrap.write_text(text)
    app = move(root, ["flutter_bootstrap.js", "main.dart.js"])

    index = root / "index.html"
    page = index.read_text()
    page = replace_once(page, 'href="main.dart.js"', f'href="{app}main.dart.js"')
    page = replace_once(page, 'src="flutter_bootstrap.js"', f'src="{app}flutter_bootstrap.js"')
    index.write_text(page)


if __name__ == "__main__":
    version(Path(sys.argv[1]))
