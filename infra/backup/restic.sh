#!/bin/sh
# Runs in the backup container (docker-compose.prod.yml), started by infra/backup.sh:
# /dump holds the fresh dump from the host, /backup/photos the photo volume,
# /backup/documents the lease agreements (ADR-089),
# /backup/weingut the copies of Weingut.db (ADR-045), /backup/research the research inbox
# (ADR-058, empty on farms without it; its snapshots are kept without limit).
set -eu

# Copied first: restic opens files with O_NOATIME, which some bind mounts
# (Docker Desktop) answer with an I/O error. Snapshots keep the path /backup/db.
mkdir -p /backup/db
cp /dump/schlagkartei.dump /backup/db/schlagkartei.dump

: "${RESTIC_REPOSITORY:?RESTIC_REPOSITORY in infra/.env setzen}"
: "${RESTIC_PASSWORD:?RESTIC_PASSWORD in infra/.env setzen}"

if ! restic cat config >/dev/null 2>&1; then
  echo "Neues restic-Repository anlegen: ${RESTIC_REPOSITORY}"
  restic init
fi

# Sperren eines abgebrochenen Laufs (z. B. Neueinwahl des Anschlusses) blockieren sonst
# forget/prune. unlock entfernt nur verwaiste Sperren: über 30 Minuten alt oder von einem
# Prozess, der nicht mehr läuft; ein laufender Lauf behält seine.
restic unlock
restic backup --host schlagkartei --tag nightly /backup/db /backup/photos /backup/documents /backup/weingut
# Research inbox (ADR-058): own tag, never forgotten, so every snapshot is kept.
restic backup --host schlagkartei --tag research /backup/research
restic forget --host schlagkartei --tag nightly --prune \
  --keep-daily "${KEEP_DAILY}" --keep-weekly "${KEEP_WEEKLY}" \
  --keep-monthly "${KEEP_MONTHLY}" --keep-yearly "${KEEP_YEARLY}"
# Stichprobe von 5 % der Daten, damit Fehler im Ziel auffallen
restic check --read-data-subset=5%
