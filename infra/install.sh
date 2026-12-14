#!/usr/bin/env bash
# Richtet einen Schlagkartei-Server ein: eigener Rechner im Betrieb oder gemieteter
# Server (docs/INSTALLATION.md). Ubuntu 22.04 oder neuer, Debian 12 oder neuer.
#
#   curl -fsSL https://raw.githubusercontent.com/Wahlex-1/schlagkartei/stable/infra/install.sh | sudo bash
#
# Fragt nur nach Zugang (Cloudflare-Tunnel oder auf einem gemieteten Server direkt mit
# eigenem Zertifikat) und Adresse und erledigt den Rest: Docker, Programm, Passwörter,
# Start, BVL-Daten, Server-Helfer, automatische Updates, auf einem Mietserver zusätzlich
# Firewall, fail2ban und Anmeldung nur mit Schlüssel. Am Ende zeigt es einen
# Einrichtungslink (7 Tage gültig): Betriebsleitung, Betrieb, Sicherung und alles Weitere
# richtet man im Browser ein (ADR-092).
#
# Erneut aufrufen ist gefahrlos: Eine vorhandene infra/.env bleibt stehen, das Skript
# spielt dann nur den neuen Stand ein; fehlt noch die Betriebsleitung, zeigt es einen
# neuen Einrichtungslink.
#
# Ohne Rückfragen (z. B. cloud-init, infra/cloud-init.yml) über Umgebungsvariablen:
#   SK_ADRESSE  SK_BETRIEB  SK_MIETSERVER=ja|nein  SK_ZUGANG=direkt|tunnel|neben
#   (neben: auf einem Server, auf dem schon ein Webserver läuft, z. B. für einen Shop; der
#   vorhandene nginx/Apache reicht die Anfragen weiter, Firewall und SSH bleiben unverändert)
#   SK_TUNNEL_TOKEN (nur beim Tunnel)  SK_GEMARKUNGEN="Kapsweyer, 5356"  SK_SICHERUNG
#   SK_UPDATES=ja|nein (Vorgabe ja)  SK_PACHT=ja|nein (Pacht und Pflugtausch, Vorgabe nein)
#   SK_DUENGUNG=ja|nein (Düngung nach DüV, Vorgabe nein)
#   SK_EINRICHTUNGSCODE (selbst gewählt, mindestens 12 Zeichen): damit unter
#   https://<Adresse>/setup die Betriebsleitung anlegen, ohne sich am Server anzumelden
#   SK_NAME (+ SK_NAME_CODE von der Reservierung auf der Webseite): kostenlose Adresse
#   <name>.open-schlagkartei.de statt SK_ADRESSE, nur bei direktem Zugang (ADR-101)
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
# Kostenlose Adressen für Betriebe ohne eigene Domain (ADR-101)
ADRESSDIENST=${SK_ADRESSDIENST:-https://adressen.open-schlagkartei.de}
ADRESS_ZONE=${SK_ADRESS_ZONE:-open-schlagkartei.de}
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

# adresse_holen NAME [CODE]: holt NAME.$ADRESS_ZONE beim Adressdienst für die IPv4-Adresse
# dieses Servers (und, wenn vorhanden, IPv6). Setzt ADRESSE_TOKEN.
# Rückgabe 1 = vergeben oder nicht erlaubt, 2 = Dienst nicht erreichbar (ADRESSE_FEHLER).
adresse_holen() {
  local body antwort code
  body=$(printf '{"name":"%s"%s}' "$1" "${2:+,\"claim\":\"$2\"}")
  if ! antwort=$(curl -4 -sS --max-time 30 -w '\n%{http_code}' -X POST \
    -H 'Content-Type: application/json' --data "$body" "$ADRESSDIENST/v1/names" 2>&1); then
    ADRESSE_FEHLER="$ADRESSDIENST ist nicht erreichbar"
    return 2
  fi
  code=${antwort##*$'\n'}
  antwort=${antwort%$'\n'*}
  case $code in
    201) ADRESSE_TOKEN=$(printf '%s' "$antwort" | sed -n 's/.*"token":"\([^"]*\)".*/\1/p') ;;
    409) return 1 ;;
    *)
      ADRESSE_FEHLER="Der Adressdienst meldet $code: $antwort"
      return 2
      ;;
  esac
  [[ -n $ADRESSE_TOKEN ]] || fehler "Der Adressdienst hat keinen Schlüssel geschickt: $antwort"
  adresse_melden "$1" "$ADRESSE_TOKEN"
}

