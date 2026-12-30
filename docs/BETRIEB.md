# Betrieb auf dem eigenen Server

Ersteinrichtung für einen neuen Betrieb: [`INSTALLATION.md`](INSTALLATION.md). Hier: Anleitung für den Produktionsbetrieb auf einem Ubuntu-Server mit Docker Compose (ADR-037). Von außen ist der Server nur über den Cloudflare Tunnel erreichbar (ADR-015). Für die Entwicklung bleibt `infra/docker-compose.yml`.

| Datei | Zweck |
|---|---|
| `infra/docker-compose.prod.yml` | Dienste `db`, `api` (mit Web-Oberfläche), `tunnel`, `backup` |
| `infra/Dockerfile.prod` | Image der API mit eingebautem Flutter-Web-Build |
| `infra/install.sh` | neuen Server einrichten; erneut aufgerufen: Update und fehlende Sicherung nachholen |
| `infra/release.sh` | auf dem Entwicklungsrechner: geprüften Stand von `main` für alle Betriebe freigeben (`stable`, ADR-075) |
| `infra/update.sh` | automatisches Update per cron: nur bei neuem Stand, vorher Sicherung |
| `infra/deploy.sh` | neuen Stand holen, Image laden (mit `SCHLAGKARTEI_IMAGE`) oder bauen, starten, aufräumen |
| `infra/backup.sh` | nächtliche Sicherung mit restic |
| `infra/.env` | alle Einstellungen und Passwörter, Vorlage `.env.example` |

## 1. Server vorbereiten

- Ubuntu Server LTS mit automatischen Sicherheitsupdates (`unattended-upgrades`).
- Docker Engine und das Compose-Plugin aus dem offiziellen Docker-Repository (nicht das Snap-Paket), dazu `git`.
- Der Benutzer, der deployt, ist in der Gruppe `docker`.
- Keine Portfreigaben im Router. Die Datenbank ist nur im internen Docker-Netz erreichbar, die API nur unter `127.0.0.1`.

## 2. Einrichten

```bash
sudo mkdir -p /opt/schlagkartei && sudo chown "$USER" /opt/schlagkartei
git clone <Adresse des Repositorys> /opt/schlagkartei
cd /opt/schlagkartei
cp .env.example infra/.env
chmod 600 infra/.env
nano infra/.env
```

In `infra/.env` mindestens setzen: `POSTGRES_PASSWORD`, `JWT_SECRET` (je `openssl rand -hex 32`), `PUBLIC_BASE_URL` (z. B. `https://schlagkartei.example.de`), `FARM_NAME`, `TUNNEL_TOKEN` sowie `RESTIC_REPOSITORY` und `RESTIC_PASSWORD` mit den Zugangsdaten des Sicherungsziels.

**Wichtig:** `RESTIC_PASSWORD` und eine Kopie von `infra/.env` zusätzlich außerhalb des Servers aufbewahren. Ohne den restic-Schlüssel lässt sich keine Sicherung wiederherstellen.

## 3. Umzug vom bisherigen Rechner

Der Tunnel nutzt auf beiden Rechnern denselben Token. Laufen beide gleichzeitig, verteilt Cloudflare die Anfragen auf beide, also auf zwei verschiedene Datenbanken. Deshalb in dieser Reihenfolge:

```bash
# Auf dem alten Rechner: Tunnel und API anhalten, dann die Datenbank sichern
docker compose -f infra/docker-compose.yml stop tunnel api
docker compose -f infra/docker-compose.yml exec -T db \
  sh -c 'pg_dump --format=custom -U "$POSTGRES_USER" -d "$POSTGRES_DB"' > umzug.dump
# umzug.dump auf den Server kopieren (scp)

# Auf dem Server: nur die Datenbank starten und den Dump einspielen
docker compose -f infra/docker-compose.prod.yml up -d db
docker compose -f infra/docker-compose.prod.yml exec -T db \
  sh -c 'pg_restore --clean --if-exists --no-owner -U "$POSTGRES_USER" -d "$POSTGRES_DB"' < umzug.dump
infra/deploy.sh
```

Danach den alten Rechner nicht mehr mit dem Profil `tunnel` starten. Die Geräte bleiben angemeldet, weil die Adresse gleich bleibt.

Bei einer Neuinstallation ohne Altdaten genügt `infra/deploy.sh`.

## 4. Ersten Admin anlegen

Nur bei einer leeren Datenbank nötig. Das Passwort wird abgefragt und nicht angezeigt:

```bash
docker compose -f infra/docker-compose.prod.yml exec api \
  python -m app.cli create-admin --username chefin --display-name "Erika Muster"
```

## 5. Tunnel

Im Cloudflare-Dashboard (Zero Trust → Networks → Tunnels) zeigt die Route „Published application“ (früher „Public Hostname“, z. B. `schlagkartei.example.de`) mit Service URL `http://api:8000` auf die API. Der Dienst `tunnel` startet erst, wenn die API gesund ist.

## 6. Updates einspielen

```bash
/opt/schlagkartei/infra/deploy.sh
```

