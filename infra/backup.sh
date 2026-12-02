#!/usr/bin/env bash
# Nächtliche Sicherung (docs/BETRIEB.md): pg_dump der Datenbank und das
# Fotoverzeichnis, verschlüsselt mit restic an das Ziel aus infra/.env;
# alte Sicherungen werden nach BACKUP_KEEP_* ausgedünnt.
# cron:  30 2 * * *  /opt/schlagkartei/infra/backup.sh >> /var/log/schlagkartei-backup.log 2>&1
#
# Bricht ein Lauf ab (z. B. Neueinwahl des Internetanschlusses), folgen bis zu zwei
# weitere Versuche nach 10 und 25 Minuten. Das Ergebnis steht in state/backup.json;
# die Web-Oberfläche zeigt daraus einen Hinweis, wenn die Sicherung nicht klappt (ADR-078).
set -euo pipefail

cd "$(dirname "$0")"
compose=(docker compose -f docker-compose.prod.yml)
status_file=state/backup.json
# Wartezeiten vor dem 2. und 3. Versuch in Sekunden; nach über 30 Minuten gilt jede
# restic-Sperre eines abgebrochenen Laufs als verwaist.
read -r -a waits <<<"${BACKUP_RETRY_WAITS:-600 1500}"

[[ -f .env ]] || { echo "infra/.env fehlt" >&2; exit 1; }

now() { date -u '+%Y-%m-%dT%H:%M:%SZ'; }
# Wert eines Schlüssels aus der Statusdatei, leer wenn null oder nicht vorhanden
gelesen() { sed -n "s/.*\"$1\": *\"\([^\"]*\)\".*/\1/p" "$status_file" 2>/dev/null || true; }
json() { [[ -n $1 ]] && printf '"%s"' "$1" || printf 'null'; }
schreibe_status() {
  local success=$1 failure=$2 since=$3 tmp
  mkdir -p state
  tmp=$(mktemp state/.backup.XXXXXX)
  printf '{"last_success": %s, "last_failure": %s, "failing_since": %s}\n' \
    "$(json "$success")" "$(json "$failure")" "$(json "$since")" >"$tmp"
  chmod 644 "$tmp"
  mv "$tmp" "$status_file"
}

# Unter infra/, weil Docker als Snap nicht in /tmp lesen darf
dump_dir=$(mktemp -d "$PWD/.backup-tmp.XXXXXX")
trap 'rm -rf "$dump_dir"' EXIT

sichern() {
  echo "$(date '+%F %T') Datenbank sichern"
  "${compose[@]}" exec -T db sh -c 'pg_dump --format=custom -U "$POSTGRES_USER" -d "$POSTGRES_DB"' \
    >"$dump_dir/schlagkartei.dump" || return 1
  [[ -s "$dump_dir/schlagkartei.dump" ]] || { echo "Dump ist leer" >&2; return 1; }

  echo "$(date '+%F %T') restic"
  "${compose[@]}" --profile backup run --rm -T -v "$dump_dir:/dump:ro" backup
}

versuch=1
until sichern; do
  if ((versuch > ${#waits[@]})); then
    echo "$(date '+%F %T') Sicherung gescheitert, auch nach $versuch Versuchen" >&2
    # Der Hinweis nennt den Tag des ersten gescheiterten Laufs, nicht des letzten.
    seit=$(gelesen failing_since)
    schreibe_status "$(gelesen last_success)" "$(now)" "${seit:-$(now)}"
    exit 1
  fi
  warte=${waits[versuch - 1]}
  echo "$(date '+%F %T') Versuch $versuch gescheitert, neuer Versuch in $((warte / 60)) Minuten" >&2
  sleep "$warte"
  versuch=$((versuch + 1))
done

schreibe_status "$(now)" "$(gelesen last_failure)" ""
echo "$(date '+%F %T') Sicherung fertig"
