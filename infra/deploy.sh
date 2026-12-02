#!/usr/bin/env bash
# Neuen Stand einspielen (docs/BETRIEB.md): git pull, Image holen oder bauen,
# starten, auf die API warten, alte Images aufräumen. Migrationen laufen beim Start der API.
# Steht SCHLAGKARTEI_IMAGE in infra/.env (so richtet infra/install.sh ein), wird das
# fertige Image von GitHub geladen; sonst wird es hier gebaut (10 bis 20 Minuten).
set -euo pipefail

cd "$(dirname "$0")/.."
compose=(docker compose -f infra/docker-compose.prod.yml)

[[ -f infra/.env ]] || { echo "infra/.env fehlt (Vorlage: .env.example)" >&2; exit 1; }

git pull --ff-only
if grep -q '^SCHLAGKARTEI_IMAGE=.' infra/.env; then
  # Ein zweiter Versuch, falls die Registry kurz ablehnt (gesehen: "unauthorized")
  "${compose[@]}" pull --quiet || { sleep 15; "${compose[@]}" pull --quiet; }
  # Nie stillschweigend selbst bauen, wenn das Laden scheitert
  up_flags=(--no-build)
else
  "${compose[@]}" build --pull
  up_flags=()
fi
"${compose[@]}" up -d --remove-orphans "${up_flags[@]}"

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
