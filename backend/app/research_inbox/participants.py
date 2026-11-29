"""Lists the farms in the research inbox and approves them for the comparison (ADR-059).

    python -m app.research_inbox.participants list
    python -m app.research_inbox.participants approve <id>
    python -m app.research_inbox.participants revoke <id>

Approve a farm only after looking at its data (meta.json, work.csv): only approved
farms count for the comparison values and receive them.
"""

import argparse
import json
import uuid
import zipfile
from datetime import UTC, datetime
from pathlib import Path

from app.research_inbox.benchmark import APPROVED
from app.research_inbox.main import get_inbox_settings


def describe(folder: Path) -> str:
    zips = sorted(folder.glob("*.zip"))
    farm = {}
    if zips:
        with zipfile.ZipFile(zips[-1]) as archive:
            farm = json.loads(archive.read("meta.json")).get("farm", {})
    approved = (folder / APPROVED).is_file()
    registered = datetime.fromtimestamp((folder / "secret.sha256").stat().st_mtime, UTC)
    return (
        f"{folder.name}  {'freigegeben' if approved else 'OFFEN      '}  "
        f"seit {registered:%Y-%m-%d}  Quartale: {', '.join(z.stem for z in zips) or '-'}  "
        f"{farm.get('county') or '?'}, {farm.get('size_class') or '?'}"
    )


def main() -> None:
    parser = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawTextHelpFormatter
    )
    parser.add_argument("action", choices=["list", "approve", "revoke"])
    parser.add_argument("participant", nargs="?", type=uuid.UUID)
    args = parser.parse_args()
    participants = Path(get_inbox_settings().inbox_dir) / "participants"
    if args.action == "list":
        for folder in sorted(participants.iterdir()):
            print(describe(folder))
        return
    if args.participant is None:
        parser.error("Kennung des Betriebs fehlt")
    folder = participants / str(args.participant)
    if not folder.is_dir():
        parser.error("Betrieb unbekannt")
    marker = folder / APPROVED
    if args.action == "approve":
        marker.write_text(datetime.now(UTC).isoformat(timespec="seconds"))
    else:
        marker.unlink(missing_ok=True)
    print(describe(folder))


if __name__ == "__main__":
    main()
