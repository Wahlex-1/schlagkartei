# Schlagkartei für den eigenen Betrieb einrichten

Diese Anleitung richtet sich an Weinbau- und Ackerbaubetriebe, die die Schlagkartei auf einem eigenen Server betreiben wollen, entweder auf einem Rechner im Betrieb oder auf einem gemieteten Server. Jeder Betrieb hat seinen eigenen Server und seine eigene Datenbank. Kein anderer Betrieb und auch nicht die Entwickler sehen Ihre Daten.

Der laufende Betrieb (Updates, Sicherung, Wiederherstellung) ist in [`BETRIEB.md`](BETRIEB.md) ausführlicher beschrieben.

---

## Wichtiger Hinweis zu Haftung und Verantwortung

**Bitte vor der Einrichtung lesen.**

Die Schlagkartei ist freie Software unter der GNU Affero General Public License, Version 3 (siehe [`LICENSE`](../LICENSE)). Sie wird **ohne jede Gewährleistung** bereitgestellt, soweit das gesetzlich zulässig ist (Abschnitte 15 und 16 der Lizenz). Die Entwickler haften nicht für Schäden, die aus ihrer Nutzung entstehen, insbesondere nicht für Datenverlust, Bußgelder, Ernteausfälle oder Schäden an Kulturen, Umwelt und Gesundheit.

**Pflanzenschutz.** Die App zeigt Zulassungsdaten aus der Datenbank des BVL an und rechnet Aufwand- und Tankmengen. Diese Daten können veraltet, unvollständig oder falsch übernommen sein, und die Berechnungen können Fehler enthalten. **Maßgeblich sind allein die Gebrauchsanleitung des Mittels, die aktuelle Zulassung beim BVL und die geltenden Auflagen.** Die App ersetzt weder die Sachkunde noch die eigene Prüfung vor jeder Anwendung. Für die Einhaltung des Pflanzenschutzrechts, der Abstandsauflagen und der Aufzeichnungspflichten ist allein der anwendende Betrieb verantwortlich.

**Weitere Pflichten.** Das gilt ebenso für Düngung, Agrarförderung und Flächenangaben. Flächen aus Kataster und Kartenumrissen sind Näherungen. Für Anträge zählen die amtlichen Angaben.

**Ihre Daten.** Sie betreiben den Server selbst und sind für Ihre Daten verantwortlich, auch für deren Sicherung. Richten Sie die Sicherung aus Schritt 3 ein und testen Sie die Wiederherstellung regelmäßig.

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
| Kosten | einmalig ab etwa 150 € (gebrauchter Mini-PC), dazu Strom, etwa 3 bis 5 € im Monat | etwa 4 bis 10 € im Monat, keine Anschaffung |
| Daten | bleiben im Haus | liegen im Rechenzentrum des Anbieters, Vertrag zur Auftragsverarbeitung (AVV) nötig |
| Erreichbarkeit | hängt an Strom und Internet zu Hause; langsamer Upload bremst Fotos | läuft immer, schnelle Leitung |
| Hardware | Sie kümmern sich selbst um Defekte | macht der Anbieter |
| Geeignet, wenn | ein stabiler Internetanschluss im Betrieb vorhanden ist | der Anschluss schwach ist oder niemand einen Rechner betreuen will |

Die Handy-Apps arbeiten in beiden Fällen offline weiter, wenn der Server kurz nicht erreichbar ist.

Für beide Wege gilt: **Ubuntu 22.04 oder neuer** (oder Debian 12 oder neuer), mindestens **2 GB RAM** (besser 4 GB), 40 GB Speicher, ein Prozessor mit x86-64 oder ARM64.

### A. Eigener Rechner im Betrieb

- Ein kleiner, ständig laufender Rechner, z. B. ein Mini-PC, mit Ubuntu Server LTS.
- Ein Internetanschluss. Im Router werden **keine** Ports freigegeben, der Zugang läuft über den Cloudflare-Tunnel aus Schritt 2.

### B. Gemieteter Server

Gemietet wird ein **virtueller Server (VPS)** mit Root-Zugang, kein Webhosting. Bei der Bestellung auf Folgendes achten:

