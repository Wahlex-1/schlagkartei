# Schlagkartei für den eigenen Betrieb einrichten

Diese Anleitung richtet sich an Weinbau- und Ackerbaubetriebe, die die Schlagkartei auf einem eigenen Server betreiben wollen, entweder auf einem Rechner im Betrieb oder auf einem gemieteten Server. Jeder Betrieb hat seinen eigenen Server und seine eigene Datenbank. Kein anderer Betrieb und auch nicht die Entwickler sehen Ihre Daten.

Der laufende Betrieb (Updates, Sicherung, Wiederherstellung) ist in [`BETRIEB.md`](BETRIEB.md) ausführlicher beschrieben.

---

## Wichtiger Hinweis zu Haftung und Verantwortung

**Bitte vor der Einrichtung lesen.**

Die Schlagkartei ist freie Software unter der GNU Affero General Public License, Version 3 (siehe [`LICENSE`](../LICENSE)). Sie wird **ohne jede Gewährleistung** bereitgestellt, soweit das gesetzlich zulässig ist (Abschnitte 15 und 16 der Lizenz). Die Entwickler haften nicht für Schäden, die aus ihrer Nutzung entstehen, insbesondere nicht für Datenverlust, Bußgelder, Ernteausfälle oder Schäden an Kulturen, Umwelt und Gesundheit.

**Pflanzenschutz.** Die App zeigt Zulassungsdaten aus der Datenbank des BVL an und rechnet Aufwand- und Tankmengen. Diese Daten können veraltet, unvollständig oder falsch übernommen sein, und die Berechnungen können Fehler enthalten. **Maßgeblich sind allein die Gebrauchsanleitung des Mittels, die aktuelle Zulassung beim BVL und die geltenden Auflagen.** Die App ersetzt weder die Sachkunde noch die eigene Prüfung vor jeder Anwendung. Für die Einhaltung des Pflanzenschutzrechts, der Abstandsauflagen und der Aufzeichnungspflichten ist allein der anwendende Betrieb verantwortlich.

**Weitere Pflichten.** Das gilt ebenso für Düngung, Agrarförderung und Flächenangaben. Flächen aus Kataster und Kartenumrissen sind Näherungen. Für Anträge zählen die amtlichen Angaben.

**Ihre Daten.** Sie betreiben den Server selbst und sind für Ihre Daten verantwortlich, auch für deren Sicherung. Richten Sie die Sicherung aus Schritt 8 ein und testen Sie die Wiederherstellung regelmäßig.

**Datenschutz.** Die App erfasst Arbeitszeiten und während einer gestarteten Arbeit GPS-Spuren von Mitarbeitern und Saisonkräften. Der Betrieb ist dafür Verantwortlicher im Sinne der DSGVO. Informieren Sie alle Nutzer vor der ersten Anmeldung, wofür die Daten verwendet und wann sie gelöscht werden: GPS-Rohpunkte nach `TRACK_RETENTION_DAYS`, Standard 90 Tage. Gibt es einen Betriebsrat, ist er zu beteiligen.

Wenn Sie mit diesen Bedingungen nicht einverstanden sind, nutzen Sie die Software bitte nicht.

---

## Was Sie wissen sollten

| Thema | Stand |
|---|---|
| Region | Luftbild (DOP20) und Flurstücke gibt es derzeit nur für **Rheinland-Pfalz**. Die Grundkarte (basemap.de) deckt ganz Deutschland ab. In anderen Ländern lassen sich Schläge nur von Hand zeichnen und mit eingetragener Fläche anlegen. |
| Sprachen | Deutsch, Englisch, Polnisch, Rumänisch |
| Geräte | Android, iPhone/iPad, dazu die Web-Oberfläche im Browser für die Betriebsleitung |
| Offline | Die Handy-Apps arbeiten ohne Netz und gleichen ab, sobald wieder Netz da ist. Die Web-Oberfläche braucht Netz. |
| Weingut-Abgleich | Ein betriebseigenes Programm (nicht in diesem Repository) gleicht eine eigene Access/SQLite-Datei (`Weingut.db`) eines bestimmten Aufbaus mit der App ab. Für andere Betriebe ist es **nicht nötig** und funktioniert ohne genau diese Datei nicht. |

