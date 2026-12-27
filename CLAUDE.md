# Schlagkartei – Projektkontext für Claude Code

## Projekt

Selbst gehostete Weinbau-Schlagkartei für einen einzelnen Familienbetrieb mit Weinbau und Ackerbau; jeder Betrieb betreibt eine eigene Instanz (ADR-056). Vorbild für den Funktionsumfang ist Moosle; es wird **kein** Code, Design oder API von Moosle übernommen – alles ist eine eigenständige Neuentwicklung.

Nutzer sind ausschließlich Personen des eigenen Betriebs:

- **Betriebsleitung** (`admin`): Stammdaten, Planung, Auswertungen, Benutzerverwaltung
- **Feste Mitarbeiter** (`staff`): Arbeitserfassung, Pflanzenschutz-Anwendungen, Meldungen, Aufgaben anlegen (7 Tage unter Vorbehalt, ADR-126)
- **Saisonkräfte** (`seasonal`): Arbeitserfassung und Meldungen, teils auf privaten Handys, mehrsprachig

Ausführliche Anforderungen: `docs/SPEC.md`. Architekturentscheidungen: `docs/DECISIONS.md`. Einrichtung für neue Betriebe: `docs/INSTALLATION.md`. Vor der Umsetzung eines Features immer den passenden Abschnitt der SPEC lesen.

## Aktuelle Phase

**Phase 3 – Meldungen, Maschinen, Sprachen** (Phase 0 abgenommen am 29.10.2026, Protokoll: `docs/ACCEPTANCE-PHASE0.md`; Phase 1 umgesetzt am 31.10.2026, Abnahme steht noch aus: `docs/ACCEPTANCE-PHASE1.md`; Phase 2 umgesetzt, GPS-Gerätetest steht noch aus).
Diese Zeile beim Phasenwechsel aktualisieren. Phasenplan und Abnahmekriterien: `docs/SPEC.md` §3.

## Stack

- **App:** Flutter (Android, iOS, Web) · Riverpod · Drift (SQLite, offline) · go_router · flutter_map (WMS-Layer) · flutter_secure_storage · Lokalisierung über ARB + `flutter gen-l10n`
- **Backend:** Python 3.12 · FastAPI · SQLAlchemy 2 · Alembic · Pydantic v2 · GeoAlchemy2/Shapely · Paketverwaltung mit `uv`
- **Datenbank:** PostgreSQL mit PostGIS
- **Infrastruktur:** Docker Compose · Cloudflare Tunnel (ADR-015) · Backups mit `pg_dump` + restic (extern)

Versionen in `pubspec.yaml` bzw. `pyproject.toml` pinnen; Container-Images mit festem Tag.

## Repository-Struktur

```
app/        Flutter-App (Mobil + Web)
backend/    FastAPI-Anwendung, Alembic-Migrationen, Tests
infra/      docker-compose.yml, Proxy-/Tunnel-Konfiguration, Backup-Skripte
docs/       SPEC.md, DECISIONS.md
```

## Befehle

Befehle anpassen, sobald das Gerüst steht.

```bash
# Backend (Tests starten PostGIS per Testcontainers, Docker muss laufen)
cd backend && uv sync
uv run alembic upgrade head
uv run uvicorn app.main:create_app --factory --reload
uv run pytest
uv run ruff check . && uv run ruff format .
uv run mypy app

# App
cd app && flutter pub get
dart run build_runner build --delete-conflicting-outputs   # Drift-Code, nach Tabellenänderungen
flutter gen-l10n
flutter analyze
flutter test
flutter build web --release                               # wird von der API unter / ausgeliefert
flutter run -d <gerät>                                    # Android-Tablet per USB, iOS per Xcode-Signierung

# Infrastruktur (lokal)
cp .env.example infra/.env        # einmalig, Werte setzen
docker compose -f infra/docker-compose.yml up -d --build
docker compose -f infra/docker-compose.yml --profile tunnel up -d   # benannter Tunnel, TUNNEL_TOKEN in infra/.env
docker compose -f infra/docker-compose.yml --profile backup run --rm backup

# Produktion auf dem Heimserver (docs/BETRIEB.md, ADR-037)
infra/install.sh                  # Ersteinrichtung neuer Server (fragt, richtet alles ein), erneut = Update
infra/deploy.sh                   # pull, Image laden (SCHLAGKARTEI_IMAGE) oder bauen, starten, aufräumen
infra/update.sh                   # per cron: nur bei neuem Stand, vorher Sicherung, dann deploy.sh
infra/release.sh [commit]         # auf dem Mac: geprüften Stand von main nach stable freigeben (ADR-075)
infra/backup.sh                   # pg_dump + Fotos mit restic, nächtlich per cron
flutter build apk --release                               # gemeinsame App für alle Betriebe (ADR-056)


# BVL-Zulassungsdaten sofort abgleichen (sonst nachts automatisch, ADR-024)
docker compose -f infra/docker-compose.yml exec api python -m app.cli sync-bvl [--force]

# Forschungs-Eingang: gespendete Datensätze zu Tabellen zusammenführen (ADR-058, docs/FORSCHUNG.md)
docker compose -f infra/docker-compose.prod.yml exec research python -m app.research_inbox.collect --out /srv/research/auswertung

# Forschungs-Eingang: Betriebe auflisten und für die Vergleichswerte freigeben (ADR-059, ADR-060)
docker compose -f infra/docker-compose.prod.yml exec research python -m app.research_inbox.participants list|approve <id>

# Gewannen einmalig aus der zuletzt hochgeladenen Weingut.db übernehmen (ADR-052)
docker compose -f infra/docker-compose.yml exec api python -m app.cli fill-field-names

# Kataster einspielen (GeoJSON je Gemarkung, ADR-020), wiederholbar
docker compose -f infra/docker-compose.yml run --rm --no-deps \
  -v ~/Projekte/Bonitur/daten/flurstuecke:/import:ro api python -m app.cli import-cadastre --source /import
```

