#!/usr/bin/env bash
# Richtet einen Schlagkartei-Server ein: eigener Rechner im Betrieb oder gemieteter
# Server (docs/INSTALLATION.md). Ubuntu 22.04 oder neuer, Debian 12 oder neuer.
#
#   curl -fsSL https://raw.githubusercontent.com/Wahlex-1/schlagkartei/stable/infra/install.sh | sudo bash
#
# Fragt nach Adresse, Zugang (Cloudflare-Tunnel oder auf einem gemieteten Server direkt
# mit eigenem Zertifikat), Betriebsname, Gemarkungen und der ersten Betriebsleitung und
# erledigt den Rest: Docker, Programm, Passwörter, Start, BVL-Daten, Flurstücke,
# Sicherung per cron, auf Wunsch automatische Updates, auf einem Mietserver zusätzlich Firewall, fail2ban und Anmeldung
# nur mit Schlüssel.
#
# Erneut aufrufen ist gefahrlos: Eine vorhandene infra/.env bleibt stehen, das Skript
# spielt dann nur den neuen Stand ein und fragt, was noch fehlt (Betriebsleitung,
# Flurstücke, Sicherung).
#
# Ohne Rückfragen (z. B. cloud-init, infra/cloud-init.yml) über Umgebungsvariablen:
#   SK_ADRESSE  SK_BETRIEB  SK_MIETSERVER=ja|nein  SK_ZUGANG=direkt|tunnel
#   SK_TUNNEL_TOKEN (nur beim Tunnel)  SK_GEMARKUNGEN="Kapsweyer, 5356"  SK_SICHERUNG
#   SK_UPDATES=ja|nein (Vorgabe ja)  SK_PACHT=ja|nein (Pacht und Pflugtausch, Vorgabe nein)
#   SK_DUENGUNG=ja|nein (Düngung nach DüV, Vorgabe nein)
# Die erste Betriebsleitung legt dann ein zweiter Aufruf im Terminal an (Passwort nötig).
set -euo pipefail

# Bei "curl … | bash" liest bash das Skript stückweise aus stdin. Befehle wie
# "docker compose exec" lesen dieselbe stdin und würden den Rest verschlucken; das Skript
# endete dann still nach dem Start. Der Block wird vollständig gelesen, bevor er läuft,
# und stdin kommt danach von /dev/null (Antworten kommen ohnehin von /dev/tty).
{
exec </dev/null

REPO=${SK_REPO:-https://github.com/Wahlex-1/schlagkartei.git}
BRANCH=${SK_BRANCH:-stable}
DIR=${SK_DIR:-/opt/schlagkartei}
IMAGE=${SK_IMAGE:-ghcr.io/wahlex-1/schlagkartei-api:stable}
ENV_FILE=$DIR/infra/.env
COMPOSE=(docker compose -f "$DIR/infra/docker-compose.prod.yml")

# --- Ausgabe und Fragen ------------------------------------------------------------

bold=$(printf '\033[1m'); green=$(printf '\033[32m'); red=$(printf '\033[31m'); off=$(printf '\033[0m')
schritt() { printf '\n%s== %s ==%s\n' "$bold" "$*" "$off"; }
info() { printf '   %s\n' "$*"; }
ok() { printf '   %s✓%s %s\n' "$green" "$off" "$*"; }
fehler() { printf '\n%sFehler:%s %s\n' "$red" "$off" "$*" >&2; exit 1; }

# Bei "curl … | sudo bash" ist stdin das Skript selbst; Antworten kommen vom Terminal.
if [[ -r /dev/tty ]] && { : </dev/tty; } 2>/dev/null; then TTY=/dev/tty; else TTY=; fi

# frage VAR "Text" [Vorgabe]: nimmt SK_-Wert oder fragt; leere Eingabe = Vorgabe
frage() {
  local var=$1 text=$2 vorgabe=${3-} antwort
  if [[ -n ${!var-} ]]; then return; fi
  if [[ -z $TTY ]]; then
    [[ -n $vorgabe ]] || fehler "$var fehlt (ohne Terminal als Umgebungsvariable setzen)"
    printf -v "$var" '%s' "$vorgabe"
    return
  fi
  if [[ -n $vorgabe ]]; then
    read -r -p "   $text [$vorgabe]: " antwort <"$TTY"
  else
    read -r -p "   $text: " antwort <"$TTY"
  fi
  printf -v "$var" '%s' "${antwort:-$vorgabe}"
}

ja() { [[ ${1,,} == j* || ${1,,} == y* ]]; }

# setze KEY WERT in infra/.env (ersetzt die Zeile oder hängt sie an)
setze() {
  local tmp
  tmp=$(mktemp)
  K=$1 V=$2 awk 'BEGIN { k = ENVIRON["K"]; v = ENVIRON["V"] }
    index($0, k "=") == 1 { print k "=" v; done = 1; next }
    { print }
    END { if (!done) print k "=" v }' "$ENV_FILE" >"$tmp"
  cat "$tmp" >"$ENV_FILE"
  rm -f "$tmp"
}
wert() { sed -n "s/^$1=//p" "$ENV_FILE" | tail -n 1; }
zufall() { openssl rand -hex 32; }
# sql "SELECT …": eine Zahl aus der Datenbank der Schlagkartei
sql() {
  "${COMPOSE[@]}" exec -T db sh -c 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -tAc "$1"' _ "$1"
}

# --- Prüfungen ---------------------------------------------------------------------

schritt "Prüfen"
[[ $EUID -eq 0 ]] || fehler "bitte mit sudo starten"
. /etc/os-release
case "${ID:-}" in
  ubuntu | debian) ok "$PRETTY_NAME" ;;
  *) fehler "nur Ubuntu oder Debian werden unterstützt (gefunden: ${PRETTY_NAME:-unbekannt})" ;;
