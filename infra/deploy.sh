#!/usr/bin/env bash
# Neuen Stand einspielen (docs/BETRIEB.md): git pull, Images bauen, starten,
# auf die API warten, alte Images aufräumen. Migrationen laufen beim Start der API.
set -euo pipefail

cd "$(dirname "$0")/.."
compose=(docker compose -f infra/docker-compose.prod.yml)

[[ -f infra/.env ]] || { echo "infra/.env fehlt (Vorlage: .env.example)" >&2; exit 1; }

git pull --ff-only
"${compose[@]}" build --pull
"${compose[@]}" up -d --remove-orphans

echo "Warte auf die API …"
for _ in $(seq 1 40); do
  status=$(docker inspect --format '{{.State.Health.Status}}' "$("${compose[@]}" ps -q api)" 2>/dev/null || true)
  if [[ "$status" == healthy ]]; then
    "${compose[@]}" exec -T api alembic current
    docker image prune -f
    echo "Fertig."
    exit 0
  fi
  sleep 5
done

echo "Die API ist nach 200 s nicht bereit:" >&2
"${compose[@]}" logs --tail 50 api >&2
exit 1