- mindestens **2 GB RAM**, besser 4 GB, und 40 GB SSD
- Rechenzentrum in **Deutschland** oder der EU
- Betriebssystem **Ubuntu LTS** (24.04 oder neuer)
- Ihren **SSH-Schlüssel** hinterlegen (auf Ihrem Rechner mit `ssh-keygen` erzeugen). Das Einrichtungsskript schaltet die Anmeldung mit Passwort dann ab.
- ein **Vertrag zur Auftragsverarbeitung (AVV)**, meist im Kundenkonto abzuschließen. Er ist Pflicht, weil auf dem Server Arbeitszeiten und GPS-Spuren Ihrer Mitarbeiter liegen.
- monatlich kündbar, damit Sie wechseln können

Anbieter mit Rechenzentren in Deutschland, die solche Server anbieten, sind zum Beispiel **hostworld**, **netcup**, **Hetzner**, **IONOS**, **Strato** und **Contabo**. Das ist keine Empfehlung, und die Entwickler bekommen von keinem Anbieter etwas. Preise und Pakete ändern sich, bitte selbst vergleichen.

Die Absicherung (Firewall, Schutz vor Passwort-Raten, Anmeldung nur mit Schlüssel) übernimmt das Einrichtungsskript in Schritt 3. Von außen sind danach nur SSH und HTTPS offen.

Die Sicherung muss an einem **anderen Ort** liegen als der Server, z. B. auf Speicherplatz eines zweiten Anbieters oder einer NAS im Betrieb. Eine Sicherung auf demselben Server hilft nicht, wenn er ausfällt.

### C. Vorhandener Server, auf dem schon eine Webseite läuft

Läuft auf Ihrem Server schon ein Webserver (nginx, Apache), z. B. für einen Shop, kann die Schlagkartei daneben laufen (ADR-102). Das Einrichtungsskript erkennt den belegten Port 80/443 und fragt „neben oder tunnel?“:

- **neben**: Die Schlagkartei lauscht nur auf `127.0.0.1` (Port 8000 oder der nächste freie, `API_PORT` in `infra/.env`). Ihr Webserver reicht die Anfragen weiter. Das Skript schreibt die Abschnitte für nginx und Apache fertig nach `infra/webserver/` und zeigt den passenden an; danach das Zertifikat holen, z. B. `certbot --nginx -d schlagkartei.ihr-shop.de`. Mit einem Panel (Plesk, ISPConfig …) dort eine Weiterleitung (Reverse Proxy) mit denselben Werten anlegen.
- **tunnel**: wie beim eigenen Rechner im Betrieb über einen Cloudflare-Tunnel, ohne Änderung am Webserver.

In beiden Fällen schaltet das Skript **keine Firewall** ein, ändert nichts an SSH und lässt den vorhandenen Webserver unangetastet. Wichtig beim Weiterreichen: Der Webserver muss den Kopf `CF-Connecting-IP` immer selbst auf die Adresse des Aufrufers setzen (sonst wirkt die Anmelde-Bremse nicht richtig) und Uploads bis 64 MB erlauben. Ohne Rückfragen: `SK_ZUGANG=neben`.

Ein eigener kleiner Server ist trotzdem oft die bessere Wahl: Eine Panne oder ein Update am Shop trifft dann nicht die Schlagkartei und umgekehrt.

## 2. Adresse

Die Geräte erreichen Ihren Server über eine eigene Internetadresse, z. B. `schlagkartei.ihr-weingut.de`. Dafür eine Domain registrieren oder eine vorhandene nutzen.

### Gemieteter Server: direkt

