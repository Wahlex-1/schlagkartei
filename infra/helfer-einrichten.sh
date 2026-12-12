#!/usr/bin/env bash
# Richtet den Server-Helfer ein (ADR-092): Auftragsordner für die API, systemd-Units,
# die infra/helfer.py starten, sobald die Web-Oberfläche einen Auftrag schreibt.
# Wird von install.sh und deploy.sh aufgerufen (als root); erneut aufrufen ist gefahrlos.
set -euo pipefail

[[ $EUID -eq 0 ]] || { echo "helfer-einrichten.sh: bitte als root starten" >&2; exit 1; }
infra=$(cd "$(dirname "$0")" && pwd)
# Benutzer im API-Container (Dockerfile.prod)
api_uid=1000

command -v python3 >/dev/null || {
  DEBIAN_FRONTEND=noninteractive apt-get install -y -qq python3 >/dev/null
}

install -d -m 755 "$infra/state"
install -d -m 700 -o "$api_uid" -g "$api_uid" "$infra/state/auftraege"

cat >/etc/systemd/system/schlagkartei-helfer.service <<UNIT
[Unit]
Description=Schlagkartei: Aufträge der Web-Oberfläche ausführen (ADR-092)

[Service]
Type=oneshot
ExecStart=/usr/bin/python3 -I $infra/helfer.py
UNIT

cat >/etc/systemd/system/schlagkartei-helfer.path <<UNIT
[Unit]
Description=Schlagkartei: auf Aufträge der Web-Oberfläche warten (ADR-092)

[Path]
PathChanged=$infra/state/auftraege
Unit=schlagkartei-helfer.service

[Install]
WantedBy=multi-user.target
UNIT

# Falls eine Benachrichtigung verloren geht: alle 5 Minuten nachsehen.
cat >/etc/systemd/system/schlagkartei-helfer.timer <<UNIT
[Unit]
Description=Schlagkartei: Aufträge regelmäßig nachsehen (ADR-092)

[Timer]
OnBootSec=2min
OnUnitActiveSec=5min
Unit=schlagkartei-helfer.service

[Install]
WantedBy=timers.target
UNIT

systemctl daemon-reload
systemctl enable --now schlagkartei-helfer.path schlagkartei-helfer.timer >/dev/null 2>&1
/usr/bin/python3 -I "$infra/helfer.py" "$@"
