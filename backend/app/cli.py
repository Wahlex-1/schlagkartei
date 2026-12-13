"""Command line tasks, e.g. creating the first admin.

uv run python -m app.cli create-admin --username chefin --display-name "Erika Muster"
docker compose -f infra/docker-compose.yml exec api python -m app.cli create-admin ...

Cadastre (ADR-020), with the GeoJSON directory mounted into the container:
docker compose -f infra/docker-compose.yml run --rm -v <dir>:/import:ro api \
    python -m app.cli import-cadastre --source /import
or, without the 12 GB file, whole districts straight from the ALKIS WFS of RLP (ADR-071):
    python -m app.cli fetch-cadastre Kapsweyer 5356
    python -m app.cli search-districts billigheim     # find names and numbers
BVL authorisation data (ADR-024), otherwise refreshed nightly by the api:
    python -m app.cli sync-bvl [--force]
Takeover from Weingut.db (ADR-022), same way with the file's folder mounted:
    python -m app.cli import-weingut --source /import/Weingut.db --dry-run
Machines from Weingut.db (ADR-030), same way:
    python -m app.cli import-machines --source /import/Weingut.db --dry-run
Preview of the reconciliation with Weingut.db (ADR-045), nothing is stored:
    python -m app.cli weingut-preview --source /import/Weingut.db
Gewanne of all linked plots from the last uploaded Weingut.db, once (ADR-052):
    python -m app.cli fill-field-names
Removing the test phase before live operation (ADR-041), counts only without --confirm:
    python -m app.cli purge-test-data [--confirm]
"""

import argparse
import asyncio
import getpass
import logging
import sys
from pathlib import Path
from typing import Any
from urllib.parse import quote

from sqlalchemy import select

from app.api.v1.admin import PASSWORD_MIN_LENGTH
from app.auth.security import hash_password
from app.bvl.client import HttpBvlFetcher
from app.bvl.service import sync_bvl
from app.cadastre import directory, wfs
from app.cadastre.importer import import_cadastre, import_districts
from app.config import get_settings
from app.db import create_engine, create_sessionmaker
from app.farm import Modules
from app.importers.machines import import_machines
from app.importers.weingut import WeingutReport, import_weingut
from app.models import HintStatus, User, UserRole, WeingutHint, WeingutLink
from app.purge import purge_test_data, remove_photo_files
from app.weingut.service import fill_field_names, reconcile
from app.weingut.snapshot import read_snapshot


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


async def run_fetch_cadastre(keys: list[str]) -> None:
    """Load the named districts from the ALKIS WFS of RLP and import them (ADR-071)."""
    async with wfs.client() as http:
        try:
            districts = [await wfs.find_district(http, key) for key in keys]
        except ValueError as exc:
            sys.exit(str(exc))
        features: list[dict[str, Any]] = []
        parcels: dict[str, list[dict[str, Any]]] = {}
        for district in districts:
            print(f"{district.name} ({district.number}, {district.county}) wird geladen …")
            parcels[district.number] = await wfs.fetch_parcels(http, district)
            if not parcels[district.number]:
                sys.exit(f"{district.name}: keine Flurstücke erhalten")
            features.append(wfs.district_feature(district, parcels[district.number]))

    engine = create_engine(get_settings().database_url)
    try:
        async with engine.begin() as conn:
            result = await import_districts(
                conn, features, lambda d: parcels[d["properties"]["gemarkung_nr"]]
            )
    finally:
        await engine.dispose()
    print(
        f"{result.districts} Gemarkungen, {result.parcels} Flurstücke übernommen, "
        f"{result.removed} weggefallene Flurstücke entfernt. "
        "Quelle: © GeoBasis-DE / LVermGeoRP, dl-de/by-2.0"
    )


def _print_weingut_report(report: WeingutReport) -> None:
    print(
        f"{report.varieties_created} Rebsorten und {report.plots_created} Schläge angelegt, "
        f"{report.parcels_matched} Flurstücke zugeordnet."
    )
    for plot, old, new in report.renumbered:
        print(f"  Flurstück {old} -> amtlich {new} ({plot})")
    for plot, number in report.unmatched:
        print(f"  Flurstück {number} nicht im Kataster, nur Fläche übernommen ({plot})")
    for plot in report.needs_review:
        print(f"  Geometrie prüfen: {plot}")
    for plot in report.skipped:
        print(f"  Übersprungen (keine Flurstücke): {plot}")