# adresse_melden NAME TOKEN: zeigt die Adresse auf die heutigen IP-Adressen dieses Servers
adresse_melden() {
  curl -4 -fsS --max-time 30 -o /dev/null -X PUT -H "Authorization: Bearer $2" \
    "$ADRESSDIENST/v1/names/$1" 2>/dev/null || true
  curl -6 -fsS --max-time 30 -o /dev/null -X PUT -H "Authorization: Bearer $2" \
    "$ADRESSDIENST/v1/names/$1" 2>/dev/null || true
}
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

# Läuft schon ein Webserver (z. B. für einen Shop)? Dann nicht an 80/443, Firewall und SSH
# rühren, sondern hinter ihm laufen (SK_ZUGANG=neben).
belegt() { ss -ltnH 2>/dev/null | awk '{ print $4 }' | grep -Eq "[:.]$1\$"; }
webserver=
if belegt 80 || belegt 443; then
  webserver=$(ss -ltnpH 2>/dev/null | grep -Eo '"(nginx|apache2|httpd|caddy|lighttpd|traefik|haproxy)"' |
    tr -d '"' | head -n 1 || true)
  webserver=${webserver:-ein Webserver}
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
  if [[ -n $webserver ]]; then
    [[ ${SK_ZUGANG-} == d* ]] && fehler "Port 80/443 belegt ($webserver). Mit SK_ZUGANG=neben hinter
       dem vorhandenen Webserver einrichten oder SK_ZUGANG=tunnel nehmen."
    echo
    info "Auf diesem Server läuft schon $webserver (Port 80/443 belegt), z. B. für einen Shop."
    info "Der bleibt unangetastet. Zugang zur Schlagkartei:"
    info "  neben   – $webserver reicht die Anfragen weiter (Abschnitt zum Einfügen kommt am Ende)"
    info "  tunnel  – über einen Cloudflare-Tunnel (Konto bei Cloudflare nötig)"
    frage SK_ZUGANG "neben oder tunnel?" neben
  elif ja "$SK_MIETSERVER" && [[ -n $oeffentlich ]]; then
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
    n*) SK_ZUGANG=neben ;;
    *) SK_ZUGANG=tunnel ;;
  esac

  # Kostenlose Adresse <name>.open-schlagkartei.de (ADR-101): braucht eine öffentliche IP
  kostenlos=false
  ADRESSE_NAME= ADRESSE_TOKEN=
  if [[ $SK_ZUGANG == direkt && -z ${SK_ADRESSE-} ]]; then
    if [[ -z ${SK_NAME-} && -n $TTY ]]; then
      echo
      info "Ohne eigene Domain gibt es eine kostenlose Adresse wie weingut-mueller.$ADRESS_ZONE."
      frage SK_KOSTENLOS "Kostenlose Adresse nehmen? (ja/nein)" ja
      ja "$SK_KOSTENLOS" || SK_NAME=
      while ja "$SK_KOSTENLOS"; do
        frage SK_NAME "Wunschname, z. B. weingut-mueller"
        SK_NAME=$(printf '%s' "$SK_NAME" | tr 'A-Z_ ' 'a-z--')
        if [[ ! $SK_NAME =~ ^[a-z0-9][a-z0-9-]{1,38}[a-z0-9]$ ]]; then
          info "Nur Kleinbuchstaben, Ziffern und Bindestriche, 3 bis 40 Zeichen, bitte nochmal."
        else
          rc=0
          adresse_holen "$SK_NAME" || rc=$?
          case $rc in
            0) break ;;
            1) info "$SK_NAME.$ADRESS_ZONE ist schon vergeben oder nicht erlaubt, bitte einen anderen." ;;
            *)
              info "$ADRESSE_FEHLER."
              info "Dann bitte eine eigene Adresse angeben (DNS-Eintrag nötig)."
              SK_NAME=
              break
              ;;
          esac
        fi
        SK_NAME=
      done
    elif [[ -n ${SK_NAME-} ]]; then
      [[ $SK_NAME =~ ^[a-z0-9][a-z0-9-]{1,38}[a-z0-9]$ ]] || fehler "SK_NAME ist kein gültiger Name: $SK_NAME"
      [[ ${SK_NAME_CODE-} =~ ^[A-Za-z0-9_-]*$ ]] || fehler "SK_NAME_CODE enthält ungültige Zeichen"
      rc=0
      adresse_holen "$SK_NAME" "${SK_NAME_CODE-}" || rc=$?
      case $rc in
        0) ;;
        1) fehler "$SK_NAME.$ADRESS_ZONE ist vergeben oder die Reservierung abgelaufen. Auf der Webseite einen neuen Namen reservieren." ;;
        *) fehler "$ADRESSE_FEHLER. Später erneut versuchen: sudo $DIR/infra/install.sh" ;;
      esac
    fi
    if [[ -n ${SK_NAME-} ]]; then
      kostenlos=true
      ADRESSE_NAME=$SK_NAME
      SK_ADRESSE=https://$SK_NAME.$ADRESS_ZONE
      ok "Adresse $SK_ADRESSE zeigt auf diesen Server"
    fi
  fi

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

  if [[ $SK_ZUGANG == direkt || $SK_ZUGANG == neben ]] && ! $kostenlos && [[ -n $oeffentlich ]]; then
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
fi