## Verbindliche Regeln

Diese Regeln nicht ohne Rückfrage brechen. Wenn eine Aufgabe sie zu verletzen scheint: stoppen und nachfragen.

1. **Offline-first.** Die App liest und schreibt immer in die lokale Drift-Datenbank. Die Synchronisation läuft entkoppelt im Hintergrund. Keine Erfassungsmaske darf auf das Netzwerk warten. Ausnahmen: Anmeldung/Enrollment und Stammdatenpflege durch `admin`. Der Web-Client ist ein reiner Online-Client ohne lokale Datenbank (ADR-013); Offline-first gilt für Android und iOS.
2. **Bewegungsdaten sind append-only.** `work_records`, `spray_applications` (inkl. Unterpositionen), `stock_movements`, `alerts`, `task_events`, `machine_events` werden nie fachlich geändert oder gelöscht. Korrekturen erfolgen als Storno plus Neuanlage mit Verweis über `corrects_id`. Änderbar sind nur technische Felder (z. B. Sync-Status auf dem Client).
3. **IDs sind UUIDv7 und werden auf dem Client erzeugt.** Der Server verarbeitet Uploads idempotent: gleiche ID mit gleichem Inhalt ist ein No-op, gleiche ID mit anderem Inhalt ist ein Konflikt (ablehnen und protokollieren).
4. **Stammdaten verwaltet nur `admin`, und zwar online.** Für `plots`, `products`, `machines`, `work_types`, `users` ist der Server maßgeblich. Versionierung über `version` und `updated_at`.
5. **Keine hartkodierten UI-Texte.** Alle Texte über ARB-Dateien in `app/lib/l10n/`. Deutsch ist Referenzsprache; fehlende Übersetzungen fallen auf Deutsch zurück.
6. **GPS nur im aktiven Arbeitsmodus.** Kein Standort-Tracking außerhalb einer gestarteten Arbeitssitzung. Rohpunkte unterliegen der Löschfrist aus `docs/SPEC.md` §12. Einzige Ausnahme: „Wo bin ich?“ auf der Schläge-Karte zeigt den Standort auf Knopfdruck an, nur im Vordergrund, ohne ihn zu speichern oder zu senden (ADR-044).
7. **Einheiten und Koordinaten.** Zeiten in UTC speichern, in `Europe/Berlin` anzeigen. Flächen intern in m², Anzeige in ha bzw. a. Geometrien in EPSG:4326 speichern; Flächen und Abstände in EPSG:25832 (ETRS89 / UTM 32N) berechnen.
8. **Pflanzenschutz-Pflichtfelder** aus `docs/SPEC.md` §8 sind nie optional, weder in der UI noch in der API noch im Export.
9. **Keine Secrets im Repository.** Konfiguration über `.env`, Vorlage in `.env.example`.
10. **Sprache im Code.** Bezeichner, Datenbank, API und Commit-Nachrichten auf Englisch; Dokumentation auf Deutsch. Fachbegriffe über das Glossar unten übersetzen und konsistent verwenden.

## Arbeitsweise

- Bei Aufgaben, die mehr als eine Datei betreffen: erst einen kurzen Plan vorschlagen, dann umsetzen.
- Jede fachliche Funktion bekommt Tests. Backend: pytest gegen eine echte PostGIS-Instanz (Testcontainer). App: Unit-Tests für Logik, vor allem Sync, Tankrechner und GPS-Zuordnung.
- Datenbankänderungen nur über Alembic-Migrationen. In der App bei Schemaänderungen die Drift-`schemaVersion` erhöhen und eine Migration schreiben.
- In der App jede Auswahl über `SelectField`, `SelectButton` oder `pickOption` (`lib/ui/widgets/select_field.dart`), nie über Aufklappmenüs; jedes Blatt und jede Seite hat einen sichtbaren Ausweg (ADR-121).
- Neue Architekturentscheidungen als Eintrag in `docs/DECISIONS.md` festhalten.
- Kleine, thematisch abgegrenzte Commits im Format Conventional Commits.
- Bei fachlichen Fragen zu Weinbau oder Pflanzenschutzrecht nicht raten, sondern nachfragen.

## Glossar (Deutsch → Code)

| Fachbegriff | Bezeichner |
|---|---|
| Schlag | `plot` |
| Flurstück / Gemarkung / Flur | `cadastral_parcel` / `district` / `flur` |
| Rebsorte, Unterlage | `variety`, `rootstock` |
| Arbeitsart | `work_type` |
| Arbeitssitzung (Arbeitsmodus) | `work_session` |
| Arbeitsgang (Buchung je Schlag) | `work_record` |
| Feldzeit / Wegzeit | `field_time_s` / `transit_time_s` |
| Bearbeitete Fläche | `worked_area_m2` |
| Aufgabe | `task` |
| Pflanzenschutzmittel | `product` mit `kind = 'ppp'` |
| Zulassungsnummer | `registration_number` |
| Aufwandmenge | `dose_per_ha` |
| Spritzplan / Anwendung | `spray_plan` / `spray_application` |
| Lagerbuchung | `stock_movement` |
| Meldung (Schaden, Befall, Bonitur) | `alert` |
| Maschine / Anbaugerät | `machine` mit `kind` (`tractor`, `implement`, `sprayer`, …) |
| Betriebsleitung / fester Mitarbeiter / Saisonkraft | `admin` / `staff` / `seasonal` |