async def run_import_weingut(source: Path, dry_run: bool) -> None:
    engine = create_engine(get_settings().database_url)
    try:
        async with create_sessionmaker(engine)() as session:
            try:
                report = await import_weingut(session, source)
            except ValueError as exc:
                sys.exit(str(exc))
            if dry_run:
                await session.rollback()
            else:
                await session.commit()
    finally:
        await engine.dispose()
    _print_weingut_report(report)
    if dry_run:
        print("Probelauf: nichts gespeichert.")


async def run_import_machines(source: Path, dry_run: bool) -> None:
    engine = create_engine(get_settings().database_url)
    try:
        async with create_sessionmaker(engine)() as session:
            try:
                report = await import_machines(session, source)
            except ValueError as exc:
                sys.exit(str(exc))
            if dry_run:
                await session.rollback()
            else:
                await session.commit()
    finally:
        await engine.dispose()
    print(f"{len(report.created)} Maschinen angelegt, {len(report.skipped)} schon vorhanden.")
    for name in report.created:
        print(f"  {name}")
    if dry_run:
        print("Probelauf: nichts gespeichert.")


async def run_weingut_preview(source: Path) -> None:
    """What the first upload would link and show, rolled back afterwards."""
    engine = create_engine(get_settings().database_url)
    try:
        async with create_sessionmaker(engine)() as session:
            await reconcile(session, read_snapshot(source))
            links = len((await session.scalars(select(WeingutLink.id))).all())
            hints = list(
                await session.scalars(
                    select(WeingutHint)
                    .where(WeingutHint.status == HintStatus.open)
                    .order_by(WeingutHint.kind, WeingutHint.direction, WeingutHint.label)
                )
            )
            # Printed before the rollback, which expires the loaded hints.
            print(f"{links} verknüpft, {len(hints)} Hinweise:")
            for h in hints:
                detail = (
                    f" {h.field}: Weingut {h.weingut_value!r} / App {h.app_value!r}"
                    if h.field
                    else ""
                )
                print(f"  [{h.kind}] {h.direction:15} {h.label}{detail}")
            await session.rollback()
    finally:
        await engine.dispose()
    print("Probelauf: nichts gespeichert.")


async def run_sync_bvl(force: bool) -> None:
    settings = get_settings()
    engine = create_engine(settings.database_url)
    try:
        async with create_sessionmaker(engine)() as session:
            result = await sync_bvl(session, HttpBvlFetcher(settings.bvl_api_url), force=force)
    finally:
        await engine.dispose()
    print(
        f"BVL-Stand {result.data_as_of:%d.%m.%Y}: "
        f"{'neu geladen' if result.reloaded else 'unverändert'}, {result.products} Mittel, "
        f"{result.updated_products} Mittel der Betriebsliste aktualisiert."
    )


async def run_fill_field_names() -> None:
    settings = get_settings()
    engine = create_engine(settings.database_url)
    try:
        async with create_sessionmaker(engine)() as session:
            filled = await fill_field_names(session, settings.weingut_dir)
            await session.commit()
    finally:
        await engine.dispose()
    print(f"Gewanne bei {filled} Schlägen eingetragen.")


async def run_purge_test_data(confirm: bool) -> None:
    settings = get_settings()
    engine = create_engine(settings.database_url)
    try:
        async with create_sessionmaker(engine)() as session:
            counts, admins = await purge_test_data(session)
            if confirm:
                await session.commit()
            else:
                await session.rollback()
    finally:
        await engine.dispose()
    for table, count in counts.items():
        print(f"  {table}: {count}")
    print(f"Bleiben als Betriebsleitung: {', '.join(admins) or 'niemand'}")
    if confirm:
        print(f"Gelöscht. Fotodateien entfernt: {remove_photo_files(settings.photo_dir)}")
    else:
        print("Probelauf: nichts gelöscht. Mit --confirm wirklich löschen.")


async def run_demo_seed(password: str) -> None:
    from app import demo

    settings = get_settings()
    engine = create_engine(settings.database_url)
    try:
        async with create_sessionmaker(engine)() as session:
            print(await demo.seed(session, settings, password))
    except demo.NotDemo as error:
        sys.exit(str(error))
    finally:
        await engine.dispose()