Das Skript holt den neuen Stand (`git pull --ff-only`), baut die Images (inklusive Web-Oberfläche), startet alles neu und wartet auf die API. Danach räumt es alte Images auf. Die Migrationen laufen beim Start der API automatisch. Der erste Bau dauert wegen Flutter etwa 10–20 Minuten, danach geht es schneller.

Prüfen:

```bash
docker compose -f infra/docker-compose.prod.yml ps
curl -s https://schlagkartei.example.de/api/v1/health
```

Für einen externen Uptime-Dienst eignet sich `https://schlagkartei.example.de/api/v1/health`.

**Automatische Updates:** `infra/update.sh` prüft per `git fetch`, ob es auf dem Zweig des Checkouts einen neuen Stand gibt (neue Server: `stable`, ADR-075; der eigene Heimserver: `main`). Wenn ja, ruft es zuerst `infra/backup.sh` auf (sofern `RESTIC_REPOSITORY` gesetzt ist) und bricht ab, wenn die Sicherung scheitert; sonst folgt `infra/deploy.sh`. `infra/install.sh` richtet dafür `/etc/cron.d/schlagkartei-update` ein (sonntags 4:00), wenn `AUTO_UPDATE=ja` in `infra/.env` steht. Ohne install.sh, z. B. in der crontab des Benutzers, der den Checkout besitzt:

```
0 4 * * 0  /opt/schlagkartei/infra/update.sh >> $HOME/schlagkartei-update.log 2>&1
```

### Module ein- und ausschalten

Die Module (ADR-089, ADR-091, ADR-093) schaltet die Betriebsleitung unter Einstellungen → Module um, auf dem Server geht es auch so:

```bash
docker compose -f infra/docker-compose.prod.yml exec api python -m app.cli set-module leases an        # oder aus
```

Namen: `spray` (Pflanzenschutz), `stock` (Lager), `machines`, `alerts` (Meldungen), `gps`, `fertilising`, `leases`, `costs`, `research` (Betriebsvergleich), `weingut` (Abgleich mit der Weingut.db). Den Abgleich sieht nur, wer ihn eingeschaltet hat; ist er aus, lehnt der Server Uploads vom iMac ab.

Die roten und gelben Gebiete holt der Server auf Knopfdruck (Düngung → Rote und gelbe Gebiete → Abgleichen) beim Geodienst des Landes Rheinland-Pfalz; dafür braucht er Internet.

### Server-Helfer (ADR-092)

Sicherungsziel, Probesicherung, automatische Updates und das Sicherungspasswort stellt die Betriebsleitung im Browser ein (Einstellungen → Server und Sicherung). Ausgeführt wird das auf dem Server von `infra/helfer.py`. Die API legt Aufträge in `infra/state/auftraege` ab, das ist der einzige Ordner, den sie beschreiben darf. Eine systemd-Path-Unit startet den Helfer sofort, ein Timer zusätzlich alle 5 Minuten. Das Ergebnis steht in `infra/state/helfer.json`. Eingerichtet wird das von `install.sh` bzw. `deploy.sh`, wenn sie als root laufen (`infra/helfer-einrichten.sh`).

```bash
systemctl status schlagkartei-helfer.path schlagkartei-helfer.timer
journalctl -u schlagkartei-helfer.service --since today
```

Zeigt die Web-Oberfläche „Der Server-Helfer fehlt noch“, einmal `sudo /opt/schlagkartei/infra/deploy.sh` ausführen.

## 7. Sicherung

`infra/backup.sh` erstellt einen `pg_dump` der Datenbank und sichert ihn zusammen mit dem Fotoverzeichnis und den hochgeladenen Verträgen (Volume `documents`, ADR-089) verschlüsselt mit restic an `RESTIC_REPOSITORY`. Beim ersten Lauf wird das Repository angelegt. Danach werden alte Stände nach `BACKUP_KEEP_*` ausgedünnt, und 5 % der Daten werden stichprobenartig geprüft.

Nächtlich per cron (`crontab -e`):

```
30 2 * * * /opt/schlagkartei/infra/backup.sh >> /var/log/schlagkartei-backup.log 2>&1
```

Die Log-Datei vorher anlegen und dem Benutzer geben: `sudo touch /var/log/schlagkartei-backup.log && sudo chown "$USER" /var/log/schlagkartei-backup.log`.

**Wenn ein Lauf abbricht** (ADR-078), etwa weil sich der Internetanschluss nachts neu einwählt, versucht das Skript es nach 10 und nach 25 Minuten erneut. Verwaiste Sperren eines abgebrochenen Laufs entfernt restic vorher selbst. Scheitern alle drei Versuche, zeigt die Web-Oberfläche der Betriebsleitung auf der Übersicht „Datensicherung schlägt fehl seit …“. Dasselbe gilt, wenn seit 36 Stunden keine Sicherung geklappt hat, z. B. weil der cron-Eintrag fehlt. Das Ergebnis jedes Laufs steht in `infra/state/backup.json`. Gründe stehen im Log.

Stände ansehen:

```bash
docker compose -f infra/docker-compose.prod.yml --profile backup run --rm --entrypoint restic backup snapshots
```

