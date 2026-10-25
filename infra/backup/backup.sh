#!/bin/sh
# Erstellt einen pg_dump im Custom-Format nach /dumps.
# Aufruf: docker compose -f infra/docker-compose.yml --profile backup run --rm backup
set -eu
ts=$(date -u +%Y%m%dT%H%M%SZ)
pg_dump --format=custom --file="/dumps/schlagkartei-${ts}.dump"
echo "Backup geschrieben: schlagkartei-${ts}.dump"