---

## 1. Server: zu Hause oder gemietet

Die Schlagkartei braucht einen Rechner, der rund um die Uhr läuft. Dafür gibt es zwei Wege. Ab Schritt 2 ist die Anleitung für beide gleich.

| | A. Eigener Rechner im Betrieb | B. Gemieteter Server |
|---|---|---|
| Kosten | einmalig ab etwa 150 € (gebrauchter Mini-PC), dazu Strom, etwa 3 bis 5 € im Monat | etwa 5 bis 15 € im Monat, keine Anschaffung |
| Daten | bleiben im Haus | liegen im Rechenzentrum des Anbieters, Vertrag zur Auftragsverarbeitung (AVV) nötig |
| Erreichbarkeit | hängt an Strom und Internet zu Hause; langsamer Upload bremst Fotos | läuft immer, schnelle Leitung |
| Hardware | Sie kümmern sich selbst um Defekte | macht der Anbieter |
| Geeignet, wenn | ein stabiler Internetanschluss im Betrieb vorhanden ist | der Anschluss schwach ist oder niemand einen Rechner betreuen will |

Die Handy-Apps arbeiten in beiden Fällen offline weiter, wenn der Server kurz nicht erreichbar ist.

### A. Eigener Rechner im Betrieb

- Ein kleiner, ständig laufender Rechner, z. B. ein Mini-PC, mit mindestens 4 GB RAM (besser 8 GB) und 64 GB SSD. Für das Bauen beim ersten Start sollten 20 GB frei sein.
- **Ubuntu Server LTS** installieren, mit automatischen Sicherheitsupdates (`sudo apt install unattended-upgrades`).
- Ein Internetanschluss. Im Router werden **keine** Ports freigegeben, der Zugang läuft über den Tunnel aus Schritt 3.

### B. Gemieteter Server

Gemietet wird ein **virtueller Server (VPS)** mit Root-Zugang, kein Webhosting. Bei der Bestellung auf Folgendes achten:

- mindestens **4 GB RAM** und 2 vCPU (der erste Start baut die Programme auf dem Server), 40 GB SSD oder mehr
- Rechenzentrum in **Deutschland** oder der EU
- Betriebssystem **Ubuntu LTS** (24.04 oder neuer)
- eine öffentliche IPv4-Adresse
- ein **Vertrag zur Auftragsverarbeitung (AVV)**, meist im Kundenkonto abzuschließen. Er ist Pflicht, weil auf dem Server Arbeitszeiten und GPS-Spuren Ihrer Mitarbeiter liegen.
- monatlich kündbar, damit Sie wechseln können

Anbieter mit Rechenzentren in Deutschland, die solche Server anbieten, sind zum Beispiel **hostworld**, **netcup**, **Hetzner**, **IONOS**, **Strato** und **Contabo**. Das ist keine Empfehlung, und die Entwickler bekommen von keinem Anbieter etwas. Preise und Pakete ändern sich, bitte selbst vergleichen.

Nach der Bestellung erhalten Sie die IP-Adresse und einen Zugang als `root`. Den Server dann zuerst absichern. Melden Sie sich dazu von Ihrem eigenen Rechner aus an (`ssh root@IP-Adresse`):

```bash
# eigener Benutzer statt root
adduser schlagkartei
usermod -aG sudo schlagkartei
# Ihren SSH-Schlüssel übernehmen (vorher auf Ihrem Rechner mit ssh-keygen erzeugt
# und bei der Bestellung hinterlegt oder per ssh-copy-id kopiert)
rsync --archive --chown=schlagkartei:schlagkartei ~/.ssh /home/schlagkartei

# Firewall: von außen nur SSH, die Schlagkartei läuft über den Tunnel
apt update && apt install -y ufw fail2ban unattended-upgrades
ufw allow OpenSSH
ufw enable

# Anmeldung nur noch mit Schlüssel
printf 'PasswordAuthentication no\nPermitRootLogin no\n' > /etc/ssh/sshd_config.d/00-nur-schluessel.conf
systemctl reload ssh
```