## 8. Wiederherstellen (mindestens einmal pro Quartal testen)

```bash
cd /opt/schlagkartei
mkdir -p restore
docker compose -f infra/docker-compose.prod.yml --profile backup run --rm --entrypoint restic \
  -v "$PWD/restore:/restore" backup restore latest --target /restore

docker compose -f infra/docker-compose.prod.yml stop tunnel api
docker compose -f infra/docker-compose.prod.yml exec -T db \
  sh -c 'pg_restore --clean --if-exists --no-owner -U "$POSTGRES_USER" -d "$POSTGRES_DB"' \
  < restore/backup/db/schlagkartei.dump
docker compose -f infra/docker-compose.prod.yml cp restore/backup/photos/. api:/srv/photos/
docker compose -f infra/docker-compose.prod.yml up -d
```

Für einen reinen Test lässt sich der Dump auch in eine zweite, leere Datenbank einspielen, ohne den laufenden Betrieb zu stören.

## 9. App-Builds

Die gemeinsame App für alle Betriebe (TestFlight, APK zum Weitergeben) wird **ohne** `SERVER_URL` gebaut. Sie nimmt Codes jedes Servers an und fragt beim Anmelden mit der Server-Adresse nach (ADR-056):

```bash
cd app
flutter build apk --release
flutter build ipa --release --build-number=<n> --export-options-plist=ios/ExportOptions.plist
```

Der iOS-Build wird damit gleich zu App Store Connect hochgeladen und erscheint nach der Verarbeitung bei Apple in TestFlight. Voraussetzungen:
- In Xcode ist das Team des bezahlten Apple Developer Program angemeldet.
- In App Store Connect gibt es die App mit der Bundle-ID `de.wahlgbr.schlagkartei`.
- Jeder Upload braucht eine höhere Build-Nummer `<n>`.

Am Ende meldet Flutter `PathNotFoundException … build/ios/ipa`. Das ist harmlos: Der Upload ist dann schon durch, es wird nur keine lokale IPA-Datei abgelegt.

Ein Build nur für den eigenen Betrieb bekommt die Server-Adresse und nimmt dann nur Anmelde-Codes dieses Servers an:

```bash
flutter build apk --release --dart-define=SERVER_URL=https://schlagkartei.example.de
```

 Die Web-Oberfläche spricht immer mit dem Server, von dem sie geladen wurde, und braucht die Angabe nicht.

## 10. Demo-Server (optional, ADR-062)

Ein getrennter Musterbetrieb zum Vorführen und für Apples Prüfung der App, ohne echte Daten.

1. In `infra/.env` setzen:
   - `COMPOSE_PROFILES=demo`, beziehungsweise `research,demo` zusammen mit dem Forschungs-Eingang
   - `DEMO_POSTGRES_PASSWORD` und `DEMO_JWT_SECRET`, je mit `openssl rand -hex 32` erzeugt
   - `DEMO_PUBLIC_BASE_URL`, zum Beispiel `https://demo.schlagkartei.example.de`
2. `infra/deploy.sh`
3. Im Cloudflare-Dashboard beim Tunnel eine Route „Published application“ anlegen: `demo.…`, Service URL `http://demo-api:8000`.
4. Musterbetrieb anlegen. Das Passwort ist das Web-Passwort des Benutzers `demo`:
   ```bash
   docker compose -f infra/docker-compose.prod.yml exec demo-api python -m app.cli demo-seed
   ```
5. Anmelde-Links für Handys, 30 Tage gültig und je einmal nutzbar:
   ```bash
   docker compose -f infra/docker-compose.prod.yml exec demo-api python -m app.cli demo-codes --count 3 --days 30
   ```
   In der App unter **Link einfügen** einfügen oder als QR-Code zeigen.

Im Demo-Modus sind Benutzer, Passwörter, Geräte, KI-Assistent und Datei-Importe gesperrt (ADR-130). Alles andere können Besucher ändern. Wer den Zugang an Fremde gibt, sollte die Datenbank regelmäßig zurücksetzen und Arbeitsspeicher und Rechenleistung der Demo-Container begrenzen.

Neu anfangen: `docker compose -f infra/docker-compose.prod.yml rm -sf demo-api demo-db && docker volume rm schlagkartei-prod_demo-db-data schlagkartei-prod_demo-photos`, danach ab Schritt 2.


## 11. Store-Screenshots (ADR-063)

Im Simulator gegen den Demo-Server, je Gerät ein frischer Anmelde-Link (`demo-codes --days 1`):

```bash
cd app && tool/store_screenshots.sh <simulator-udid> '<anmelde-link>' <ordner>
```

iPhone 6,9″ (z. B. iPhone 17 Pro Max) ist Pflicht, iPad 13″ nur, solange die App auch fürs iPad gebaut wird.

## 12. Mietserver: Webseite, Forschungs-Eingang, Demo (ADR-066)

Webseite, Forschungs-Eingang und Demo-Server des Projekts laufen auf einem eigenen gemieteten Server. Dessen Einrichtung und Betrieb stehen nicht in diesem Repository (ADR-069). Für den eigenen Betrieb wird er nicht gebraucht.