async def run_demo_protection() -> None:
    from app import demo

    settings = get_settings()
    engine = create_engine(settings.database_url)
    try:
        async with create_sessionmaker(engine)() as session:
            print(await demo.protection(session, settings))
    except demo.NotDemo as error:
        sys.exit(str(error))
    finally:
        await engine.dispose()


async def run_demo_extras() -> None:
    from app import demo

    settings = get_settings()
    engine = create_engine(settings.database_url)
    try:
        async with create_sessionmaker(engine)() as session:
            print(await demo.extras(session, settings))
    except demo.NotDemo as error:
        sys.exit(str(error))
    finally:
        await engine.dispose()


async def run_demo_tracks(hold: int) -> None:
    from app import demo, demo_tracks

    settings = get_settings()
    engine = create_engine(settings.database_url)
    try:
        async with create_sessionmaker(engine)() as session:
            print(await demo_tracks.tracks(session, settings))
            # Live lines count as running for two minutes; keep them so for pictures.
            end = asyncio.get_running_loop().time() + hold
            while asyncio.get_running_loop().time() < end:
                await asyncio.sleep(30)
                await demo_tracks.keep_live(session)
    except demo.NotDemo as error:
        sys.exit(str(error))
    finally:
        await engine.dispose()


async def run_demo_codes(count: int, days: int) -> None:
    from app import demo

    settings = get_settings()
    engine = create_engine(settings.database_url)
    try:
        async with create_sessionmaker(engine)() as session:
            for link in await demo.codes(session, settings, count, days):
                print(link)
    except demo.NotDemo as error:
        sys.exit(str(error))
    finally:
        await engine.dispose()


async def set_module(name: str, on: bool) -> None:
    """Switches an optional module on or off, e.g. from infra/install.sh (ADR-089)."""
    from app.farm import load_modules, store_modules

    engine = create_engine(get_settings().database_url)
    try:
        async with create_sessionmaker(engine)() as session:
            modules, _ = await load_modules(session)
            await store_modules(session, modules.model_copy(update={name: on}))
            await session.commit()
    finally:
        await engine.dispose()
    print(f"Modul {name}: {'an' if on else 'aus'}")