Vor dem Abmelden in einem zweiten Fenster prüfen, dass `ssh schlagkartei@IP-Adresse` funktioniert. Alle weiteren Schritte als dieser Benutzer. Wie zu Hause werden **keine** weiteren Ports geöffnet: Auch auf dem gemieteten Server läuft der Zugang über den Cloudflare-Tunnel aus Schritt 3.

Die Sicherung aus Schritt 8 muss an einem **anderen Ort** liegen als der Server, z. B. auf Speicherplatz eines zweiten Anbieters oder einer NAS im Betrieb. Eine Sicherung auf demselben Server hilft nicht, wenn er ausfällt.

## 2. Docker und Git installieren

Docker Engine mit Compose-Plugin aus dem offiziellen Docker-Repository installieren, nicht das Snap-Paket. Anleitung: <https://docs.docker.com/engine/install/ubuntu/>

```bash
sudo apt install git
sudo usermod -aG docker "$USER"   # danach einmal ab- und wieder anmelden
docker compose version            # prüfen
```

## 3. Adresse und Tunnel

Die Geräte erreichen Ihren Server über eine eigene Internetadresse, z. B. `schlagkartei.ihr-weingut.de`.

1. Eine Domain registrieren oder eine vorhandene nutzen, und ihr DNS bei **Cloudflare** verwalten. Das kostenlose Konto genügt.
2. Im Cloudflare-Dashboard unter **Zero Trust → Networks → Tunnels** einen Tunnel anlegen (Typ „Cloudflared“). Den angezeigten **Token** notieren, er beginnt mit `eyJ`.
3. Beim Tunnel einen **Public Hostname** anlegen: Ihre Adresse, Dienst `HTTP`, URL `api:8000`.

## 4. Programm holen und einstellen

```bash
sudo mkdir -p /opt/schlagkartei && sudo chown "$USER" /opt/schlagkartei
git clone https://github.com/Wahlex-1/schlagkartei.git /opt/schlagkartei
cd /opt/schlagkartei
cp .env.example infra/.env
chmod 600 infra/.env
nano infra/.env
```

In `infra/.env` mindestens setzen:

| Wert | Inhalt |
|---|---|
| `POSTGRES_PASSWORD`, `JWT_SECRET` | je ein langes Zufallspasswort, erzeugt mit `openssl rand -hex 32` |
| `PUBLIC_BASE_URL` | Ihre Adresse aus Schritt 3, z. B. `https://schlagkartei.ihr-weingut.de` |
| `FARM_NAME` | Name des Betriebs, wie er auf Exporten erscheinen soll |
| `TUNNEL_TOKEN` | der Token aus Schritt 3 |
| `RESTIC_REPOSITORY`, `RESTIC_PASSWORD` | Ziel und Schlüssel der Sicherung, siehe Schritt 8 |

**Eine Kopie von `infra/.env` außerhalb des Servers aufbewahren**, z. B. ausgedruckt im Büro. Ohne `RESTIC_PASSWORD` lässt sich keine Sicherung wiederherstellen.

## 5. Starten

```bash
infra/deploy.sh
```

Der erste Lauf baut die Programme und die Web-Oberfläche und dauert 10 bis 20 Minuten. Danach prüfen:

```bash
curl -s https://schlagkartei.ihr-weingut.de/api/v1/health
```

Die Zulassungsdaten des BVL lädt der Server jede Nacht von selbst. Beim ersten Mal sofort:

```bash
docker compose -f infra/docker-compose.prod.yml exec api python -m app.cli sync-bvl --force
```

