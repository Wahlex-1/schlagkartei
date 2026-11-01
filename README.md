# Schlagkartei

Selbst gehostete Weinbau-Schlagkartei für die Musterbetrieb GbR.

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
| `docs/` | Spezifikation und Entscheidungen |

## Lokal starten

```bash
cp .env.example infra/.env   # Werte anpassen (Compose liest infra/.env)
docker compose -f infra/docker-compose.yml up -d
```