esac
case "$(dpkg --print-architecture)" in
  amd64 | arm64) ok "Prozessor $(dpkg --print-architecture)" ;;
  *) fehler "Prozessor $(dpkg --print-architecture) wird nicht unterstützt (nur x86-64 und ARM64)" ;;
esac
ram_mb=$(awk '/MemTotal/ { print int($2 / 1024) }' /proc/meminfo)
if ((ram_mb < 1800)); then
  fehler "nur ${ram_mb} MB Arbeitsspeicher, mindestens 2 GB nötig"
fi
ok "${ram_mb} MB Arbeitsspeicher"
frei_gb=$(df -Pk / | awk 'NR == 2 { print int($4 / 1048576) }')
((frei_gb >= 10)) || fehler "nur ${frei_gb} GB frei, mindestens 10 GB nötig"
ok "${frei_gb} GB frei"
if command -v snap >/dev/null && snap list docker >/dev/null 2>&1; then
  fehler "Docker ist als Snap installiert. Bitte erst entfernen: sudo snap remove docker"
fi

# Eigentümer des Programmordners: wer sudo aufgerufen hat, sonst root
BESITZER=${SUDO_USER:-root}

erstinstallation=true
[[ -f $ENV_FILE ]] && erstinstallation=false
# Neue Passwörter passen nicht zu einer vorhandenen Datenbank: lieber abbrechen.
if $erstinstallation && command -v docker >/dev/null &&
  docker volume inspect schlagkartei-prod_db-data >/dev/null 2>&1; then
  fehler "Es gibt schon eine Datenbank, aber keine $ENV_FILE. Die alte .env zurücklegen
       (z. B. aus der Kopie im Büro) und das Skript erneut starten."
fi

# Öffentliche IPv4-Adresse an einer Netzwerkkarte = gemieteter Server
oeffentlich=$(ip -4 -o addr show scope global 2>/dev/null | awk '{ split($4, a, "/"); print a[1] }' |
  grep -Ev '^(10\.|192\.168\.|172\.(1[6-9]|2[0-9]|3[01])\.|100\.(6[4-9]|[7-9][0-9]|1[01][0-9]|12[0-7])\.)' | head -n 1 || true)