# --- System ---------------------------------------------------------------------------

schritt "System vorbereiten"
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq ca-certificates curl git openssl cron python3 unattended-upgrades >/dev/null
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

if [[ ${SK_ZUGANG-} == neben ]]; then
  schritt "Vorhandener Server"
  ok "Firewall, SSH und $webserver bleiben, wie sie sind"
elif ja "${SK_MIETSERVER:-nein}"; then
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
  # Name und Anschrift trägt die Betriebsleitung im Browser ein; das hier ist nur die Vorgabe.
  setze FARM_NAME "${SK_BETRIEB-}"
  if [[ $SK_ZUGANG == direkt ]]; then
    # caddy nimmt 80/443 an und holt das Zertifikat, der Tunnel läuft nicht (ADR-072)
    setze COMPOSE_PROFILES caddy
    setze TUNNEL_SCALE 0
    setze CADDY_DOMAIN "${SK_ADRESSE#https://}"
    if [[ -n $ADRESSE_TOKEN ]]; then
      setze ADRESSE_NAME "$ADRESSE_NAME"
      setze ADRESSE_TOKEN "$ADRESSE_TOKEN"
    fi
  elif [[ $SK_ZUGANG == neben ]]; then
    # Kein caddy, kein Tunnel: der vorhandene Webserver reicht an 127.0.0.1:API_PORT weiter
    setze TUNNEL_SCALE 0
    setze ZUGANG neben
  else
    setze TUNNEL_TOKEN "$SK_TUNNEL_TOKEN"
  fi
  # Die API lauscht nur auf 127.0.0.1; ist 8000 schon vergeben, den nächsten freien Port
  port=8000
  while belegt "$port" && ((port < 8100)); do port=$((port + 1)); done
  setze API_PORT "$port"
  umask 022
  ok "Einstellungen in infra/.env, Passwörter zufällig erzeugt"
fi
# Fertiges Image von GitHub statt 10 bis 20 Minuten Bauen (infra/deploy.sh)
[[ -n $(wert SCHLAGKARTEI_IMAGE) ]] || setze SCHLAGKARTEI_IMAGE "$IMAGE"
# Kostenlose Adresse: nach einem Umzug zeigt sie wieder auf diesen Server (ADR-101)
if [[ -n $(wert ADRESSE_TOKEN) ]]; then
  adresse_melden "$(wert ADRESSE_NAME)" "$(wert ADRESSE_TOKEN)"
fi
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

# --- Flurstücke ------------------------------------------------------------------------------

# Nur für cloud-init (SK_GEMARKUNGEN). Sonst lädt der Server Gemarkungen selbst, sobald
# ein Antrag hochgeladen oder ein Schlag angelegt wird (ADR-071).
SK_GEMARKUNGEN=${SK_GEMARKUNGEN-}
if [[ -n $SK_GEMARKUNGEN && $(sql "SELECT count(*) FROM cadastral_parcels") == 0 ]]; then
  schritt "Flurstücke (nur Rheinland-Pfalz)"
  if :; then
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
  fi
fi