## 6. Flurstücke einspielen (nur Rheinland-Pfalz)

Damit sich Schläge über Gemarkung und Flurstücksnummer anlegen lassen, braucht der Server die Flurstücke Ihrer Gegend.

1. Den INSPIRE-Datensatz **Flurstücke** des LVermGeo Rheinland-Pfalz herunterladen: die Datei `dlkm_cp.gml`, etwa 12 GB, Lizenz dl-de/by-2.0. Zum Datensatz siehe das Produktblatt <https://lvermgeo.rlp.de/fileadmin/lvermgeo/pdf/produktblaetter/INSPIRE.pdf>.
2. Die eigenen Kreise herausziehen. Das geht auf jedem Rechner mit Python 3, auch auf dem Server, und dauert etwa eine halbe Stunde. Die Kreisschlüssel stehen z. B. im Gemeindeverzeichnis des Statistischen Landesamts. Beispiele: 07337 Südliche Weinstraße, 07313 Landau, 07334 Germersheim, 07332 Bad Dürkheim, 07338 Rhein-Pfalz-Kreis, 07331 Alzey-Worms, 07339 Mainz-Bingen, 07231 Bernkastel-Wittlich.

   ```bash
   python3 tools/flurstuecke_extrahieren.py --gml ~/kataster/dlkm_cp.gml \
     --ars 07337 07313 --out ~/kataster/flurstuecke
   ```

3. In den Server einspielen. Das lässt sich jederzeit mit einem neueren Stand wiederholen:

   ```bash
   docker compose -f infra/docker-compose.prod.yml run --rm --no-deps \
     -v ~/kataster/flurstuecke:/import:ro api python -m app.cli import-cadastre --source /import
   ```

## 7. Erste Betriebsleitung anlegen

```bash
docker compose -f infra/docker-compose.prod.yml exec api \
  python -m app.cli create-admin --username chefin --display-name "Erika Muster"
```

Das Passwort wird abgefragt. Danach im Browser Ihre Adresse öffnen und anmelden. Als Erstes fragt die Schlagkartei, wofür Sie sie nutzen: **Weinbau**, **Ackerbau** oder **beides**. Danach zeigt sie nur, was Sie brauchen. Auf derselben Seite tragen Sie Name, Anschrift und Betriebsnummer ein. Beides lässt sich später unter **Mehr → Betrieb** ändern.

### Schläge aus dem Antrag übernehmen

Statt jeden Schlag von Hand anzulegen:

1. Die PDFs bereitlegen (bei reinem Ackerbau genügt der FNN):
   - den **Flächen- und Nutzungsnachweis (FNN)** des letzten Agrarantrags,
   - das **Rebflächenverzeichnis** aus der Weinbaukartei (WIP).
2. In der Web-Oberfläche unter **Schläge** oben auf das Symbol **Schläge aus Antrag übernehmen** tippen und beide PDFs auswählen. Eins davon genügt auch.
3. **Auslesen** tippen und die Vorschläge prüfen. Einzelne Schläge lassen sich abwählen. Weinberge mit gleicher Sorte, Unterlage und gleichem Pflanzjahr auf benachbarten Flurstücken sind schon zu einem Schlag zusammengefasst.
4. **Schläge anlegen** tippen.

Danach die mit „Umriss prüfen“ markierten Schläge auf der Karte nachzeichnen. Bei diesen gehört nur ein Teil des Flurstücks zum Schlag. Nach einer Neupflanzung lässt sich der neue Antrag genauso hochladen: Es werden nur die Flurstücke vorgeschlagen, die noch zu keinem Schlag gehören.

Das funktioniert mit den Formularen aus Rheinland-Pfalz und braucht die Flurstücke aus Schritt 6.

Danach Mittel, Maschinen und Mitarbeiter anlegen.

## 8. Sicherung

