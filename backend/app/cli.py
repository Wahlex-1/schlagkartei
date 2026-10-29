"""Command line tasks, e.g. creating the first admin.

uv run python -m app.cli create-admin --username alex --display-name "Erika Muster"
docker compose -f infra/docker-compose.yml exec api python -m app.cli create-admin ...

Cadastre (ADR-020), with the GeoJSON directory mounted into the container:
docker compose -f infra/docker-compose.yml run --rm -v <dir>:/import:ro api \
    python -m app.cli import-cadastre --source /import
"""

import argparse
import asyncio
import getpass
import logging
import sys
from pathlib import Path

from sqlalchemy import select

from app.api.v1.admin import PASSWORD_MIN_LENGTH
from app.auth.security import hash_password
from app.cadastre.importer import import_cadastre
from app.config import get_settings
from app.db import create_engine, create_sessionmaker
from app.models import User, UserRole


async def create_admin(username: str, display_name: str, password: str) -> None:
    engine = create_engine(get_settings().database_url)
    try:
        async with create_sessionmaker(engine)() as session:
            if await session.scalar(select(User).where(User.username == username)):
                sys.exit(f"Benutzername '{username}' ist bereits vergeben.")
            session.add(
                User(
                    username=username,
                    display_name=display_name,
                    role=UserRole.admin,
                    password_hash=hash_password(password),
                )
            )
            await session.commit()
    finally:
        await engine.dispose()
    print(f"Admin '{username}' angelegt.")


async def run_import_cadastre(source: Path, districts: list[str]) -> None:
    engine = create_engine(get_settings().database_url)
    try:
        async with engine.begin() as conn:
            result = await import_cadastre(conn, source, districts)
    except ValueError as exc:
        sys.exit(str(exc))
    finally:
        await engine.dispose()
    print(
        f"{result.districts} Gemarkungen, {result.parcels} Flurstücke importiert, "
        f"{result.removed} weggefallene Flurstücke entfernt."
    )


def _read_password() -> str:
    password = getpass.getpass("Passwort: ")
    if len(password) < PASSWORD_MIN_LENGTH:
        sys.exit(f"Das Passwort muss mindestens {PASSWORD_MIN_LENGTH} Zeichen lang sein.")
    if getpass.getpass("Passwort wiederholen: ") != password:
        sys.exit("Die Passwörter stimmen nicht überein.")
    return password


def main() -> None:
    parser = argparse.ArgumentParser(prog="python -m app.cli")
    commands = parser.add_subparsers(dest="command", required=True)
    admin = commands.add_parser("create-admin", help="Admin mit Web-Passwort anlegen")
    admin.add_argument("--username", required=True)
    admin.add_argument("--display-name", required=True)
    cadastre = commands.add_parser(
        "import-cadastre", help="Gemarkungen und Flurstücke aus GeoJSON importieren"
    )
    cadastre.add_argument(
        "--source", type=Path, required=True, help="Ordner mit gemarkungen.geojson"
    )
    cadastre.add_argument(
        "--district", action="append", default=[], help="Nummer oder Name, mehrfach möglich"
    )
    args = parser.parse_args()

    if args.command == "create-admin":
        asyncio.run(create_admin(args.username, args.display_name, _read_password()))
    elif args.command == "import-cadastre":
        logging.basicConfig(level=logging.INFO, format="%(message)s")
        asyncio.run(run_import_cadastre(args.source, args.district))


if __name__ == "__main__":
    main()