# --- Zusatzmodule ---------------------------------------------------------------------------

# Nur über cloud-init; sonst schaltet die Betriebsleitung sie unter Mehr → Betrieb ein.
if [[ $(sql "SELECT count(*) FROM farm_settings WHERE key = 'modules'") == 0 ]]; then
  if ja "${SK_PACHT:-nein}"; then
    "${COMPOSE[@]}" exec -T api python -m app.cli set-module leases an >/dev/null && ok "Pacht und Pflugtausch eingeschaltet"
  fi
  if ja "${SK_DUENGUNG:-nein}"; then
    "${COMPOSE[@]}" exec -T api python -m app.cli set-module fertilising an >/dev/null && ok "Düngung eingeschaltet"
  fi
fi

# --- Sicherung -----------------------------------------------------------------------------

schritt "Sicherung"
# Das Ziel trägt die Betriebsleitung im Browser ein (Mehr → Betrieb → Server und
# Sicherung); per cloud-init geht es auch mit SK_SICHERUNG.
if [[ -z $(wert RESTIC_REPOSITORY) && -n ${SK_SICHERUNG-} ]]; then
  setze RESTIC_REPOSITORY "$SK_SICHERUNG"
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
  info "Noch keine Sicherung. Im Browser einrichten: Mehr → Betrieb → Server und Sicherung."
fi

schritt "Automatische Updates"
# AUTO_UPDATE in infra/.env merkt sich die Antwort, damit ein erneuter Lauf nicht fragt.
# Vorgabe an; im Browser abschaltbar (Mehr → Betrieb → Server und Sicherung).
if [[ -z $(wert AUTO_UPDATE) ]]; then
  if ja "${SK_UPDATES:-ja}"; then setze AUTO_UPDATE ja; else setze AUTO_UPDATE nein; fi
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
  info "aus. Einschalten im Browser: Mehr → Betrieb → Server und Sicherung."
fi

# --- Abschluss -----------------------------------------------------------------------------

adresse=$(wert PUBLIC_BASE_URL)
if [[ $(wert ZUGANG) == neben ]] && $erstinstallation; then
  host=${adresse#https://}
  port=$(wert API_PORT)
  schritt "Vorhandenen Webserver einrichten"
  info "Den Abschnitt für Ihren Webserver einfügen, neu laden und das Zertifikat holen."
  info "Die Vorlagen liegen auch in $DIR/infra/webserver/."
  install -d -m 755 "$DIR/infra/webserver"
  cat >"$DIR/infra/webserver/nginx.conf" <<EOF
# Open-Schlagkartei hinter nginx (infra/install.sh, SK_ZUGANG=neben)
# Nach /etc/nginx/sites-available/schlagkartei kopieren, verlinken nach sites-enabled,
# dann: nginx -t && systemctl reload nginx && certbot --nginx -d $host
server {
    listen 80;
    listen [::]:80;
    server_name $host;
    # Fotos, Anträge und Verträge bis 50 MB
    client_max_body_size 64m;
    location / {
        proxy_pass http://127.0.0.1:$port;
        proxy_set_header Host \$host;
        # Absenderadresse für die Anmelde-Bremse; immer überschreiben, nie durchreichen
        proxy_set_header CF-Connecting-IP \$remote_addr;
        proxy_set_header X-Forwarded-Proto \$scheme;
        proxy_read_timeout 300s;
    }
}
EOF
  cat >"$DIR/infra/webserver/apache.conf" <<EOF
# Open-Schlagkartei hinter Apache (infra/install.sh, SK_ZUGANG=neben)
# Nach /etc/apache2/sites-available/schlagkartei.conf kopieren, dann:
# a2enmod proxy proxy_http headers && a2ensite schlagkartei && apachectl configtest &&
# systemctl reload apache2 && certbot --apache -d $host
<VirtualHost *:80>
    ServerName $host
    ProxyPreserveHost On
    ProxyPass / http://127.0.0.1:$port/
    ProxyPassReverse / http://127.0.0.1:$port/
    # Absenderadresse für die Anmelde-Bremse; immer überschreiben, nie durchreichen
    RequestHeader set CF-Connecting-IP "expr=%{REMOTE_ADDR}"
    RequestHeader set X-Forwarded-Proto "expr=%{REQUEST_SCHEME}"
    # Fotos, Anträge und Verträge bis 50 MB
    LimitRequestBody 67108864
</VirtualHost>
EOF
  case $webserver in
    apache2 | httpd) vorlage=apache.conf ;;
    nginx) vorlage=nginx.conf ;;
    *) vorlage= ;;
  esac
  if [[ -n $vorlage ]]; then
    echo
    sed 's/^/     /' "$DIR/infra/webserver/$vorlage"
    echo
  else
    info "Ihr Webserver soll https://$host an http://127.0.0.1:$port weiterreichen und dabei"
    info "den Kopf CF-Connecting-IP auf die Adresse des Aufrufers setzen (Uploads bis 64 MB)."
  fi
  info "Verwaltet ein Panel (Plesk, ISPConfig …) den Webserver, dort eine Weiterleitung"
  info "(Reverse Proxy) mit diesen Werten anlegen statt die Datei zu kopieren."
  if [[ -n $TTY ]]; then
    read -r -p "   Weiter mit Enter, wenn der Webserver eingerichtet ist. " _ <"$TTY"
  fi
