# Schlagkartei

Selbst gehostete Schlagkartei für Weinbau- und Ackerbaubetriebe: Schläge, Arbeitszeiten mit GPS, Pflanzenschutz mit BVL-Zulassungsdaten, Lager, Aufgaben, Meldungen und Auswertungen. Android, iOS und Web, offline-fähig. Jeder Betrieb betreibt seinen eigenen Server.

- **Für den eigenen Betrieb einrichten: [`docs/INSTALLATION.md`](docs/INSTALLATION.md)** (mit Hinweis zu Haftung und Datenschutz)

- Anforderungen: [`docs/SPEC.md`](docs/SPEC.md)
- Architekturentscheidungen: [`docs/DECISIONS.md`](docs/DECISIONS.md)
- Arbeitskontext und Regeln: [`CLAUDE.md`](CLAUDE.md)
- Produktionsbetrieb, Updates und Sicherung: [`docs/BETRIEB.md`](docs/BETRIEB.md)

## Aufbau

| Ordner | Inhalt |
|---|---|
| `app/` | Flutter-App (Android, iOS, Web) |
| `backend/` | FastAPI-Anwendung, Alembic-Migrationen, Tests |
| `infra/` | Docker Compose, Tunnel, Backup-Skripte |
| `desktop/` | Weingut-Abgleich für eine eigene Weingut.db (optional, betriebsspezifisch) |
| `tools/` | Flurstücke aus dem Kataster des LVermGeo RLP aufbereiten |
| `docs/` | Spezifikation und Entscheidungen |

## Lokal starten

```bash
cp .env.example infra/.env   # Werte anpassen (Compose liest infra/.env)
docker compose -f infra/docker-compose.yml up -d
```

## Lizenz und Haftung

GNU Affero General Public License v3.0 oder später, siehe [`LICENSE`](LICENSE). Die Software wird ohne Gewährleistung bereitgestellt. Pflanzenschutzdaten und Berechnungen der App ersetzen nicht die Prüfung von Gebrauchsanleitung, Zulassung und Auflagen. Einzelheiten stehen in [`docs/INSTALLATION.md`](docs/INSTALLATION.md).

Kartendaten: basemap.de © GeoBasis-DE / BKG (CC BY 4.0); DOP20 und Flurstücke © GeoBasis-DE / LVermGeoRP (dl-de/by-2.0); GN250 © GeoBasis-DE / BKG (dl-de/by-2.0).