async def run_setup_code(from_stdin: bool) -> None:
    """Prints the setup link for the first farm manager (ADR-092), e.g. for install.sh.

    Exit code 3: a farm manager exists already, no link needed.
    """
    from app.setup import code

    own = sys.stdin.readline().strip() if from_stdin else None
    settings = get_settings()
    engine = create_engine(settings.database_url)
    try:
        async with create_sessionmaker(engine)() as session:
            try:
                value, _expires = await code.create(session, own or None)
            except code.SetupClosed:
                print("Es gibt schon eine Betriebsleitung.", file=sys.stderr)
                sys.exit(3)
            except ValueError:
                sys.exit(f"Der Einrichtungscode braucht mindestens {code.MIN_LENGTH} Zeichen.")
            await session.commit()
    finally:
        await engine.dispose()
    print(f"{settings.public_base_url.rstrip('/')}/setup?code={quote(value, safe='')}")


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
    search = commands.add_parser(
        "search-districts",
        help="Gemarkungen in Rheinland-Pfalz suchen (Name, Gemeinde oder Nummer)",
    )
    search.add_argument("query", nargs="+", metavar="SUCHE")
    fetch = commands.add_parser(
        "fetch-cadastre",
        help="Flurstücke ganzer Gemarkungen aus dem ALKIS-WFS Rheinland-Pfalz laden",
    )
    fetch.add_argument(
        "districts", nargs="+", metavar="GEMARKUNG", help="Name oder vierstellige Nummer"
    )
    weingut = commands.add_parser("import-weingut", help="Schläge aus Weingut.db übernehmen")
    weingut.add_argument("--source", type=Path, required=True, help="Pfad zur Weingut.db")
    weingut.add_argument("--dry-run", action="store_true", help="nur prüfen, nichts speichern")
    machines = commands.add_parser("import-machines", help="Maschinen aus Weingut.db übernehmen")
    machines.add_argument("--source", type=Path, required=True, help="Pfad zur Weingut.db")
    machines.add_argument("--dry-run", action="store_true", help="nur prüfen, nichts speichern")
    preview = commands.add_parser(
        "weingut-preview", help="Abgleich mit Weingut.db ansehen, nichts speichern"
    )
    preview.add_argument("--source", type=Path, required=True, help="Pfad zur Weingut.db")
    bvl = commands.add_parser("sync-bvl", help="BVL-Zulassungsdaten abgleichen")
    bvl.add_argument("--force", action="store_true", help="auch bei unverändertem Stand laden")
    commands.add_parser(
        "fill-field-names", help="Gewannen aus der zuletzt hochgeladenen Weingut.db übernehmen"
    )
    purge = commands.add_parser(
        "purge-test-data", help="Testphase entfernen: alle Buchungen, Geräte, Nicht-Admins"
    )
    purge.add_argument("--confirm", action="store_true", help="wirklich löschen")
    commands.add_parser("demo-seed", help="Musterbetrieb anlegen (nur DEMO_MODE, ADR-062)")
    commands.add_parser(
        "demo-protection",
        help="Pflanzenschutz, Lager und Wartung im bestehenden Musterbetrieb ergänzen",
    )
    commands.add_parser(
        "demo-extras",
        help="Module, Pacht und Düngung im bestehenden Musterbetrieb ergänzen (wiederholbar)",
    )
    demo_tracks = commands.add_parser(
        "demo-tracks", help="Aufgabe mit Fahrlinien im Musterbetrieb (ADR-087)"
    )
    demo_tracks.add_argument(
        "--hold", type=int, default=0, help="Sekunden, die die Fahrlinien als laufend gelten"
    )
    demo_codes = commands.add_parser("demo-codes", help="Anmelde-Links für den Musterbetrieb")
    demo_codes.add_argument("--count", type=int, default=3)
    demo_codes.add_argument("--days", type=int, default=30)
    module = commands.add_parser("set-module", help="Zusatzmodul ein- oder ausschalten")
    module.add_argument("name", choices=list(Modules.model_fields))
    module.add_argument("state", choices=["an", "aus"])
    setup = commands.add_parser(
        "setup-code", help="Einrichtungslink für die erste Betriebsleitung (1 Tag gültig)"
    )
    setup.add_argument(
        "--stdin", action="store_true", help="eigenen Code von stdin lesen (cloud-init)"
    )
    args = parser.parse_args()

    if args.command == "setup-code":
        asyncio.run(run_setup_code(args.stdin))
    elif args.command == "set-module":
        asyncio.run(set_module(args.name, args.state == "an"))
    elif args.command == "demo-seed":
        asyncio.run(run_demo_seed(_read_password()))
    elif args.command == "demo-protection":
        asyncio.run(run_demo_protection())
    elif args.command == "demo-extras":
        asyncio.run(run_demo_extras())
    elif args.command == "demo-tracks":
        asyncio.run(run_demo_tracks(args.hold))
    elif args.command == "demo-codes":
        asyncio.run(run_demo_codes(args.count, args.days))
    elif args.command == "create-admin":
        asyncio.run(create_admin(args.username, args.display_name, _read_password()))
    elif args.command == "search-districts":
        # One district per line, tab-separated, for infra/install.sh
        for d in directory.search(" ".join(args.query)):
            print(f"{d.number}\t{d.name}\t{d.municipality}\t{d.county}")
    elif args.command == "fetch-cadastre":
        logging.basicConfig(level=logging.WARNING, format="%(message)s")
        asyncio.run(run_fetch_cadastre(args.districts))
    elif args.command == "import-cadastre":
        logging.basicConfig(level=logging.INFO, format="%(message)s")
        asyncio.run(run_import_cadastre(args.source, args.district))
    elif args.command == "import-weingut":
        asyncio.run(run_import_weingut(args.source, args.dry_run))
    elif args.command == "import-machines":
        asyncio.run(run_import_machines(args.source, args.dry_run))
    elif args.command == "weingut-preview":
        asyncio.run(run_weingut_preview(args.source))
    elif args.command == "sync-bvl":
        logging.basicConfig(level=logging.INFO, format="%(message)s")
        asyncio.run(run_sync_bvl(args.force))
    elif args.command == "fill-field-names":
        asyncio.run(run_fill_field_names())
    elif args.command == "purge-test-data":
        asyncio.run(run_purge_test_data(args.confirm))


if __name__ == "__main__":
    main()
