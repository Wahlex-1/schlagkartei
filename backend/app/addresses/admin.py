"""Look after the names on the project's server (ADR-101).

python -m app.addresses.admin list
python -m app.addresses.admin delete <name>   name and its DNS records go
python -m app.addresses.admin block <name>    as delete, and nobody can take it again
"""

import argparse
import asyncio
import sys

from app.addresses import names
from app.addresses.dns import Cloudflare
from app.addresses.main import get_address_settings
from app.addresses.store import Entry, Store, now


def main() -> None:
    parser = argparse.ArgumentParser(prog="python -m app.addresses.admin")
    sub = parser.add_subparsers(dest="command", required=True)
    sub.add_parser("list")
    for command in ("delete", "block"):
        sub.add_parser(command).add_argument("name")
    args = parser.parse_args()
    settings = get_address_settings()
    store = Store(settings.db_path)

    if args.command == "list":
        for e in store.all():
            until = f" bis {e.reserved_until:%d.%m.%Y}" if e.reserved_until else ""
            print(f"{e.name:40} {e.state:9}{until} {e.ipv4 or ''} {e.ipv6 or ''}".rstrip())
        return

    key = names.key(names.normalise(args.name))
    entry = store.by_key(key)
    host = f"{entry.name if entry else names.normalise(args.name)}.{settings.zone}"
    if settings.cloudflare_token and settings.cloudflare_zone_id:
        asyncio.run(Cloudflare(settings.cloudflare_token, settings.cloudflare_zone_id).delete(host))
    if args.command == "delete":
        if entry is None:
            sys.exit(f"{args.name}: nicht vorhanden")
        store.delete(key)
    else:
        stamp = now()
        store.put(
            Entry(
                name=names.normalise(args.name), key=key, state="blocked", claim_hash=None,
                token_hash=None, reserved_until=None, ipv4=None, ipv6=None,
                created_at=stamp, updated_at=stamp,
            )
        )  # fmt: skip
    print(f"{host}: {'gesperrt' if args.command == 'block' else 'gelöscht'}")


if __name__ == "__main__":
    main()
