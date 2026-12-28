"""Fetch the start files of the web app once through the public address (infra/deploy.sh).

Behind Cloudflare that puts them into its cache: the slow home upload carries them now and
not when the first person opens the page (ADR-128). Elsewhere there is nothing to do.
"""

import re
import sys

import httpx

from app.config import get_settings


def warm(base_url: str, client: httpx.Client) -> int:
    """Returns how many files Cloudflare was asked for."""
    page = client.get(f"{base_url}/")
    if "cf-ray" not in page.headers:
        return 0
    paths = re.findall(r'(?:src|href)="(v/[^"]+)"', page.text)
    script = next((path for path in paths if path.endswith("flutter_bootstrap.js")), None)
    if script is None:
        raise ValueError("Startseite nennt keine Dateien unter v/")
    engine = re.search(r'engineBase = "(v/[^"]+)"', client.get(f"{base_url}/{script}").text)
    if engine:
        for variant in ("canvaskit/", "canvaskit/chromium/"):
            paths += [f"{engine[1]}{variant}canvaskit{end}" for end in (".js", ".wasm.bin")]
    for path in paths:
        client.get(f"{base_url}/{path}").raise_for_status()
    return len(paths)


if __name__ == "__main__":
    base = get_settings().public_base_url
    if base and base.startswith("https://"):
        try:
            # Leave Accept-Encoding to httpx: it cannot read br. Cloudflare asks the server
            # for br on its own.
            with httpx.Client(timeout=120) as http:
                print(f"Dateien bei Cloudflare abgelegt: {warm(base.rstrip('/'), http)}")
        except (httpx.HTTPError, ValueError) as error:
            print(f"Vorab-Abruf übersprungen: {error}", file=sys.stderr)