# --- Fragen --------------------------------------------------------------------------

if $erstinstallation; then
  schritt "Ein paar Angaben"
  if [[ -n $oeffentlich ]]; then vorgabe=ja; else vorgabe=nein; fi
  frage SK_MIETSERVER "Ist das ein gemieteter Server im Rechenzentrum? (ja/nein)" "$vorgabe"

  # Direkt geht nur mit öffentlicher IP; zu Hause bleibt der Tunnel (keine Ports im Router).
  if ja "$SK_MIETSERVER" && [[ -n $oeffentlich ]]; then
    echo
    info "Zugang von außen:"
    info "  direkt  – dieser Server holt sein Zertifikat selbst, nur ein DNS-Eintrag nötig"
    info "  tunnel  – über einen Cloudflare-Tunnel (Konto bei Cloudflare nötig)"
    frage SK_ZUGANG "direkt oder tunnel?" direkt
  else
    SK_ZUGANG=${SK_ZUGANG:-tunnel}
  fi
  case "${SK_ZUGANG,,}" in
    d*) SK_ZUGANG=direkt ;;
    *) SK_ZUGANG=tunnel ;;
  esac

  while :; do
    frage SK_ADRESSE "Adresse der Schlagkartei, z. B. schlagkartei.ihr-weingut.de"
    SK_ADRESSE=${SK_ADRESSE%/}
    [[ $SK_ADRESSE == http://* ]] && SK_ADRESSE=https://${SK_ADRESSE#http://}
    [[ $SK_ADRESSE == https://* ]] || SK_ADRESSE=https://$SK_ADRESSE
    [[ $SK_ADRESSE =~ ^https://[A-Za-z0-9.-]+\.[A-Za-z]{2,}$ ]] && break
    [[ -n $TTY ]] || fehler "SK_ADRESSE ist keine gültige Adresse: $SK_ADRESSE"
    info "Das sieht nicht wie eine Adresse aus, bitte nochmal."
    SK_ADRESSE=
  done

  if [[ $SK_ZUGANG == direkt ]]; then
    host=${SK_ADRESSE#https://}
    info "Beim Anbieter der Domain einen DNS-Eintrag anlegen:"
    info "  ${bold}$host  A  $oeffentlich${off}"
    if [[ -n $TTY ]]; then
      read -r -p "   Weiter mit Enter, wenn der Eintrag angelegt ist. " _ <"$TTY"
    fi
    aufgeloest=$(getent ahostsv4 "$host" 2>/dev/null | awk 'NR == 1 { print $1 }' || true)
    if [[ $aufgeloest == "$oeffentlich" ]]; then
      ok "$host zeigt auf diesen Server"
    else
      info "$host zeigt noch nicht auf $oeffentlich (sondern auf ${aufgeloest:-nichts})."
      info "Kein Problem: Das Zertifikat wird geholt, sobald der Eintrag gilt."
    fi
  fi

  while [[ $SK_ZUGANG == tunnel ]]; do
    if [[ -z ${SK_TUNNEL_TOKEN-} ]]; then
      info "Im Cloudflare-Dashboard einen Tunnel anlegen (docs/INSTALLATION.md, Schritt 2)."
      info "Dort eine Route vom Typ \"Published application\" anlegen: Ihre Adresse,"
      info "Service URL http://api:8000"
    fi
    frage SK_TUNNEL_TOKEN "Tunnel-Token (beginnt mit eyJ)"
    # Kopiert man den ganzen Befehl aus dem Dashboard ("cloudflared service install eyJ…"
    # oder "… run --token eyJ…"), ist der Token das Wort, das mit eyJ beginnt.
    token=
    for wort in $SK_TUNNEL_TOKEN; do
      wort=${wort#--token=}
      [[ $wort == eyJ* ]] && token=$wort
    done
    SK_TUNNEL_TOKEN=$token
    [[ -n $SK_TUNNEL_TOKEN ]] && break
    [[ -n $TTY ]] || fehler "SK_TUNNEL_TOKEN beginnt nicht mit eyJ"
    info "Der Token beginnt mit eyJ, bitte nochmal."
    SK_TUNNEL_TOKEN=
  done

  frage SK_BETRIEB "Name des Betriebs, wie er auf Exporten erscheinen soll"
fi

# --- System ---------------------------------------------------------------------------

schritt "System vorbereiten"
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq ca-certificates curl git openssl cron unattended-upgrades >/dev/null
ok "Grundpakete und automatische Sicherheitsupdates"

if ! docker compose version >/dev/null 2>&1; then
  install -m 0755 -d /etc/apt/keyrings
  curl -fsSL "https://download.docker.com/linux/$ID/gpg" -o /etc/apt/keyrings/docker.asc
  chmod a+r /etc/apt/keyrings/docker.asc
  codename=${UBUNTU_CODENAME:-$VERSION_CODENAME}
  echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/$ID $codename stable" \
    >/etc/apt/sources.list.d/docker.list
  apt-get update -qq
  apt-get install -y -qq docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin >/dev/null
fi
systemctl enable --now docker >/dev/null 2>&1 || true
ok "$(docker compose version)"
if [[ $BESITZER != root ]] && ! id -nG "$BESITZER" | grep -qw docker; then
  usermod -aG docker "$BESITZER"
  ok "$BESITZER darf Docker nutzen (gilt ab der nächsten Anmeldung)"
fi

if ja "${SK_MIETSERVER:-nein}"; then
  schritt "Gemieteten Server absichern"
  apt-get install -y -qq ufw fail2ban >/dev/null
  ufw allow OpenSSH >/dev/null
  if [[ ${SK_ZUGANG-} == direkt ]]; then
    ufw allow 80/tcp >/dev/null
    ufw allow 443 >/dev/null
    ok "Firewall: von außen nur SSH und HTTPS"
  else
    ok "Firewall: von außen nur SSH (die Schlagkartei läuft über den Tunnel)"
  fi
  ufw --force enable >/dev/null
  systemctl enable --now fail2ban >/dev/null 2>&1 || true
  ok "fail2ban sperrt wiederholte Fehlanmeldungen"

  # Nur mit hinterlegtem Schlüssel abschalten, sonst sperrt man sich aus.
  schluessel=false
  for f in /root/.ssh/authorized_keys /home/*/.ssh/authorized_keys; do
    [[ -s $f ]] && schluessel=true
  done
  if $schluessel; then
    printf 'PasswordAuthentication no\nKbdInteractiveAuthentication no\nPermitRootLogin prohibit-password\n' \
      >/etc/ssh/sshd_config.d/00-schlagkartei.conf
    if sshd -t 2>/dev/null; then
      systemctl reload ssh 2>/dev/null || systemctl reload sshd 2>/dev/null || true
      ok "SSH-Anmeldung nur noch mit Schlüssel"
    else
      rm -f /etc/ssh/sshd_config.d/00-schlagkartei.conf
      info "SSH-Einstellung nicht übernommen (sshd -t meldet einen Fehler)"
    fi
  else
    info "Kein SSH-Schlüssel hinterlegt: Anmeldung mit Passwort bleibt erlaubt."
    info "Empfehlung: Schlüssel mit ssh-copy-id übertragen und dieses Skript erneut starten."
  fi
fi

# --- Programm ---------------------------------------------------------------------------

schritt "Programm holen"
# Der Ordner gehört dem Benutzer, Git läuft hier als root (auch in deploy.sh).
git config --system --get-all safe.directory 2>/dev/null | grep -qx "$DIR" ||
  git config --system --add safe.directory "$DIR"
if [[ -d $DIR/.git ]]; then
  git -C "$DIR" pull --ff-only -q
  ok "aktualisiert: $(git -C "$DIR" log -1 --format='%h %s')"
elif [[ -e $DIR ]] && [[ -n $(ls -A "$DIR") ]]; then
  fehler "$DIR existiert schon und ist kein Git-Klon. Bitte prüfen und ggf. umbenennen."
else
  git clone -q --branch "$BRANCH" "$REPO" "$DIR"
  ok "geladen: $(git -C "$DIR" log -1 --format='%h %s')"
fi
chown -R "$BESITZER": "$DIR"

if $erstinstallation; then
  umask 077
  cp "$DIR/.env.example" "$ENV_FILE"
  setze POSTGRES_PASSWORD "$(zufall)"
  setze JWT_SECRET "$(zufall)"
  setze RESTIC_PASSWORD "$(zufall)"
  setze PUBLIC_BASE_URL "$SK_ADRESSE"
  setze FARM_NAME "$SK_BETRIEB"
  if [[ $SK_ZUGANG == direkt ]]; then
    # caddy nimmt 80/443 an und holt das Zertifikat, der Tunnel läuft nicht (ADR-072)
    setze COMPOSE_PROFILES caddy
    setze TUNNEL_SCALE 0
    setze CADDY_DOMAIN "${SK_ADRESSE#https://}"
  else
    setze TUNNEL_TOKEN "$SK_TUNNEL_TOKEN"
  fi
  umask 022
  ok "Einstellungen in infra/.env, Passwörter zufällig erzeugt"
fi
# Fertiges Image von GitHub statt 10 bis 20 Minuten Bauen (infra/deploy.sh)
[[ -n $(wert SCHLAGKARTEI_IMAGE) ]] || setze SCHLAGKARTEI_IMAGE "$IMAGE"
chown "$BESITZER": "$ENV_FILE"
chmod 600 "$ENV_FILE"

# --- Start -------------------------------------------------------------------------------

schritt "Starten"
info "Lädt die Programme herunter, das dauert ein paar Minuten."
"$DIR/infra/deploy.sh"
ok "läuft"

if [[ $(sql "SELECT count(*) FROM bvl_products") == 0 ]]; then
  schritt "Zulassungsdaten des BVL laden"
  if "${COMPOSE[@]}" exec -T api python -m app.cli sync-bvl --force >/dev/null; then
    ok "geladen (danach jede Nacht von selbst)"
  else
    info "Hat nicht geklappt, der Server versucht es heute Nacht erneut."
  fi

fi

admin_neu=false
if [[ $(sql "SELECT count(*) FROM users WHERE role = 'admin'") == 0 ]]; then
  schritt "Erste Betriebsleitung anlegen"
  if [[ -n $TTY ]]; then
    frage SK_ADMIN_NAME "Benutzername für die Anmeldung" chefin
    frage SK_ADMIN_ANZEIGE "Vollständiger Name, z. B. Erika Muster"
    info "Jetzt ein Passwort wählen, mindestens 12 Zeichen."
    until "${COMPOSE[@]}" exec api python -m app.cli create-admin \
      --username "$SK_ADMIN_NAME" --display-name "$SK_ADMIN_ANZEIGE" <"$TTY"; do
      info "Bitte nochmal."
    done
    ok "angelegt: $SK_ADMIN_NAME"
    admin_neu=true
  else
    info "Ohne Terminal kein Passwort. Später am Server anmelden und dieses Skript"
    info "erneut starten, es fragt dann nach der Betriebsleitung: sudo $DIR/infra/install.sh"
  fi
fi

# --- Flurstücke ------------------------------------------------------------------------------

# Auswahlmenü: suchen, Treffer nummeriert anzeigen, Nummern wählen; Ergebnis in
# SK_GEMARKUNGEN (vierstellige Gemarkungsnummern, mit Komma getrennt).
gemarkungen_menue() {
  local such wahl i nr name gemeinde kreis treffer=() gewaehlt=() namen=()
  while :; do
    echo
    if ((${#namen[@]})); then
      info "Ausgewählt: $(IFS=,; echo "${namen[*]}" | sed 's/,/, /g')"
    fi
    read -r -p "   Gemarkung oder Gemeinde suchen (leer = fertig): " such <"$TTY"
    [[ -z $such ]] && break
    mapfile -t treffer < <("${COMPOSE[@]}" exec -T api python -m app.cli search-districts "$such")
    if ((${#treffer[@]} == 0)); then
      info "Nichts gefunden. Anders schreiben oder die Gemeinde suchen."
      continue
    fi
    for i in "${!treffer[@]}"; do
      IFS=$'\t' read -r nr name gemeinde kreis <<<"${treffer[$i]}"
      printf '   %2d) %s (%s) – %s, %s\n' $((i + 1)) "$name" "$nr" "$gemeinde" "$kreis"
    done
    read -r -p "   Welche? Nummern aus der Liste, z. B. 1 3, oder alle (leer = keine): " wahl <"$TTY"
    [[ ${wahl,,} == a* ]] && wahl=$(seq -s ' ' 1 ${#treffer[@]})
    for i in ${wahl//,/ }; do
      [[ $i =~ ^[0-9]+$ ]] && ((i >= 1 && i <= ${#treffer[@]})) || continue
      IFS=$'\t' read -r nr name _ _ <<<"${treffer[$((i - 1))]}"
      [[ " ${gewaehlt[*]} " == *" $nr "* ]] && continue
      gewaehlt+=("$nr")
      namen+=("$name")
    done
  done
  SK_GEMARKUNGEN=$(IFS=,; echo "${gewaehlt[*]}")
}

if [[ $(sql "SELECT count(*) FROM cadastral_parcels") == 0 ]]; then
  schritt "Flurstücke (nur Rheinland-Pfalz)"
  SK_GEMARKUNGEN=${SK_GEMARKUNGEN-}
  if [[ -z $SK_GEMARKUNGEN && -n $TTY ]]; then
    info "Damit sich Schläge über Flurstücksnummern anlegen lassen, lädt der Server die"
    info "Flurstücke Ihrer Gemarkungen beim Vermessungsamt (LVermGeo RLP) herunter."
    info "Suchen Sie nach Gemarkung oder Gemeinde und wählen Sie die passenden aus."
    info "Fehlt eine, ist das kein Problem: Beim Hochladen des Flächennachweises lädt"
    info "der Server die darin genannten Gemarkungen selbst nach."
    gemarkungen_menue
  fi
  if [[ -n $SK_GEMARKUNGEN ]]; then
    IFS=, read -r -a gemarkungen <<<"$SK_GEMARKUNGEN"
    liste=()
    for g in "${gemarkungen[@]}"; do
      g=${g#"${g%%[![:space:]]*}"}
      g=${g%"${g##*[![:space:]]}"}
      [[ -n $g ]] && liste+=("$g")
    done
    if "${COMPOSE[@]}" exec -T api python -m app.cli fetch-cadastre "${liste[@]}"; then
      ok "Flurstücke geladen"
    else
      info "Hat nicht geklappt. Später erneut mit:"
      info "sudo ${COMPOSE[*]} exec api python -m app.cli fetch-cadastre Gemarkung1 Gemarkung2"
    fi
  else
    info "Übersprungen. Später mit: sudo ${COMPOSE[*]} exec api python -m app.cli fetch-cadastre Gemarkung"
  fi
fi

# --- Zusatzmodule ---------------------------------------------------------------------------

# Nur beim ersten Mal fragen; danach schaltet die Betriebsleitung es unter Mehr → Betrieb.
if [[ $(sql "SELECT count(*) FROM farm_settings WHERE key = 'modules'") == 0 ]]; then
  schritt "Pacht und Pflugtausch"
  info "Eine Karte mit Eigentum, Pacht und Pflugtausch je Flurstück, mit Verträgen zum"
  info "Hochladen und einer Übersicht, wer am 11.11. wie viel Pacht bekommt."
  info "Nur die Betriebsleitung sieht es. Später jederzeit unter Mehr → Betrieb zu- oder abschaltbar."
  frage SK_PACHT "Pacht und Pflugtausch verwalten? (ja/nein)" nein
  if ja "$SK_PACHT"; then
    "${COMPOSE[@]}" exec -T api python -m app.cli set-module leases an >/dev/null && ok "eingeschaltet"
  else
    "${COMPOSE[@]}" exec -T api python -m app.cli set-module leases aus >/dev/null && ok "nicht eingeschaltet"
  fi
  schritt "Düngung"
  info "Düngebedarfsermittlung, Düngeplan und Düngeaufzeichnung nach der Düngeverordnung,"
  info "mit roten und gelben Gebieten, Fristen, Höchstmengen und Export für die Behörde."
  info "Später jederzeit unter Mehr → Betrieb zu- oder abschaltbar."
  frage SK_DUENGUNG "Düngung aufzeichnen? (ja/nein)" nein
  if ja "$SK_DUENGUNG"; then
    "${COMPOSE[@]}" exec -T api python -m app.cli set-module fertilising an >/dev/null && ok "eingeschaltet"
  else
    "${COMPOSE[@]}" exec -T api python -m app.cli set-module fertilising aus >/dev/null && ok "nicht eingeschaltet"
  fi
fi

# --- Sicherung -----------------------------------------------------------------------------

schritt "Sicherung"
if [[ -z $(wert RESTIC_REPOSITORY) ]]; then
  info "Die Sicherung muss an einem anderen Ort liegen als dieser Server, z. B. eine NAS"
  info "oder Speicherplatz bei einem zweiten Anbieter. Möglich sind:"
  info "  sftp:benutzer@rechner:/schlagkartei     (NAS, Hetzner Storage Box mit sftp://…:23//…)"
  info "  s3:https://s3.anbieter.de/eimer/schlagkartei   oder   b2:eimer:schlagkartei"
  SK_SICHERUNG=${SK_SICHERUNG-}
  if [[ -z $SK_SICHERUNG && -n $TTY ]]; then
    read -r -p "   Ziel der Sicherung (leer lassen = später einrichten): " SK_SICHERUNG <"$TTY"
  fi
  if [[ -n $SK_SICHERUNG ]]; then
    setze RESTIC_REPOSITORY "$SK_SICHERUNG"
  fi
fi

ziel=$(wert RESTIC_REPOSITORY)
if [[ -n $ziel ]]; then
  if [[ $ziel == sftp:* ]]; then
    # restic im Container nutzt die Schlüssel von root (RESTIC_SSH_DIR)
    install -d -m 700 /root/.ssh
    [[ -f /root/.ssh/id_ed25519 ]] || ssh-keygen -q -t ed25519 -N '' -C schlagkartei-sicherung -f /root/.ssh/id_ed25519
    setze RESTIC_SSH_DIR /root/.ssh
    rest=${ziel#sftp:}
    rest=${rest#//}
    hostteil=${rest%%/*}
    hostteil=${hostteil%%:}
    hostteil=${hostteil#*@}
    host=${hostteil%%:*}
    port=22
    [[ $hostteil == *:* ]] && port=${hostteil##*:}
    [[ $port =~ ^[0-9]+$ ]] || port=22
    if ! ssh-keygen -F "$host" -f /root/.ssh/known_hosts >/dev/null 2>&1 &&
      ! ssh-keygen -F "[$host]:$port" -f /root/.ssh/known_hosts >/dev/null 2>&1; then
      ssh-keyscan -p "$port" "$host" >>/root/.ssh/known_hosts 2>/dev/null || true
    fi
    info "Diesen Schlüssel beim Sicherungsziel hinterlegen (authorized_keys):"
    echo
    cat /root/.ssh/id_ed25519.pub
    echo
    if [[ -n $TTY ]]; then
      read -r -p "   Weiter mit Enter, wenn der Schlüssel hinterlegt ist. " _ <"$TTY"
    fi
  elif [[ $ziel == s3:* || $ziel == b2:* ]] && [[ -z $(wert AWS_ACCESS_KEY_ID)$(wert B2_ACCOUNT_ID) ]]; then
    info "Zugangsdaten in $ENV_FILE eintragen (AWS_… oder B2_…), dann dieses Skript erneut starten."
  fi

  cat >/etc/cron.d/schlagkartei <<EOF
# Nächtliche Sicherung der Schlagkartei (infra/install.sh)
30 2 * * * root $DIR/infra/backup.sh >> /var/log/schlagkartei-backup.log 2>&1
EOF
  touch /var/log/schlagkartei-backup.log
  ok "jede Nacht um 2:30 Uhr, Protokoll in /var/log/schlagkartei-backup.log"

  info "Erste Sicherung zur Probe …"
  if "$DIR/infra/backup.sh" >>/var/log/schlagkartei-backup.log 2>&1; then
    ok "Sicherung geklappt"
  else
    info "${red}Die Sicherung hat nicht geklappt.${off} Letzte Zeilen:"
    tail -n 5 /var/log/schlagkartei-backup.log | sed 's/^/     /'
    info "Ziel und Zugang prüfen, dann dieses Skript erneut starten."
  fi
else
  info "Noch keine Sicherung eingerichtet. Später dieses Skript erneut starten:"
  info "sudo $DIR/infra/install.sh"
fi

schritt "Automatische Updates"
# AUTO_UPDATE in infra/.env merkt sich die Antwort, damit ein erneuter Lauf nicht fragt.
if [[ -z $(wert AUTO_UPDATE) ]]; then
  info "Neue Versionen können jeden Sonntag um 4 Uhr von selbst eingespielt werden,"
  info "mit einer Sicherung vorher. Ohne neue Version passiert nichts."
  frage SK_UPDATES "Updates automatisch einspielen? (ja/nein)" ja
  if ja "$SK_UPDATES"; then setze AUTO_UPDATE ja; else setze AUTO_UPDATE nein; fi
fi
if ja "$(wert AUTO_UPDATE)"; then
  cat >/etc/cron.d/schlagkartei-update <<EOF
# Automatisches Update der Schlagkartei (infra/install.sh, AUTO_UPDATE in infra/.env)
0 4 * * 0 root $DIR/infra/update.sh >> /var/log/schlagkartei-update.log 2>&1
EOF
  touch /var/log/schlagkartei-update.log
  ok "sonntags um 4 Uhr, Protokoll in /var/log/schlagkartei-update.log"
else
  rm -f /etc/cron.d/schlagkartei-update
  info "aus. Einschalten: AUTO_UPDATE=ja in $ENV_FILE, dann dieses Skript erneut starten."
fi

# --- Abschluss -----------------------------------------------------------------------------

schritt "Von außen erreichbar?"
adresse=$(wert PUBLIC_BASE_URL)
erreichbar=false
for _ in $(seq 1 12); do
  if curl -fsS --max-time 10 "$adresse/api/v1/health" >/dev/null 2>&1; then
    erreichbar=true
    break
  fi
  sleep 5
done
if $erreichbar; then
  ok "$adresse antwortet"
elif [[ $(wert COMPOSE_PROFILES) == *caddy* ]]; then
  info "$adresse antwortet noch nicht. Prüfen, ob der DNS-Eintrag auf diesen Server zeigt;"
  info "das Zertifikat kommt von selbst, sobald er gilt. Protokoll:"
  info "sudo ${COMPOSE[*]} logs caddy"
else
  info "$adresse antwortet noch nicht. Im Cloudflare-Dashboard prüfen, ob der Tunnel"
  info "als verbunden (Healthy) gilt und die Route mit Service URL http://api:8000 eingetragen ist."
fi

schritt "Fertig"
info "Im Browser öffnen: $adresse"
if $erstinstallation || $admin_neu; then
  echo
  info "${bold}Bitte jetzt ausdrucken oder abschreiben und im Büro aufbewahren:${off}"
  info "Ohne dieses Passwort lässt sich keine Sicherung wiederherstellen."
  echo
  info "  Sicherungspasswort (RESTIC_PASSWORD): ${bold}$(wert RESTIC_PASSWORD)${off}"
  echo
  info "Alle Einstellungen stehen in $ENV_FILE."
fi
info "Updates einspielen: sudo $DIR/infra/install.sh   (oder $DIR/infra/deploy.sh)"
exit
}