fi

schritt "Von außen erreichbar?"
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
elif [[ $(wert ZUGANG) == neben ]]; then
  info "$adresse antwortet noch nicht. Prüfen: DNS-Eintrag, Abschnitt im Webserver"
  info "($DIR/infra/webserver/), Zertifikat. Die Schlagkartei selbst läuft:"
  info "curl http://127.0.0.1:$(wert API_PORT)/api/v1/health"
elif [[ $(wert COMPOSE_PROFILES) == *caddy* ]]; then
  info "$adresse antwortet noch nicht. Prüfen, ob der DNS-Eintrag auf diesen Server zeigt;"
  info "das Zertifikat kommt von selbst, sobald er gilt. Protokoll:"
  info "sudo ${COMPOSE[*]} logs caddy"
else
  info "$adresse antwortet noch nicht. Im Cloudflare-Dashboard prüfen, ob der Tunnel"
  info "als verbunden (Healthy) gilt und die Route mit Service URL http://api:8000 eingetragen ist."
fi

# Sicherungspasswort für die Web-Oberfläche bereitlegen, bis es als notiert bestätigt ist
if $erstinstallation; then
  python3 -I "$DIR/infra/helfer.py" --notfall || true
fi

link=
if [[ $(sql "SELECT count(*) FROM users WHERE role = 'admin'") == 0 ]]; then
  # Die Vorlage aus cloud-init.yml wäre für jeden erratbar.
  [[ ${SK_EINRICHTUNGSCODE-} == bitte-hier-etwas-eigenes ]] && SK_EINRICHTUNGSCODE=
  if [[ -n ${SK_EINRICHTUNGSCODE-} ]]; then
    printf '%s\n' "$SK_EINRICHTUNGSCODE" |
      "${COMPOSE[@]}" exec -T api python -m app.cli setup-code --stdin >/dev/null &&
      link="$adresse/setup (mit Ihrem Einrichtungscode)"
  else
    link=$("${COMPOSE[@]}" exec -T api python -m app.cli setup-code) || link=
  fi
fi

schritt "Fertig"
if [[ -n $link ]]; then
  info "Jetzt im Browser öffnen und die Betriebsleitung anlegen (7 Tage gültig):"
  echo
  info "  ${bold}$link${off}"
  echo
  info "Danach führt die Schlagkartei durch die Einrichtung: Betrieb, Schläge, Sicherung."
  info "Abgelaufen? Neuer Link: sudo $DIR/infra/install.sh"
else
  info "Im Browser öffnen: $adresse"
fi
if $erstinstallation; then
  echo
  info "${bold}Bitte jetzt ausdrucken oder abschreiben und im Büro aufbewahren:${off}"
  info "Ohne dieses Passwort lässt sich keine Sicherung wiederherstellen. Im Browser steht es"
  info "auch, mit Notfallblatt zum Drucken, bis Sie dort bestätigen, dass es notiert ist."
  echo
  info "  Sicherungspasswort (RESTIC_PASSWORD): ${bold}$(wert RESTIC_PASSWORD)${off}"
  echo
  info "Alle Einstellungen stehen in $ENV_FILE."
fi
info "Updates einspielen: sudo $DIR/infra/install.sh   (oder $DIR/infra/deploy.sh)"
exit
}
