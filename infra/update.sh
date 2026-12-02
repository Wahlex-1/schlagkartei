#!/usr/bin/env bash
# Automatisches Update (docs/INSTALLATION.md, Updates): prüft, ob es auf GitHub einen
# neuen Stand gibt, sichert vorher und spielt ihn dann mit deploy.sh ein.
# cron (von infra/install.sh eingerichtet):
#   0 4 * * 0  root /opt/schlagkartei/infra/update.sh >> /var/log/schlagkartei-update.log 2>&1
# Ohne neuen Stand passiert nichts. Scheitert die Sicherung, wird nicht aktualisiert.
set -euo pipefail

cd "$(dirname "$0")/.."
exec 9>infra/.update.lock
flock -n 9 || { echo "$(date '+%F %T') läuft schon"; exit 0; }

[[ -f infra/.env ]] || { echo "infra/.env fehlt" >&2; exit 1; }

git fetch --quiet origin
branch=$(git rev-parse --abbrev-ref HEAD)
alt=$(git rev-parse HEAD)
neu=$(git rev-parse "origin/$branch")
if [[ $alt == "$neu" ]]; then
  echo "$(date '+%F %T') aktuell ($(git log -1 --format=%h))"
  exit 0
fi

echo "$(date '+%F %T') neuer Stand: $(git log -1 --format='%h %s' "origin/$branch")"
if grep -q '^RESTIC_REPOSITORY=.' infra/.env; then
  echo "$(date '+%F %T') vorher sichern"
  infra/backup.sh || { echo "$(date '+%F %T') Sicherung gescheitert, kein Update" >&2; exit 1; }
fi

if infra/deploy.sh; then
  echo "$(date '+%F %T') aktualisiert: $(git log --oneline "$alt..HEAD" | wc -l) Änderungen"
else
  echo "$(date '+%F %T') Update gescheitert, siehe oben. Von Hand prüfen: $PWD/infra/deploy.sh" >&2
  exit 1
fi