Ein gemieteter Server ist selbst aus dem Internet erreichbar und holt sich sein Zertifikat für HTTPS selbst (Let's Encrypt). Nötig ist nur ein **DNS-Eintrag** beim Anbieter der Domain:

| Name | Typ | Wert |
|---|---|---|
| `schlagkartei` (bzw. Ihre Adresse) | `A` | die IP-Adresse des Servers |

Das Einrichtungsskript zeigt die IP-Adresse an und prüft den Eintrag. Ein Cloudflare-Konto ist nicht nötig.

### Eigener Rechner im Betrieb: Cloudflare-Tunnel

Zu Hause soll im Router kein Port geöffnet werden. Der Zugang läuft deshalb über einen kostenlosen Tunnel von Cloudflare. Auf einem gemieteten Server geht das ebenso, falls Sie Cloudflare ohnehin nutzen.

1. Das DNS der Domain bei **Cloudflare** verwalten. Das kostenlose Konto genügt.
2. Im Cloudflare-Dashboard unter **Networking → Tunnels** (ältere Ansicht: **Zero Trust → Networks → Tunnels**) einen Tunnel anlegen (Typ „Cloudflared“). Den angezeigten **Token** kopieren, er beginnt mit `eyJ`. Wird ein ganzer Befehl angezeigt, darf auch der kopiert werden.
3. Beim Tunnel eine Route vom Typ **Published application** anlegen (früher „Public Hostname“): als Hostname Ihre Adresse, als **Service URL** `http://api:8000` – genau so, mit `http://` und ohne `s`, auch wenn die Seite später über HTTPS läuft.

## 3. Einrichten mit einem Befehl

Am Server anmelden (beim gemieteten Server von Ihrem Rechner aus mit `ssh root@IP-Adresse`) und eingeben:

```bash
curl -fsSL https://raw.githubusercontent.com/Wahlex-1/schlagkartei/stable/infra/install.sh | sudo bash
```

Wer vorher lesen will, was das Skript tut: [`infra/install.sh`](../infra/install.sh).

Das Skript fragt nur nach

- ob es ein gemieteter Server ist (es schlägt die Antwort selbst vor), und dort, ob der Zugang **direkt** oder über einen **Tunnel** laufen soll,
- der Adresse und beim Tunnel dem Token aus Schritt 2.

Danach erledigt es den Rest in etwa 5 Minuten: Docker installieren, Programm laden, Passwörter erzeugen, starten, Zulassungsdaten des BVL laden, den Server-Helfer einrichten, automatische Sicherheitsupdates und auf dem gemieteten Server die Absicherung. Die Programme kommen fertig gebaut von GitHub.

**Am Ende zeigt das Skript einen Einrichtungslink**, z. B. `https://schlagkartei.ihr-weingut.de/setup?code=…`. Er gilt 7 Tage und nur, solange es noch keine Betriebsleitung gibt. Abgelaufen? Das Skript einfach noch einmal starten, es zeigt dann einen neuen Link.

Den Link im Browser öffnen und die Betriebsleitung anlegen: Name, Benutzername und Passwort (mindestens 12 Zeichen). Danach fragt die Schlagkartei, wofür Sie sie nutzen (**Weinbau**, **Ackerbau** oder **beides**), nach Name und Anschrift des Betriebs und welche **Module** Sie nutzen wollen (siehe unten). Auf der Übersicht steht dann eine **Einrichtungs-Checkliste**, die durch alles Weitere führt:

1. Betrieb und Anschrift eintragen
2. Schläge aus dem Antrag übernehmen (Schritt 4)
3. Umrisse prüfen
4. Mittel anlegen (nur mit Pflanzenschutz oder Lager)
5. Maschinen anlegen (nur mit dem Modul Maschinen)
6. Handys anmelden (Schritt 5)
7. Sicherung einrichten (siehe unten)

Erledigte Punkte hakt die Schlagkartei selbst ab. Die Checkliste lässt sich ausblenden und unter **Einstellungen** wieder anzeigen.

**Das Sicherungspasswort** steht unter **Einstellungen → Server und Sicherung**, mit einem Notfallblatt zum Ausdrucken. Ausdrucken oder abschreiben und im Büro aufbewahren, dann „Passwort notiert“ tippen; danach zeigt die Schlagkartei es nicht mehr an. Ohne dieses Passwort lässt sich keine Sicherung wiederherstellen. Das Skript zeigt es zusätzlich am Ende an. Alle Einstellungen stehen in `/opt/schlagkartei/infra/.env`.

### Gemieteter Server: ganz ohne Anmelden (cloud-init)

**Ohne eigene Domain** gibt es eine kostenlose Adresse wie `weingut-mueller.open-schlagkartei.de` (ADR-101). Den Namen prüft und reserviert die Seite [open-schlagkartei.de/einrichten](https://open-schlagkartei.de/einrichten#vorlage); der Server holt ihn beim ersten Start selbst ab, ein DNS-Eintrag ist dann nicht nötig. Auf dem Terminal-Weg fragt `install.sh` danach.

Viele Anbieter (z. B. Hetzner Cloud) haben bei der Bestellung ein Feld **„Cloud-Init“** oder **„User Data“**. Den fertigen Text dafür erzeugt die Seite [open-schlagkartei.de/einrichten](https://open-schlagkartei.de/einrichten#vorlage) aus der Adresse, mit einem zufälligen Einrichtungscode und dem fertigen Einrichtungslink (ADR-100; im Browser, nichts wird verschickt). Von Hand geht es mit der Vorlage [`infra/cloud-init.yml`](../infra/cloud-init.yml): Adresse eintragen und einen **eigenen Einrichtungscode** wählen (mindestens 12 Zeichen). Der Server richtet sich dann beim ersten Start selbst ein (direkter Zugang, Absicherung).

Danach den DNS-Eintrag aus Schritt 2 auf die neue IP-Adresse setzen, nach etwa 10 Minuten `https://<Ihre Adresse>/setup` öffnen, den Einrichtungscode eingeben und die Betriebsleitung anlegen. Am Server anmelden muss man sich dafür nicht. Was beim ersten Start passiert ist, steht in `/var/log/schlagkartei-install.log`.

### Module

Zum Kern gehören immer: Schläge, Arbeit und Aufgaben (auch ohne GPS per Antippen), Arbeitsarten, Personen, Übersicht, Betrieb, Server und Sicherung sowie die Auswertungen ohne Kosten. Alles andere ist ein Modul (ADR-093). Die Betriebsleitung wählt die Module beim ersten Anmelden und schaltet sie später unter **Einstellungen → Module** um. Ausschalten blendet nur aus, die Daten bleiben.

| Modul | Vorgabe | Inhalt |
|---|---|---|
| Pflanzenschutz | an | Mittel mit BVL-Zulassung, Aufgaben mit Mitteln und Tankrechner, Anwendungen, Export für die Aufzeichnung |
| Lager | an | Bestand der Mittel; ausgeschaltet wird der Verbrauch trotzdem mitgebucht |
| Maschinen und Maschinenpflege | an | Maschinen bei der Arbeit, Betriebsstunden, Wartung, Mängel |
| Meldungen | an | Schäden, Befall und Bonituren mit Foto |
| GPS und Fahrlinien | an | Schläge per GPS zuordnen, Fahrlinien, Standort der Kollegen; ausgeschaltet wird per Antippen gebucht |
| Düngung | aus | Düngebedarf, rote und gelbe Gebiete, Aufgaben mit Dünger und Menge, Aufzeichnung, Export als PDF und Excel (ADR-091) |
| Pacht und Pflugtausch | aus | Karte nach Eigentum, Pacht und Tausch, Verträge, Übersicht zum 11.11. (ADR-089) |
| Kosten | aus | Kostensätze, Maschinensatz nach Kurs, Kosten in den Auswertungen |
| Betriebsvergleich | an | Arbeitszeiten je Hektar ohne Namen mit anderen Betrieben vergleichen; die Daten werden zusätzlich für die Forschung aufbewahrt. Gesendet wird erst nach Zustimmung (nur Weinbau, nur in der Web-App) |

Beim cloud-init gehen auch `SK_PACHT="ja"` und `SK_DUENGUNG="ja"`.

### Sicherung

Die Sicherung verschlüsselt die Datenbank, die Fotos und die hochgeladenen Verträge mit restic und legt sie jede Nacht um 2:30 Uhr an einem zweiten Ort ab. Eingerichtet wird sie im Browser unter **Einstellungen → Server und Sicherung**.

**Hetzner Storage Box (am einfachsten, ADR-100):** Bei der Box im Hetzner-Kundenkonto „SSH-Unterstützung“ und „Externe Erreichbarkeit“ einschalten. Dann auf der Seite „Hetzner Storage Box“ wählen, Benutzerkennung (`u12345` oder `u12345-sub1`), Passwort der Box und das eigene Passwort eingeben, „Verbinden und Probesicherung“. Der Server-Helfer hinterlegt den Sicherungsschlüssel mit dem Passwort der Box einmal selbst (`install-ssh-key`) und macht gleich eine Probesicherung. Das Passwort der Box wird nicht gespeichert.

**Andere Ziele:** Ziel eintragen, zur Bestätigung das eigene Passwort eingeben, „Ziel speichern“, dann „Probesicherung starten“. Mögliche Ziele:

| Ziel | Eingabe |
|---|---|
| NAS oder anderer Rechner per SFTP | `sftp:benutzer@nas.example.de:/schlagkartei` |
| Hetzner Storage Box | `sftp://u12345@u12345.your-storagebox.de:23//schlagkartei` |
| S3-Speicher | `s3:https://s3.anbieter.de/eimer/schlagkartei` (mit Zugangsschlüssel) |
| Backblaze B2 | `b2:eimer:schlagkartei` (mit Zugangsschlüssel) |

Bei SFTP zeigt die Seite einen Schlüssel, der beim Ziel hinterlegt werden muss (bei der Storage Box unter SSH-Schlüssel), erst danach klappt die Probesicherung. Auf derselben Seite lassen sich die automatischen Updates aus- und einschalten.

Diese Dinge laufen außerhalb der Schlagkartei auf dem Server selbst. Das erledigt der **Server-Helfer** (`infra/helfer.py`, ADR-092): Die Web-Oberfläche legt einen Auftrag ab, der Helfer prüft ihn, führt ihn aus und meldet das Ergebnis zurück. Er kann nur diese wenigen festen Dinge.

**Mindestens einmal im Quartal** die Wiederherstellung testen, wie in [`BETRIEB.md`](BETRIEB.md), Abschnitt 8, beschrieben.

## 4. Flurstücke (nur Rheinland-Pfalz)

Damit sich Schläge über Gemarkung und Flurstücksnummer anlegen lassen, braucht der Server die Flurstücke Ihrer Gegend. Meist geht das von selbst:

- **Beim Hochladen des Flächennachweises** (siehe unten) lädt der Server die darin genannten Gemarkungen selbst nach, wenn sie noch fehlen.
- **Beim Anlegen eines Schlags von Hand** findet die Gemarkungssuche alle Gemarkungen in Rheinland-Pfalz. Fehlt eine noch, wird sie beim Suchen der Flurstücke nachgeladen. Das dauert beim ersten Mal ein paar Sekunden.
- **Im Browser** unter **Einstellungen → Flurstücke** (ADR-100): Gemarkung suchen und laden, eine schon geladene nach Teilungen neu laden.
- **Auf dem Server**, z. B. für mehrere auf einmal:

  ```bash
  cd /opt/schlagkartei
  sudo docker compose -f infra/docker-compose.prod.yml exec api python -m app.cli search-districts billigheim
  sudo docker compose -f infra/docker-compose.prod.yml exec api python -m app.cli fetch-cadastre Kapsweyer Steinfeld 5386
  ```

  Gemarkungen schreiben Sie wie im Flächennachweis oder als vierstellige Nummer. Gibt es einen Namen mehrmals in Rheinland-Pfalz, nennt der Befehl die Nummern zur Auswahl. Die Flurstücke kommen über den freien Dienst (WFS) des LVermGeo Rheinland-Pfalz, © GeoBasis-DE / LVermGeoRP, dl-de/by-2.0. Eine Gemarkung dauert wenige Sekunden.

**Ganze Kreise auf einmal** gehen auch über die INSPIRE-Datei `dlkm_cp.gml` des LVermGeo (etwa 12 GB, siehe [Produktblatt](https://lvermgeo.rlp.de/fileadmin/lvermgeo/pdf/produktblaetter/INSPIRE.pdf)):

```bash
python3 /opt/schlagkartei/tools/flurstuecke_extrahieren.py --gml ~/kataster/dlkm_cp.gml \
  --ars 07337 07313 --out ~/kataster/flurstuecke
cd /opt/schlagkartei
sudo docker compose -f infra/docker-compose.prod.yml run --rm --no-deps \
  -v ~/kataster/flurstuecke:/import:ro api python -m app.cli import-cadastre --source /import
```

Kreisschlüssel stehen z. B. im Gemeindeverzeichnis des Statistischen Landesamts (07337 Südliche Weinstraße, 07313 Landau, 07334 Germersheim, 07332 Bad Dürkheim, 07338 Rhein-Pfalz-Kreis, 07331 Alzey-Worms, 07339 Mainz-Bingen, 07231 Bernkastel-Wittlich).

### Schläge aus dem Antrag übernehmen

Statt jeden Schlag von Hand anzulegen:

1. Die PDFs bereitlegen (bei reinem Ackerbau genügt der FNN):
   - den **Flächen- und Nutzungsnachweis (FNN)** des letzten Agrarantrags,
   - das **Rebflächenverzeichnis** aus der Weinbaukartei (WIP).
2. In der Web-Oberfläche unter **Schläge** oben auf das Symbol **Schläge aus Antrag übernehmen** tippen und beide PDFs auswählen. Eins davon genügt auch.
3. **Auslesen** tippen und die Vorschläge prüfen. Einzelne Schläge lassen sich abwählen. Weinberge mit gleicher Sorte, Unterlage und gleichem Pflanzjahr auf benachbarten Flurstücken sind schon zu einem Schlag zusammengefasst.
4. **Schläge anlegen** tippen.

Danach die mit „Umriss prüfen“ markierten Schläge auf der Karte nachzeichnen. Bei diesen gehört nur ein Teil des Flurstücks zum Schlag. Nach einer Neupflanzung lässt sich der neue Antrag genauso hochladen: Es werden nur die Flurstücke vorgeschlagen, die noch zu keinem Schlag gehören.

Das funktioniert mit den Formularen aus Rheinland-Pfalz. Fehlen dem Server Gemarkungen aus den PDFs, lädt er sie beim Auslesen selbst beim Vermessungsamt nach und zeigt an, welche das waren. Das dauert pro Gemarkung ein paar Sekunden.

Danach Mittel, Maschinen und Mitarbeiter anlegen.

## 5. Geräte anmelden

- **App installieren.** Auf dem iPhone über den TestFlight-Link, den Sie von dem Betrieb bekommen, der die App verteilt. Auf Android als APK, siehe unten.
- **Anmelden.** In der Web-Oberfläche unter **Einstellungen → Personen und Geräte** die Person anlegen und **Anmeldecode erzeugen** wählen. Die Person scannt den QR-Code mit der App. Die App zeigt dabei die Adresse Ihres Servers an und fragt nach. Nur bestätigen, wenn es Ihre Adresse ist.

Die App selbst ist für alle Betriebe gleich. Mit welchem Server sie spricht, steht im Anmeldecode.

**Eigene Builds (optional).** Mit installiertem Flutter lässt sich die App selbst bauen. Mit `SERVER_URL` nimmt sie dann nur noch Codes Ihres Servers an:

```bash
cd app
flutter build apk --release                                                     # für alle Server
flutter build apk --release --dart-define=SERVER_URL=https://schlagkartei.ihr-weingut.de   # nur Ihr Server
```

## 6. Updates

```bash
sudo /opt/schlagkartei/infra/install.sh
```

Das Skript holt den neuen Stand, lädt die neuen Programme, startet neu und passt die Datenbank automatisch an. Die Einstellungen bleiben, wie sie sind. Vorher lohnt ein Blick in die Änderungen (`git log`) und eine frische Sicherung (`infra/backup.sh`).

**Automatisch:** Nach der Einrichtung sind automatische Updates an. Dann schaut der Server jeden Sonntag um 4 Uhr nach einer neuen Version. Gibt es eine, sichert er zuerst und spielt sie dann ein; scheitert die Sicherung, bleibt alles beim Alten. Es kommen nur freigegebene Versionen (Zweig `stable`), nicht jeder Zwischenstand der Entwicklung. Protokoll: `/var/log/schlagkartei-update.log`. Aus- oder einschalten im Browser unter **Einstellungen → Server und Sicherung**.

## 7. Betriebsvergleich

Nach der ersten Anmeldung in der Web-Oberfläche fragt die Schlagkartei die Betriebsleitung einmal, ob der Betrieb am **Betriebsvergleich** teilnehmen möchte. Dann sieht er unter Auswertungen → Betriebsvergleich seine Arbeitszeiten je Hektar neben denen anderer Weinbaubetriebe. Andere Betriebe sehen nur zusammengefasste Werte ab fünf Betrieben. Zusätzlich werden die Daten für die Forschung zu Arbeitszeiten im Weinbau aufbewahrt. Ohne „Ja“ wird nichts gesendet.

- Gesendet werden nur pseudonymisierte Arbeitszeiten, Schlagdaten und die Art der Maschine. Personen erscheinen nur mit ihrer Rolle, Namen, Flurstücke, Karten und Notizen nie.
- Das geschieht einmal im Quartal, nachts.
- Die Entscheidung lässt sich jederzeit unter **Einstellungen → Betriebsvergleich** ändern. Dort gibt es auch eine Vorschau des Datensatzes. Beim Beenden wird alles bereits Gesendete gelöscht.

Wer die Frage gar nicht sehen will, schaltet das Modul Betriebsvergleich unter **Einstellungen → Module** aus oder den Dienst in `infra/.env` ab:

```
RESEARCH_URL=
```

Einzelheiten stehen in `docs/FORSCHUNG.md`.

---

## Anhang: Einrichtung von Hand

Wer das Skript nicht nutzen will, macht dieselben Schritte selbst:

1. Docker Engine mit Compose-Plugin aus dem offiziellen Docker-Repository installieren, nicht das Snap-Paket: <https://docs.docker.com/engine/install/ubuntu/>. Dazu `git` und `unattended-upgrades`.
2. Auf einem gemieteten Server: `ufw allow OpenSSH && ufw enable`, `fail2ban` installieren, in `/etc/ssh/sshd_config.d/00-schlagkartei.conf` `PasswordAuthentication no` setzen (vorher prüfen, dass die Anmeldung mit Schlüssel klappt).
3. Programm holen und einstellen:

   ```bash
   sudo git clone https://github.com/Wahlex-1/schlagkartei.git /opt/schlagkartei
   cd /opt/schlagkartei
   sudo cp .env.example infra/.env && sudo chmod 600 infra/.env
   sudo nano infra/.env
   ```

   | Wert | Inhalt |
   |---|---|
   | `POSTGRES_PASSWORD`, `JWT_SECRET`, `RESTIC_PASSWORD` | je ein langes Zufallspasswort, erzeugt mit `openssl rand -hex 32` |
   | `PUBLIC_BASE_URL` | Ihre Adresse aus Schritt 2, z. B. `https://schlagkartei.ihr-weingut.de` |
   | `FARM_NAME` | Name des Betriebs, wie er auf Exporten erscheinen soll |
   | `TUNNEL_TOKEN` | der Token aus Schritt 2 (nur mit Tunnel) |
   | `COMPOSE_PROFILES`, `TUNNEL_SCALE`, `CADDY_DOMAIN` | nur für den direkten Zugang: `caddy`, `0` und Ihre Adresse ohne `https://`; dazu `ufw allow 80/tcp` und `ufw allow 443` |
   | `RESTIC_REPOSITORY` | Ziel der Sicherung, siehe Schritt 3 |
   | `SCHLAGKARTEI_IMAGE` | `ghcr.io/wahlex-1/schlagkartei-api:stable` lädt die fertigen, freigegebenen Programme (`:latest` = neuester Stand von `main`). Leer lassen, um sie auf dem Server zu bauen (10 bis 20 Minuten, 4 GB RAM nötig). |

4. Starten: `sudo infra/deploy.sh`, dann die Zulassungsdaten laden und die erste Betriebsleitung anlegen:

   ```bash
   sudo docker compose -f infra/docker-compose.prod.yml exec api python -m app.cli sync-bvl --force
   sudo docker compose -f infra/docker-compose.prod.yml exec api \
     python -m app.cli create-admin --username chefin --display-name "Erika Muster"
   ```

5. Nächtliche Sicherung in `/etc/cron.d/schlagkartei`:

   ```
   30 2 * * * root /opt/schlagkartei/infra/backup.sh >> /var/log/schlagkartei-backup.log 2>&1
   ```

---

## Lizenz und Quellen

- Programm: GNU Affero General Public License v3.0 oder später ([`LICENSE`](../LICENSE)). Wer eine veränderte Fassung anderen über das Netz anbietet, muss deren Quelltext ebenfalls bereitstellen.
- Grundkarte: basemap.de © GeoBasis-DE / BKG, CC BY 4.0
- Luftbild und Flurstücke: © GeoBasis-DE / LVermGeoRP, dl-de/by-2.0
- Ortsnamen: GN250 © GeoBasis-DE / BKG, dl-de/by-2.0
- Zulassungsdaten Pflanzenschutz: Bundesamt für Verbraucherschutz und Lebensmittelsicherheit (BVL)

Die Quellenhinweise sind in der App hinter dem ⓘ auf jeder Karte erreichbar und dürfen nicht entfernt werden.
