#!/usr/bin/env bash
# Nächtliche Sicherung (docs/BETRIEB.md): pg_dump der Datenbank und das
# Fotoverzeichnis, verschlüsselt mit restic an das Ziel aus infra/.env;
# alte Sicherungen werden nach BACKUP_KEEP_* ausgedünnt.
# cron:  30 2 * * *  /opt/schlagkartei/infra/backup.sh >> /var/log/schlagkartei-backup.log 2>&1
set -euo pipefail

cd "$(dirname "$0")"
compose=(docker compose -f docker-compose.prod.yml)

[[ -f .env ]] || { echo "infra/.env fehlt" >&2; exit 1; }

# Unter infra/, weil Docker als Snap nicht in /tmp lesen darf
dump_dir=$(mktemp -d "$PWD/.backup-tmp.XXXXXX")
trap 'rm -rf "$dump_dir"' EXIT

echo "$(date '+%F %T') Datenbank sichern"
"${compose[@]}" exec -T db sh -c 'pg_dump --format=custom -U "$POSTGRES_USER" -d "$POSTGRES_DB"' \
  > "$dump_dir/schlagkartei.dump"
[[ -s "$dump_dir/schlagkartei.dump" ]] || { echo "Dump ist leer" >&2; exit 1; }

echo "$(date '+%F %T') restic"
"${compose[@]}" --profile backup run --rm -T -v "$dump_dir:/dump:ro" backup

echo "$(date '+%F %T') Sicherung fertig"
