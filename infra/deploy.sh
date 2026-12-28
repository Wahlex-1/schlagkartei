#!/usr/bin/env bash
# Neuen Stand einspielen (docs/BETRIEB.md): git pull, Image holen oder bauen,
# starten, auf die API warten, alte Images aufräumen. Migrationen laufen beim Start der API.
# Steht SCHLAGKARTEI_IMAGE in infra/.env (so richtet infra/install.sh ein), wird das
# fertige Image von GitHub geladen; sonst wird es hier gebaut (10 bis 20 Minuten).
set -euo pipefail

cd "$(dirname "$0")/.."
compose=(docker compose -f infra/docker-compose.prod.yml)

[[ -f infra/.env ]] || { echo "infra/.env fehlt (Vorlage: .env.example)" >&2; exit 1; }

vorher=$(sha256sum infra/deploy.sh)
git pull --ff-only
# Hat der Pull dieses Skript geändert, mit dem neuen Stand weitermachen.
if [[ ${SK_DEPLOY_NEU-} != 1 && $(sha256sum infra/deploy.sh) != "$vorher" ]]; then
  SK_DEPLOY_NEU=1 exec infra/deploy.sh "$@"
fi

# Server-Helfer für die Web-Oberfläche (ADR-092); braucht root.
if [[ $EUID -eq 0 ]]; then
  infra/helfer-einrichten.sh
elif [[ ! -d infra/state/auftraege ]]; then
  echo "Hinweis: Server-Helfer fehlt, einmal mit sudo starten: sudo $PWD/infra/deploy.sh" >&2
fi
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
    # Steht Cloudflare davor, die neuen Dateien einmal abrufen: Dann warten nicht die
    # Ersten, die die Seite öffnen, auf den Upload zu Hause (ADR-128). Ohne Folgen, wenn es scheitert.
    "${compose[@]}" exec -T api python -m app.warm_web || true
    echo "Fertig."
    exit 0
  fi
  sleep 5
done

echo "Die API ist nach 200 s nicht bereit:" >&2
"${compose[@]}" logs --tail 50 api >&2
exit 1