Die Sicherung verschlüsselt die Datenbank und die Fotos mit restic und legt sie an einem zweiten Ort ab, z. B. auf einer NAS per SFTP oder bei einem S3- oder B2-Anbieter. Ziel und Zugangsdaten stehen in `infra/.env`. Nächtlich per cron (`crontab -e`):

```
30 2 * * * /opt/schlagkartei/infra/backup.sh >> /var/log/schlagkartei-backup.log 2>&1
```

Die Log-Datei vorher anlegen: `sudo touch /var/log/schlagkartei-backup.log && sudo chown "$USER" /var/log/schlagkartei-backup.log`.

**Mindestens einmal im Quartal** die Wiederherstellung testen, wie in [`BETRIEB.md`](BETRIEB.md), Abschnitt 8, beschrieben.

## 9. Geräte anmelden

- **App installieren.** Auf dem iPhone über den TestFlight-Link, den Sie von dem Betrieb bekommen, der die App verteilt. Auf Android als APK, siehe unten.
- **Anmelden.** In der Web-Oberfläche unter **Mehr → Personen** die Person anlegen und **Anmeldecode erzeugen** wählen. Die Person scannt den QR-Code mit der App. Die App zeigt dabei die Adresse Ihres Servers an und fragt nach. Nur bestätigen, wenn es Ihre Adresse ist.

Die App selbst ist für alle Betriebe gleich. Mit welchem Server sie spricht, steht im Anmeldecode.

**Eigene Builds (optional).** Mit installiertem Flutter lässt sich die App selbst bauen. Mit `SERVER_URL` nimmt sie dann nur noch Codes Ihres Servers an:

```bash
cd app
flutter build apk --release                                                     # für alle Server
flutter build apk --release --dart-define=SERVER_URL=https://schlagkartei.ihr-weingut.de   # nur Ihr Server
```

## 10. Updates

```bash
/opt/schlagkartei/infra/deploy.sh
```

Das Skript holt den neuen Stand, baut, startet neu und passt die Datenbank automatisch an. Vorher lohnt ein Blick in die Änderungen (`git log`) und eine frische Sicherung (`infra/backup.sh`).

## 11. Freiwillige Datenspende für die Forschung

Nach der ersten Anmeldung in der Web-Oberfläche fragt die Schlagkartei die Betriebsleitung einmal, ob der Betrieb Daten für die Forschung zu Arbeitszeiten im Weinbau spenden möchte. Ohne „Ja“ wird nichts gesendet.

- Gesendet werden nur pseudonymisierte Arbeitszeiten, Schlagdaten und die Art der Maschine. Personen erscheinen nur mit ihrer Rolle, Namen, Flurstücke, Karten und Notizen nie.
- Das geschieht einmal im Quartal, nachts.
- Die Entscheidung lässt sich jederzeit unter **Mehr → Forschung** ändern. Dort gibt es auch eine Vorschau des Datensatzes. Beim Beenden wird alles bereits Gesendete gelöscht.

Wer die Frage gar nicht sehen will, schaltet sie in `infra/.env` ab:

```
RESEARCH_URL=
```

Einzelheiten stehen in `docs/FORSCHUNG.md`.

---

## Lizenz und Quellen

- Programm: GNU Affero General Public License v3.0 oder später ([`LICENSE`](../LICENSE)). Wer eine veränderte Fassung anderen über das Netz anbietet, muss deren Quelltext ebenfalls bereitstellen.
- Grundkarte: basemap.de © GeoBasis-DE / BKG, CC BY 4.0
- Luftbild und Flurstücke: © GeoBasis-DE / LVermGeoRP, dl-de/by-2.0
- Ortsnamen: GN250 © GeoBasis-DE / BKG, dl-de/by-2.0
- Zulassungsdaten Pflanzenschutz: Bundesamt für Verbraucherschutz und Lebensmittelsicherheit (BVL)

Die Quellenhinweise sind in der App hinter dem ⓘ auf jeder Karte erreichbar und dürfen nicht entfernt werden.
