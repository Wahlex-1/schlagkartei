# Architekturentscheidungen

Format: Kontext · Entscheidung · Folgen. Neue Einträge unten anhängen; überholte Entscheidungen nicht löschen, sondern als „ersetzt durch ADR-xxx“ markieren.

---

## ADR-001 · Nutzung nur durch den eigenen Betrieb (25.10.2026)

**Kontext:** Das System könnte auch für Genossenschaft oder andere Betriebe geöffnet werden.
**Entscheidung:** Ein Betrieb, keine Mandantentrennung.
**Folgen:** Einfacheres Datenmodell und Berechtigungskonzept. Eine spätere Öffnung würde eine Mandanten-ID in allen Tabellen und eine Migration erfordern.

## ADR-002 · Flutter für Android, iOS und Web (25.10.2026)

**Kontext:** Ein Entwickler, drei Plattformen, Bedarf an GPS im Hintergrund und Offline-Datenbank. Alternativen: React Native, Kotlin Multiplatform, PWA.
**Entscheidung:** Flutter mit einer gemeinsamen Codebasis.
**Folgen:** Eine Sprache (Dart) für alle Clients. Eine PWA scheidet aus, weil Hintergrund-GPS auf iOS damit nicht zuverlässig ist. Plattformspezifischer Code nur für Standortdienste und Berechtigungen.

## ADR-003 · Backend in Python mit FastAPI, PostgreSQL und PostGIS (25.10.2026)

**Kontext:** Räumliche Abfragen (Punkt-in-Polygon, Flächen), vorhandene Python-Erfahrung inkl. Statistikauswertung.
**Entscheidung:** FastAPI, SQLAlchemy 2, Alembic, PostgreSQL mit PostGIS.
**Folgen:** Auswertungen und Kalibrierungsanalysen können direkt in Python auf derselben Datenbasis laufen.

## ADR-004 · Erst Heimserver, später Rechenzentrum (25.10.2026)

**Kontext:** Kostengünstiger Start, aber Saisonkräfte mit privaten Handys brauchen Zugriff ohne VPN.
**Entscheidung:** Betrieb in Docker Compose auf dem Heimserver. Zugriff von außen ausschließlich über HTTPS per Reverse Proxy oder Tunnel, keine VPN-Pflicht für Clients, keine offenen Ports für interne Dienste.
**Folgen:** Umzug ist ein Kopieren der Compose-Konfiguration und Daten. Verfügbarkeit hängt bis zum Umzug vom Heimanschluss ab; durch Offline-first ist ein Ausfall für die Erfassung unkritisch.

## ADR-005 · Offline-first mit append-only Bewegungsdaten (25.10.2026)

**Kontext:** Schlechte Netzabdeckung im Weinberg, mehrere Geräte, Revisionssicherheit für die Pflanzenschutz-Dokumentation.
**Entscheidung:** Lokale Datenbank als primärer Speicher, Outbox-basierter Sync. Bewegungsdaten werden nie geändert, Korrekturen als Storno plus Neuanlage. IDs als UUIDv7 auf dem Client.
**Folgen:** Keine Merge-Konflikte bei Bewegungsdaten, vollständige Änderungshistorie. Auswertungen müssen Stornos berücksichtigen.

## ADR-006 · Stammdatenpflege nur online durch die Betriebsleitung (25.10.2026)

**Kontext:** Offline-Bearbeitung von Stammdaten auf mehreren Geräten würde echte Konfliktauflösung erfordern.
**Entscheidung:** Stammdaten ändert nur `admin`, und zwar online; der Server ist maßgeblich.
**Folgen:** Deutlich einfacherer Sync. Stammdaten lassen sich nicht im Funkloch ändern; das ist für die Praxis akzeptabel.

## ADR-007 · QR-Enrollment mit gerätegebundenen Tokens (25.10.2026)

**Kontext:** Saisonkräfte wechseln, nutzen teils private Handys, Passwörter sind unpraktisch.
**Entscheidung:** Anmeldung per einmaligem, kurzlebigem QR-Code von der Betriebsleitung. Jedes Gerät erhält ein eigenes, einzeln sperrbares Refresh-Token. Web-Login für `admin` mit Passwort.
**Folgen:** Kein Passwort-Support für Saisonkräfte. Sperren und Abmelden löschen lokale Daten auf dem Gerät.

## ADR-008 · App-Verteilung (25.10.2026)

**Kontext:** Nur eigener Betrieb, aber auch private iPhones. TestFlight-Builds laufen nach 90 Tagen ab.
**Entscheidung:** iOS als nicht gelistete App im App Store, Builds auf eigenem Mac. Android über einen geschlossenen Test-Track in der Play Console. TestFlight nur für eigene Tests.
**Folgen:** Apple-Entwicklerkonto und App-Review nötig, auch für die nicht gelistete Verteilung.

## ADR-009 · Mehrsprachigkeit ab dem ersten Commit (25.10.2026)

**Kontext:** Saisonkräfte sprechen verschiedene Sprachen; Texte nachträglich auszulagern ist aufwendig.
**Entscheidung:** Alle UI-Texte über ARB-Dateien, Deutsch als Referenz und Fallback. Weitere Sprachen ab Phase 3.
**Folgen:** Etwas mehr Aufwand pro Maske von Beginn an.

## ADR-010 · Englische Bezeichner, deutsche Dokumentation (25.10.2026)

**Kontext:** Konsistenz im Code, Fachbegriffe sind deutsch.
**Entscheidung:** Code, Datenbank, API und Commits auf Englisch; Dokumentation auf Deutsch; Übersetzung über das Glossar in `CLAUDE.md`.
**Folgen:** Das Glossar muss bei neuen Fachbegriffen ergänzt werden.

## ADR-011 · Koordinatensysteme und Einheiten (25.10.2026)

**Kontext:** GPS liefert WGS84, Flächen müssen metrisch korrekt sein.
**Entscheidung:** Speicherung in EPSG:4326, Flächen- und Abstandsberechnung in EPSG:25832. Flächen intern in m², Zeiten in UTC.
**Folgen:** Transformationen in Backend und App (Puffer für Geofencing) nötig.

## ADR-012 · Bewertung von Materialverbrauch (25.10.2026)

**Kontext:** Mittel werden zu unterschiedlichen Preisen eingekauft.
**Entscheidung:** Gleitender Durchschnittspreis zum Verbrauchszeitpunkt.
**Folgen:** Einfach nachvollziehbar; weicht in Hochpreisphasen leicht von FIFO ab.

## ADR-013 · Web-Client nur online (25.10.2026)

**Kontext:** Das Web wird von der Betriebsleitung am PC für Planung, Stammdaten und Auswertungen genutzt, mit stabilem Netz. Drift im Browser (SQLite/WASM) wäre möglich, bringt aber Aufwand bei Speicherung, Tokens und Sync.
**Entscheidung:** Der Web-Client liest und schreibt direkt über die API, ohne lokale Datenbank und ohne Outbox. Offline-first (Regel 1 in `CLAUDE.md`) gilt nur für Android und iOS. Im Web liegt das Refresh-Token in einem httpOnly-Cookie (`Secure`, `SameSite=Strict`), Web-Oberfläche und API laufen unter demselben Origin.
**Folgen:** Die App kapselt den Datenzugriff hinter Repository-Schnittstellen mit zwei Implementierungen (Drift auf Mobilgeräten, API im Web). Erfassung im Web ist ohne Netz nicht möglich. Die API liefert den Web-Build unter `/` aus (`WEB_DIR`), damit Web-Oberfläche und API denselben Origin haben; in Phase 0 per Volume aus `app/build/web`, später im Image.

## ADR-014 · Mindestversionen iOS 15 und Android 8 (25.10.2026)

**Kontext:** Private Handys von Saisonkräften sind teils älter; aktuelle Flutter- und Paketversionen setzen Mindestversionen voraus.
**Entscheidung:** iOS 15, Android 8.0 (API 26).
**Folgen:** Sehr alte Geräte werden nicht unterstützt. Anhebung bei Bedarf als neuer ADR.

## ADR-015 · Externer Zugriff über Cloudflare Tunnel (25.10.2026)

**Kontext:** Heimserver ohne Portfreigaben (ADR-004), noch keine eigene Domain. Ein benannter Tunnel mit fester Adresse setzt eine bei Cloudflare verwaltete Domain voraus.
**Entscheidung:** Zugriff über `cloudflared`. In Phase 0 ein Quick Tunnel (`*.trycloudflare.com`) zum Testen; vor dem Echtbetrieb eine eigene Domain registrieren und auf einen benannten Tunnel umstellen.
**Folgen:** Die Quick-Tunnel-Adresse ändert sich bei jedem Neustart, Testgeräte müssen danach neu angemeldet werden. Mit eigener Domain bleibt die URL auch beim Umzug ins Rechenzentrum gleich. Caddy entfällt vorerst.
**Nachtrag (28.10.2026):** Eigene Domain mit DNS bei Cloudflare, Umstellung auf einen benannten Tunnel. `cloudflared` läuft mit `tunnel run` und dem Token aus `infra/.env` (`TUNNEL_TOKEN`); Public Hostname und Ziel (`http://api:8000`) werden im Cloudflare-Dashboard gepflegt. Die Adresse bleibt über Neustarts gleich, Geräte müssen nur einmal neu angemeldet werden.

## ADR-016 · Lückenlose Vergabe von `server_seq` (25.10.2026)

**Kontext:** Werte einer Postgres-Sequenz werden vor dem Commit vergeben. Committen zwei Transaktionen in anderer Reihenfolge, kann ein Client beim Pull einen Datensatz mit kleinerer `server_seq` überspringen, weil sein Cursor schon dahinter steht.
**Entscheidung:** Eine globale Sequenz für alle synchronisierten Tabellen. Schreibende Transaktionen, die `server_seq` vergeben, werden über `pg_advisory_xact_lock` serialisiert (automatisch per `before_flush`, beim Push explizit zu Beginn, damit auch die Prüfung auf vorhandene IDs geschützt ist). Der Pull liest alle Tabellen in einer einzigen `REPEATABLE READ`-Transaktion, damit ein Commit zwischen zwei Tabellenabfragen keinen Datensatz am Cursor vorbeischiebt.
**Folgen:** Pull ist mit einem einzigen Cursor korrekt. Schreibvorgänge laufen nacheinander; für einen Betrieb mit wenigen Geräten unkritisch. Schreibzugriffe per Roh-SQL auf synchronisierte Tabellen müssen den Lock selbst nehmen.

## ADR-017 · Token-Prüfung und Rotation (25.10.2026)

**Kontext:** Mit Prüfung der Sperre nur beim Refresh hätte ein gesperrtes Gerät bis zu 15 Minuten weiter Zugriff. Gestohlene Refresh-Tokens sollen erkennbar sein.
**Entscheidung:** Jede Anfrage prüft `devices.revoked_at` und den Status der Person. Refresh-Tokens werden bei jedem Refresh rotiert. Das unmittelbar vorherige Token bleibt gültig, bis das neue benutzt wurde, und seine Verwendung wird als `refresh_previous_token_used` in `auth_events` protokolliert; ältere Tokens werden abgelehnt (`invalid_token`), sperren das Gerät aber nicht. Das Deaktivieren einer Person sperrt alle ihre Geräte. Antwort bei Sperre: HTTP 401 mit `{"code": "device_revoked"}`.
**Folgen:** Eine zusätzliche, einfache Abfrage pro Anfrage. Sperren wirkt sofort. Ursprünglich war vorgesehen, das Gerät bei Wiederverwendung eines alten Tokens zu sperren. Das wurde verworfen: Geht im Funkloch die Antwort auf einen Refresh verloren, schickt die App beim nächsten Versuch berechtigt das alte Token – eine Sperre würde dann die lokalen Daten samt ungesendeter Outbox löschen. Ein gestohlenes Token wird über das Protokoll erkennbar, nicht automatisch gesperrt.

## ADR-018 · iOS-Verteilung in der Entwicklungsphase (25.10.2026)

**Kontext:** Ergänzt ADR-008. Für Tests während der Entwicklung ist noch kein Apple-Entwicklerkonto vorhanden.
**Entscheidung:** In Phase 0 kostenlose Signierung über Xcode auf eigenen Geräten. Das kostenpflichtige Konto wird vor der Verteilung an Mitarbeiter angeschafft (spätestens vor dem Echtbetrieb); dann gilt ADR-008.
**Folgen:** Test-Builds laufen nach 7 Tagen ab und funktionieren nur auf am eigenen Mac registrierten Geräten.

## ADR-019 · Append-only zusätzlich per Datenbank-Trigger (26.10.2026)

**Kontext:** Regel 2 (Bewegungsdaten append-only) ist bisher nur im Code abgesichert. Ein Fehler oder ein manueller Eingriff könnte Pflanzenschutz-Aufzeichnungen ändern.
**Entscheidung:** Jede Tabelle mit Bewegungsdaten bekommt einen Trigger `BEFORE UPDATE OR DELETE`, der die Funktion `forbid_movement_change()` aufruft und mit einem Fehler abbricht.
**Folgen:** Änderungen sind auch per SQL-Konsole nicht möglich, nur durch bewusstes Entfernen des Triggers in einer Migration. Jede neue Bewegungsdaten-Tabelle braucht den Trigger in ihrer Migration. GPS-Rohpunkte (`track_points`) sind keine Bewegungsdaten in diesem Sinn und bleiben für die Löschfrist löschbar.

## ADR-020 · Flurstücke aus dem amtlichen Kataster, nur auf dem Server (29.10.2026)

**Kontext:** Schläge sollen sich über Gemarkung und Flurstücksnummer anlegen lassen. Das LVermGeo RLP stellt die Flurstücke als INSPIRE-Datensatz (`dlkm_cp.gml`, dl-de/by-2.0) bereit; für die Bonitur-App wurden daraus bereits GeoJSON-Dateien je Gemarkung für die Kreise SÜW, Landau und Germersheim erzeugt (159 Gemarkungen, rund 480 000 Flurstücke).
**Entscheidung:** Tabellen `districts` und `cadastral_parcels` als reine Referenzdaten auf dem Server, befüllt mit `python -m app.cli import-cadastre` aus diesen GeoJSON-Dateien. Der Import ist wiederholbar; weggefallene Flurstücke einer importierten Gemarkung werden gelöscht. Die Koordinaten (ETRS89, EPSG:4258) werden als EPSG:4326 gespeichert, die Abweichung liegt weit unter der Messgenauigkeit. Die Flurstücke werden nicht auf die Geräte synchronisiert; die Betriebsleitung sucht sie online (Regel 4). Schläge verweisen per Flurstückskennzeichen ohne Fremdschlüssel und behalten eine eigene Kopie von Nummer, Gemarkung und Fläche.
**Folgen:** Neue Katasterstände lassen sich jederzeit einspielen, ohne Schläge zu verändern. Flurstücke außerhalb der drei Kreise können nur mit von Hand eingetragener Fläche zugeordnet werden. Quellenvermerk „© GeoBasis-DE / LVermGeoRP“ in der App.

## ADR-021 · Schläge mit Flurstücksebene, Gültigkeitszeiträumen und Nutzung (29.10.2026)

**Kontext:** Ein Schlag (Bewirtschaftungseinheit) besteht aus ganzen Flurstücken oder Teilen davon. Weinbau und Ackerbau sollen gemeinsam, aber getrennt auswertbar geführt werden; beim Ackerbau wechselt die Kultur jährlich.
**Entscheidung:**
- `plots.kind` (`vineyard`/`arable`). Weinberge haben die feste Kultur `VITVI`; Ackerflächen bekommen die Kultur je Erntejahr in `plot_crops` (`season`, `crop_eppo_code`, `crop_name`).
- `plot_parcels` hält je Flurstück den Anteil (`share_m2`), Lage, Eigentum/Pacht (`owned`), ZGM-Lieferung (`cooperative_delivery`) und die Schnittgeometrie von Schlag und Flurstück. So lässt sich jeder Schlag auf Flurstücksebene anzeigen.
- Ohne gezeichneten Umriss deckt ein neuer Schlag seine Flurstücke ganz ab. Gehört nur ein Teil eines Flurstücks dazu, wird `geometry_needs_review` gesetzt, bis der Umriss nachgezeichnet ist.
- Umriss-Korrekturen und Änderungen der Flurstücksliste ändern den aktuellen Zeitraum. Rodung, Neupflanzung oder eine tatsächlich geänderte Fläche starten über „Neuer Zeitraum“ einen Nachfolger (`predecessor_id`); der Vorgänger erhält `valid_to` am Vortag.
- Flächen werden vom Server in EPSG:25832 berechnet. Entfernte Flurstücke werden deaktiviert (`active = false`), damit die Geräte sie beim Pull verwerfen.
- Saisonkräfte erhalten Schläge, aber keine Flurstücksdaten (§2).
**Folgen:** Alte Buchungen bleiben dem Zeitraum zugeordnet, in dem sie entstanden. Überlappende Schläge sind bis zur Korrektur möglich und werden markiert.

## ADR-022 · Einmalige Übernahme aus Weingut.db (29.10.2026)

**Kontext:** Die bisherigen Schlagdaten liegen in einer SQLite-Datenbank (`Weingut.db`): Einheiten, Flurstücke mit Anteilen, Rebsorten und Zeilendaten. Die Flurstücksnummern sind dort nicht immer amtlich: „5400/0“ steht für 5400, „1230/1“ bis „1230/5“ sind Anteile des Flurstücks 1230.
**Entscheidung:** `python -m app.cli import-weingut` legt Rebsorten und je Einheit einen Weinbau-Schlag an und läuft nur bei leerer Schlagliste. Flurstücke werden über Nummer und amtliche Fläche (2 % Toleranz, bei mehreren Kandidaten der nächstliegende) zugeordnet; mehrere Anteile desselben Flurstücks werden zusammengefasst. Übernommen werden Rebsorte, Unterlage (Schreibweise vereinheitlicht), Pflanzjahr, Zeilenzahl, Stockabstand, Lage, Eigentum und ZGM. Abgelöste Einheiten ohne Flurstücke, Pacht und Verpächter sowie Länge/Breite der Einheiten werden nicht übernommen. Der Zeitraum beginnt mit dem Pflanzjahr.
**Folgen:** Am 29.10.2026 übernommen: 15 Rebsorten, 103 Schläge, 158 Flurstücke, 17 Schläge mit „Umriss prüfen“. Die Weingut.db bleibt unverändert.

## ADR-023 · Karten aus basemap.de, DOP20 und GN250 (29.10.2026)

**Kontext:** Die Karte soll Wege, Straßen und Ortsnamen zeigen und im Weinberg ohne Netz funktionieren. Die Bonitur-App nutzt dieselben Quellen bereits.
**Entscheidung:** Grundkarte basemap.de Web Raster mit Schummerung (BKG, CC BY 4.0) als WMTS; Luftbild DOP20 des LVermGeo RLP (dl-de/by-2.0) als WMS in Kacheln; Ortsnamen aus GN250 (BKG, dl-de/by-2.0) als Datei in der App (`assets/place_names.json`, erzeugt mit `app/tool/fetch_place_names.py`). Auf Android und iOS werden geladene Kacheln im App-Datenordner zwischengespeichert und beim Abmelden mit gelöscht; im Web übernimmt das der Browser-Cache. Die Quellenvermerke stehen auf jeder Karte.
**Folgen:** Beide Lizenzen erlauben Speicherung und Weitergabe mit Quellenangabe; das Vorladen ganzer Gebiete ist damit möglich und folgt mit dem Arbeitsmodus. OpenStreetMap wird vorerst nicht gebraucht.

## ADR-024 · Mittelstamm aus der BVL-PSM-API (29.10.2026)

**Kontext:** Für Spritzplan und Pflanzenschutz-Aufzeichnungen braucht der Betrieb Name, Zulassungsnummer, Zulassungsende und die zugelassenen Anwendungen der eingesetzten Mittel. Das BVL stellt die Zulassungsdatenbank als frei zugängliche REST-Schnittstelle bereit (`psm-api.bvl.bund.de`, Oracle ORDS, Stand monatlich). Rund 2 200 zugelassene und 3 400 abgelaufene Mittel, über 30 000 Anwendungen, 130 000 Auflagen.
**Entscheidung:**
- Der Server lädt die Tabellen in `bvl_products` (je Mittel ein Dokument mit allen Anwendungen, Codes in deutsche Texte aufgelöst), `bvl_crops` (EPPO-Codes mit Kulturgruppen) und `bvl_restrictions` (Auflagentexte). Diese Tabellen liegen nur auf dem Server und werden bei jedem neuen Stand vollständig ersetzt.
- Der API-Prozess prüft jede Nacht um 3 Uhr (Europe/Berlin) die Tabelle STAND und lädt nur bei geändertem Stand neu (etwa 6 Minuten). Ohne geladene Daten läuft der erste Abgleich kurz nach dem Start. Von Hand: `python -m app.cli sync-bvl`.
- Die Betriebsliste `products` enthält nur Mittel, die die Betriebsleitung aufnimmt, und wird auf die Geräte synchronisiert (nicht an Saisonkräfte). Mittel aus dem BVL tragen eine Kopie der Anwendungen für die Kulturen des Betriebs: Weinrebe (`VITVI`) plus die Kulturen der Ackerschläge ab dem laufenden Erntejahr. Eine Anwendung passt, wenn die Kultur selbst oder eine ihrer Kulturgruppen genannt und nicht ausgenommen ist (z. B. Winterweichweizen über Weichweizen).
- Nach jedem Abgleich werden Zulassungsstatus, Zulassungsende, Aufbrauchfrist, Wirkstoffe, Auflagen und Anwendungen der Betriebsliste nachgezogen; nur tatsächlich geänderte Zeilen bekommen eine neue Version. Name und Einheit legt die Betriebsleitung fest.
- Eigene Mittel (Dünger, Sonstiges) werden von Hand angelegt; ein eigenes Pflanzenschutzmittel braucht eine Zulassungsnummer (§8).
**Folgen:** Die Geräte haben alle Angaben für Warnungen zu Zulassung, Aufwand und Wartezeit offline. Für abgelaufene Mittel liefert das BVL keine Anwendungen mehr. Eine neu eingetragene Ackerkultur wirkt sich beim nächsten nächtlichen Abgleich aus (geändert durch ADR-109: sofort). Quellenangabe BVL in der App.

## ADR-025 · Lager als Summe der Buchungen (31.10.2026)

**Kontext:** Der Betrieb hat ein einziges Lager. Zugänge kommen als Gebinde (z. B. 4 Kanister à 5 l), der Verbrauch später aus den Pflanzenschutz-Anwendungen, dazu Inventur, Rückgabe an den Händler und Entsorgung. Gebucht wird auch offline auf dem Tablet.
**Entscheidung:**
- Es gibt keinen gespeicherten Bestand. Der Bestand eines Mittels ist die Summe von `quantity` über alle `stock_movements`, Zugänge positiv, Abgänge negativ. Server und Geräte rechnen gleich.
- Buchungen sind Bewegungsdaten (append-only, Trigger in der Datenbank) und laufen über den normalen Sync. Buchen darf nur `admin` (§2), sehen dürfen alle außer Saisonkräften. Das Web bucht ebenfalls über `sync/push` und liest Bestand und Buchungen über `/admin/stock`.
- Ein Zugang wird als Anzahl × Gebindegröße erfasst; die Größe ist beim Mittel hinterlegt (`products.package_size`) und vorbelegt. Gespeichert werden Anzahl, Größe und die daraus gerechnete Menge (drei Nachkommastellen). Der Preis je Einheit ist optional.
- Inventur: Erfasst wird der gezählte Bestand, gebucht wird der Unterschied zum gebuchten Bestand (`inventory_correction`, mit `counted_quantity`). Stimmt der Bestand, wird nichts gebucht.
- Storno: Gegenbuchung mit gleicher Art, negierter Menge und `corrects_id`. Der Server prüft, dass sie zum Original passt und ein Original nur einmal storniert wird. Eine Neuanlage verweist ebenfalls über `corrects_id` auf das Original.
- Ein negativer Bestand wird angezeigt und gewarnt, aber nicht gesperrt (§8).
**Folgen:** Zwei Geräte können offline gleichzeitig buchen, ohne Konflikt; eine Inventur auf einem Gerät mit altem Stand bucht dann allerdings eine falsche Differenz und muss storniert werden. Mittelkosten (§9) lassen sich später aus Zugängen mit Preis rechnen.

## ADR-026 · Spritzpläne als Planungsdaten, Tankrechner auf dem Gerät (31.10.2026)

**Kontext:** Die Betriebsleitung plant Spritzungen (Datum, Schläge, Mittel mit Aufwand, Wasser, Tank). Die Fahrer brauchen den Plan und die Mengen je Tankfüllung im Weinberg, auch ohne Netz. Ein Plan wird bis zur Spritzung oft noch geändert.
**Entscheidung:**
- `spray_plans` und `spray_plan_items` sind Planungsdaten mit Stammdaten-Charakter: nur `admin` legt sie online an und ändert sie (Versionierung über `version`), die Geräte erhalten sie per Pull, nicht an Saisonkräfte. Entfernte Mittel eines Plans werden deaktiviert; jede Änderung an den Mitteln gibt auch dem Plan eine neue Version. Ein Plan wird über `active = false` gelöscht.
- Der Tankrechner und die Plausibilitätsprüfungen laufen in der App aus den lokalen Daten (Schläge, Mittel mit BVL-Anwendungen, Lagerbestand); der Server speichert keine berechneten Mengen.
- Fläche je Schlag: amtliche Fläche, sonst die gezeichnete; ein behandelter Anteil in Prozent gilt für alle Schläge des Plans (z. B. Unterstockstreifen).
- Das Tankvolumen wird je Plan eingegeben und mit dem Wert des letzten Plans vorbelegt, bis die Maschinenliste (Phase 3) die Spritzen kennt.
- Höchstmenge: größter Aufwand der BVL-Anwendungen, die eine Kultur der gewählten Schläge abdecken, umgerechnet in die Einheit des Mittels (l/ha, ml/ha, kg/ha, g/ha). Bei Ackerschlägen zählt die Kultur des Erntejahres am Plandatum, sonst die des Folgejahres (Erntejahr seit ADR-109: November bis Oktober).
- Status: Entwurf → freigegeben → erledigt, jeweils auch zurück. „Erledigt“ setzt später die Erfassung der Anwendungen.
**Folgen:** Kein Konfliktfall auf den Geräten. Ändert sich eine Fläche oder Zulassung, zeigt der Plan beim nächsten Öffnen die neuen Mengen und Warnungen. Für die Aufzeichnung (§8) zählt nicht der Plan, sondern die erfasste Anwendung.

## ADR-027 · Schlaggruppen (31.10.2026)

**Kontext:** Die Betriebsleitung fasst Schläge zusammen, etwa nach Lage, Sorte oder Spritztour, und will sie im Spritzplan, in der Schlagliste und später bei Aufgaben und Auswertungen als Ganzes auswählen.
**Entscheidung:**
- `plot_groups` (Stammdaten, nur `admin`, online) mit Name (eindeutig ohne Groß-/Kleinschreibung), Farbe und `plot_ids`. Ein Schlag kann in beliebig vielen Gruppen sein. Die Gruppen gehen an alle Rollen, damit Aufgaben (Phase 2) sie nutzen können.
- Die Liste verweist auf Schlag-Zeiträume (ADR-021). Beginnt ein neuer Zeitraum, kommt er automatisch zu den Gruppen des alten; der alte bleibt für Auswertungen enthalten. Die Oberfläche zeigt und wählt nur aktuelle Schläge.
- Automatische Gruppen berechnet die App laufend aus den aktuellen Weinbergen und speichert sie nicht: eine Gruppe je Sorte und „Pflanzung <Jahr>“ für alle Weinberge mit Pflanzjahr im laufenden Jahr (Europe/Berlin; ab 1. Januar die neuen). Sie sind nicht bearbeitbar und stehen überall neben den eigenen Gruppen.
- Eine Gruppe im Spritzplan ist eine Auswahlhilfe: Der Plan speichert die einzelnen Schläge, spätere Änderungen an der Gruppe ändern bestehende Pläne nicht.
**Folgen:** Pläne bleiben nachvollziehbar, auch wenn Gruppen umgebaut werden. Für Aufgaben und Auswertungen je Gruppe genügt dieselbe Tabelle.

## ADR-028 · Pflanzenschutz-Anwendungen mit Verbrauchsbuchung (31.10.2026)

**Kontext:** Jede Anwendung muss mit den Pflichtangaben aus SPEC §8 aufgezeichnet werden, auch ohne Netz im Weinberg. Der Verbrauch soll das Lager mindern, und ein Spritzplan soll erkennen, ob er abgearbeitet ist.
**Entscheidung:**
- `spray_applications` mit `spray_application_plots` und `spray_application_items` sind Bewegungsdaten (Regel 2): Die App erzeugt alle IDs, auch die der Unterpositionen, und schickt die Anwendung als einen Datensatz. Ein Storno spiegelt das Original mit neuen IDs der Unterpositionen; der Server prüft, dass Schläge, Flächen, Kulturen, Mittel und Mengen übereinstimmen.
- Pflicht sind Anwender, Beginn, BBCH-Stadium (zweistellig, immer), je Schlag die behandelte Fläche und die Kultur (EPPO) sowie je Mittel Aufwandmenge und Gesamtmenge. Das Ende ist optional. Ein Pflanzenschutzmittel ohne Zulassungsnummer und ein Ackerschlag ohne Kultur der Saison sperren die Erfassung. Name und Zulassungsnummer des Mittels hält der Server zum Zeitpunkt der Aufzeichnung fest.
- Anwender ist die angemeldete Person; nur `admin` darf eine andere Person (`admin` oder `staff`) eintragen. Saisonkräfte erfassen keinen Pflanzenschutz und sehen keine Anwendungen.
- Vorbelegung aus einem freigegebenen Spritzplan: Schläge ohne gültige Anwendung sind angehakt, Fläche = amtliche (sonst gezeichnete) Fläche × behandelter Anteil, gerundet auf 0,1 m². Die Gesamtmenge je Mittel = Aufwandmenge × Fläche wird berechnet und ist änderbar.
- Je Mittel bucht die App einen Verbrauch (`stock_movements.kind = consumption`, `spray_application_id`) in derselben Transaktion; die Anwendung steht in der Outbox davor. `staff` darf nur Verbrauch zu eigenen Anwendungen buchen. Beim Storno werden die Verbrauchsbuchungen zurückgebucht und auf das Storno verwiesen.
- Ein Plan wird `done`, sobald alle Schläge eine gültige Anwendung haben, und nach einem Storno wieder `released`.
- Plausibilitätswarnungen wie beim Spritzplan, zusätzlich BBCH außerhalb jedes zugelassenen Bereichs der Kultur. Warnungen sperren nicht.
**Folgen:** Die Aufzeichnung ist offline vollständig und unveränderlich; der Export (§8) liest nur diese Tabellen. `machine_id` kommt mit der Maschinenverwaltung (Phase 2).

## ADR-029 · Export der Pflanzenschutz-Aufzeichnungen auf dem Server (31.10.2026)

**Kontext:** Die Aufzeichnungen müssen für Kontrollen und ab 2027 maschinenlesbar vorgelegt werden (§8). Die Betriebsleitung exportiert am Rechner oder Tablet.
**Entscheidung:**
- Der Server erzeugt den Export (`GET /api/v1/admin/spray-applications/export`), nur für `admin` und online. Er hat alle Anwendungen aller Geräte und die Flurstücke; die App müsste beides erst vollständig laden.
- Auswahl: Zeitraum in Kalendertagen (Europe/Berlin, Beginn der Anwendung zählt) und Schläge, leer = alle. Ein gewählter Schlag umfasst auch seine früheren Zeiträume (ADR-021). Gruppen sind in der App nur Auswahlhilfe.
- Eine Zeile je Anwendung, Schlag und Mittel. Stornierte Anwendungen und ihre Stornos fehlen (Entscheidung der Betriebsleitung).
- CSV für deutsches Excel: Semikolon, Dezimalkomma, UTF-8 mit BOM, Zeiten in Berliner Zeit. JSON maschinenlesbar: Zeiten in UTC (ISO 8601), Zahlen als Zahlen, Flächen in m². PDF im Querformat, wahlweise nach Datum oder je Schlag, mit Betriebsname (`FARM_NAME`), Zeitraum und Seitenzahl (reportlab).
- Ein Format für PSM-DOK folgt erst, wenn dessen Importbeschreibung vorliegt. (Seit ADR-076 ist das JSON an PSM-DOK orientiert.)
- Im Browser wird die Datei heruntergeladen, auf Android und iOS über „Teilen“ weitergegeben (share_plus).
**Folgen:** Export geht nur mit Netz. Der Kulturname kommt aus `plot_crops`, für Weinberge fest „Weinrebe“.

## ADR-030 · Arbeitsarten und Maschinen als Stammdaten (31.10.2026)

**Kontext:** Arbeitsgänge, Aufgaben und der GPS-Arbeitsmodus (Phase 2) brauchen Arbeitsarten und Maschinen auf allen Geräten, auch offline. Die Weingut.db enthält 17 Maschinen mit Kaufdaten, aber keine Arbeitsarten.
**Entscheidung:**
- `work_types` und `machines` sind Stammdaten (Regel 4): nur `admin`, nur online, Deaktivieren statt Löschen. Beide gehen per Pull an alle Rollen, auch an Saisonkräfte, die Arbeit erfassen.
- Arbeitsarten haben Namen je Sprache (`name_l10n`, Deutsch Pflicht) und optional einen festen `key` für Arten, auf die der Code verweist (z. B. `plant_protection` für die Aufgabe aus dem Spritzplan). Die Startliste der Betriebsleitung (24 Arten in fünf Bereichen) legt die Migration an; danach ist sie frei änderbar. „Zählt Fläche“ ist aus für Arbeiten ohne Schlagfläche (Werkstatt, Transport).
- Maschinen haben Kaufdatum, Kaufpreis und Nutzungsdauer für die Maschinenkosten (§9). Diese Felder bleiben auf dem Server und gehen nicht an die Geräte.
- Die Maschinen aus der Weingut.db werden einmalig übernommen (`import-machines`, wiederholbar ohne Dubletten). Der Typ fehlt dort und wird nicht geraten: er bleibt leer, bis die Betriebsleitung ihn setzt; die Liste hebt solche Maschinen hervor.
**Folgen:** Wartung und Betriebsstundenstände (`maintenance_items`, `machine_events`) kommen in Phase 3 dazu.

## ADR-031 · Arbeitsgänge für Kolonnen, nachgetragen mit Uhrzeit von–bis (01.11.2026)

**Kontext:** Saisonkräfte arbeiten meist in Kolonnen. Die Stunden trägt die Vorarbeiterin oder der Vorarbeiter für alle ein. Die Betriebsleitung hat entschieden: Alle Personen einer Kolonne bekommen dieselben Zeiten. Im Arbeitsmodus (später) wird live erfasst; nachgetragen wird immer mit Uhrzeit von–bis, nie als reine Dauer. Auch eine Saisonkraft darf eine Kolonne führen, aber nur mit besonderer Befugnis.
**Entscheidung:**
- Ein Eintrag ist eine `work_session` (Bewegungsdaten, Regel 2) mit `crew_user_ids`, Arbeitsart, optional Maschine und Anbaugerät, `source` (`manual`/`gps`) und Notiz. Dazu gehören `work_records` als Unterzeilen: je Person und Schlag ein Arbeitsgang mit `started_at`/`ended_at`. `field_time_s` berechnet der Server aus von–bis; AKh/ha ergibt sich so ohne Umrechnung.
- Der Server prüft: jede Person hat dieselben Schläge und Zeiten, Ende nach Beginn, keine Überschneidung, Sitzung umfasst alle Zeilen; bei Arbeitsarten mit „Zählt Fläche“ ist ein Schlag Pflicht. Teilflächen als Zeilenzahl oder Prozent, sonst voller Schlag (amtliche, sonst gezeichnete Fläche).
- Für andere erfassen dürfen `admin` und `staff` immer, `seasonal` nur mit `users.can_lead_crew` (Schalter „Darf Kolonne führen“ in der Benutzerverwaltung). Wird die Befugnis erteilt, schickt der Server alle Benutzer neu an die Geräte, damit die Person ihre Kolonne auswählen kann.
- Sichtbarkeit: Saisonkräfte sehen Einträge, in denen sie mitgearbeitet oder die sie erfasst haben; Arbeitsgänge nur die eigenen und die aller Einträge, die sie selbst erfasst haben.
- Korrektur nur als Storno des ganzen Eintrags plus Neuerfassung. Stornieren dürfen die erfassende Person und `admin`.
**Folgen:** Aufgaben (`task_id`) und der GPS-Arbeitsmodus bauen auf `work_sessions` auf; eine Kolonne kann dann auch eine Aufgabe gemeinsam starten. Wegzeit ist bei nachgetragener Arbeit 0. Im Web sehen Nicht-Admins noch keine Arbeitsarten (Admin-API); Arbeitserfassung im Web ist bisher für `admin` gedacht.

## ADR-032 · Aufgaben, Fortschritt je Schlag und Live-Erfassung ohne GPS (01.11.2026)

**Kontext:** Die Betriebsleitung plant Aufgaben und weist sie zu; eine Kolonne soll eine Aufgabe gemeinsam starten können. Entscheidungen der Betriebsleitung: Ein Schlag ist fertig, wenn Arbeit zur Aufgabe auf der ganzen Fläche erfasst ist, zusätzlich kann man von Hand abhaken. Aufgaben starten dürfen Zugewiesene sowie Betriebsleitung und feste Mitarbeiter immer. Schon vor dem GPS-Modus gibt es einen Live-Modus mit Start/Stopp. Die Aufgabe aus einem Spritzplan wird niemandem fest zugewiesen.
**Entscheidung:**
- `tasks` sind Planungsdaten mit Stammdaten-Charakter (nur `admin`, online, `version`). `task_events` (`started`, `plot_done`, `comment`, `done`, `cancelled`) sind Bewegungsdaten von den Geräten; Abhaken zurücknehmen und Wiederöffnen sind Stornos. `done` und `cancelled` setzt nur `admin`.
- Der Stand wird nie gespeichert, sondern auf dem Gerät abgeleitet: je Schlag „fertig“ durch Arbeit zur Aufgabe mit voller Fläche, durch eine PSM-Anwendung des zugehörigen Spritzplans oder durch Abhaken; „begonnen“ bei Teilfläche. Teilflächen mehrerer Einträge zählen zusammen (Zeilen gegen die Zeilenzahl des Schlags, Anteile bis 100 %); jede Zeile wird dabei einmal gezählt, auch wenn sie von beiden Seiten bearbeitet wird (Entscheidung der Betriebsleitung, 01.11.2026). Die Aufgabe ist erledigt, wenn alle Schläge fertig sind oder `admin` sie erledigt; `cancelled` geht vor.
- `work_sessions` und `work_records` bekommen `task_id`. Saisonkräfte dürfen nur zu Aufgaben erfassen, denen sie zugewiesen sind.
- Aufgaben und Ereignisse gehen an alle Geräte; die App zeigt Saisonkräften nur ihre Aufgaben. Ein Filter im Sync würde Geräte von nachträglich zugewiesenen oder entfernten Personen mit veralteten Daten zurücklassen, weil Zeilen unterhalb des Cursors nicht erneut gesendet werden. Aufgaben enthalten weder Kosten noch Namen.
- Ein freigegebener (oder erledigter) Spritzplan hat genau eine Aufgabe „Pflanzenschutz“ (`spray_plan_id`, Arbeitsart `plant_protection`). Schläge und Datum folgen dem Plan; zurück auf Entwurf oder gelöscht deaktiviert sie. Erledigt wird sie über die Anwendungen.
- Live-Modus (`source = live`, nur Mobil): Start mit Kolonne, Arbeitsart, Maschine und optional Aufgabe; Tippen beim Schlagwechsel, Pause, Beenden. Der Stand liegt lokal und übersteht einen Neustart. Am Ende prüft die Person je Schlag die Fläche (ganz, Zeilen, Prozent) und speichert einen normalen Arbeitseintrag. Abschnitte unter einer Minute fallen weg. Der GPS-Modus ersetzt später das Tippen beim Schlagwechsel.
**Folgen:** Wer eine Zeile von beiden Seiten getrennt einträgt, macht den Schlag zu früh fertig; das Abhaken lässt sich dann nicht rückgängig machen, nur der Eintrag stornieren. Im Web gibt es keinen Live-Modus.

---

## ADR-033 · GPS-Zuordnung je Schlag mit Verzögerung und geteilter Zeit (01.11.2026)

**Kontext:** Aus GPS-Punkten sollen Arbeitsgänge je Schlag entstehen. Wünsche der Betriebsleitung: eine kurze Verzögerung beim Hinein- und Herausfahren, und mehrere Schläge gleichzeitig (Grenzzeile). Entscheidungen: gemeinsame Zeit zu gleichen Teilen; hinein nach mindestens 15 s und 3 gültigen Punkten am Stück, Beginn rückwirkend; heraus nach 30 s ohne Punkt im Schlag, Ende mit dem letzten Punkt; die Werte sollen später auf dem Server einstellbar sein.
**Entscheidung:**
- Die Zuordnung ist reine Dart-Logik ohne Standortpaket (`app/lib/work/gps_assignment.dart`). Sie läuft schrittweise (`add`, `activePlots`, `finish`) und ist ohne Gerät testbar.
- Die Projektion nach EPSG:25832 rechnet die App selbst (Krüger-Reihe, GRS80, `app/lib/core/utm.dart`), geprüft gegen PostGIS auf den Zentimeter. Polygone mit Löchern, Puffer als Abstand zum Rand, Rasterindex mit 200 m.
- Ein Zustandsautomat je Schlag statt einem je Sitzung, damit Schläge sich überschneiden dürfen.
- Feldzeit: Jedes Zeitstück wird zu gleichen Teilen auf die gerade aktiven Schläge verteilt. Wegzeit: Lücke ohne aktiven Schlag, verteilt auf die danach beginnenden Schläge.
- Server: `work_records` nehmen `field_time_s` und `transit_time_s` vom Gerät an. Ohne Angabe ist die Feldzeit die Dauer, und außer bei `gps` muss sie das auch sein. Überschneidungen sind nur bei `gps` erlaubt. Bei `gps` müssen die Arbeitsgänge nur innerhalb der Sitzung liegen, weil Start und Stopp meist am Hof sind. Dazu kommen Obergrenzen für Feldzeit und Summe.
- Parameter in `GpsParams` mit JSON-Form für die spätere Verteilung per Sync.
**Folgen:** Bei Überschneidungen ist die Summe der Arbeitsgang-Dauern größer als die Arbeitszeit. Auswertungen müssen deshalb `field_time_s` summieren, nicht `ended_at − started_at`. Offen bleiben die Anbindung an ein Standortpaket (nach dem Geräte-Prototyp), das Ersetzen des Tippens im Live-Modus und die Server-Einstellung der Parameter.

---

## ADR-034 · Auswertungen und Kostenrechnung (01.11.2026)

**Kontext:** SPEC §9 verlangt Kennzahlen und Kosten. Entscheidungen der Betriebsleitung: Maschinensatz von Hand oder aus dem Kaufpreis berechnet; Wegzeit in den Kosten umschaltbar; Zeitraum ist die Saison November bis Oktober; Tabellen, CSV und Diagramme.
**Entscheidung:**
- `cost_rates` als Stammdaten nur für `admin`, nie per Sync auf die Geräte. Ein Satz gilt ab `valid_from`; ein neuer Satz ist eine neue Zeile. Je Gegenstand und Tag gibt es nur einen aktiven Satz. Die Person geht der Rolle vor.
- Maschinensatz: eingetragener Satz, sonst `purchase_price / service_life_years / annual_hours` (neues Feld `machines.annual_hours`). Das ist nur die Abschreibung; wer Diesel und Reparatur mitrechnen will, trägt einen Satz ein (z. B. KTBL).
- Die Saison heißt nach dem Jahrgang (Annahme, der Betriebsleitung so mitgeteilt).
- `GET /admin/reports` rechnet bei jedem Aufruf aus den Bewegungsdaten Zeilen je Schlag und Arbeitsart (Arbeit), je Maschine, Schlag und Arbeitsart (Maschinen) sowie je Schlag und Mittel (Material). Die App fasst sie zu den Ansichten zusammen und erzeugt die CSV. So bleibt der Server einfach, und jede Ansicht hat dieselbe Grundlage.
- Keine Werte je Person, nur Summen (Zweckbindung, SPEC §12).
- Materialpreis: gleitender Durchschnitt über die Lagerbuchungen. Einkäufe mit Preis ändern ihn, alle anderen Buchungen nur den Bestand.
- Diagramme als einfache Balken mit Flutter-Bordmitteln, ohne neues Paket.
**Folgen:** Bei großen Datenmengen wird die Berechnung langsamer; für einen Betrieb dieser Größe reicht das. Die Rolle einer Person hat keine Historie. Ändert sich die Rolle, gilt rückwirkend der Satz der neuen Rolle, außer die Person hat einen eigenen Satz.


---

## ADR-035 · GPS im Live-Modus mit freiem Standortpaket (01.11.2026)

**Kontext:** Offen war, ob ein kommerzielles Komplettpaket oder eine Lösung mit freien Paketen den Standort im Hintergrund erfasst. Entscheidung der Betriebsleitung: freies Paket.
**Entscheidung:**
- `geolocator` (14.0.1). Android: Foreground Service mit sichtbarer Benachrichtigung (Text aus den ARB-Dateien in der Sprache der Person). iOS: Hintergrund-Standort für eine im Vordergrund gestartete Sitzung, mit blauer Anzeige (`UIBackgroundModes: location`). Die Berechtigung „Beim Verwenden“ reicht, „Immer“ wird nicht verlangt. Das Paket steckt hinter `LocationSource`, damit die Logik ohne Gerät testbar bleibt.
- GPS ist eine Option des Live-Modus. Standard ist an für Arbeitsarten mit Fläche. Erfasst wird nur, solange die Arbeit läuft, nicht in Pausen (Regel 6). Die Schläge kommen aus der Zuordnung (ADR-033); das Tippen beim Schlagwechsel entfällt. Am Ende prüft die Person die erkannten Schläge, setzt bei Bedarf eine Teilfläche und speichert einen Eintrag mit `source = gps`. Er läuft von Start bis Stopp, und Pausen zählen nicht als Wegzeit.
- Rohpunkte liegen bis zum Speichern in `local_track_points`. Danach gehen sie hinter dem Eintrag in Paketen zu höchstens 1000 Punkten in die Outbox (`track_chunks`) und werden auf dem Gerät gelöscht; beim Verwerfen ebenso. Pakete statt Einzelpunkte, weil sonst bei 5 s Abstand Tausende Sync-Zeilen am Tag entstünden. Abweichung von SPEC §4 (`track_points`).
- `track_chunks` auf dem Server: nur Push, nie Pull. Lesen darf nur `admin` (`GET /admin/work-sessions/{id}/track`). Nicht append-only, weil eine nächtliche Aufgabe die Pakete nach `TRACK_RETENTION_DAYS` (Standard 90) löscht (§12).
- GPS-Parameter in `farm_settings` (Schlüssel `gps`, JSON). `admin` ändert sie online in „GPS-Einstellungen“, die Geräte bekommen sie per Sync; ohne Eintrag gelten die Standardwerte. Dazu gehören auch die Aufnahmeintervalle (5 s / 3 m).
**Folgen:** Manche Android-Hersteller beenden Apps trotz Foreground Service im Energiesparmodus. Das zeigt erst der Gerätetest (Tablet P25L, iPhone); falls nötig, wird das kommerzielle Paket neu bewertet. Die Betriebsleitung sieht die Spur online im Arbeitseintrag auf der Karte, mit Start, Ende und den bearbeiteten Schlägen, solange die Löschfrist sie aufbewahrt.

---

## ADR-036 · Laufende Arbeit auf der Karte (01.11.2026)

**Kontext:** Wunsch der Betriebsleitung: Nach dem Start (Arbeitsart, Kolonne, Maschinen, GPS ja/nein) ist man „in der Arbeit“, und zwar auf der Karte. Dort wird der bearbeitete Wingert gewählt oder per GPS erkannt.
**Entscheidung:**
- Der Live-Bildschirm zeigt während der Arbeit die Karte mit allen Schlägen. Hervorgehoben sind der aktuelle Schlag (blau), die schon bearbeiteten (weiß) und die offenen Schläge der Aufgabe (gelb). Oben stehen Zeit, Schlag und GPS-Stand, unten Pause/Weiter, Liste, Unterwegs und Beenden. Mit GPS kommt der eigene Standort dazu, und die Karte folgt ihm, bis man sie verschiebt.
- Ohne GPS: Antippen eines Schlags beginnt dort die Arbeit. „Unterwegs“ beendet sie ohne neuen Schlag. Beim Start wird kein Schlag mehr abgefragt.
- Bei Arbeiten mit Fläche ist die Zeit ohne Schlag die Wegzeit zum nächsten Schlag (`transit_time_s`), wie beim GPS. Ein Weg nach dem letzten Schlag fällt weg. Der Eintrag läuft von Start bis Stopp. Der Server verlangt deshalb auch bei `source = live` nur, dass die Arbeitsgänge innerhalb der Sitzung liegen; die Feldzeit bleibt die Dauer.
- Beim Beenden bleibt die Prüfliste mit Teilflächen wie bisher.
**Folgen:** Kleine Schläge sind auf der Karte schwer zu treffen; dafür gibt es die Liste.

## ADR-037 · Produktionssetup auf dem Heimserver (01.11.2026)

**Kontext:** Bisher läuft der Server mit der Entwicklungs-Konfiguration auf dem iMac. Die Web-Oberfläche wird dabei als Ordner aus `app/build/web` eingebunden, die Sicherung ist nur ein Platzhalter. Für den Echtbetrieb soll ein Ubuntu-Heimserver mit Docker Compose dienen, von außen nur über den Cloudflare Tunnel erreichbar.
**Entscheidung:**
- Eigene Datei `infra/docker-compose.prod.yml` (Projektname `schlagkartei-prod`); `infra/docker-compose.yml` bleibt für die Entwicklung. Alle Dienste mit `restart: unless-stopped` und Healthcheck, benannte Volumes für Datenbank und Fotos, keine Ports nach außen, die API nur unter `127.0.0.1:${API_PORT}`. `cloudflared` gehört fest dazu, nicht über ein Profil.
- Die Web-Oberfläche wird weiter von der API ausgeliefert (gleicher Origin, ADR-013), aber in das Image eingebaut: `infra/Dockerfile.prod` baut sie mit Flutter in derselben Version wie CI (3.47.7, aus dem Git-Tag, weil es kein offizielles Image dieser Version gibt). Caddy entfällt weiter.
- Migrationen laufen beim Start der API; den ersten Admin legt `python -m app.cli create-admin` an.
- `infra/deploy.sh` holt den Stand, baut, startet, wartet auf die API und räumt alte Images auf. `infra/backup.sh` erstellt einen `pg_dump` und sichert ihn mit dem Fotovolume per restic (Container `restic/restic:0.18.1`) verschlüsselt an ein externes Ziel. Alte Stände werden nach Tagen, Wochen, Monaten und Jahren ausgedünnt, eine Stichprobe wird geprüft.
- Die Mobil-Apps bekommen `SERVER_URL` per `--dart-define`. Ist sie gesetzt, akzeptieren sie nur Anmelde-Codes dieses Servers, damit ein fremder QR-Code ein Gerät nicht an einen anderen Server anmelden kann. Das Web ignoriert die Angabe.
**Folgen:** Der erste Bau auf dem Server dauert wegen Flutter länger und braucht Netz zu GitHub. Beide Rechner nutzen denselben Tunnel-Token: Beim Umzug muss der Tunnel auf dem iMac zuerst angehalten werden (`docs/BETRIEB.md`). Das Fotovolume ist vorbereitet, Fotos selbst kommen mit den Meldungen. Den restic-Schlüssel muss die Betriebsleitung außerhalb des Servers aufbewahren.
## ADR-038 · Meldungen (01.11.2026)

**Kontext:** Phase 3 bringt Meldungen zu Krankheiten, Schädlingen, Schäden und Anlagenmängeln. Entscheidungen der Betriebsleitung: Meldungen sind freiwillige Hinweise, wenn man etwas sieht, auch während einer laufenden Arbeit. Sie sind unabhängig von der Bonitur-App, die für die Genossenschaft arbeitet. Je Kategorie gibt es eine feste Liste von Unterarten, die die Betriebsleitung pflegt, dazu Freitext. Die Stärke wird als Stufe 0–5 erfasst, dazu optional der Befall in %. Admin und feste Mitarbeiter sehen alle Meldungen und setzen den Status; Saisonkräfte sehen nur ihre eigenen. Die Position wird auf der Karte getippt, nie per GPS; Regel 6 bleibt unverändert.
**Entscheidung:**
- Tabellen `alert_subtypes` (Stammdaten, Startliste per Migration), `alerts`, `alert_events` (`seen`, `resolved`, `comment`) und `alert_photos`. Die letzten drei sind Bewegungsdaten (Regel 2): Korrektur per Storno, Status aus den Ereignissen abgeleitet. Erfassen dürfen alle Rollen, auch offline.
- Die Position wird als `lat`/`lon` (EPSG:4326) statt als PostGIS-Punkt gespeichert. So bleibt der Push-Vergleich für Duplikate generisch. Eine Meldung braucht eine Position oder einen Schlag.
- Saisonkräfte bekommen per Pull nur ihre eigenen Meldungen samt Ereignissen und Fotos. Der Filter ist stabil, weil sich der Ersteller nie ändert.
- Fotos: Zuerst kommt die Beschreibung (SHA-256, Größe, Maße) per Sync, danach die JPEG-Datei als Rohdaten per `PUT /api/v1/alert-photos/{id}/content` statt Multipart. Damit braucht es kein Zusatzpaket. Der Server prüft Größe, Prüfsumme und JPEG-Kennung und legt die Datei einmal je SHA-256 unter `PHOTO_DIR` ab. Fotos hochladen darf die erfassende Person oder `admin`.
- Das Web liest `GET /api/v1/alerts` und schreibt Ereignisse per Sync-Push (ADR-013).
**Folgen:** Eine Meldung hat keine Verbindung zum Arbeitseintrag; der Eintrag entsteht erst beim Beenden. Fotos im Fotovolume werden mit der Sicherung erfasst (ADR-037).

---

## ADR-039 · Maschinen: Betriebsstunden, Wartung, Defekte (02.11.2026)

**Kontext:** Phase 3 bringt die Pflege der Maschinen. Entscheidungen der Betriebsleitung:
- Betriebsstunden ergeben sich aus dem zuletzt abgelesenen Zählerstand plus den Stunden aus den Arbeitseinträgen danach.
- Zählerstände und Defekte darf jeder melden, auch Saisonkräfte. Erledigte Wartungen und behobene Defekte tragen nur Betriebsleitung und feste Mitarbeiter ein.
- Ist eine Maschine mit offenem Defekt gewählt, warnt die App beim Arbeitsstart, sperrt aber nicht.
- Defekte können wie Hinweise Fotos haben.

**Entscheidung:**
- `maintenance_items` sind Stammdaten (nur `admin`, online). Jeder Punkt hat Titel und Intervall in Stunden und/oder Tagen. Saisonkräfte bekommen sie nicht.
- `machine_events` sind Bewegungsdaten (Regel 2) mit den Arten `hour_meter_reading` (Stunden Pflicht), `maintenance_done` (Wartungspunkt Pflicht, Stunden freiwillig), `defect` (Beschreibung Pflicht) und `defect_resolved` (Verweis `defect_id`). Je Defekt gibt es höchstens eine gültige Behebung. Eine versehentliche Behebung wird storniert, dann ist der Defekt wieder offen.
- Maschinenereignisse sind keine personenbezogenen Daten über die Arbeit. Alle Rollen bekommen sie, damit die Warnung beim Arbeitsstart auch bei Saisonkräften offline funktioniert.
- `machine_event_photos` funktionieren wie `alert_photos`: Beschreibung per Sync, Datei per `PUT /api/v1/machine-event-photos/{id}/content`. Das Ablegen der Dateien teilen sich beide Fotoarten (`app/photos.py`, gleiches `PHOTO_DIR`). Fotos gibt es nur an Defekten.
- **Stunden** rechnet die App aus den lokalen Daten:
  - Grundlage ist der letzte gültige Zählerstand. Eine Wartung mit eingetragenen Stunden zählt dabei auch als Zählerstand. Dazu kommen Feld- und Wegzeit aller nicht stornierten Arbeitseinträge mit dieser Maschine als Schlepper oder Anbaugerät, die danach begonnen haben. Gezählt wird einmal je Eintrag, nicht je Person (wie §9).
  - Ohne Zählerstand gilt `hour_meter_start` (sonst 0) plus alle Einträge.
  - Stunden und Fälligkeiten sehen nur `admin` und `staff`, denn nur sie haben alle Arbeitseinträge.
- **Fälligkeit:** Maßgeblich ist die letzte gültige Wartung des Punkts, mit ihren Stunden (eingetragen oder errechnet) und ihrem Datum. Fällig ist der Punkt, sobald Stunden- oder Tagesintervall erreicht ist. „Bald fällig“ heißt: höchstens 10 % des Stundenintervalls oder 14 Tage übrig. Ein nie gewarteter Punkt gilt als „noch nicht eingetragen“.

**Folgen:**
- Keine Benachrichtigungen. Fälliges zeigt die App in der Maschinenliste (Menü „Maschinen“, für alle Rollen). Die Betriebsleitung legt dort die Wartungspunkte an; die Stammdaten der Maschinen erreicht sie über die Liste.
- Arbeitseinträge ohne Maschine zählen nicht. Ein später eingetragener Zählerstand überholt die Schätzung.

---

## ADR-040 · UI-Sprachen Polnisch und Rumänisch, Sprache selbst umstellbar (02.11.2026)

**Kontext:** ADR-009 hat weitere Sprachen auf Phase 3 verschoben; SPEC §13 hatte die Auswahl offen. Die Betriebsleitung hat entschieden:
- Zusätzlich zu Deutsch und Englisch gibt es Polnisch und Rumänisch.
- Die Betriebsleitung legt die Sprache beim Anlegen einer Person fest; die Person kann sie danach im Menü selbst ändern.

**Entscheidung:**
- Die Sprachliste ist fest: `de`, `en`, `pl`, `ro` (Server: `Language`, App: `uiLanguages`). Andere Werte lehnt die API ab. Sprachnamen stehen in ihrer eigenen Sprache („Polski“, „Română“).
- `PUT /api/v1/auth/me/language` ändert die eigene Sprache, für jede Rolle. Das ist eine Ausnahme von Regel 4 (Personen sind Stammdaten), weil es nur die eigene Anzeige betrifft. Der Aufruf braucht Netz; ohne Netz sagt die App das und lässt alles, wie es ist.
- Die App speichert die neue Sprache in der Sitzung auf dem Gerät, ohne den Refresh-Token anzufassen (er kann inzwischen rotiert sein). Beim Start fragt sie im Hintergrund `/auth/me` ab und übernimmt eine von der Betriebsleitung geänderte Sprache.
- Die Übersetzungen sind vollständig (Prüfung per Test); Deutsch bleibt Referenz und Fallback. Polnisch nutzt die in Apps übliche direkte Anrede, Rumänisch die höfliche Form („dumneavoastră“).
- Die Startlisten der Arbeitsarten und der Hinweis-Auswahl bekommen per Migration `0017` polnische und rumänische Namen, nur bei Einträgen, die noch so heißen wie in der Startliste und keine eigenen Namen in diesen Sprachen haben. Die Pflegedialoge haben je Sprache ein Namensfeld.

**Folgen:**
- Die Übersetzungen hat Claude erstellt. Fachbegriffe (Schaderreger, Arbeitsarten) sollte eine Person mit der Muttersprache gegenlesen.
- Die iOS-Berechtigungstexte (Standort, Kamera, Fotos) bleiben deutsch; Android zeigt seine Systemdialoge ohnehin in der Gerätesprache.
- Neue Texte brauchen ab jetzt Einträge in allen vier ARB-Dateien, sonst schlägt der Test fehl.

---

## ADR-041 · Export mit Menge je Schlag, Wirkstoffen, Bienen und Betriebsdaten; Testphase entfernen (02.11.2026)

**Kontext:** Bei der Durchsicht des Exports hat die Betriebsleitung festgelegt:
- In der Spalte „Menge“ steht die Menge des einzelnen Weinbergs, nicht die der ganzen Anwendung.
- Die Wassermenge muss nicht im Export stehen.
- Dazu kommen Wirkstoffe, Bienengefährdung, Anschrift des Betriebs und Betriebsnummer.
- Der Anwendungsbereich ist immer „Freiland“.
Vor dem Echtbetrieb sollen alle Buchungen und Testpersonen weg.

**Entscheidung:**
- **Menge je Schlag** = Gesamtmenge des Mittels × behandelte Fläche des Schlags ÷ behandelte Fläche aller Schläge der Anwendung. Ohne Änderung der Gesamtmenge ist das genau Aufwand × Fläche; eine von Hand geänderte Gesamtmenge wird nach Fläche verteilt.
- **Wirkstoffe** kommen aus den BVL-Daten des Mittels („Schwefel 800 g/kg“). **Bienengefährdung** B1 bis B4 wird aus den Texten der BVL-Auflagen des Mittels und seiner Anwendungen gelesen („… eingestuft (B1)“, Auflagen NB661x bis NB664x). Eigene Mittel ohne BVL-Daten haben beide Felder leer.
- **Betriebsdaten** (Name, Anschrift, Betriebsnummer) sind Stammdaten der Betriebsleitung in `farm_settings` unter dem Schlüssel `farm`, gepflegt online auf der Seite „Betrieb“ (`/api/v1/admin/settings/farm`, Versionsprüfung wie bei GPS). Ohne Eintrag gilt `FARM_NAME` aus der Konfiguration. Das PDF zeigt sie im Kopf, CSV und JSON je Datei bzw. Zeile.
- **Anwendungsbereich** ist eine feste Spalte „Freiland“; im PDF steht er einmal im Kopf.
- **Testphase entfernen:** `python -m app.cli purge-test-data` zählt ohne `--confirm` nur. Mit `--confirm` löscht der Befehl in einer Transaktion alle Bewegungsdaten, Pläne und Aufgaben, alle Geräte, Anmeldecodes und Anmeldeprotokolle sowie alle Personen außer der Betriebsleitung (mit ihren Stundensätzen). Danach entfernt er alle Fotodateien. Die Sperre gegen Löschen (Trigger `*_append_only`) wird nur innerhalb dieser Transaktion aufgehoben. Das ist die einzige Ausnahme von Regel 2. Sie ist nur für den Übergang in den Echtbetrieb gedacht und nur nach einer Sicherung erlaubt.

**Folgen:**
- Alle Geräte verlieren beim Entfernen der Testphase den Zugang und löschen ihre lokalen Daten. Sie werden danach neu per QR-Code angemeldet; die Betriebsleitung meldet sich im Web neu an.
- Stammdaten bleiben: Schläge, Mittel, Maschinen und Wartungspunkte, Arbeitsarten, Hinweis-Auswahl, Stundensätze der Rollen und Maschinen, Einstellungen.

---

## ADR-042 · Aussehen nach Apples Gestaltungsregeln, neue Navigation (02.11.2026)

**Kontext:** Die Betriebsleitung möchte, dass die App aussieht und sich bedient wie eine Apple-App (Human Interface Guidelines), auf allen Geräten gleich. Das Weingrün des Betriebs bleibt. Bisher gab es eine Material-Leiste unten mit wechselnden Reitern und ein Menü oben rechts.

**Entscheidung:**
- **Ein Erscheinungsbild für alle Geräte** in `lib/ui/theme.dart` (`AppTheme`): Apples Systemfarben für Hintergrund, gruppierte Flächen und Trennlinien, Weingrün (`#4F7A22`, dunkel `#8FC35A`) als Akzentfarbe, hell und dunkel nach Geräteeinstellung. Knöpfe als Pillen, Eingabefelder ohne Rahmen, Titel mittig.
- **Schrift:** Auf iPhone und iPad die Systemschrift (SF Pro). Sie darf nicht mitgeliefert werden; Android und Web bekommen deshalb **Inter** (SIL Open Font License 1.1, Lizenztext in `app/assets/fonts/Inter-LICENSE.txt`), die SF Pro sehr nahe kommt.
- **Navigation am Handy:** eine schwebende, durchscheinende Reiterleiste mit höchstens fünf Reitern: Schläge · Arbeit · Pflanzenschutz · Hinweise · Mehr (bis 02.12.2026 hieß der Reiter „Spritzen“; zu lange Beschriftungen werden verkleinert statt abgeschnitten). Saisonkräfte sehen „Pflanzenschutz“ nicht. Pflanzenschutz bündelt Pläne, Anwendungen und Mittel über einen Umschalter oben. Alles Übrige (Maschinen, Auswertungen, Verwaltung, Sprache, Abmelden) steht unter „Mehr“ wie in den iOS-Einstellungen. Die Leiste erscheint nur auf den Startseiten der Reiter und verschwindet bei offener Tastatur.
- **Navigation auf Tablet quer und im Web** (ab 900 Punkten Breite): Seitenleiste links mit allen Bereichen in Gruppen.
- Bereiche, Reiter und Rechte stehen an einer Stelle (`lib/ui/shell/destinations.dart`); der Rahmen ist eine `ShellRoute` um alle angemeldeten Seiten (`lib/ui/shell/app_shell.dart`).

**Folgen:**
- **Listen und Detailseiten** (`lib/ui/widgets/`): Jede Hauptliste hat einen großen Titel, der beim Scrollen in die Leiste wandert (`AppPage`). Einträge stehen in weißen Blöcken auf grauem Grund (`GroupedList`, `InsetGroup`), Detailseiten zeigen ihre Angaben als Zeilen „Bezeichnung – Wert“ (`FactGroup`). „Neu“ sitzt als Plus oben rechts statt als schwebender Knopf.
- **Wischen zum Stornieren:** Anwendungen, Arbeitseinträge, Lagerbuchungen und Maschinen-Ereignisse lassen sich in der Liste nach links wischen. Es erscheint dieselbe Rückfrage wie auf der Detailseite, danach wird ein Storno gebucht; der Eintrag bleibt sichtbar (Regel 2).
- **Eingaben als Blätter** (`lib/ui/widgets/sheet.dart`): Formulare und Auswahllisten fahren am Handy als Blatt von unten hoch, mit „Abbrechen“ links, Titel in der Mitte und „Speichern“ rechts. Weitere Knöpfe wie „Löschen“ stehen rot unter dem Formular. Ab 700 Punkten Breite (Tablet, Web) öffnen sie als Karte in der Mitte wie am iPad. Kurze Rückfragen („Stornieren?“) bleiben kleine Fenster, auf Apple-Geräten als Apple-Rückfrage; löschende oder stornierende Antworten sind rot.
- **Apple-Bedienelemente auf Apple-Geräten:** Schalter und Datums-/Zeitauswahl (Drehräder mit „Fertig“) erscheinen auf iPhone und iPad im Apple-Stil, auf Android und im Web wie bisher. Zeiten immer im 24-Stunden-Format.
- **Karten mit Glas-Knöpfen** (`lib/ui/widgets/glass.dart`): Knöpfe über der Karte sind durchscheinend und verschwommen wie die Reiterleiste. Karte/Luftbild wählt man oben rechts, darunter stehen weitere Knöpfe der Seite (Flurstücke zeigen, auf mich zentrieren). Die Karte reicht bis an den Rand, ihre Knöpfe und die Quellenangabe bleiben frei von Reiterleiste und Bildschirmrand.
- **Laufende Arbeit über den ganzen Bildschirm:** oben Zurück und eine Statuszeile (Schlag, Arbeitsart, GPS, Zeit), unten drei große Knöpfe Pause/Weiter · Hinweis · Beenden (Beenden in kräftigem Rot), ohne GPS zusätzlich Liste und Unterwegs. Groß genug für Handschuhe. „Verwerfen“ liegt im Menü „…“, damit es nicht aus Versehen getroffen wird. Zurück lässt die Arbeit weiterlaufen.
- **Lesbare Breite auf Tablet und im Web** (`lib/ui/widgets/readable.dart`): Listen, Detailseiten und Formulare sind höchstens 720 Punkte breit und stehen in der Mitte, der große Titel bündig darüber. Gescrollt wird trotzdem über die ganze Breite. Karten und die Tabellen der Auswertungen nutzen weiter die volle Breite.
- **Eigenes App-Symbol:** weiße Traube mit Weinblatt auf Weingrün, erzeugt von `app/tool/make_icon.py` für iOS, Android (auch als adaptives Symbol) und Web.
- Wer zuerst die Material-Optik gewohnt war, findet Maschinen, Auswertungen und Verwaltung jetzt unter „Mehr“ bzw. in der Seitenleiste.

---

## ADR-043 · Personen deaktivieren und löschen (03.11.2026)

**Kontext:** In der App gab es keinen Knopf, um eine Person zu deaktivieren oder zu löschen, etwa das Testkonto „Smoke Admin“. Der Server konnte schon deaktivieren. Ein echtes Entfernen der Zeile ginge nicht gut: Arbeitseinträge, Spritz-Anwendungen (Anwender ist Pflichtfeld, Regel 8) und das Anmeldeprotokoll verweisen auf die Person. Außerdem erführen die Geräte über die Synchronisation nichts davon.

**Entscheidung:**
- Auf der Seite einer Person gibt es den Schalter **„Aktiv“**. Beim Ausschalten fragt die App nach, denn alle Geräte der Person werden abgemeldet.
- **„Person löschen“** (rot, mit Rückfrage) setzt `users.deleted_at`, deaktiviert die Person, meldet ihre Geräte ab und gibt den Anmeldenamen frei (Name und Passwort werden geleert). Die Zeile bleibt erhalten, damit alte Einträge ihren Namen behalten. In der Personenliste der Verwaltung erscheint sie nicht mehr, alle Verwaltungsaufrufe für sie antworten mit 404. Das Protokoll vermerkt `user_deleted` mit der löschenden Person.
- Die Geräte erhalten die Person über die normale Synchronisation als inaktiv. Inaktive Personen stehen dort schon heute nicht in der Auswahl für Kolonnen.
- Das eigene Konto kann man weder deaktivieren noch löschen. Der Server lehnt das ab, die App zeigt beides dort nicht an.
- Ein Löschen lässt sich in der App nicht rückgängig machen. Wer doch wieder dabei ist, wird neu angelegt.

**Folgen:** Migration 0018 (`users.deleted_at`, neuer Protokoll-Typ). Neuer Aufruf `DELETE /api/v1/admin/users/{id}`.

---

## ADR-044 · „Wo bin ich?“ auf der Schläge-Karte (03.11.2026)

**Kontext:** Die Betriebsleitung möchte auf der Schläge-Karte sehen, wo sie gerade steht, auch ohne laufende Arbeit. Regel 6 erlaubte GPS bisher nur im aktiven Arbeitsmodus, wegen des Datenschutzes, gerade bei Saisonkräften mit privaten Handys.

**Entscheidung (mit der Betriebsleitung abgestimmt, für alle Rollen):**
- Auf der Schläge-Karte gibt es den Glas-Knopf **„Wo bin ich?“**. Erst ein Tippen schaltet den Standort ein. Die Karte springt einmal dorthin und zeigt einen blauen Punkt mit Genauigkeitskreis.
- Der Standort wird **nur angezeigt**. Er wird weder in der lokalen Datenbank gespeichert noch an den Server geschickt. Er läuft nur, solange die App vorne ist: kein Hintergrund-Standort, keine Benachrichtigung.
- Er geht aus bei erneutem Tippen, beim Verlassen der Karte und sobald die App in den Hintergrund geht.
- Technik: `LocationSource.foregroundPositions()` und `WhereAmI` (`lib/work/where_am_i.dart`). Den blauen Punkt teilen sich die Schläge-Karte und die laufende Arbeit (`lib/map/position_layer.dart`).
- Regel 6 in `CLAUDE.md` nennt diese Ausnahme. Erfasst und gespeichert wird der Standort weiterhin nur während einer gestarteten Arbeitssitzung.

**Folgen:** Der Text der iOS-Standortabfrage erwähnt die Anzeige auf der Karte.

---

## ADR-045 · Abgleich mit der Weingut.db (03.11.2026)

**Kontext:** Die Betriebsleitung pflegt ihre Daten weiter in der eigenen SQLite-Datenbank `Weingut.db` auf dem iMac (Jupyter). Schläge, Rebsorten und Maschinen wurden einmalig übernommen (ADR-022, ADR-030). Seitdem laufen beide Seiten auseinander. Gewünscht ist ein Abgleich in beide Richtungen: Wird auf einer Seite etwas geändert, erscheint auf der anderen ein Hinweis zum Übernehmen.

**Entscheidung (mit der Betriebsleitung abgestimmt):**
- **Beide Seiten sind gleichberechtigt.** Nichts wird ohne Klick übernommen. Abgeglichen werden nur die gemeinsamen Daten: Rebsorten (Name, Farbe), Schläge (Name, Rebsorte, Unterlage, Pflanzjahr, Zeilen, Stockabstand), deren Flurstücke (Anteil, Lage, Eigentum, ZGM) und Maschinen (Name, Kaufdatum, Preis, Nutzungsdauer). Pacht, Verpächter, Ernte, Rechnungen und Kosten gibt es nur in der Weingut.db; Umrisse und Ackerbau nur in der App.
- **Ein Programm auf dem iMac** schickt die Weingut.db jeden Abend um 20 Uhr an den Server (`PUT /admin/weingut/upload`). War der iMac aus, holt es das beim nächsten Start nach. Es meldet sich wie ein Gerät an, mit einer Anmeldung der Betriebsleitung (Plattform `macos`). Die Kopie auf dem Server ist zugleich die Sicherung: 90 Tage im Volume `weingut` und mit restic extern (ADR-037). Zusätzlich sichert das Programm die Datei täglich auf dem iMac, ebenfalls 90 Tage.
- **Verknüpfung:** `weingut_links` merkt sich zu jeder Zeile der Weingut.db (Einheit, Rebsorte, Maschine) ihr Gegenstück in der App. Neue Paare entstehen beim Hochladen automatisch, aber nur, wenn es eindeutig ist: gleicher Name, bei Maschinen zuerst Name und Kaufdatum, bei Schlägen sonst die Mehrheit gemeinsamer Flurstücke. Alles andere wird von Hand verknüpft. Bei Schlägen folgt die Verknüpfung neuen Bewirtschaftungsperioden (ADR-021).
- **Flurstücke** werden je Schlag über Gemarkung und amtliche Nummer verglichen. Mehrere Zeilen in `stück`, die Anteile desselben Flurstücks sind, zählen zusammen, wie bei der Übernahme. Wird ein Flurstück in der Weingut.db einer anderen Einheit zugeordnet, gibt es zwei Hinweise: bei einem Schlag weg, beim anderen dazu.
- **Wer hat geändert?** Jede Verknüpfung hält je Feld den Wert, auf den sich beide zuletzt geeinigt haben (`base`). Weicht nur die Weingut.db davon ab, schlägt der Hinweis „in die App übernehmen“ vor; weicht nur die App ab, „in die Weingut.db schreiben“; weichen beide ab, ist es ein Konflikt mit beiden Werten. Beim allerersten Vergleich fehlt dieser Stand. Unterschiede werden dann nur gezeigt, und die Betriebsleitung wählt.
- **Übernehmen in die App** macht der Server sofort, über dieselben Wege wie die Stammdatenpflege. Ändern sich dabei die Flurstücke, wird der Umriss aus dem Kataster neu gebildet. **Schreiben in die Weingut.db** legt der Server als Auftrag ab (`weingut_ops`). Das Programm auf dem iMac führt ihn aus, legt vorher eine Sicherung an und meldet ihn als erledigt. Erst dann gilt der Wert als geeinigt.
- **Ignorieren** blendet einen Hinweis aus, bis sich einer der beiden Werte wieder ändert. Gelöschte Zeilen werden nie automatisch auf der anderen Seite gelöscht. Es gibt nur den Hinweis und die Möglichkeit, die Verknüpfung zu lösen. In der Weingut.db würde das Löschen eines Flurstücks die Pacht mitlöschen.
- `python -m app.cli weingut-preview --source …` zeigt vorab, was ein Hochladen verknüpfen und melden würde, ohne etwas zu speichern.

**Folgen:** Neue Tabellen `weingut_uploads`, `weingut_links`, `weingut_hints`, `weingut_ops` (Migration 0019). Sie sind nur auf dem Server und werden nicht mit den Geräten synchronisiert. Einstellungen: `WEINGUT_DIR`, `WEINGUT_KEEP_DAYS`. Das Programm auf dem iMac beschreibt ADR-046.

---

## ADR-046 · Programm „Weingut-Abgleich“ auf dem iMac (03.11.2026)

**Kontext:** Für den Abgleich nach ADR-045 braucht es ein Programm auf dem iMac. Es soll die Weingut.db täglich sichern, Fortschritt und Hinweise anzeigen, gewählte Änderungen in die Weingut.db schreiben und Fragen an Claude zu den eigenen Daten beantworten.

**Entscheidung (mit der Betriebsleitung abgestimmt):**
- **Flutter für macOS** in `desktop/`, ohne Sandbox. Das Programm liegt in `/Applications`, mit einer Verknüpfung auf dem Schreibtisch. Ein LaunchAgent (`de.wahl.weingut-abgleich`) startet es bei der Anmeldung unauffällig in der Menüleiste. Schließen blendet nur das Fenster aus. `desktop/install.sh` baut und installiert.
- **Anzeige:** Ein Symbol in der Menüleiste zeigt die Zahl offener Hinweise und einen Statuseintrag. Dazu kommen ein Zähler am Dock-Symbol und eine Mitteilung bei neuen Hinweisen. Das Fenster hat die Bereiche Übersicht (Schritte des Abgleichs, Sicherungen), Hinweise (beide Werte, der zuletzt geeinigte Wert, Auswahl und „Ignorieren“), Fragen an Claude und Einstellungen.
- **Ablauf jeden Abend um 20 Uhr** (einstellbar), nachgeholt beim nächsten Start: Sicherung, Aufträge schreiben, Hochladen, Hinweise holen.
  - Die Sicherung ist eine Kopie mit `VACUUM INTO` im Ordner `Sicherungen` neben der Weingut.db, 90 Kalendertage lang. Sie läuft auch ohne Anmeldung.
  - Vor dem Schreiben gibt es eine zusätzliche Sicherung „vor-Aenderung“. Jeder Auftrag läuft in einer eigenen Transaktion. Zeilen in `stück` werden nie gelöscht, weil an ihnen die Pacht hängt. Was sich nicht eindeutig schreiben lässt, lehnt das Programm mit einer Erklärung ab, etwa ein Flächenwechsel bei mehreren Anteilen eines Flurstücks.
- **Anmeldung** wie ein Gerät, mit einem Anmelde-Code der Betriebsleitung (Plattform `macos`). Die Anmeldung und der Claude-Schlüssel liegen in `~/Library/Application Support/Weingut-Abgleich/settings.json`, nur für den Benutzer lesbar.
- **Fragen an Claude** gehen direkt an die Claude-API (`claude-opus-5-5`) mit dem eigenen Schlüssel der Betriebsleitung. Claude hat zwei Werkzeuge, beide **nur lesend**:
  - `weingut_sql`: eine einzelne SELECT-Abfrage. Die Weingut.db wird schreibgeschützt und mit `query_only` geöffnet.
  - `app_daten`: eine feste Liste von GET-Abfragen der API. Umrisse werden weggelassen.
  - Ergebnisse werden gekürzt.
  - Ist das Modell überlastet, springt die API auf ein anderes Claude-Modell um (`fallbacks: default`).

**Folgen:**
- Die Teile der Daten, die Claude für eine Antwort abfragt, gehen an Anthropic. Das steht in den Einstellungen des Programms. Die Kosten entstehen nach Verbrauch auf dem Konto der Betriebsleitung.
- macOS fragt beim ersten Zugriff, ob das Programm den Schreibtisch-Ordner lesen darf. Nach einem Neubau kann diese Frage wiederkommen, weil das Programm nur lokal signiert ist.

---

## ADR-047 · Arbeit nur abhaken, ohne Zeiten (04.11.2026)

**Kontext:** Manchmal soll eine Arbeit nur als erledigt vermerkt werden, ohne dass die genauen Zeiten bekannt sind. Solche Einträge dürfen die Auswertung nicht verfälschen.

**Entscheidung (mit der Betriebsleitung abgestimmt):**
- Neue Quelle `check` für Arbeitsgänge (`work_sessions`, `work_records`; Migration 0020).
  - Jeder Schlag steht genau einmal darin, als Zeitpunkt (Beginn = Ende) ohne Feld- und Wegzeit.
  - Ein Schlag ist Pflicht. Arbeit ohne Schlag gibt es beim Abhaken nicht.
  - Der Server prüft das beim Hochladen. Jede andere Quelle braucht weiterhin eine Dauer.
- **Im Arbeitsmodus** gibt es beim Start den Schalter „Nur abhaken“.
  - Auf der Karte hakt ein Tippen den Schlag ab, ein zweites Tippen nimmt das zurück. Mehrere Schläge gehen auch über die Liste.
  - Es gibt keine Uhr und kein GPS.
  - Bei „Fertig“ kommt die übliche Prüfung. Dort lässt sich bei Bedarf auch nur ein Teil der Fläche angeben.
  - Gespeichert wird jeder Schlag mit dem Zeitpunkt, zu dem er abgehakt wurde.
- **Beim Eintragen von Hand** gibt es den Schalter „Ohne Zeiten – nur abhaken“. Die Schläge stehen dann auf 12 Uhr des gewählten Tages, damit sie beim richtigen Tag bleiben.
- **Wo abgehakte Arbeit zählt:**
  - Bei Aufgaben zählt sie wie jede andere Arbeit: Ein ganz abgehakter Schlag ist erledigt.
  - Sie steht in den Arbeitsgängen mit dem Hinweis „Abgehakt – ohne Zeiten“.
  - In der Auswertung zählt sie nicht: keine Stunden, Kosten oder Flächen. Auch der Stundenzähler der Maschinen läuft dadurch nicht weiter.

**Folgen:** Korrekturen gehen wie sonst über Storno (Regel 2).

---

## ADR-048 · Chat im Weingut-Abgleich über das Claude-Abo (04.11.2026)

**Kontext:** Der Chat aus ADR-046 braucht einen API-Schlüssel, der nach Verbrauch abgerechnet wird und nicht im Pro-Abo der Betriebsleitung enthalten ist. Auf dem iMac ist Claude Code installiert und mit dem Abo angemeldet.

**Entscheidung (mit der Betriebsleitung abgestimmt):**
- Ist kein Schlüssel hinterlegt, ruft der Chat **Claude Code** auf (`claude -p`, Ausgabe als `stream-json`). Das Gespräch läuft als Claude-Code-Sitzung weiter (`--session-id`, danach `--resume`). Die Sitzungen liegen im Ordner `chat` neben den Einstellungen.
- Die zwei Werkzeuge `weingut_sql` und `app_daten` bleiben dieselben. Das Programm bietet sie über einen kleinen **MCP-Server** an. Der lauscht nur auf `127.0.0.1` und nimmt nur Anfragen mit einem zufälligen Token an.
- Alle eingebauten Werkzeuge von Claude Code sind abgeschaltet (`--tools ""`), ebenso Einstellungen, Hooks und andere MCP-Server (`--setting-sources ""`, `--strict-mcp-config`). Erlaubt sind nur die beiden Werkzeuge (`--permission-mode dontAsk`). `ANTHROPIC_API_KEY` wird nicht weitergegeben, damit wirklich das Abo zählt.
- Ist ein Schlüssel hinterlegt, gilt weiter der direkte Weg aus ADR-046.

**Folgen:**
- Keine Extrakosten. Die Fragen zählen zum Kontingent des Abos, gemeinsam mit der Arbeit in Claude Code. Ist es aufgebraucht, sagt der Chat das.
- Das Modell ist das Standardmodell von Claude Code. Ein Umspringen bei Überlastung wie in ADR-046 gibt es hier nicht.
- Ist Claude Code abgemeldet, erklärt der Chat, wie man sich wieder anmeldet.

## ADR-049 · Helfer ohne Namen (05.11.2026)

**Kontext:** Bei manchen Arbeiten helfen Leute mit, die kein Konto in der App haben. Ihre Stunden sollen trotzdem in der Auswertung zählen.

**Entscheidung (mit der Betriebsleitung abgestimmt):**
- Eine Arbeit (`work_sessions`) hat neben der Kolonne eine Zahl `helpers` (0 bis 100). Die Helfer arbeiten dieselben Schläge und Zeiten wie die Kolonne, haben aber keine eigenen Arbeitsgänge.
- Erfassen lässt sich die Zahl beim Start des Arbeitsmodus und beim Nachtragen. Wie bei der Kolonne darf das nur, wer eine Kolonne führen darf.
- Die Auswertung rechnet je Arbeitsgang der Kolonne die Feld- und Wegzeit mal der Zahl der Helfer dazu. Kosten entstehen mit einem eigenen Stundensatz „Aushilfe“ (`cost_rates.subject_type = 'helper'`, ohne Person oder Rolle). Fehlt der Satz, zählen die Stunden als „ohne Satz“. Die bearbeitete Fläche zählt weiter nur einmal.

**Folgen:** Migration 0021 und Drift-Schema 14. Ein Storno muss dieselbe Zahl Helfer tragen wie das Original. Ältere App-Stände senden keine Zahl, dann gilt 0.

## ADR-050 · Schläge beim Nachtragen auf der Karte wählen (05.11.2026)

**Kontext:** Beim Nachtragen ließ sich die Schlagliste auf dem Handy nicht scrollen, wenn es viele Gruppen gab: Die Gruppen-Knöpfe nahmen die ganze Höhe ein. Die Betriebsleitung wählt Schläge lieber auf der Karte.

**Entscheidung (mit der Betriebsleitung abgestimmt):**
- Beim Nachtragen öffnet „Schläge wählen“ eine Seite mit Karte, und die Liste lässt sich oben umschalten. Antippen wählt einen Schlag aus oder nimmt ihn wieder heraus. Die schon gewählten Schläge sind markiert, und abgewählte fallen aus der Arbeit. Gruppen gibt es hier nicht.
- Beim Nachtragen gibt es keine Teilerfassung (Zeilen oder Anteil) mehr. Es zählt immer der ganze Schlag.
- In den anderen Schlag-Auswahlen stehen die Gruppen in einer Zeile zum Wischen. Die Höhe richtet sich nach dem Bildschirm, damit die Liste immer Platz hat.

**Folgen:** Schläge ohne Umriss findet man nur in der Liste. Teilflächen erfasst nur noch der Arbeitsmodus.

---

## ADR-051 · Arbeit nachträglich ändern (12.11.2026)

**Kontext:** Bei einem erfassten Arbeitsgang sollen sich die Zeiten der einzelnen Schläge im Nachhinein korrigieren lassen. Bisher ging das nur, indem man den Eintrag storniert und neu nachträgt. Dabei stand nichts vorbefüllt, und es kam die rote Meldung „überschneidet sich“, weil die neuen Schläge mit Vorgabezeiten im Weg lagen. Beim Nachtragen zu einer Aufgabe waren außerdem alle offenen Schläge vorausgewählt.

**Entscheidung (mit der Betriebsleitung abgestimmt):**
- Im Eintrag gibt es „Arbeit ändern“, für die erfassende Person und `admin`, also dieselben, die stornieren dürfen. Das Formular zum Nachtragen öffnet mit allem, was im Eintrag steht: Arbeitsart, Tag, Kolonne, Helfer, Maschinen, Schläge mit Zeiten und Notiz.
- Beim Speichern wird der Eintrag storniert, und der geänderte wird mit `corrects_id` auf das Original neu gebucht (Regel 2). Der Server braucht dafür nichts Neues.
- Die Prüfung „Schon erfasst?“ zählt den Eintrag, der gerade geändert wird, nicht mit.
- Bleiben die Zeiten eines Schlags gleich, behält er die GPS-Feld- und -Wegzeit. Bei geänderten Zeiten zählt die ganze Spanne. Die Quelle (`live`, `gps`, `manual`) bleibt erhalten, ebenso die Teilfläche (Zeilen oder Anteil).
- Wird die Zeit eines Schlags länger, rücken die folgenden Schläge dahinter und behalten ihre Dauer.
- Beim Nachtragen zu einer Aufgabe ist kein Schlag vorausgewählt. Nur die Arbeitsart wird übernommen.

**Folgen:** Der GPS-Track hängt weiter am stornierten Original. Ein geänderter GPS-Eintrag zeigt deshalb keinen Track.

---


## ADR-052 · Schläge nach Gewanne benennen (17.11.2026)

**Kontext:** In der Weingut.db steht zu jeder Einheit jetzt die Gewanne (`einheit.gewann`). Nicht alle kennen die Schläge unter ihrem Einheitsnamen („Kreuz“, „viele Sorten“). Jede Person soll selbst wählen können, ob sie die Schläge nach der Gewanne benannt sieht.

**Entscheidung (mit der Betriebsleitung abgestimmt):**
- Der Schlag bekommt das Feld `field_name` (Gewanne). Es wird beim Weingut-Abgleich wie die anderen Felder in beide Richtungen verglichen und ist in den Schlag-Stammdaten änderbar.
- Der Server leitet daraus `field_label` ab und überträgt es mit dem Schlag. Vorn fallen Füllwörter weg („Im“, „Beim“, „Auf der“, „Südlich vom“ …), ebenso „Gewanne“ und „südl.“. Zum Beispiel wird „Beim Bierkeller“ zu „Bierkeller“ und „Südlich vom Münsterlinger Weg III.Gewanne“ zu „Münsterlinger Weg III“. Wörter wie „oberen“, „links“ oder „I/II/III“ bleiben stehen.
- Heißen danach mehrere aktuelle Schläge gleich, kommt die Rebsorte in Kurzform dazu („Bierkeller Riesling“, „Weißburgunder“). Sind dann noch welche gleich, folgen die Zeilen („Langenteich Riesling 6Z“). Bleiben trotzdem Doppelte, werden sie nach Pflanzjahr nummeriert („Steinlöchel Chardonnay 6Z (1)“).
- Die Namen werden nach jeder Änderung an Schlägen, Rebsorten oder einer Übernahme aus dem Abgleich neu berechnet. Abgeschlossene Zeiträume behalten ihren letzten Namen. Schläge ohne Gewanne behalten ihren Einheitsnamen.
- Die Wahl gilt je Person (`users.plot_naming`). Sie wird wie die Sprache in „Mehr“ mit einem Schalter umgestellt und braucht Netz. Sie wirkt überall: in Listen, auf der Karte, beim Erfassen, in Auswertungen und im Pflanzenschutz-Export.
- Einmalig übernimmt `python -m app.cli fill-field-names` die Gewannen aus der zuletzt hochgeladenen Weingut.db in alle verknüpften Schläge ohne Gewanne. Ohne diesen Schritt käme beim ersten Vergleich für jede Einheit ein eigener Hinweis.

**Folgen:** Die Namensregeln gibt es nur auf dem Server. Offline geänderte Stammdaten gibt es nicht (Regel 4), darum ist der Name auf dem Gerät nie veraltet, außer bis zum nächsten Sync.

**Nachtrag 01.01.2027:** Schlagbeschreibung, Pacht, Düngung (samt PDF/Excel), Lenksystem-Export und KI-Assistent zeigten weiter den Einheitsnamen. Der Server nimmt jetzt überall `plot_label`. `tests/test_plot_names_everywhere.py` ruft alle Lese-Endpunkte auf und meldet jeden, der die Wahl übergeht. Ausgenommen sind der Weingut-Abgleich und die Rohdaten der Studie.

---

## ADR-053 · Schläge überall auf Karte oder Liste wählen (27.11.2026)

**Kontext:** Die Karten-Auswahl aus ADR-050 gab es nur beim Nachtragen. Beim Bearbeiten von Aufgaben und in den anderen Schlag-Auswahlen stand nur die Liste zur Verfügung. Die Betriebsleitung möchte die Schläge überall auch auf der Karte wählen.

**Entscheidung (mit der Betriebsleitung abgestimmt):**
- Jede Schlag-Auswahl öffnet dieselbe Seite mit Karte und Liste zum Umschalten: Aufgaben, Spritzpläne, Anwendungen, Pflanzenschutz-Export, Schlaggruppen, Arbeitsmodus (Schlag wählen, Abhaken) und Nachtragen.
- Die Gruppen stehen als Zeile zum Wischen über Karte und Liste, wo es sie bisher gab. Beim Nachtragen und beim Bearbeiten einer Gruppe gibt es weiter keine Gruppen-Knöpfe.

**Folgen:** Die reine Listen-Auswahl als Blatt entfällt. Schläge ohne Umriss findet man weiter nur in der Liste. Sind gar keine Umrisse da, öffnet direkt die Liste.

---

## ADR-054 · Aufgaben-Fortschritt in ha, Pflanzungs-Gruppen, Brache (27.11.2026)

**Kontext:** Die Betriebsleitung möchte den Fortschritt einer Aufgabe nach Fläche sehen, nicht nach Zahl der Schläge. Junge Anlagen sollen sich als Gruppe wählen lassen, und zwar die von diesem und vom letzten Jahr. Gerodete Schläge, die noch nicht neu bepflanzt sind, sollen sich kennzeichnen lassen.

**Entscheidung (mit der Betriebsleitung abgestimmt):**
- Aufgaben zeigen „x von y ha“. Fertige Schläge zählen ganz, angefangene mit dem erfassten Anteil (Zeilen oder Prozent). Auch der Kreis in der Aufgabenliste folgt der Fläche.
- Es gibt zwei automatische Gruppen: „Pflanzung dieses Jahr“ und „Pflanzung letztes Jahr“, nach `planting_year`. Das Pflanzjahr wechselt am 1. November. Ab dann gelten die Pflanzungen des laufenden Kalenderjahres als „letztes Jahr“, und „dieses Jahr“ meint die kommende Pflanzsaison.
- Brache nutzt den vorhandenen Status `cleared`. Die Betriebsleitung schaltet ihn beim Bearbeiten eines Schlags um. Der Schlag bleibt überall wählbar (Bodenbearbeitung, Mulchen), wird aber in Listen als „Brache (gerodet)“ und auf der Karte braun mit gestricheltem Rand gezeigt. Er gehört zu keiner automatischen Gruppe. Die Neupflanzung bleibt ein neuer Zeitraum (Nachfolger), der immer bepflanzt beginnt.

**Folgen:** Der Weingut-Abgleich vergleicht den Status nicht. Eine Brache wird nur in der Schlagkartei gepflegt.

---

## ADR-055 · Bearbeitete Fläche je Durchgang nur einmal zählen (28.11.2026)

**Kontext:** Beim Rebschnitt 2027 zeigte die Auswertung „Arbeitsarten“ 12,3 AKh/ha, erwartet waren etwa 20. Ursache: Arbeiteten zwei Kolonnen im selben Schlag oder zog sich ein Schlag über mehrere Tage, buchte jeder Eintrag „ganzer Schlag“. So wurden 10,55 ha gezählt statt 7,96 ha. Abgehakte Einträge waren nicht die Ursache, sie sind schon ausgeschlossen (ADR-047).

**Entscheidung (mit der Betriebsleitung abgestimmt):**
- Die Auswertung zählt die bearbeitete Fläche eines Schlags je Durchgang höchstens mit seiner Fläche (amtlich, sonst gezeichnet).
- Ein Durchgang ist eine Aufgabe. Bei Arbeit ohne Aufgabe ist es die Arbeitsart an einem Tag.
- Stunden und Kosten bleiben unverändert, nur die Fläche wird begrenzt. Das wirkt auch auf alle bisherigen Einträge, an den Bewegungsdaten ändert sich nichts.
- Die Erfassung bleibt wie sie ist. Ein Hinweis beim Beenden, dass der Schlag schon gebucht ist, wurde vorgeschlagen und vorerst nicht gewünscht.

**Folgen:** Mehrere Durchgänge (z. B. dreimal Mulchen) zählen weiter mehrfach, wenn sie getrennte Aufgaben oder verschiedene Tage sind. Mehrere Durchgänge am selben Tag ohne Aufgabe zählen nur einmal.

---


## ADR-056 · Weitergabe an andere Betriebe: eigene Instanz, eine App, AGPL (29.11.2026)

**Kontext:** Andere Winzer wollen die Schlagkartei für ihren eigenen Betrieb übernehmen. Bisher war sie auf einen Betrieb zugeschnitten: Die Mobil-Apps waren auf dessen Server festgelegt (ADR-037), Texte, Tests und Doku nannten ihn, die Karte startete in der Südpfalz, und das Programm zum Aufbereiten des Katasters lag in einem anderen Projekt.
**Entscheidung:**
- **Jeder Betrieb betreibt eine eigene Instanz** mit eigenem Server und eigener Datenbank. Es gibt keine Mandantentrennung in einer gemeinsamen Datenbank. Damit wird niemand Auftragsverarbeiter für fremde Betriebe.
- **Eine App für alle.** Die verteilte App (TestFlight, APK) wird ohne `SERVER_URL` gebaut. Der Server kommt aus dem Anmelde-QR-Code, der ihn schon immer enthielt. Damit ein fremder Code ein Gerät nicht unbemerkt an einen anderen Server anmeldet, fragt die App vor dem Anmelden mit der Server-Adresse nach. Builds mit `SERVER_URL` bleiben für einen einzelnen Betrieb möglich und fragen nicht.
- **Betriebsneutraler Code.** Name, Anschrift und Betriebsnummer kommen weiter aus den Einstellungen (ADR-041), Testdaten heißen „Musterweingut“. Die Karte startet auf Rheinland-Pfalz, die Ortsnamen decken das ganze Land ab. Der Weingut-Abgleich (`desktop/`) bleibt als optionales, betriebsspezifisches Programm im Repository und hat keinen fest eingetragenen Server oder Pfad mehr.
- **Kataster:** `tools/flurstuecke_extrahieren.py` erzeugt die GeoJSON-Dateien für `import-cadastre` (ADR-020) aus `dlkm_cp.gml` für frei wählbare Kreise.
- **Lizenz:** GNU AGPL v3.0 oder später, mit Haftungsausschluss und Hinweisen zu Pflanzenschutz und Datenschutz in `docs/INSTALLATION.md`.
- Die Paketkennungen (`de.wahlgbr.schlagkartei` usw.) bleiben. Sie bezeichnen den Herausgeber der App, und eine Änderung würde vorhandene Installationen ersetzen.
**Folgen:** Neue Betriebe richten sich nach `docs/INSTALLATION.md` ein. Luftbild und Flurstücke gibt es weiter nur für Rheinland-Pfalz. Für andere Länder fehlen ein Luftbild-Dienst und ein Kataster-Import.

## ADR-057 · Schläge aus FNN und Weinbaukartei übernehmen (29.11.2026)

**Kontext:** Ein neuer Betrieb soll seine Schläge nicht von Hand anlegen und auch keine KI dafür brauchen. Die Flächen stehen schon in zwei amtlichen Unterlagen: im Flächen- und Nutzungsnachweis (FNN) des Agrarantrags und im Rebflächenverzeichnis der EU-Weinbaukartei (WIP). Beide sind in Rheinland-Pfalz PDFs mit festem Aufbau.
**Entscheidung:**
- In der Web-App gibt es unter **Schläge → Aus Antrag übernehmen** einen Upload für beide PDFs. Der Server liest sie mit `pdftotext -bbox` (poppler-utils im Image) und ordnet die Wörter über ihre Position den Spalten zu. Die PDFs werden nicht gespeichert.
- **Acker:** ein Schlag je FNN-Schlag mit Nutzungscode 100–799, mit der Kultur des Antragsjahres und des Vorjahres (Tabelle Nutzungscode → EPPO-Code). Andere Nutzungen (Hof, Wald) werden nur aufgezählt.
- **Weinberg:** ein Schlag je Zeile der Weinbaukartei (Flurstück × Sorte × Unterlage × Pflanzjahr). Zeilen mit gleicher Sorte, Unterlage und gleichem Pflanzjahr auf benachbarten Flurstücken (höchstens 1 m Abstand in EPSG:25832) werden ein Schlag. Ohne Weinbaukartei werden die Rebflächen-Schläge des FNN ohne Sorte vorgeschlagen.
- Gewann und Eigentum/Pacht kommen aus dem FNN, Sorte, Unterlage, Pflanzjahr und Lage aus der Weinbaukartei. Sortennamen werden über Synonyme den vorhandenen Sorten zugeordnet („Weißer Riesling“ = „Riesling“). Fehlende Sorten werden angelegt, ihre Farbe kommt aus einer Liste.
- Flurstücke, die schon zu einem aktuellen Schlag gehören, werden übersprungen. Ein späterer Antrag bringt so nur Neues. Der Umriss ist das ganze Flurstück. Bei Teilflächen ist der Schlag zum Prüfen markiert (ADR-021).
- Vorschau und Anlegen sind zwei Aufrufe (`POST /admin/plot-import/preview`, `/apply`). Die Vorschau ist zustandslos, beim Anlegen wird erneut geprüft, ob Flurstücke inzwischen vergeben sind.
**Folgen:** Andere Bundesländer haben andere Formulare und brauchen eigene Leser. Ändert das Land den Aufbau der PDFs, müssen die Leser angepasst werden. Die Tests nutzen ausgedachte Seiten mit dem Spaltenaufbau der echten Formulare.

## ADR-058 · Freiwillige Datenspende für die Forschung (29.11.2026)

**Kontext:** Die Masterarbeit „Digitale Schlagkarteisysteme im Weinbau als Grundlage für belastbare betriebliche Kennzahlen“ zeigt, dass Schlagkartei-Daten ihr Potenzial erst im überbetrieblichen Vergleich entfalten. Betriebe, die die Schlagkartei nutzen, sollen ihre Daten freiwillig für diese Forschung spenden können, ohne dass ihre Identität oder die ihrer Beschäftigten preisgegeben wird.
**Entscheidung:**
- **Nur mit Einwilligung:** Die Betriebsleitung wird nach der ersten Anmeldung in der Web-App einmal gefragt, mit zwei gleichwertigen Antworten und nichts vorausgewählt. Wird das Fenster ohne Antwort geschlossen, kommt die Frage bei der nächsten Anmeldung wieder. Unter **Mehr → Forschung** (nur Web, nur `admin`) lässt sich die Entscheidung jederzeit ändern. Gespeichert werden Entscheidung, Zeitpunkt, Person und Fassung des Einwilligungstexts (`CONSENT_VERSION`).
- **Inhalt:** Arbeitsgänge des Quartals mit Arbeitsart, Zeiten, Fläche, Art von Schlepper und Gerät und der **Rolle** der Person (ohne Namen oder Kennung, nach Wunsch des Forschenden). Dazu Schläge mit gerundeter Fläche, Sorte, Unterlage, Pflanzjahr, Abständen, Erziehung und Kultur, und der Betrieb nur mit Landkreis und Größenklasse. Nie dabei: Namen, Notizen, Flurstücke, Geometrien, GPS, Pflanzenschutz, Betriebsnummer. Stornierte Einträge fehlen wie in den Auswertungen.
- **Pseudonyme:** Schläge (über Neuanlagen hinweg) und Einträge erscheinen unter HMAC-Kennungen mit einem Schlüssel, der den Server des Betriebs nie verlässt. Der Betrieb meldet sich mit einer Zufalls-ID und einem Geheimnis beim Eingang an. Beim erneuten Mitmachen nach einem Widerruf gibt es neue Werte.
- **Senden:** automatisch einmal im Quartal für jedes abgeschlossene, noch nicht gesendete Quartal; beim ersten Mal auch die früheren. Tag (in den ersten 6 Wochen) und Uhrzeit (01–05 Uhr) folgen fest aus der ID, damit die Betriebe verteilt ankommen. Fehlversuche werden am nächsten Tag zur gleichen Zeit wiederholt. Die Tabellen `research_participation` und `research_exports` werden nicht an die Geräte synchronisiert.
- **Widerruf:** stoppt das Senden und schickt sofort einen Löschauftrag an den Eingang, der den Ordner des Betriebs löscht. Schlägt das fehl, wird stündlich wiederholt.
- **Forschungs-Eingang:** ein eigener kleiner Dienst (`app.research_inbox`, gleiches Image, Profil `research`) ohne Datenbank und in einem eigenen Netz ohne Zugriff auf die Schlagkartei. Er speichert ein ZIP je Betrieb und Quartal, prüft das Geheimnis (nur der Hash liegt dort) und nimmt nur die erwarteten Dateien an. `python -m app.research_inbox.collect` führt alles zu Tabellen für die Auswertung zusammen. Wer forscht und wofür, liefert der Eingang selbst (`/v1/info`), damit kein Name im Code steht.
- Die Adresse des Eingangs ist voreingestellt (`RESEARCH_URL`). Leer gesetzt, fragt eine Instanz nie.
Die Sicherung nimmt den Eingang als eigene Snapshots (Tag `research`) ohne Löschfrist mit.
**Folgen:** Wer forscht, ist für die Daten der spendenden Betriebe verantwortlich (DSGVO, bei Einzelunternehmen und GbR sind auch Betriebsdaten personenbezogen). Einwilligung und Datenschutzhinweis stehen als Entwurf in `docs/FORSCHUNG.md`; bei Forschung über eine Hochschule mit deren Datenschutzbeauftragten abstimmen. Ändert sich der Einwilligungstext inhaltlich, wird `CONSENT_VERSION` erhöht.

## ADR-059 · AKh/ha im Vergleich zu anderen Betrieben, Masterarbeit und KTBL (29.11.2026)

**Kontext:** Betriebe sollen sehen, wie ihr Arbeitszeitbedarf im Vergleich liegt, ohne dass Einzelwerte anderer Betriebe sichtbar werden. Erste Vergleichswerte liefert die Masterarbeit (zwei Betriebe der Südpfalz, Tabelle 11) mit den dort zitierten KTBL-Richtwerten (Becker et al., 2017).
**Entscheidung:**
- **Kennzahl:** AKh/ha je Durchgang = Feldzeit aller Personen samt Helfern (ohne Wegzeit) geteilt durch die bearbeitete Fläche, wobei jeder Durchgang eine Fläche höchstens einmal zählt. Gerechnet wird wie in der Auswertung (ADR-034, ADR-055), je Saison (November bis Oktober) und feste Arbeitsart (`work_types.key`). Eigene Arbeitsarten ohne festen Schlüssel werden nicht verglichen.
- **Andere Betriebe:** Der Forschungs-Eingang rechnet je Betrieb, Saison und Arbeitsart aus den gespendeten Datensätzen (ADR-058) mindestens 0,5 ha. Er gibt nur Median und mittlere Hälfte (25.–75. Perzentil) heraus, und nur bei mindestens fünf freigegebenen Betrieben (`GET /v1/benchmarks`, ADR-060). Abrufen dürfen das nur Betriebe, die selbst spenden („wer gibt, bekommt“), mit ihrem Geheimnis.
- **Feste Werte:** Messwerte der Masterarbeit (Betrieb a und c) und KTBL-Richtwerte stehen in `app/research/references.py`, zugeordnet zu den festen Arbeitsarten (z. B. Kreiseln → Bodenbearbeitung, Rebholzmulchen → Mulchen, Ausheben → Rebholz ausräumen, Doppeltriebe ausbrechen → Ausbrechen). Heften: KTBL 15–20 AKh/ha für drei Durchgänge, also 5–6,7 je Durchgang. Stockputzen (`trunk_cleaning`) und Fräsen (`rotary_tillage`) sind dafür neue feste Arbeitsarten (Migration 0024). Eine gleichnamige eigene Art bekommt den Schlüssel, statt doppelt angelegt zu werden.
- **Anzeige:** **Auswertungen → Vergleich** für `admin` auf allen Geräten (online), je Arbeitsart der eigene Wert mit Stunden und Fläche, andere Betriebe, Masterarbeit und KTBL mit Annahme, dazu eine Skala. Wer nicht spendet, sieht nur Masterarbeit und KTBL und einen Hinweis.
**Folgen:** Die Masterarbeit-Werte beruhen auf einer Saison und zwei Betrieben, und KTBL setzt Standardbedingungen voraus. Beides ist nur ein grober Anhalt und wird mit wachsender Zahl spendender Betriebe durch deren Median abgelöst. Mittelwerte je Eintrag (Masterarbeit) und Summe/Fläche (hier) unterscheiden sich leicht.

## ADR-060 · Härtung nach der Sicherheitsprüfung (29.11.2026)

**Kontext:** Bevor die Schlagkartei an andere Betriebe weitergegeben wird und der Forschungs-Eingang Daten fremder Betriebe annimmt, wurden Server und Anwendung geprüft.
**Entscheidung:**
- **API:** `/docs`, `/redoc` und `/openapi.json` sind aus (`API_DOCS=true` schaltet sie für die Entwicklung ein). Jede Antwort von API und Eingang trägt Sicherheits-Header: HSTS, `X-Frame-Options: DENY` und `frame-ancestors 'none'` gegen Einbetten, `nosniff`, Referrer- und Permissions-Policy.
- **Anmeldung:** Nach 10 Fehlversuchen für einen Benutzernamen innerhalb von 15 Minuten wird dieser Name für den Rest des Fensters gesperrt (`login_locked`), unabhängig von der IP (seit ADR-104: je Name und Adresse, je Name allein erst nach 100). Das kommt zur Begrenzung je IP hinzu. Gezählt werden die Fehlversuche seit der letzten erfolgreichen Anmeldung aus `auth_events`.
- **Vergleichswerte (ADR-059):** Nur Betriebe, die der Forschende nach Sichtung freigegeben hat (`python -m app.research_inbox.participants approve <id>`), zählen mit und erhalten Werte. Mindestens 5 Betriebe, Werte gerundet. So kann niemand mit ausgedachten Betrieben über den Median den Wert eines echten Betriebs herauslesen.
- **Forschungs-Eingang:** nur Quartale ab 2000 bis zum laufenden Jahr, höchstens 300 MB je Betrieb, und es müssen 2 GB auf der Platte frei bleiben.
- **Container:** API, Eingang und Tunnel laufen mit `no-new-privileges`, ohne Linux-Capabilities und mit schreibgeschütztem Dateisystem (außer Volumes und `/tmp`). Die Datenbank bleibt unverändert.
- Abhängigkeiten werden mit `pip-audit` geprüft. `opentelemetry-api` wurde auf 1.45.2 aktualisiert (GHSA-mf5v-w3w3-f6cg).
**Folgen:** Auf dem Server sind SSH nur per Schlüssel, ufw und automatische Updates aktiv, es gibt keine Portfreigabe im Router, und Cloudflare leitet http auf https um. Offen ist die externe Sicherung mit restic, die noch kein Ziel hat.

## ADR-061 · Weinbau, Ackerbau oder beides (29.11.2026)

**Kontext:** Andere Betriebe sollen die Schlagkartei selbst aufsetzen. Nicht jeder hat Weinberge und Äcker. Ein reiner Ackerbaubetrieb braucht weder Rebschnitt noch Weinbaukartei, ein reines Weingut keinen Acker-Umschalter.
**Entscheidung:**
- In `farm_settings` liegt unter dem Schlüssel `farm_type` `{"vineyard": bool, "arable": bool}`. Mindestens eins von beiden muss gesetzt sein.
  - Lesen dürfen alle angemeldeten Personen (`GET /settings/farm-type`).
  - Ändern darf nur `admin` (`PUT /admin/settings/farm-type`).
  - Geräte bekommen die Auswahl per Pull wie die GPS-Parameter.
- **Erste Anmeldung:** Fehlt der Eintrag, sieht die Betriebsleitung nach der ersten Anmeldung statt der App zuerst „Wofür nutzen Sie die Schlagkartei?“ mit den drei Karten Weinbau, Ackerbau und Beides, darunter Name, Anschrift und Betriebsnummer. Andere Rollen werden nie gefragt und sehen bis dahin alles. Die Frage nach der Datenspende (ADR-058) kommt erst danach.
- **Ändern:** unter Mehr → Betrieb.
- **Wirkung:** Die Auswahl blendet nur ein und aus, Daten hängen nicht daran.
  - Bei nur einer Sparte verschwindet der Umschalter Weinbau/Ackerbau in der Schlagliste, neue Schläge bekommen die passende Art.
  - Die Übernahme aus dem Antrag bietet nur passende Flächen an und bei reinem Ackerbau keine Weinbaukartei.
  - Bei der Erfassung werden Arbeitsarten mit festem Schlüssel ausgeblendet, die nur zur anderen Sparte gehören, etwa Rebschnitt oder Ernte (Acker). Allgemeine und eigene Arbeitsarten bleiben, ebenso die Arbeitsart eines bestehenden Eintrags.
  - Datenspende und Vergleich gibt es nur, wenn Weinbau gewählt ist.
- **Bestehende Betriebe:** Die Migration 0025 setzt „beides“, sobald es Schläge gibt. Sie werden also nicht gefragt.
**Folgen:** Kommt die Auswahl bei einem Gerät nicht an, zum Beispiel bei einer älteren App, zeigt es alles. Wer die Auswahl ändert, sieht ausgeblendete Daten wieder, sobald er die Sparte erneut wählt.

## ADR-062 · Demo-Server mit Musterbetrieb (29.11.2026)

**Kontext:** Für den öffentlichen TestFlight-Link prüft Apple die App und braucht dafür einen Zugang. Am Handy meldet man sich nur mit einem Anmelde-Code an, der 10 Minuten gilt. Ein Zugang zum echten Server würde fremden Prüfern echte Betriebsdaten zeigen.
**Entscheidung:**
- Neben dem echten Betrieb läuft ein getrennter Demo-Server, nur mit `COMPOSE_PROFILES=demo`:
  - `demo-db` und `demo-api` mit demselben Image.
  - Eigene Datenbank, eigene Volumes und eigene Geheimnisse.
  - Die Datenbank liegt in einem eigenen Netz `demo-internal`. Der Tunnel erreicht nur die Demo-API über das Netz `demo`, unter einem eigenen Hostnamen.
- `DEMO_MODE=true` schaltet `app.demo` frei:
  - `python -m app.cli demo-seed` legt einmalig einen ausgedachten Musterbetrieb an: Weinberge und Äcker als Rechtecke, Mitarbeiter, Maschinen, ein Jahr Arbeitseinträge, eine Aufgabe und eine Meldung.
  - `python -m app.cli demo-codes --count 3 --days 30` gibt Anmelde-Links für den Mitarbeiter „Max Muster“ aus, die 30 Tage gelten und je einmal nutzbar sind.
  - Ohne `DEMO_MODE` verweigern beide Befehle, damit nie ein echter Betrieb verändert wird.
- Der Demo-Server spendet keine Forschungsdaten (`RESEARCH_URL` leer).
**Folgen:** Der Demo-Server taugt auch zum Vorführen. Er wird nicht gesichert. Bei Bedarf werden die Volumes gelöscht und der Musterbetrieb neu angelegt.

## ADR-063 · Store-Screenshots aus dem Simulator (30.11.2026)

**Kontext:** Für den App Store braucht es Screenshots in festen Größen (iPhone 6,9″, iPad 13″). Echte Betriebsdaten sollen darauf nicht zu sehen sein.
**Entscheidung:** `app/tool/store_screenshots.sh` setzt einen Simulator zurück, meldet die App mit einem Anmelde-Link am Demo-Server an (ADR-062) und lässt `integration_test/store_screenshots_test.dart` durch die Bereiche tippen. Der Test meldet jedes Bild mit `SHOT <name>`, das Skript nimmt dann mit `simctl` das Bild auf. Die Statusleiste zeigt 9:41 mit vollem Akku, Berechtigungsabfragen werden vorab erteilt. Das Debug-Banner ist in der App abgeschaltet.
**Folgen:** Neue Screenshots sind ein Befehl je Gerät. Datenschutzerklärung, Impressum und Support kommen nicht in die API, sondern als statische Webseite auf einen eigenen kleinen Server.

## ADR-064 · Weingut-Abgleich darf nur lesen und abgleichen (30.11.2026)

**Kontext:** Der Abgleich auf dem iMac (ADR-046) ist als Gerät einer Person mit Rolle `admin` angemeldet. Sein Refresh-Token liegt in `settings.json` (nur für den Benutzer lesbar, aber nicht im Schlüsselbund, weil das Programm nicht signiert ist und jedes Programm des Benutzers den Eintrag ebenso lesen könnte). Mit einer Kopie der Datei könnte man bisher Benutzer anlegen, Geräte anmelden und Daten ändern.
**Entscheidung:** Geräte mit Plattform `macos` dürfen alle lesenden Anfragen (`GET`, `HEAD`), schreibend aber nur `/api/v1/admin/weingut/*` und die Abmeldung. Alles andere lehnt `get_principal` mit 403 `device_read_only` ab. Der Chat des Abgleichs liest nur und ist davon nicht betroffen.
**Folgen:** Eine kopierte Einstellungsdatei erlaubt weiterhin, alle Daten zu lesen, aber nichts mehr zu ändern außer dem Weingut-Abgleich. Das bestehende iMac-Gerät muss nicht neu angemeldet werden.

## ADR-065 · Veraltete Refresh-Tokens werden gemeldet, nicht gesperrt (30.11.2026)

**Kontext:** Refresh-Tokens rotieren, das vorige bleibt gültig, bis das neue benutzt wurde (ADR-017). Ein älteres Token eines bekannten Geräts wurde bisher still abgelehnt. Hat jemand eine Kopie und erneuert zuerst, wird das echte Gerät ausgesperrt, ohne dass es jemand merkt.
**Entscheidung:**
- Ein Token, das weder das aktuelle noch das vorige eines bekannten Geräts ist, wird als `refresh_token_reused` mit IP in `auth_events` protokolliert und weiter mit `invalid_token` abgelehnt.
- Die Geräteliste der Benutzerverwaltung zeigt beim Gerät eine Warnung mit dem Zeitpunkt (`token_reused_at`). Die Betriebsleitung entscheidet, ob sie das Gerät sperrt.
- Keine automatische Sperre: Eine Sperre löscht auf dem Gerät alle Daten samt ungesendeter Einträge, und ein Wettlauf zweier Erneuerungen auf dem Gerät selbst sähe genauso aus.
**Folgen:** Migration 0026 erweitert die erlaubten Ereignisarten.

## ADR-067 · Übersicht als Startseite (30.11.2026)

**Kontext:** Was heute zu tun ist, steht verteilt in Hinweisen, Aufgaben, Spritzplänen, Lager und Maschinen. Wie die Saison läuft, steht nur in den Auswertungen.
**Entscheidung:**
- Neue Seite „Übersicht“ (`/overview`). Nach der Anmeldung und beim Start öffnet die App sie statt der Karte.
- Blöcke von oben nach unten:
  - Offene Hinweise, die schwersten zuerst.
  - Offene Aufgaben nach Dringlichkeit (überfällig, heute, diese Woche).
  - Offene Spritzpläne.
  - Lager: negative Bestände und Mittel, die für alle offenen Spritzpläne zusammen nicht reichen.
  - Maschinen: offene Mängel und fällige Wartungen.
  - Kennzahlen der Saison bis heute.
- Je Block höchstens drei Einträge, danach ein Link „Alle …“.
- Rollen:
  - Saisonkräfte sehen nur Hinweise und ihre Aufgaben (ADR-032).
  - Spritzpläne, Lager und Maschinen sehen `admin` und `staff`.
  - Die Saison-Kennzahlen sieht nur `admin`.
- Alles außer den Kennzahlen kommt aus den Daten auf dem Gerät und funktioniert offline. Es wird nichts gespeichert und es gibt keinen neuen Endpunkt.
- Die Kennzahlen kommen aus `GET /admin/reports` vom Saisonbeginn bis heute (§9). „Je ha“ bezieht sich auf die Fläche der Schläge, auf denen in der Saison etwas gebucht ist.
- Keine Angaben je Person (§12), also auch nicht, wer gerade draußen arbeitet.
- Kein Mindestbestand je Mittel. Knapp heißt: Der Bestand reicht nicht für die offenen Pläne.
- Auf dem Handy wird die Übersicht der erste Tab. Wer den Pflanzenschutz-Tab hat, findet die Hinweise unter „Mehr“. Die Übersicht zeigt die offenen Hinweise und hat „Hinweis melden“.

**Folgen:**
- Die Tab-Leiste ändert sich für `admin` und `staff`.
- Vorjahresvergleich, Wochen-Diagramm, Datenqualität und Karte kommen später.

## ADR-068 · Karten für die Schläge vorab laden (30.11.2026)

**Kontext:** Das Luftbild DOP20 kommt als WMS, das jede Kachel erst auf Anfrage rechnet. Auf dem Handy lädt die Karte beim ersten Besuch einer Stelle spürbar langsam. Das gilt besonders für das Luftbild, das auf scharfen Bildschirmen eine Stufe feiner geladen wird (Retina) und damit viermal so viele Kacheln braucht. Geladene Kacheln liegen schon im Kachel-Cache (ADR-023).
**Entscheidung:**
- „Mehr → Karten offline speichern“ (nur Android und iOS) lädt für jeden Schlag mit Umriss das Rechteck um den Schlag plus 50 m Rand.
- Geladen werden:
  - das Luftbild in den Stufen 10–20,
  - die Grundkarte in den Stufen 10–18,
  - die Schummerung in den Stufen 10–14.
- Die Kacheln laufen über denselben Cache und dieselben URLs wie die Karte, also gibt es keinen zweiten Speicher.
- Schon vorhandene Kacheln werden übersprungen. Ein zweiter Lauf holt nur, was fehlte oder fehlschlug.
- Die Seite zeigt Anzahl, schon gespeicherte Kacheln und die geschätzte Größe. Außerhalb des WLANs fragt sie vorher nach.
- Es laufen höchstens vier Anfragen gleichzeitig, damit die öffentlichen Dienste nicht überlastet werden.
- Der Download läuft weiter, wenn man die Seite verlässt, solange die App offen ist. Er lässt sich anhalten.
- Die Retina-Stufe bleibt: Das schärfere Bild ist gewollt.
- Lizenzen: DOP20 dl-de/by-2.0, basemap.de CC BY 4.0. Speichern ist erlaubt, die Quellen stehen auf jeder Karte und auf der Seite.

**Folgen:**
- Gespeicherte Karten werden wie bisher beim Abmelden gelöscht.
- Veraltete Kacheln werden nicht erneuert, das Luftbild ändert sich nur alle paar Jahre.

## ADR-066 · Mietserver für alles, was Fremde aufrufen (30.11.2026)

**Kontext:** Auf dem Heimserver liefen neben dem eigenen Betrieb auch der Forschungs-Eingang (ADR-058) mit Daten *anderer* Betriebe und der Demo-Server (ADR-062) für Apples Prüfung. Für den App Store fehlten außerdem Datenschutz, Impressum und Support als Webseite. Fremde Daten gehören nicht ins Heimnetz, und Prüfung wie Datenspende sollen nicht von Strom und Internet zu Hause abhängen.
**Entscheidung:**
- Ein gemieteter Server in Deutschland (netcup-Rechenzentrum Karlsruhe, 4 GB, Ubuntu 26.04, Vertrag zur Auftragsverarbeitung) mit eigenem Compose-Projekt `infra/vps/` (`schlagkartei-vps`): statische Webseite (nginx), Forschungs-Eingang und Demo-Server.
- Eigene neutrale Domain `open-schlagkartei.de` für alles Öffentliche: Webseite unter `open-schlagkartei.de` und `www.`, dazu `demo.` und `forschung.`. Der eigene Betrieb behält seine Adresse; die alten Adressen `demo.` und `forschung.` unter der Domain des Betriebs zeigen zusätzlich auf den Mietserver, damit verschickte Links gültig bleiben.
- Eigener Cloudflare-Tunnel. Der Token des Heimservers wird nie wiederverwendet, sonst verteilt Cloudflare Anfragen auf beide Server.
- Von außen ist nur SSH offen (ufw, fail2ban, nur Schlüssel). Automatische Sicherheitsupdates mit Neustart um 4 Uhr.
- Die Angaben fürs Impressum stehen nur in `infra/vps/.env`; `deploy.sh` setzt sie beim Einspielen in die Seiten ein.
- Der Forschungs-Eingang wird nachts mit restic in ein eigenes Repository auf der Storage Box gesichert, ohne Löschfrist. Der Demo-Server wird weiter nicht gesichert.
- Der Code kommt per `infra/vps/ship.sh` als `git archive` vom Mac; das Image wird auf dem Mietserver gebaut.
- Der eigene Betrieb (Datenbank, Fotos, Weingut-Abgleich) bleibt auf dem Heimserver; dort entfallen die Profile `research` und `demo`.
**Folgen:** Die Demo-Datenbank wurde 1:1 übernommen, samt `DEMO_JWT_SECRET`, damit verschickte Anmeldelinks gültig bleiben. Die Store-URLs zeigen auf `open-schlagkartei.de`. Der Heimserver schickt Datenspenden an `forschung.open-schlagkartei.de` (`RESEARCH_URL`). Ersetzt den Teil von ADR-063, der die Seiten als statische Webseite auf einen eigenen Server verlegt.

## ADR-069 · Betriebsspezifisches in ein privates Repository (01.12.2026)

**Kontext:** Das Repository ist seit dem 01.12.2026 öffentlich, damit andere Betriebe die Schlagkartei selbst einrichten können. Der Weingut-Abgleich (ADR-046) funktioniert nur mit genau einer betriebseigenen Weingut.db, und die Einrichtung des Mietservers (ADR-066) betrifft nur den Betrieb des Projekts. Beides braucht kein anderer Betrieb.
**Entscheidung:**
- `desktop/` und `infra/vps/` liegen in einem privaten Repository und wurden aus dem gesamten Verlauf dieses Repositorys entfernt. Betriebsname, eigene Server-Adresse und lokale Pfade in alten Commits wurden dabei durch Platzhalter ersetzt.
- Die Weingut-Schnittstelle des Servers (`backend/app/weingut`, Migration 0019) bleibt hier. Sie hängt an Modellen, Migrationen und Anmeldung und ist ohne das Programm auf dem iMac ungenutzt.
- Das private Repository liefert den Mietserver aus, indem es den öffentlichen Stand und seinen eigenen Teil zusammen kopiert.
**Folgen:** Alle Commit-IDs vor dem 01.12.2026 haben sich geändert. Verweise auf `desktop/` und `infra/vps/` in älteren ADRs beziehen sich auf das private Repository. Der Standard für `RESEARCH_URL` zeigt jetzt auf `forschung.open-schlagkartei.de`.

## ADR-070 · Keine Betriebsnummer (01.12.2026)

**Kontext:** Die Betriebsnummer war seit ADR-041 eine freiwillige Angabe auf der Seite „Betrieb“ und bei der ersten Anmeldung (ADR-061) und stand im Pflanzenschutz-Export. Die Betriebsleitung hält sie für unnötig.
**Entscheidung:**
- Die Schlagkartei fragt nirgends mehr nach der Betriebsnummer. Das Feld entfällt in der App, in `FarmDetails` und im Export (CSV-Spalte, JSON, PDF-Kopf).
- Ein schon gespeicherter oder von einer älteren App gesendeter Wert wird ignoriert und beim nächsten Speichern verworfen. Eine Migration ist nicht nötig.
**Folgen:** Die CSV des Pflanzenschutz-Exports hat eine Spalte weniger. Der Betrieb ist im Export weiter über Name und Anschrift angegeben. Ändert ADR-041.

## ADR-071 · Flurstücke aus dem ALKIS-WFS statt aus der INSPIRE-Datei (01.12.2026)

**Kontext:** Für die Flurstücke (ADR-020) musste ein neuer Betrieb die 12 GB große INSPIRE-Datei des LVermGeo RLP herunterladen, seine Kreise mit `tools/flurstuecke_extrahieren.py` herausziehen und den Ordner einspielen. Das war der schwerste Schritt der Einrichtung. Das LVermGeo bietet denselben Bestand kostenlos und ohne Anmeldung als WFS an (ALKIS vereinfacht, `ave:Flurstueck`, monatlich aktualisiert, dl-de/by-2.0).
**Entscheidung:**
- `python -m app.cli fetch-cadastre <Gemarkung …>` lädt ganze Gemarkungen, per Name wie im Flächennachweis oder per vierstelliger Nummer, als GeoJSON in WGS84 und spielt sie über denselben Import ein (`import_districts`). Gibt es einen Namen mehrmals, nennt der Befehl die Nummern.
- Die Flurstückskennzeichen sind dieselben wie in der INSPIRE-Datei; bestehende Schläge passen weiter. Geprüft an Kapsweyer: 3600 gemeinsame Flurstücke ohne Abweichung, die übrigen sind Teilungen seit dem alten Stand.
- Der WFS liefert keine Gemarkungsgrenzen; die Grenze ist die Vereinigung der Flurstücke.
- `infra/install.sh` zeigt bei der Einrichtung ein Suchmenü. Grundlage ist `backend/app/cadastre/gemarkungen_rlp.csv`, eine einmal aus dem WFS gezogene Liste aller 3111 Gemarkungen mit Gemeinde und Kreis (`tools/gemarkungen_rlp.py`); eine Suche direkt im WFS dauerte bis zu einer Minute, weil er nur Flurstücke kennt. `search-districts` findet Name, Gemeinde oder Nummer, Umlaute in jeder Schreibweise.
- Beim Auslesen von FNN und Weinbaukartei (ADR-057) lädt der Server fehlende Gemarkungen selbst nach, höchstens 15 auf einmal, und meldet geladene und gescheiterte (`cadastre_auto_fetch`, in Tests aus).
- Die Gemarkungssuche beim Anlegen von Hand zeigt nach den geladenen auch die übrigen aus dem Verzeichnis. Die Flurstückssuche lädt eine fehlende Gemarkung vorher nach.
- Der Weg über die INSPIRE-Datei bleibt für ganze Kreise oder ohne Netz.
**Folgen:** Wiederholen holt den neuen Stand; weggefallene Flurstücke werden wie bisher entfernt. Abhängigkeit von einem weiteren Dienst des LVermGeo; fällt er aus, bleibt der Datei-Weg.

## ADR-072 · Direkter Zugang ohne Cloudflare auf gemieteten Servern (01.12.2026)

**Kontext:** Der Zugang lief bisher immer über einen Cloudflare-Tunnel (ADR-015). Zu Hause ist das richtig, weil kein Port im Router geöffnet werden muss. Ein gemieteter Server hat aber eine eigene öffentliche IP; dort ist das Cloudflare-Konto nur ein zusätzlicher Schritt.
**Entscheidung:**
- Neuer Dienst `caddy` im Profil `caddy` von `infra/docker-compose.prod.yml`: nimmt 80/443 an, holt das Zertifikat bei Let's Encrypt und leitet an `api:8000` weiter. Der Tunnel wird mit `TUNNEL_SCALE=0` abgeschaltet, `TUNNEL_TOKEN` ist nicht mehr Pflicht.
- Caddy setzt `CF-Connecting-IP` selbst auf die Absenderadresse. Die API liest die IP für die Anmelde-Bremse aus diesem Kopf (ADR-004); ein vom Aufrufer mitgeschickter Wert wird so überschrieben.
- `infra/install.sh` bietet „direkt“ nur auf einem Server mit öffentlicher IP an und öffnet dann 80/443 in der Firewall. `infra/cloud-init.yml` richtet einen bestellten Server damit ohne Anmeldung ein.
**Folgen:** Bestehende Server ändern sich nicht (ohne die neuen Werte in `infra/.env` läuft der Tunnel wie bisher). Auf einem direkt erreichbaren Server ist die API von außen nur über Caddy erreichbar; Port 8000 bleibt an 127.0.0.1 gebunden. Ergänzt ADR-015.

## Offen

Derzeit keine offenen Architekturentscheidungen.

## ADR-073 · Rote und gelbe Gebiete beim Düngen (01.12.2026)

**Kontext:** Für die Düngung zählt, ob ein Schlag in einem nitratbelasteten („rot“) oder eutrophierten, phosphatbelasteten („gelb“) Gebiet nach § 13a DüV und Landesdüngeverordnung liegt. Das Landesamt für Umwelt RLP veröffentlicht beide Kulissen frei als Kartendienst (`geoservice.rlp.de`, Dienst `MIL_RLP_Belastete_Gebiete_nach_DüV`, dl-de/by-2-0). Auf allen anderen Karten würden die Flächen nur stören.
**Entscheidung:**
- Die Gebiete werden als durchsichtige WMS-Ebene zwischen Hintergrund und Schlägen gezeigt, **nur auf Karten zum Arbeitsgang „Düngung“** (`fertilising`): Schläge-Auswahl beim Nachtragen, beim Arbeiten mit der App und bei Aufgaben sowie die Live-Karte.
- Dort gibt es einen eigenen Knopf zum Ein- und Ausblenden mit kleiner Legende; die App merkt sich die Wahl (Standard: an).
- Die Ebenennamen tragen eine vom Server vergebene Nummer. Die App schlägt sie einmal je Start in den Capabilities nach und nimmt sonst die bekannten Namen. Die Namen gehen in den Schlüssel des Kachel-Speichers ein, so dass eine neue Fassung der Gebiete neue Kacheln bekommt; bekannte Kacheln gibt es auch offline.
- Quellenvermerk „© LfU RLP / DLR, dl-de/by-2-0“ im Info-Knopf der Karte, solange die Ebene sichtbar ist.
**Folgen:** Nur für Rheinland-Pfalz; außerhalb bleibt die Ebene leer. Ein Hinweis je Schlag („liegt im roten Gebiet“) bräuchte die Umrisse auf dem Server und ist bewusst noch nicht umgesetzt.

## ADR-074 · Hinweis auf neue Android-Version (02.12.2026)

**Kontext:** Die Android-App gibt es nur als Download auf open-schlagkartei.de/android, nicht im Play Store. Eine installierte App erfährt sonst nie von einer neuen Version. Die Betriebsleitung will selbst entscheiden, wann eine Version erscheint (kein automatischer Bau aus `main`).
**Entscheidung:**
- Das Veröffentlichungs-Skript (privates Betriebs-Repo) baut die Build-Nummer per `--dart-define=APP_BUILD=…` in die App und legt zuletzt `download/android/version.json` (`version`, `build`, `page`) auf die Webseite.
- Nur eine so gebaute Android-App fragt einmal je Start im Hintergrund nach dieser Datei. Ist dort eine höhere Build-Nummer, zeigt die Übersicht oben „Neue Version verfügbar“ mit „Herunterladen“ (öffnet die Download-Seite im Browser) und „Später“ (bis zum nächsten Start).
- Installiert wird von Hand; still aktualisieren kann eine App außerhalb des Play Stores nicht. Offline oder bei Fehlern erscheint einfach kein Hinweis.
- iOS (TestFlight/App Store), Web und selbst gebaute Apps (`APP_BUILD` = 0) fragen nie.
**Folgen:** Die Anfrage geht an open-schlagkartei.de, nicht an den Betriebsserver, und enthält keine Angaben zum Betrieb. Neue Abhängigkeit `url_launcher`.

## ADR-075 · Freigegebene Versionen über den Zweig `stable` (02.12.2026)

**Kontext:** Server mit automatischen Updates (`infra/update.sh`) holen sonntags den neuesten Stand. Folgten sie `main`, käme jeder Zwischenstand sofort bei allen Betrieben an.

**Entscheidung:**
- `main` bleibt der Entwicklungszweig. Der Zweig `stable` zeigt auf den zuletzt freigegebenen Commit von `main` und wird nur vorwärts bewegt.
- `infra/release.sh` (auf dem Entwicklungsrechner) gibt frei: nur Commits von `main`, nur wenn der Workflow CI für den Commit grün ist, mit Liste der neuen Commits und Rückfrage.
- Der Workflow `stable.yml` setzt danach das Image `:stable`. Er nimmt das Image eines Commits mit identischem Code unter `app/`, `backend/` und den Dockerfiles; nur wenn keines existiert, baut er selbst. `:latest` bleibt der neueste Stand von `main`.
- `infra/install.sh` richtet neue Server auf `stable` und `:stable` ein, die Anleitung lädt das Skript von `stable`. `update.sh` folgt dem Zweig des Checkouts.
- Der eigene Heimserver bleibt auf `main` und baut selbst; er probiert jeden Stand zuerst aus.

**Folgen:** Eine Änderung erreicht andere Betriebe erst nach `release.sh`. Ein Fehler in `stable` wird durch eine neue Freigabe behoben, nicht durch Zurücksetzen des Zweigs (Migrationen laufen nur vorwärts).

## ADR-076 · Pflanzenschutz-Export an PSM-DOK orientiert (02.12.2026)

**Kontext:** Ein Vergleich mit den maschinenlesbaren Dateien aus PSM-DOK (DLR Rheinland-Pfalz, eine Datei je Anwendung) zeigte: Der Inhalt deckt sich weitgehend, es fehlten die verantwortliche Person, die Pflanzenhöhe, eine Koordinate je Einsatzort und Zusatzstoffe mit Genehmigungsende. PSM-DOK gliedert nach Anwendung, unser JSON war flach. Die Betriebsleitung hat entschieden: Verantwortlich ist immer die Betriebsleitung, die Höhe kommt als freiwilliges Feld, keine Betriebsnummer (ADR-070), PSM-DOK als Vorbild, aber nicht genau nachbauen (dort sind z. B. die Koordinaten unter vertauschten Namen abgelegt).

**Entscheidung:**
- **JSON, Version 2:** `{format, version, erstellt, zeitraum, betrieb, anwendungen[]}`; je Anwendung `datum` und `uhrzeit` in deutscher Zeit plus `beginn`/`ende` in UTC, `anwender`, `verantwortlich`, `artVerwendung`, `einsatzorte[]` (Schlag, Flurstücke einzeln, Fläche in ha, `breitengrad`/`laengengrad` eines Punkts im Schlag, EPPO-Code), `kulturen[]` (EPPO, BBCH, Pflanzenhöhe), `pflanzenschutzmittel[]` (Zulassungsnummer, Wirkstoffe, Bienengefährdung als Text, Aufwand je ha, Gesamtmenge) und `zusatzstoffe[]` (Zulassungsnummer, Genehmigungsende). Schlüssel auf Deutsch wie bei PSM-DOK, damit Behörden sie wiedererkennen. CSV und PDF bekommen die neuen Angaben als Spalten bzw. Zeilen.
- **Verantwortlich** = `manager` in den Betriebsdaten (`farm_settings`), gepflegt auf der Seite „Betrieb“. Apps vor dieser Version schicken das Feld nicht; der Server behält dann den gespeicherten Wert.
- **Pflanzenhöhe** = `spray_applications.plant_height_cm`, freiwillig, je Anwendung. Ein BBCH-Text je Kultur wird nicht geführt; der Code genügt maschinenlesbar.
- **Zusatzstoffe** kommen aus der BVL-Tabelle `zusatzstoff` in `bvl_products` (`adjuvant`). Im Betrieb bleiben sie Mittel der Art `other`, weil ältere Apps eine neue Art nicht lesen könnten. Als Zusatzstoff gilt ein Mittel, dessen Zulassungsnummer in dieser Liste steht.
- **Fähigkeiten des Servers:** Der Pull liefert `features` (zuerst `plant_height`). Die App zeigt das Höhenfeld nur, wenn der Server es kennt, und lässt das Feld sonst weg, weil ältere Server unbekannte Felder ablehnen und damit die ganze Anwendung verwerfen würden.
- **Auswahl einzelner Anwendungen:** Der Export nimmt zusätzlich `application_ids`. Im Export-Dialog steht unter dem Zeitraum „Anwendungen: Alle im Zeitraum (n)“; dort lassen sich die gültigen Anwendungen des Zeitraums (und der gewählten Schläge) einzeln an- und abwählen. Ein neuer Zeitraum oder andere Schläge setzen die Auswahl zurück.

**Folgen:** Wer das alte flache JSON ausgewertet hat, muss umstellen; bisher gab es dafür keine Nutzer. Ob PSM-DOK oder Behörden solche Dateien einlesen, ist offen, eine Importbeschreibung gibt es weiter nicht.


## ADR-077 · Maschinensatz aus festen und variablen Kosten, nachgetragene Stunden (02.12.2026)

**Kontext:** Der Maschinensatz war bisher nur die Abschreibung (Kaufpreis ÷ Nutzungsdauer ÷ Stunden). Die Betriebsleitung rechnet nach dem Schema aus der Kostenrechnung (Abschreibung, Zinsansatz, Unterbringung, Versicherung, Reparatur, Diesel und Öl) und möchte nichts eintragen müssen, aber können. Außerdem zeigt der Zähler am Jahresende oft mehr Stunden als erfasst.

**Entscheidung:**
- **Satz** = feste Kosten je Jahr ÷ geplante Stunden + variable Kosten je Stunde; Abschreibung vom Kaufpreis (nicht vom Wiederbeschaffungswert), Zins auf das durchschnittlich gebundene Kapital (Kaufpreis + Restwert) ÷ 2. Ein eingetragener Satz (`cost_rates`, z. B. KTBL) geht weiter vor.
- **Neue Felder an `machines`:** `residual_value`, `fuel_l_per_h`, `repair_per_h`, `housing_per_year`, `insurance_per_year`, alle optional.
- **Standardwerte** in `cost_defaults` mit `valid_from`, wie die Stundensätze: es gilt der Stand am Tag der Arbeit. Die Migration legt einen Stand ab 2000-01-01 an (Diesel 1,80 €/l ohne Agrardiesel-Erstattung, Öl 1 % zu 3 €/l, Zins 5 %, Unterbringung 1 % und Versicherung 0,5 % vom Kaufpreis, Schlepper 6 l/h und 4 €/h). Verbrauch und Reparatur haben nur für Schlepper einen Standardwert, Anbaugeräte haben 0.
- **Nachgetragene Stunden** in `machine_hours_added` (Maschine, Tag, Stunden, Bemerkung), nur `admin`, online, nicht synchronisiert; Entfernen über `active`. Kein neues `machine_events`-Ereignis, weil ältere Apps eine unbekannte Ereignisart nicht verarbeiten können.
- **Auswertung:** je aktiver Maschine `machine_years` mit geplanten, erfassten und nachgetragenen Stunden, Zählerstunden aus zwei Zählerständen, festen Kosten anteilig zum Zeitraum, verrechneten und tatsächlichen Kosten.
- **Ohne Historie:** Die Maschinendaten selbst sind nicht nach Datum versioniert; eine Änderung von Kaufpreis oder Verbrauch wirkt auch auf frühere Zeiträume. Nur die Standardwerte haben ein Gültigkeitsdatum.

**Folgen:** Maschinenkosten steigen gegenüber der reinen Abschreibung deutlich (Mulcher im Test: 14 statt 5 €/h). Nachgetragene Stunden zählen zu keinem Schlag; Kosten je ha ändern sich dadurch nicht.


## ADR-078 · Sicherung: neue Versuche, verwaiste Sperren, Hinweis in der Web-Oberfläche (02.12.2026)

**Kontext:** In der Nacht auf den 02.12.2026 wählte sich der Internetanschluss des Heimservers um 02:31 neu ein (neue IP-Adresse), mitten im Hochladen zur Storage Box. restic brach ab und ließ seine Sperre zurück; spätere Läufe sicherten zwar, scheiterten aber am Ausdünnen, und `update.sh` verweigerte das Update. Bemerkt hat es niemand, weil es keinen Hinweis gab.

**Entscheidung:**
- **Neue Versuche:** `infra/backup.sh` versucht es nach 10 und nach 25 Minuten erneut (`BACKUP_RETRY_WAITS`, Sekunden). Eine Neueinwahl dauert Sekunden.
- **Verwaiste Sperren:** `restic unlock` vor jeder Sicherung. Es entfernt nur Sperren, die älter als 30 Minuten sind oder deren Prozess nicht mehr läuft; beim dritten Versuch ist die Sperre des ersten Laufs in jedem Fall verwaist.
- **Status:** Nach jedem Lauf schreibt das Skript `infra/state/backup.json` (`last_success`, `last_failure`, `failing_since`). `failing_since` ist der Zeitpunkt des ersten gescheiterten Laufs und bleibt, bis ein Lauf klappt. Die API liest die Datei schreibgeschützt (`/srv/state`) und gibt sie unter `GET /api/v1/admin/backup-status` aus (nur `admin`). Ohne Datei gilt keine Sicherung als eingerichtet, dann kein Hinweis. Klappte seit 36 Stunden keine Sicherung, gilt sie ebenfalls als gescheitert, ab dem Tag nach der letzten erfolgreichen.
- **Hinweis nur in der Web-Oberfläche:** kleiner Eintrag oben auf der Übersicht, „Datensicherung schlägt fehl seit {Tag}“ mit der letzten erfolgreichen Sicherung. Die Handys zeigen ihn nicht; der Server wird vom Browser aus betreut. Keine E-Mail, kein Dienst von außen.

**Folgen:** Ein dauerhaft gestörter Lauf verzögert ein Update um bis zu 35 Minuten, weil `update.sh` vorher sichert. Server ohne restic sehen nichts.



## ADR-079 · „Ganzer Schlag“ nach einem Teil ist der Rest (03.12.2026)

**Kontext:** Bei einer Aufgabe wird ein Schlag oft erst zum Teil bearbeitet (Zeilen oder Anteil) und an einem späteren Tag als „ganzer Schlag“ gebucht. Gemeint ist dann der Rest. Innerhalb eines Auswertungszeitraums ergab ADR-055 das schon, lag der Teil aber vor dem Zeitraum, zählte „ganzer Schlag“ die volle Fläche. Außerdem zählte die App beim Erfassen und in der Detailansicht einen doppelt angefangenen Schlag doppelt.

**Entscheidung (mit der Betriebsleitung abgestimmt):**
- Ein Eintrag zählt in der Auswertung höchstens die Fläche, die vom Schlag in diesem Durchgang noch übrig ist; „ganzer Schlag“ nach einem Teil ist also der Rest. Bei einer Aufgabe zählen dafür auch ihre Einträge vor dem gewählten Zeitraum mit.
- Die App zählt in der Summe eines Eintrags jeden Schlag höchstens mit seiner Fläche, wie die Auswertung.
- Die gebuchten Bewegungsdaten bleiben unverändert (CLAUDE.md Regel 2); gerechnet wird nur in der Auswertung und Anzeige.

**Folgen:** Die Fläche eines Zeitraums kann kleiner werden als bisher, wenn eine Aufgabe schon vorher begonnen war. Stunden und Kosten ändern sich nicht.


## ADR-080 · Kosten für abgehakte Arbeit aus der Zeit der Aufgabe schätzen (03.12.2026)

**Kontext:** Nur abgehakte Arbeit (ADR-047) hat keine Zeiten und damit bisher keine Kosten. In der Kostenaufschlüsselung je Schlag fehlte sie dadurch.

**Entscheidung (mit der Betriebsleitung abgestimmt):**
- Abgehakte Arbeit in einer Aufgabe bekommt Kosten nach dem Durchschnitt der Aufgabe. Grundlage sind die Einträge der Aufgabe mit Zeiten, an jedem Tag, also auch vor dem gewählten Zeitraum.
  - Lohn: AKh/ha der ganzen Kolonne samt Helfern mal abgehakter Fläche. Die Stunden werden gleichmäßig auf die Leute des abgehakten Eintrags verteilt, jeweils mit ihrem Satz, Helfer mit dem Helfersatz.
  - Maschinen: Maschinenstunden je ha der Aufgabe für dieselbe Maschine mal Fläche, mit dem Maschinensatz.
- Nur die Kosten werden geschätzt. Stunden, Fläche, AKh/ha und Stundenzähler der Maschinen bleiben ohne die abgehakte Arbeit.
- Ohne Aufgabe oder in einer Aufgabe ohne Einträge mit Zeiten bleibt es bei keinen Kosten.
- Nur die eigene Auswertung schätzt (`build_report(..., estimate_ticked=True)`); der Forschungs-Vergleich und andere Nutzer der Auswertung bekommen keine Schätzung.
- Anzeige unauffällig: geschätzte Kostenzellen mit „*“, darüber ein kleiner grauer Hinweis. Die API liefert `estimated_cost` je Lohn- und Maschinenzeile.

**Folgen:** Kosten je Schlag und je ha steigen, wo Arbeit nur abgehakt wurde. Der Maschinensatz-Vergleich (ADR-077) zählt die geschätzten Maschinenkosten zu „verrechnet“.


## ADR-081 · Stornierte Arbeitsgänge ausblenden, gelöschte wiederherstellen (03.12.2026)

**Kontext:** Eine Änderung bucht ein Storno und einen neuen Eintrag (ADR-031). In der Liste der Arbeitsgänge standen dadurch Storno, durchgestrichenes Original und neue Fassung nebeneinander.

**Entscheidung:**
- Die Liste zeigt keine Stornos und keine stornierten Einträge mehr. Abgelehnte Buchungen bleiben sichtbar.
- Ein geänderter Eintrag zeigt in der Ansicht einen unauffälligen Hinweis zur früheren Fassung, die frühere Fassung einen zur aktuellen.
- Ein stornierter Eintrag, an dessen Stelle nichts getreten ist, gilt als gelöscht. Gelöschte stehen unter ⋮ › „Gelöschte Arbeiten“.
- Wiederherstellen bucht eine Kopie des gelöschten Eintrags mit `corrects_id` auf ihn (wie eine Änderung, nicht als Storno des Stornos). Dürfen wie Stornieren: Erfasser oder `admin`.
- Bewegungsdaten bleiben unverändert (CLAUDE.md Regel 2); nur die Anzeige ändert sich. Backend unverändert.

**Folgen:** Eine wiederhergestellte Arbeit zählt wieder überall mit. Ob ein Ersatz eine Änderung oder eine Wiederherstellung ist, erkennt die App am gleichen Inhalt.


## ADR-082 · Mehrere Besuche eines Schlags beim Abschluss zusammenfassen (05.12.2026)

**Kontext:** Wer in einem Arbeitsgang mehrmals auf denselben Schlag zurückkehrt, bekam beim Beenden für jeden Besuch eine eigene Karte mit eigener Flächenangabe.

**Entscheidung:**
- Beim Beenden steht jeder Schlag einmal, mit den Zeiten aller Besuche darunter und einer Flächenangabe für den ganzen Schlag. Ebenso fasst die Ansicht eines Eintrags die Besuche je Schlag in einer Zeile zusammen.
- Gespeichert wird weiter ein Abschnitt je Besuch, damit Zeiten stimmen und ältere Server (ADR-056: Feldzeit = Spanne, keine Überschneidung) die Buchung annehmen.
- Die Fläche wird nach Zeit auf die Besuche verteilt (`splitArea`): „ganz“ bleibt bei jedem Besuch ganz, der Durchgang zählt den Schlag nur einmal (ADR-055). Reihen: jeder Besuch mindestens eine, der Rest nach Zeit; gibt es weniger Reihen als Besuche, wird daraus ein Anteil. Ein Anteil in % wird nach Zeit geteilt.
- Ungültige Eingaben werden unverändert weitergegeben, damit die Prüfung sie am Schlag meldet.

**Folgen:** Die Summe der Reihen oder Anteile eines Schlags entspricht der Eingabe; einzelne Besuche tragen nur Teilmengen.


## ADR-083 · Personen während laufender Arbeit hinzufügen und herausnehmen (05.12.2026)

**Kontext:** Die Kolonne einer laufenden Arbeit (ADR-032/035) stand beim Start fest. Wer später dazukam oder früher ging, ließ sich nicht richtig erfassen.

**Entscheidung (mit der Betriebsleitung abgestimmt):**
- Im Menü der laufenden Arbeit gibt es „Personen ändern“: Personen und Fremdarbeitskräfte (Helfer) hinzufügen oder herausnehmen. Nur wer eine Kolonne führen darf, sieht den Punkt.
- Die Zeit zählt ab dem Hinzufügen bzw. bis zum Herausnehmen. Die laufende Arbeit merkt sich frühere Kolonnen mit ihrem Ende (`crew_before`).
- Eine Änderung innerhalb einer Minute nach Start oder letzter Änderung gilt als Korrektur und ersetzt die Kolonne, ohne neuen Zeitabschnitt.
- Beim Speichern wird die Arbeit an den Wechselzeiten geteilt: ein Eintrag je Kolonne, jeweils vom Wechsel bis zum nächsten. Ein Besuch über einen Wechsel hinweg wird geteilt; GPS-Feldzeit anteilig nach Spanne, die Anfahrt bleibt beim ersten Teil. Abgehakte Schläge gehören zur Kolonne zur Zeit des Hakens.
- Jeder Eintrag hat wie bisher alle Personen mit denselben Schlägen und Zeiten; der Server bleibt unverändert (ADR-056). GPS-Punkte gehen an den Eintrag ihrer Zeit.

**Folgen:** Eine Arbeit mit Wechseln erscheint in der Liste als mehrere Einträge. Die Fläche eines Schlags zählt je Durchgang weiter nur einmal (ADR-055).


## ADR-084 · Gewannen aus dem ALKIS-WFS Rheinland-Pfalz (05.12.2026)

**Kontext:** Die Gewanne eines Schlags (ADR-052) kam bisher aus der Weingut.db (nur der eigene Betrieb), aus der Lage im FNN oder von Hand. Schläge aus der Flurstückssuche oder von Hand angelegte hatten keine.

**Entscheidung (mit der Betriebsleitung abgestimmt):**
- Der freie ALKIS-WFS des LVermGeo RLP (ADR-071) liefert je Flurstück die amtliche Lagebezeichnung (`lagebeztxt`, z. B. „In der Lautergewanne“). Ein aktueller Schlag ohne Gewanne bekommt die Lagebezeichnung des Flurstücks mit dem größten Anteil, wie beim Import.
- Automatisch beim Anlegen eines Schlags, beim Ändern seiner Flurstücke und nach dem Import (nur Schläge, denen der FNN keine Lage gab), sofern `cadastre_auto_fetch` an ist. Schlägt der Dienst fehl, bleibt der Schlag ohne Gewanne; das Anlegen scheitert nicht daran.
- Für vorhandene Schläge gibt es in der Schläge-Ansicht unter ⋮ „Gewannen ergänzen“ (`POST /admin/plots/fill-field-names`).
- Schläge mit Gewanne werden nie überschrieben. Nur Flurstücke in Rheinland-Pfalz (Kennzeichen beginnt mit 07).

**Folgen:** Die Lagebezeichnung ist bei Flurstücken an Straßen eine Adresse („Hauptstraße 68 A“); bei Weinbergen und Äckern ist es die Gewanne. Andere Bundesländer bräuchten ihren eigenen Dienst.


## ADR-085 · Seite „Datenquellen“ mit allen Quellenvermerken (05.12.2026)

**Kontext:** Die Lizenzen der genutzten offenen Daten (dl-de/by-2.0, CC BY 4.0) verlangen einen Quellenvermerk. Er stand bisher nur auf der Karte; Gewannen aus ALKIS (ADR-084) erscheinen aber auch in Listen und Auswertungen.

**Entscheidung:**
- „Mehr › Datenquellen“ nennt jede Quelle mit ihrem Zweck und dem Vermerk im Wortlaut des Lizenzgebers (nicht übersetzt), mit Link zur Lizenz: LVermGeo RLP (DOP20, Flurstücke, Gewannen; „[Daten bearbeitet]“), BKG basemap.de und GN250, LfU RLP (belastete Gebiete nach DüV), BVL (Pflanzenschutzmittel-Datenbank).
- Dazu die Lizenzen der verwendeten Software (`showLicensePage`).
- Der Vermerk auf der Karte bleibt.

**Folgen:** Neue Datenquellen kommen in `dataSources` (`app/lib/ui/shell/data_sources_screen.dart`). Für die BVL-Schnittstelle sind keine eigenen Nutzungsbedingungen bekannt; vor einer breiten Verteilung beim BVL nachfragen.


## ADR-086 · Aufgaben nach Weinbau/Ackerbau, Sperrflächen auf der Arbeitskarte (05.12.2026)

**Kontext:** Ein Betrieb mit Weinbau und Ackerbau sah beim Anlegen einer Aufgabe alle Arbeitsarten und Schläge. Auf der Arbeitskarte waren Schläge außerhalb der Aufgabe grau wie offene Schläge der Aufgabe.

**Entscheidung (mit der Betriebsleitung abgestimmt):**
- Beim Anlegen und Ändern einer Aufgabe wählt ein Betrieb mit beiden Zweigen „Weinbau“, „Ackerbau“ oder „Beides“. Danach werden nur passende Arbeitsarten (`FarmType.showsWorkType`) und in der Schlagauswahl nur Weinberge bzw. Äcker angeboten. Ein Wechsel nimmt unpassende Schläge und die unpassende Arbeitsart heraus.
- Die Wahl wird nicht gespeichert: Eine vorhandene Aufgabe zeigt den Zweig ihrer Schläge, ohne Schläge den ihrer Arbeitsart, sonst „Beides“ (`taskBranch`). Server und Datenmodell bleiben unverändert.
- Auf der Arbeitskarte einer Aufgabe ist jeder Schlag außerhalb der Aufgabe eine Sperrfläche: rote Füllung, rot gestrichelter Rand, darüber ein Hinweis. Wird ein solcher Schlag trotzdem bearbeitet, zeigt er wie jeder andere seinen Fortschritt. Sperrflächen zählen nicht zur Hektar-Anzeige.

**Folgen:** Arbeit außerhalb der Aufgabe bleibt möglich (z. B. über „Anderer Schlag“), fällt aber auf der Karte auf.

---

## ADR-087 · Fahrlinien einer Aufgabe für alle, die daran arbeiten (06.12.2026)

**Kontext:** Bei GPS-Arbeit sah man auf der Arbeitskarte nur den eigenen Standortpunkt und keine gefahrene Linie. Wer eine Aufgabe zu mehreren oder über mehrere Tage bearbeitet, sah nicht, wo schon gefahren wurde und wo die anderen gerade sind. Bisher durfte nur `admin` Rohspuren lesen, und zwar erst nach dem Speichern (ADR-035).

**Entscheidung (mit der Betriebsleitung abgestimmt):**
- Die eigene Linie wird während der GPS-Arbeit aus den Punkten auf dem Gerät gezeichnet (blau, an Pausen getrennt). Das funktioniert auch ohne Netz.
- Läuft GPS-Arbeit für eine Aufgabe, sendet das Gerät seine Punkte etwa alle 10 s an den Server (`PUT /tasks/{id}/live/{live_id}`, Tabelle `live_tracks`). Ohne neue Punkte geht der Stand höchstens einmal pro Minute. Die Sendung läuft nebenher und ohne dass etwas darauf wartet (Regel 1). Ohne Netz warten die Punkte auf dem Gerät, Abschluss und Verwerfen bleiben gemerkt, bis der Server sie hat. Arbeit ohne Aufgabe und Arbeit ohne GPS wird nicht geteilt.
- **Alle, die an der Aufgabe arbeiten dürfen** (`admin`, `staff`, zugewiesene Saisonkräfte), sehen auf der Arbeitskarte der Aufgabe die Linien der gespeicherten GPS-Einträge dieser Aufgabe, die laufenden Linien der anderen sowie deren aktuellen Standort. Der Standort erscheint als Symbol der Maschine (Traktor, Spritze, Fahrzeug, Erntemaschine; zu Fuß ohne Maschine) mit dem Vornamen. Jede Person hat eine feste Farbe, die eigene ist blau. Eine Linie gilt als laufend, wenn das Gerät sich in den letzten 2 Minuten gemeldet hat. Gelöschte Einträge (ADR-081) zeigen keine Linie.
- Die App fragt alle 10 s ab (`POST /tasks/{id}/tracks` mit der Zahl der Punkte, die sie schon hat; der Server schickt nur den Rest). Ein Echtzeitkanal (WebSocket) wäre für einen Betrieb dieser Größe zu aufwendig. Das Gerät behält die letzte Fassung, damit die Linien auch ohne Netz sichtbar bleiben.
- **Sichtbar, solange die Aufgabe offen ist.** Ist sie erledigt oder abgebrochen (und nicht zurückgenommen) oder inaktiv, liefert der Server keine Linien mehr und nimmt keine Punkte mehr an. Die Kopie auf dem Gerät wird beim nächsten Abruf gelöscht und nach 90 Tagen nicht mehr gezeigt. Danach gilt wieder ADR-035: Nur `admin` sieht die Spur je Eintrag, solange die Löschfrist läuft.
- Im Menü ⋮ der laufenden Arbeit schaltet „Fahrlinien anzeigen“ alle Linien und Symbole auf der Karte aus und wieder ein. Standard ist an. Die Wahl gilt je Gerät (Schlüssel `show_tracks`). Ausgeschaltet holt die Karte auch keine Linien mehr ab. Das eigene Senden bleibt davon unberührt.
- Die Ansicht einer offenen Aufgabe hat einen Abschnitt „Fahrlinien“. Dort sind alle Linien der Aufgabe und die Personen, die gerade arbeiten, auf einer Karte zu sehen, alle 10 s aktualisiert. Das funktioniert auch ohne laufende Arbeit und im Browser, sodass die Betriebsleitung am PC live verfolgen kann, wer wo fährt. Für die Karte gelten dieselben Rechte wie für die Linien. Der Anzeige-Schalter gilt nur für die Arbeitskarte.
- `live_tracks` ist eine Brücke bis zum Speichern. Sie wird nicht synchronisiert und ist keine Bewegungsdatentabelle. Nachts löscht der Server Zeilen, deren gespeicherter Eintrag seine Pakete hat (nach einer Stunde), spätestens aber nach 7 Tagen.

**Folgen:** Beschäftigte sehen den Standort von Kollegen während einer Aufgabe. Das ist eine Ausweitung gegenüber SPEC §12 und muss den Personen mitgeteilt werden (die Information übernimmt die Betriebsleitung, §12). Bei Funklöchern hinkt die Anzeige hinterher. Das Verwerfen ohne Netz entfernt die Linie erst, wenn das Gerät wieder online ist.

---

## ADR-088 · Rest des Schlags auch in der Arbeitsliste (10.12.2026)

**Kontext:** ADR-079 rechnete „ganzer Schlag“ nach einem Teil nur in der Auswertung als Rest. Die Arbeitsliste der App und die Ansicht eines Eintrags zählten weiter die volle Fläche. Beispiel: Beim Rebschnitt 2027 stand am 10.12. 1,40 ha in der Liste, obwohl vom Dornfelder nur noch ein Rest offen war.

**Entscheidung:**
- Liste und Eintragsansicht rechnen die Fläche wie die Auswertung (`passAreas`). Ein Durchgang ist eine Aufgabe, ohne Aufgabe die Arbeitsart an einem Tag. Der Schlag zählt darin höchstens mit dem, was von ihm noch übrig ist, auch wenn der Teil an einem früheren Tag gebucht wurde.
- Ein Besuch der Kolonne zählt einmal, auch wenn nur ein Teil der Kolonne dabei war (ADR-083).
- Abgehakte, gelöschte und abgelehnte Einträge zählen nicht für den Rest; sie zeigen ihre Fläche wie gebucht.
- Die gebuchten Bewegungsdaten bleiben unverändert (CLAUDE.md Regel 2).

**Folgen:** Die App rechnet mit den Einträgen, die sie kennt. Fehlt ein älterer Eintrag der Aufgabe auf dem Gerät, kann die Fläche dort größer erscheinen als in der Auswertung.

---

## ADR-089 · Pacht und Pflugtausch als zuschaltbares Modul (10.12.2026)

**Kontext:** Die Betriebsleitung möchte je Flurstück sehen, ob es Eigentum, gepachtet oder im Pflugtausch ist, mit dem Pachtvertrag dazu oder dem Hinweis, dass er fehlt. Pflugtausche laufen teils über mehrere Schritte (wir geben A, bekommen B, B wird gegen C weitergetauscht) und sind oft nur mündlich abgesprochen. Nicht jeder Betrieb braucht das.

**Entscheidung (mit der Betriebsleitung abgestimmt):**
- **Zuschaltbar.** `install.sh` fragt einmal „Pacht und Pflugtausch“ (Standard: nein, `SK_PACHT`). Später schaltet die Betriebsleitung es in der Web-App unter Mehr → Betrieb ein oder aus, oder per `python -m app.cli set-module leases an|aus`. Gespeichert in `farm_settings` unter `modules` (`{"leases": bool}`), auf die Geräte übertragen wie die Betriebsart. Ausschalten blendet nur aus, die Daten bleiben.
- **Nur `admin`, nur online** (Regel 4). Ausgeschaltet antwortet `/api/v1/admin/land` mit 404 `module_off`. Die Tabellen werden nicht auf Geräte synchronisiert.
- **Eigene Flurstücke** (`land_parcels`) statt der Katasterzeilen: Ein Pachtflurstück muss nicht im eingespielten Kataster liegen, und eine Änderung am Kataster darf keine Pacht verlieren. Beim Anlegen werden Fläche und Umriss aus dem Kataster übernommen, sonst von Hand. Art: Eigentum, Pacht, Pflugtausch (bewirtschaftet), Sonstiges.
- **Vereinbarungen** (`agreements`) sind schriftlich mit Dateien (PDF, JPEG, PNG, HEIC bis 40 MB, Ordner `documents`, nach SHA-256 abgelegt) oder mündlich mit Freitext. Eine Vereinbarung kann mehrere Pachten oder Tausche abdecken. „Abgelöst“ hält alte Verträge lesbar.
- **Pacht** (`leases`) je Flurstück: Verpächter, Beginn, Ende, stillschweigende Verlängerung um n Jahre, Kündigungsfrist, Pacht je Ar oder im Jahr, Teilfläche, Notiz. Den Stand (läuft, läuft bald aus, verlängert, abgelaufen) und die Kündigungsfrist rechnet der Server.
- **Pflugtausch** (`plough_swaps`): abgegebenes und bewirtschaftetes Flurstück (eins darf fehlen), Partner als Freitext, Flächen, Ausgleich im Jahr mit Zahlrichtung, Vereinbarung, Freitext. Mehrstufige Tausche ergeben sich als Kette über gemeinsame Flurstücke; die App zeigt sie in Reihenfolge.
- **Keine Zahlungen.** Nur die Höhe der Pacht und unter „11.11.“ eine Zusammenfassung, was jeder Verpächter an Martini aus den laufenden Pachten bekäme.
- Die App zeigt eine Karte, eingefärbt nach Stand (mit Vertrag, ohne Vertrag, läuft aus, Pacht fehlt, Tausch), eine Liste nach Gemarkung mit Filtern und die Martini-Übersicht.
- Die Weingut.db des eigenen Betriebs bleibt parallel bestehen. Abgleich und Erstimport laufen über den privaten Weingut-Abgleich, nicht über dieses Repository.

**Folgen:** Die Sicherung umfasst jetzt auch das Volume `documents`. Pachtdaten sind personenbezogen (Verpächter) und nur für `admin` sichtbar. Ohne Netz gibt es keine Pachtansicht.

---

## ADR-090 · Feldgrenzen für Lenksysteme exportieren (10.12.2026)

**Kontext:** Damit ein RTK-Lenksystem auf dem Traktor die Felder kennt, braucht es die Grenzen als Datei auf einem USB-Stick. Welches Format das Terminal liest, hängt vom Hersteller ab. Die gezeichneten Schlaggrenzen sind dafür oft zu ungenau.

**Entscheidung (mit der Betriebsleitung abgestimmt):**
- Unter Mehr → Betrieb gibt es den Punkt „Fläche für Lenksysteme exportieren“. Er ist nur für `admin` und funktioniert nur online (Regel 4). Man tippt die Schläge auf einer Karte an, wählt das Format und bekommt eine ZIP-Datei, die man auf den Stick entpackt.
- **Grenze aus dem Kataster.** Die Grenze eines Schlags ist die Vereinigung seiner ganzen amtlichen Flurstücke. Benachbarte Flurstücke werden zu einer Fläche ohne innere Linien. Die gezeichnete Schlaggrenze wird nicht verwendet.
- **Ohne Flurstück kein Export.** Schläge ohne Flurstück oder mit einem Flurstück, das im eingespielten Kataster fehlt, sind auf der Karte grau. Beim Antippen erscheint eine Meldung. Der Server lehnt sie mit 422 `guidance_no_parcels` ab und nennt die Schläge.
- **Teilflächen nur auf Wunsch.** Hat ein Schlag nur einen Teil eines Flurstücks (gleiche Regel wie in ADR-020), weist die App darauf hin und exportiert das ganze Flurstück. Erst wenn man für diesen Schlag „Nur den Teil des Schlags exportieren“ einschaltet, wird das Flurstück an der Schlaggrenze abgeschnitten (`part_plot_ids`).
- **Formate**, alle in WGS84 (EPSG:4326):
  - ISO-XML: ISOBUS-Auftragsdaten nach ISO 11783-10, Version 4.3 (erst Version 3; FendtONE verlangt laut Fendt ISOXML 4), Ordner `TASKDATA`. Jeder Schlag wird ein Feld (`PFD`) mit Feldgrenze (`PLN` Typ 1). Das Format ist voreingestellt, weil der eigene Betrieb Fendt fährt. Es eignet sich auch für Claas, Müller-Elektronik, Topcon und andere ISOBUS-Terminals.
  - Shapefile, allgemein: eine Datei mit allen Schlägen, z. B. für das John Deere Operations Center oder FendtONE.
  - Shapefile für Trimble: je Feld eine `Boundary.shp` unter `AgGPS/Data/<Betrieb>/<Betrieb>/<Feld>`.
  - Shapefile für Case IH / New Holland: je Feld eine Datei im Ordner `Shapefile`.
  - KML.
- **Shapefiles schreibt das Backend selbst** (`app/guidance/shapefile.py`) statt über eine weitere Bibliothek. Äußere Ringe laufen im Uhrzeigersinn. Texte stehen in Windows-1252, weil ältere Terminals die `.cpg`-Datei nicht beachten. Datei- und Ordnernamen sind in ASCII umgeschrieben (ä → ae).
- Herstellereigene Formate (John-Deere-Setup-Dateien, CNH `.CN1`) erzeugen wir nicht. Jedes dieser Systeme liest auch eines der offenen Formate.

**Nachtrag 12.12.2026:** Beim ersten Test hat das FendtONE-Terminal die ISO-XML-Datei vom USB-Stick als Task-Doc-Auftragsdaten übernommen, nicht als Feld. Fendt sieht für Felder aus anderen Programmen den Import in FendtONE offboard unter „Felder“ vor. Von dort gehen sie an die Traktoren. Der Hinweis in der App nennt diesen Weg.

**Folgen:** Die Ordnerstruktur auf dem Stick ist nach Herstellerangaben und Anleitungen Dritter gebaut. An einem echten Terminal getestet ist sie noch nicht; zuerst ist ISO-XML auf dem Fendt zu prüfen. Grenzen gibt es nur, wo das Kataster eingespielt ist (bisher Rheinland-Pfalz).

## ADR-091 · Düngung nach Düngeverordnung (11.12.2026)

**Kontext:** Betriebe müssen nach DüV und Landesdüngeverordnung den Düngebedarf vor der ersten Düngung ermitteln, jede Düngung binnen zwei Tagen aufzeichnen und die Jahressumme bis zum 31.3. des Folgejahres festhalten. In den roten (Nitrat) und gelben (Phosphat) Gebieten gelten strengere Regeln. Rheinland-Pfalz bietet dafür den „N-Düngeplaner RLP“ als Excel-Mappe an. Bisher führt der Betrieb diese Mappe von Hand.

**Entscheidung (mit der Betriebsleitung abgestimmt):**
- **Zuschaltbares Modul** `fertilising` wie Pacht (ADR-089): Schalter unter Mehr → Betrieb, `set-module fertilising`, Frage `SK_DUENGUNG` in `install.sh`. Ausgeschaltet ist es nur versteckt; die Daten bleiben.
- **Bedarfsermittlung wie im N-Düngeplaner RLP.** Die Tabellen der Mappe stehen in `app/fertilising/catalog.py`, die Rechenwege in `need.py`. Abgedeckt sind Weinbau, Ackerbau (55 Kulturen), Grünland, Feldfutter sowie Zweit- und Zwischenfrüchte. Gemüse und Heil-/Gewürzpflanzen fehlen vorerst. Die Ergebnisse stimmen mit der Mappe des Betriebs für 2026 überein: Weinberge 1 50 kg N/ha, Jungfeld 20, Winterweizen 207, Körnermais 164. Eine Ermittlung gilt für eine Bewirtschaftungseinheit aus einem oder mehreren Schlägen. Die Betriebsleitung kann N-Obergrenze und P2O5-Abfuhr von Hand überschreiben. Ein neues Erntejahr lässt sich aus dem vorigen übernehmen; Nmin und Datum bleiben dabei leer (Kulturen seit ADR-109 aus der neuen Saison). Die Ermittlungen sind Planungsdaten: nur `admin`, nur online, nicht auf den Geräten.
- **Alle Mengen in kg/ha.** Die Mappe rechnet in dt/ha; dafür wird durch 100 geteilt.
- **Dünger sind Produkte** mit `kind = fertilizer` und neuen Feldern: N, P2O5, K2O in kg/dt, N-Wirksamkeit in % (100 = mineralisch, weniger = organisch) und Festmist/Kompost. Die Betriebsleitung legt eigene an oder übernimmt sie aus der RLP-Liste.
- **Rote und gelbe Gebiete** kommen aus dem ArcGIS-Dienst des Landes (Layer 137 Nitrat, 138 Phosphat), derselbe Dienst wie die Kartenebene aus ADR-073. Eine Abfrage je Layer holt alle Flächen um die Schläge des Betriebs. Der Server misst dann den Anteil jedes Schlags. Ab 50 % gilt ein Schlag als im Gebiet; von Hand lässt sich das je Schlag festlegen. Die Tabelle `fertiliser_zones` gibt es nur auf dem Server.
- **Regeln und Fristen sind Vorgaben im Code** (`rules.py`), zum Beispiel: Weinbau höchstens 80 kg N/ha, Bedarf im roten Gebiet bis 31.3., Aufzeichnung binnen 2 Tagen, im roten Gebiet minus 20 % oder im Schnitt höchstens 80 kg Mineral-N und 160 kg Gesamt-N je ha, 170 kg N/ha aus organischen Düngern, Sperrfristen. Jede Vorgabe lässt sich je Erntejahr überschreiben (`farm_settings` `fertilising_rules`). Die Auswertung wird nicht gespeichert, sondern immer mit den aktuell gültigen Werten berechnet. Eine geänderte Regel gilt deshalb auch rückwirkend. Verstöße werden nur als Hinweise gezeigt und blockieren nie das Speichern. Die Sperrfristen sind vereinfacht (fester Zeitraum statt „ab Ernte der Hauptfrucht“) und vor dem Einsatz mit der Behörde abzugleichen.
- **Düngeplan → Aufgabe** wie beim Spritzplan (ADR-032): Ein freigegebener Plan legt eine Aufgabe mit der Arbeitsart `fertilising` an. Schläge und Termin folgen dem Plan (`tasks.fertiliser_plan_id`). Die Aufgabe und die Karte der laufenden Arbeit zeigen die Menge je ha und je Schlag. Beim Planen sieht man je Schlag die Obergrenze, was schon gedüngt ist, was der Plan bringt und was übrig bleibt.
- **Düngeaufzeichnungen sind Bewegungsdaten** (`fertiliser_records`, Regel 2). Sie liegen offline auf dem Handy, `admin` und `staff` schreiben sie, Saisonkräfte nicht. Ändern heißt Storno plus neue Aufzeichnung. Die App bietet dafür einfach „Ändern“ und „Löschen“ an. Der Server kopiert den Nährstoffgehalt des Düngers in die Aufzeichnung. Wird ein Gehalt später korrigiert, kann die Betriebsleitung die Aufzeichnungen des Erntejahres auf denselben Weg neu schreiben lassen.
- **Export** als PDF und Excel (openpyxl, neue Abhängigkeit) mit den Spalten der Mappe: Bedarfsermittlung, Aufzeichnung und Auswertung. Die amtliche Excel-Datei wird nicht befüllt.

**Folgen:** Die Lagerbuchung für Dünger ist noch nicht mit den Aufzeichnungen verbunden. Die Gebiete prüft nur der Server; er braucht dafür Internet und funktioniert in Rheinland-Pfalz. Neue Kulturen oder geänderte Tabellen der Mappe sind ein Code-Update in `catalog.py`.

## ADR-092 · Einrichtung im Browser (12.12.2026)

**Kontext:** Ein neuer Betrieb musste bisher viel im Terminal machen. Das Einrichtungsskript fragte nach Betriebsname, Betriebsleitung mit Passwort, Gemarkungen, Zusatzmodulen, Sicherungsziel und Updates. Danach musste man selbst wissen, was als Nächstes kommt. Für die meisten Betriebe ist das ohne Hilfe nicht machbar.

**Entscheidung (mit der Betriebsleitung abgestimmt):**
- **Das Skript fragt nur noch, was es selbst braucht:** Mietserver ja/nein, direkt oder Tunnel, die Adresse und beim Tunnel den Token. Gemarkungen lädt der Server ohnehin nach (ADR-071). Module, Sicherung und Updates gehen in den Browser; für cloud-init bleiben die `SK_`-Variablen.
- **Einrichtungslink statt Passwort im Terminal.** Am Ende zeigt das Skript `https://<Adresse>/setup?code=…` (CLI `setup-code`). Gespeichert ist nur ein Hash des Codes in `farm_settings` (`setup_code`).
  - Der Code gilt **einen Tag** und nur, solange es keine Betriebsleitung gibt. Danach wird er gelöscht.
  - Mehr als 10 falsche Codes in 15 Minuten sperren die Einrichtung vorübergehend.
  - Erfolg und Fehlschläge stehen im Anmeldeprotokoll (`setup_completed`, `setup_failed`).
  - Bei cloud-init wählt man den Code selbst (`SK_EINRICHTUNGSCODE`, mindestens 12 Zeichen) und gibt ihn unter `/setup` ein. Man muss sich nie am Server anmelden.
  - `create-admin` bleibt als Notweg.
- **Einrichtungs-Checkliste** auf der Übersicht der Web-App (`/admin/setup/checklist`), mit acht Punkten: Betrieb, Schläge, Umrisse, Mittel, Maschinen, Handys, Sicherung, Zusatzmodule.
  - Der Server hakt die Punkte nach den vorhandenen Daten ab. Nur „Zusatzmodule ansehen“ hakt man von Hand ab.
  - Sie lässt sich ausblenden und unter Mehr → Betrieb wieder anzeigen.
- **Server-Helfer.** Die API bekommt keine Root-Rechte.
  - Für Sicherungsziel, Probesicherung, automatische Updates und das Sicherungspasswort legt sie einen JSON-Auftrag in `infra/state/auftraege`. Das ist der einzige beschreibbare Ordner, eingebunden als `/srv/requests`.
  - `infra/helfer.py` läuft als root, gestartet von einer systemd-Path-Unit und alle 5 Minuten von einem Timer. Es prüft jeden Auftrag streng, kennt nur diese vier Aufträge und schreibt das Ergebnis nach `infra/state/helfer.json`.
  - Es nutzt nur die Python-Standardbibliothek. `deploy.sh` richtet es als root mit ein und startet sich nach einem Pull, der es selbst geändert hat, neu. So bekommen bestehende Server den Helfer beim nächsten Update.
- **Sicherungsziel nur mit eigenem Passwort.** Die Betriebsleitung bestätigt eine Änderung mit ihrem Passwort, und die Änderung wird protokolliert (`backup_target_changed`). Wer eine fremde Sitzung übernimmt, kann die Sicherung so nicht umlenken. Ein umgelenktes Ziel bekäme ohnehin nur verschlüsselte Daten.
- **Sicherungspasswort im Browser, bis es notiert ist.** Nach der Erstinstallation legt der Helfer es in `infra/state/notfall.json` ab. Die Datei können nur root und der API-Benutzer lesen.
  - Die Web-App zeigt das Passwort und ein Notfallblatt als PDF (Adresse, Ziel, Passwort).
  - Nach „Passwort notiert“ löscht der Helfer die Datei. Das Passwort steht dann nur noch in `infra/.env`.
  - Bestehende Server bekommen die Datei nicht.

**Folgen:** Die Einrichtung im Terminal dauert nur noch wenige Fragen. Die Adresse lässt sich weiterhin nur im Skript ändern, weil ein Fehler dabei alle aussperren würde. Eine Adresse ohne eigene Domain ist noch offen. Am echten Server getestet ist der Helfer bisher nur in einem Linux-Container, nicht mit systemd.

## ADR-093 · Module für alles außerhalb des Kerns (12.12.2026)

**Kontext:** Neue Betriebe sahen von Anfang an alle Bereiche, auch solche, die sie nie nutzen (Maschinenpflege, Kosten, Datenspende). Pacht und Düngung waren schon Module (ADR-089, ADR-091).

**Entscheidung:**
- Kern sind Schläge, Arbeit und Aufgaben, Arbeitsarten, Personen, Übersicht, Betrieb, Server und Sicherung und die Auswertungen ohne Kosten. Der Lenksystem-Export (ADR-090) bleibt ohne Schalter unter Betrieb.
- Module mit Vorgabe für neue Installationen:
  - an: Pflanzenschutz, Lager, Maschinen samt Maschinenpflege, Meldungen, GPS und Fahrlinien, Betriebsvergleich (ADR-094)
  - aus: Düngung, Pacht und Pflugtausch, Kosten, Abgleich mit der Weingut.db
- Gewählt wird beim ersten Anmelden auf derselben Seite wie Weinbau/Ackerbau, später unter Mehr → Betrieb. Den Weingut-Abgleich zeigt die App nur, wo er schon an ist.
- Ausschalten blendet nur aus: Tabs, Menüs, Übersicht, Auswahlfelder, Kostenspalten. Gespeicherte Daten bleiben und Uploads von Handys werden weiter angenommen. Ohne Lager wird der Verbrauch trotzdem gebucht, ohne GPS wird per Antippen gebucht, ohne Maschinen behält eine geänderte Buchung ihre Maschine.
- Der Server sperrt nur, was er selbst ausführt: Uploads der Weingut.db (`module_off`) und das Senden der Datenspende. Ein ausstehender Löschauftrag geht trotzdem raus.
- Migration 0033: Betriebe mit Schlägen behalten alles, was sie nutzen. Kosten und Weingut-Abgleich werden dort eingeschaltet, wo es Kostensätze oder einen Upload gibt.
- Eine App, die gegen einen älteren Server läuft, zeigt die Kosten weiter an.
- Der Checklistenpunkt „Zusatzmodule ansehen“ entfällt. „Mittel anlegen“ erscheint nur mit Pflanzenschutz oder Lager, „Maschinen anlegen“ nur mit Maschinen.

**Folgen:** Kleine Betriebe sehen eine schlanke App. Ohne Pflanzenschutz bleiben die Mittel über „Mittel und Lager“ erreichbar, solange das Lager an ist. Die Forschung bleibt zusätzlich an Weinbau und Web-App gebunden.

## ADR-094 · Forschung wird Betriebsvergleich (12.12.2026)

**Kontext:** Die Datenspende (ADR-058) stand als „Forschung“ im Menü, der Vergleich mit anderen Betrieben (ADR-059) nur als Gegenleistung am Ende. Für Betriebe ist aber der Vergleich der Grund mitzumachen.

**Entscheidung:**
- Bereich, Modul und Auswertung heißen **Betriebsvergleich**. Der Einwilligungstext nennt zuerst den Vergleich: Arbeitszeiten je Hektar neben anderen Betrieben, ohne Namen, für andere nur zusammengefasst ab fünf Betrieben. Danach folgt als Zusatz „Zusätzlich: Forschung“: Die Daten werden für spätere wissenschaftliche Auswertungen aufbewahrt.
- Was gesendet wird, wie geschützt und wann, bleibt unverändert. Der Text spricht von „ohne Namen (pseudonymisiert)“ und nicht von anonym, weil der Server des Betriebs den Schlüssel behält.
- Das Modul ist bei neuen und bestehenden Installationen an. Das zeigt nur die Seite und die einmalige Frage; gesendet wird weiterhin erst nach ausdrücklichem „Ja, mitmachen“.
- Neue Einwilligungsfassung `2026-12-12`. Wer schon teilnimmt, behält seine Fassung, und die gesendeten Datensätze tragen weiter die Fassung, der der Betrieb zugestimmt hat.
- Wer teilnimmt, findet auf der Seite oben „Vergleich ansehen“.

**Folgen:** Den Zweck beim Vergleichsdienst (`RESEARCH_PURPOSE`) sollte der Forschende passend formulieren, weil die App ihn im Text anzeigt. Die Webseite spricht noch von Datenspende.


## ADR-095 · KI-Assistent mit eigenem API-Schlüssel (13.12.2026)

**Kontext:** Betriebe wünschen sich, Fragen zu ihren Daten in eigenen Worten zu stellen („Was wurde letzte Woche in den Bannäckern gemacht?“) und Erledigtes per Satz zu erfassen. Ein lokales Modell ist auf den kleinen Servern zu schwach oder zu langsam. Ein Claude- oder ChatGPT-Abo dürfen fremde Programme nicht nutzen.

**Entscheidung:**
- Neues Modul **KI-Assistent** (`assistant`), bei neuen und bestehenden Installationen aus. Unter Mehr → Betrieb → KI-Assistent trägt die Betriebsleitung Anbieter (Anthropic oder OpenAI), Modell und den **eigenen API-Schlüssel** ein. Die Kosten rechnet der Anbieter direkt mit dem Betrieb ab. Ein lokaler Anbieter ist vorerst nicht vorgesehen.
- Ein Schlüssel wird erst gespeichert, wenn die Betriebsleitung den **Hinweis zur Datenübertragung** bestätigt hat: Anbieter und Land, was gesendet wird, Ersetzen der Namen, Training nach Anbieterbedingungen, Auftragsverarbeitung, was auf dem Server bleibt. Die Bestätigung gilt für einen Anbieter und eine Fassung (`CONSENT_VERSION`). Wer den Anbieter wechselt, bestätigt neu.
- Der Schlüssel liegt nur auf dem Server, mit Fernet verschlüsselt. Der Schlüssel dafür wird per HKDF aus `JWT_SECRET` abgeleitet, eine neue Variable in der `.env` ist also nicht nötig. Wer `JWT_SECRET` ändert, gibt den API-Schlüssel neu ein. Die API gibt ihn nie zurück, nur „…abcd“. Die Tabellen `assistant_config` und `assistant_usage` werden nicht auf die Geräte synchronisiert.
- Fragen dürfen die Betriebsleitung, standardmäßig auch feste Mitarbeiter, Saisonkräfte nur nach Freigabe. Für den ganzen Betrieb gilt eine **Monatsgrenze**, Vorgabe 500 Anfragen, einstellbar von 1 bis 100 000. Der Verbrauch steht auf der Einstellungsseite. Gespeichert wird je Anfrage nur Zeit, Person, Modell, Token und gegebenenfalls ein Fehlercode, nie der Inhalt. Der Server führt auch keinen Verlauf: Die App schickt das Gespräch jedes Mal mit.
- Alle Anfragen laufen über das Backend (`POST /api/v1/assistant/chat`). Das Modell bekommt **Werkzeuge**:
  - Lesend: Schläge, Arbeitsarten, Maschinen, Personen, gebuchte Arbeit, offene Aufgaben, Pflanzenschutz-Anwendungen, Lagerbestand, Meldungen.
  - Sie sehen nur, was die fragende Person in der App sieht, und nur eingeschaltete Module.
  - Kosten, Pacht, Personaldaten und Zugangsdaten gibt es nicht als Werkzeug.
  - Höchstens acht Modellaufrufe je Frage.
- **Namen von Personen** gehen nie an den Anbieter. Personen heißen dort „Person N“, nummeriert in Reihenfolge ihrer Anlage. Namen in der Frage und im bisherigen Gespräch werden vor dem Senden ersetzt und in der Antwort wieder eingesetzt. Schlagnamen sind Betriebsdaten und bleiben stehen.
- **Der Assistent speichert nie selbst.** Er kann Arbeitseinträge, Aufgaben (nur für die Betriebsleitung) und Meldungen *vorschlagen*. Die App zeigt den Vorschlag als Karte („Noch nicht gespeichert.“), und „Im Formular öffnen“ füllt das normale Formular vor. Gespeichert wird dort mit allen üblichen Prüfungen, mit Client-UUID und über den normalen Sync (Regeln 2, 3 und 8). Zu Pflanzenschutz und Düngung gibt der Assistent laut Systemanweisung keine Empfehlungen zu Mitteln, Aufwandmengen oder Auflagen.
- Der Assistent ist nur online verfügbar (Regel 1 bleibt): Der Knopf erscheint in Übersicht, Schlag und Aufgabe nur, wenn der Server ihn als verfügbar meldet. Auf breiten Bildschirmen öffnet er sich als Leiste rechts, auf Handys als eigene Seite. Die Seite, auf der die Person gerade ist, geht als Zusammenhang mit.
- Anbindung über die offiziellen SDKs `anthropic` und `openai`. Bei Claude gilt `effort: low` für die neueren Modelle, Opus und Sonnet bekommen den serverseitigen Ersatz bei Ablehnungen (`fallbacks: "default"`). Fehler der Anbieter kommen als eigene Codes zurück (Schlüssel abgelehnt, kein Guthaben, Modell unbekannt, ausgelastet …). Vorgabemodelle: `claude-haiku-5-5` (günstig, für Fragen und Einträge ausreichend) bzw. `gpt-5-mini`, in der App wählbar oder frei eintragbar.

**Folgen:** Neben dem Betriebsvergleich ist der Assistent der einzige Bereich, der Betriebsdaten an Dritte gibt, und der einzige, der sie an einen Anbieter außerhalb der EU sendet. Deshalb ist er aus, bis die Betriebsleitung ihn einschaltet, einen Schlüssel einträgt und den Hinweis bestätigt. Pflanzenschutz-Entwürfe schlägt er bewusst noch nicht vor. Später kann ein MCP-Zugang für Claude- und ChatGPT-Abos dieselben Werkzeuge nutzen (`app/assistant/tools.py`).

## ADR-096 · Web-App lädt alles vom eigenen Server, vorkomprimiert (13.12.2026)

**Kontext:** Die Web-App blieb beim Start mehrere Sekunden weiß, auf langsamen Anschlüssen auch über eine Minute. Flutter lädt die Grafik-Engine CanvasKit standardmäßig von `www.gstatic.com`. Das ist eine Verbindung mehr, hängt an Googles Erreichbarkeit und schickt bei jedem Start eine Anfrage an Google. Dazu kamen vier Schnitte Inter mit vollem Zeichensatz (je gut 400 kB), und die API komprimierte nur mit gzip.

**Entscheidung:**
- `app/web/flutter_bootstrap.js` setzt `canvasKitBaseUrl: "canvaskit/"`: CanvasKit kommt aus dem eigenen Build.
- `index.html` zeigt sofort einen Ladebildschirm (Logo, Kreis, ohne Text), bis das erste Bild der App steht.
- Inter ist auf lateinische Schrift mit Akzenten, griechisch, kyrillisch und gängige Zeichen gekürzt (`pyftsubset`, ohne Hinting). Das gilt auch für Android und iOS: Andere Zeichen fallen auf die Systemschrift bzw. im Browser auf Flutters Ersatzschriften zurück.
- Das Image (`infra/Dockerfile.prod`) legt Brotli-Kopien (`.br`) der großen Startdateien ab. `WebFiles` in `app/main.py` liefert sie an Browser, die `br` annehmen, sonst wie bisher gzip.

**Folgen:** Beim Start kommen etwa 3,2 statt 4,1 MB, ohne Google-Anfrage für die Engine. Flutters Ersatzschrift Roboto kommt weiter von `fonts.gstatic.com` (64 kB), weil sonst Zeichen außerhalb von Inter (z. B. Emojis in Notizen) fehlen würden. Der Image-Bau dauert gut eine Minute länger.

## ADR-097 · Arbeitsarten in Gruppen, getrennt nach Weinbau und Ackerbau (13.12.2026)

**Kontext:** Die Startliste hatte 26 Arbeitsarten, fast nur aus dem Weinbau, ohne Ordnung nach Themen. Welche Art zu welcher Sparte gehört, stand fest im App-Code (ADR-061); für Ackerbau war dort nur „Ernte (Acker)“ hinterlegt.

**Entscheidung:**
- `work_types` bekommt `work_group` (Rebschnitt & Holz, Laubarbeit, Ertrag & Lese, Bodenbearbeitung, Aussaat & Pflege, Pflanzenschutz, Düngung, Anlage, Ernte, Allgemein; leer = „Eigene“) und `branch` (Weinbau, Ackerbau; leer = beide). Beides geht per Pull an die Geräte (Drift-Schema 18).
- Migration 0035 ordnet die festen Arten ein und ergänzt 29 übliche Arbeiten beider Sparten, z. B. Kreiseln, Grubbern, Pflügen, Striegeln, Gülle ausbringen, Häckseln, Pressen, Ausgeizen, Pheromon-Dispenser. Mulchen, Fräsen, Kreiseln, Grubbern, Kalken usw. gibt es nur einmal, sie stehen in beiden Listen.
  - Eine eigene Art mit demselben deutschen Namen bekommt den festen Schlüssel statt einer Dublette (wie 0024).
  - „Bodenbearbeitung“ heißt jetzt „Bodenbearbeitung (sonstige)“, „Ernte (Acker)“ heißt „Mähdrusch“, beides nur, wenn der Name nicht geändert wurde.
  - „Aussaat“ gehört zum Ackerbau, im Weinbau gibt es dafür „Begrünung einsäen“.
- In Aufgabe, Arbeit nachtragen und Arbeitsmodus steht die Auswahl unter Gruppenüberschriften. Sie zeigt nur die Arten der gewählten Sparte, bei „Beides“ alle. Die Arbeitsart eines bestehenden Eintrags bleibt immer wählbar.
- Unter Mehr → Arbeitsarten stellt die Betriebsleitung Gruppe und Sparte auch für eigene Arten ein.
- Ein Server vor 0035 schickt keine Sparte: Dann gilt in der App weiter die feste Liste aus ADR-061, ohne Gruppen.

**Folgen:** Bestehende Betriebe bekommen die neuen Arten ebenfalls; nicht gebrauchte lassen sich ausschalten. Auswertung und Betriebsvergleich hängen weiter an den festen Schlüsseln; die neuen Arten haben noch keine Vergleichswerte. Wer bisher Begrünung im Weinberg als „Aussaat“ erfasst hat, sieht „Aussaat“ dort nur noch bei bestehenden Einträgen.

## ADR-098 · Connector für Claude und ChatGPT mit eigenem Abo (13.12.2026)

**Kontext:** Viele haben schon ein Abo bei Claude oder ChatGPT und möchten dort, wie bei Word mit Copilot, Fragen zur Schlagkartei stellen, ohne zusätzlich einen API-Schlüssel zu bezahlen. Fremde Programme dürfen das Abo nicht direkt nutzen. Erlaubt ist der umgekehrte Weg: Claude oder ChatGPT verbinden sich als „Connector“ über das Model Context Protocol (MCP) mit dem Server des Betriebs. Ausdrücklich gewünscht: keine echten Namen nach außen, in der App nachsehen können, wer hinter einem Kürzel steckt, und nichts automatisch speichern.

**Entscheidung:**
- Der Connector ist Teil des Moduls **KI-Assistent** (ADR-095) und hat dort einen eigenen Schalter „Connector erlauben“, Vorgabe aus. Ein API-Schlüssel ist dafür nicht nötig. Wer ihn nutzen darf, folgt denselben Einstellungen: Betriebsleitung, feste Mitarbeiter nach Einstellung, Saisonkräfte nur nach Freigabe.
- Einschalten geht erst nach Bestätigung eines **eigenen Hinweises** (`connector.CONSENT_VERSION`). Er nennt die Übertragung an Anthropic bzw. OpenAI (meist USA) über das Abo der jeweiligen Person. Er sagt auch, dass die Anbieter Gespräche bei privaten Abos ohne Widerspruch zum Training nutzen können und dass es dafür in der Regel keine Auftragsverarbeitung gibt.
- Der Server bietet unter `/mcp` einen MCP-Endpunkt an, gebaut mit dem offiziellen Paket `mcp` 2.3.0 (Low-Level-Server, Streamable HTTP ohne Sitzungen, JSON-Antworten). Dazu kommen die OAuth-Endpunkte `/authorize`, `/token`, `/register` und `/revoke` mit den Metadaten unter `/.well-known/…`. Die Clients registrieren sich selbst (Dynamic Client Registration); PKCE ist Pflicht.
  - **Ohne HTTPS:** Läuft der Server nicht unter einer HTTPS-Adresse (`PUBLIC_BASE_URL`), wird nichts davon eingebunden.
  - **Registrierung:** nur bei eingeschaltetem Connector, höchstens 200 Clients. Ungenutzte werden nach einem Tag aufgeräumt.
  - **Anmeldegrenze:** `/authorize`, `/token`, `/register` und `/revoke` haben dieselbe Grenze wie die Anmeldung.
- **Anmeldung ohne Passwortformular:**
  - `/authorize` leitet auf eine Warteseite (`/connect`). Sie zeigt einen achtstelligen Code (10 Minuten gültig) und lädt sich alle drei Sekunden neu, ohne Skript.
  - Die Person gibt den Code in der App unter Mehr → KI-Verbindungen ein. Die App zeigt, wer zugreifen will und wohin die Antwort geht (z. B. claude.ai), und fragt „Zulassen“ oder „Ablehnen“.
  - Danach schickt die Warteseite den Browser mit dem Autorisierungscode zurück.
  - So geht es auch für Mitarbeiter ohne Passwort, und bestätigt wird dort, wo die Person schon angemeldet ist. Falsche Codes zählen gegen die Anmeldegrenze.
- **Zugangsschlüssel:** Gespeichert werden nur SHA-256-Werte von Codes und Schlüsseln (`mcp_tokens`).
  - Zugangsschlüssel gelten eine Stunde, Erneuerungsschlüssel 30 Tage. Bei jeder Erneuerung wird auch der Erneuerungsschlüssel ersetzt.
  - Jede Verbindung ist ein Eintrag in `mcp_grants`. Die Person sieht ihre eigenen, die Betriebsleitung alle, und beide können trennen. Trennen löscht die Schlüssel sofort.
  - Ist eine Person deaktiviert, das Modul aus oder der Connector aus, liefern die Werkzeuge nichts mehr.
  - Neue Tabellen (nur auf dem Server, Migration 0035): `mcp_clients`, `mcp_auth_requests`, `mcp_grants`, `mcp_tokens`.
- **Werkzeuge:** dieselben wie beim Assistenten (`app/assistant/tools.py`), mit den Rechten der verbundenen Person und nur für eingeschaltete Module.
  - Dazu `about_farm`: Datum, Betriebsart, eigenes Kürzel und die Regeln, die beim Assistenten in der Systemanweisung stehen.
  - Alle Werkzeuge sind als nur lesend gekennzeichnet.
  - Höchstens 60 Aufrufe je Verbindung und Minute, zum Schutz des Heimservers.
- **Namen bleiben im Betrieb:**
  - Personen heißen „Person N“. N folgt der Reihenfolge der Anlage, deaktivierte Personen eingeschlossen, und bleibt deshalb dauerhaft gleich.
  - Anders als beim Assistenten werden Namen nicht wieder eingesetzt, weil Claude bzw. ChatGPT die Antwort selbst anzeigen. Auch Namen in Texten, die von dort kommen (etwa einer Notiz), werden vor der Rückgabe ersetzt.
  - Die App zeigt unter Mehr → KI-Verbindungen die Liste „Personenkürzel“ (`GET /api/v1/assistant/people`).
- **Nichts wird gespeichert:**
  - Die `propose_`-Werkzeuge liefern einen Link `…/#/assistant/draft?d=…`. Der Vorschlag steckt als Base64-JSON im Link selbst, auf dem Server bleibt nichts.
  - Der Link öffnet in der Web-App das normale Formular, vorausgefüllt. Kürzel werden dabei wieder zu Namen. Gespeichert wird dort mit allen Prüfungen (Regeln 2, 3 und 8).
  - Ein Link, der vor der Anmeldung aufgerufen wird, bleibt bis nach der Anmeldung erhalten.

**Folgen:** Mit dem Connector kann jede Person ihr eigenes Abo nutzen, für den Betrieb entstehen keine Kosten. Dafür liegen die Gespräche bei Claude bzw. ChatGPT, nach deren Bedingungen, und die Betriebsleitung sieht keinen Verbrauch, nur die Verbindungen. Der Server muss für die Rechenzentren der Anbieter erreichbar sein (Tunnel oder Caddy). Den ersten Test mit echtem Claude und ChatGPT gibt es erst nach der Auslieferung. Die genaue Benennung der Menüs dort kann sich ändern; die App beschreibt die Schritte deshalb nur grob.

## ADR-099 · Schlagbeschreibung als Modul, mit Jahreswerten je Weinjahr (14.12.2026)

**Kontext:** Unterlage, Pflanzjahr, Zeilen und Erziehung standen bisher für alle Betriebe im Schlag-Formular. Die Erziehung war dort ein festes Textfeld, obwohl sie sich mit den Jahren ändert, etwa beim Wechsel auf Minimalschnitt. Dasselbe gilt für die Bodenpflege. Schlaglänge, Schlagbreite und spitz zulaufende Schläge ließen sich nirgends festhalten.

**Entscheidung:**
- **Modul:** Neues Modul **Schlagbeschreibung** (`plot_description`), für neue Betriebe aus.
  - Ohne Modul zeigt der Schlag nur Name, Rebsorte bzw. Kultur, Größe und Flurstücke.
  - Mit Modul kommen Unterlage, Pflanzjahr, Zeilenzahl, Zeilen- und Stockabstand und Zeilenrichtung dazu, außerdem der Bereich „Beschreibung“.
  - Ausschalten blendet nur aus; das Formular schickt verborgene Werte unverändert zurück.
- **Jahreswerte** stehen in `plot_seasons`, je Schlag und Weinjahr (= Erntejahr):
  - **Weinberge:** Erziehung `training` mit Flachbogen, Halbbogen, Kordon, Minimalschnitt und Umkehrerziehung. Bei Flach- und Halbbogen kommt die Zahl der Ruten dazu (`training_canes`, 1 oder 2), angezeigt etwa als „2 Halbbögen“.
  - **Weinberge:** Bodenpflege `soil` mit „alle Gassen begrünt“, „jede 2. Gasse begrünt“ und „alle Gassen offen“.
  - **Äcker:** Bodenbearbeitung mit Pflug, Mulchsaat und Direktsaat, dazu Zwischenfrucht bzw. Untersaat. Die Kultur bleibt in `plot_crops`.
  - **Eigene Angaben:** Zu jeder Auswahl kann der Betrieb eigene Angaben hinzufügen. Sie werden als Text gespeichert und danach wie die festen Einträge angeboten.
  - **Pflege und Abgleich:** Gepflegt werden die Werte online durch die Betriebsleitung (Regel 4). Per Pull kommen sie auf die Handys (Drift-Schema 19), damit alle die Erziehung auch offline sehen.
- **Jahresabfrage:**
  - **Wann:** (geändert durch ADR-109: ab 1. November.) Vom 1. März an zeigt die Übersicht der Betriebsleitung die Karte „Weinjahr N: Schläge beschreiben“, bis jeder aktuelle Schlag einen Eintrag hat. Gezählt wird aus den Schlägen auf dem Gerät, die Karte erscheint also auch ohne Netz.
  - **Die Abfrage selbst:** Sie schlägt je Schlag den letzten Eintrag vor, bei einem Nachfolgezeitraum auch den des Vorgängers.
  - **Was man dort tun kann:**
    - alle offenen Schläge in einem Schritt „wie im Vorjahr“ übernehmen;
    - für eine Auswahl Erziehung oder Bodenpflege setzen;
    - einzelne Schläge ändern.
  - **Weitere Jahre:** Frühere Jahre lassen sich dort ebenfalls aufrufen.
- **Geschätzte Zeilen:** Der Server schätzt die Zeilen aus dem Umriss in EPSG:25832 (`GET /admin/plots/{id}/shape`). Das sind nur Schätzwerte; gespeichert wird davon nichts.
  - **Zeilenrichtung:** eingetragen, sonst die überwiegende Fahrtrichtung der GPS-Spuren auf dem Schlag (mindestens 100 m, 40 % in einer Richtung), sonst die lange Seite des kleinsten umschließenden Rechtecks.
  - **Zeilenzahl:** wird eingetragen, ohne Eintrag aus Breite ÷ Zeilenabstand.
  - **Zeilen:** Sie liegen gleichmäßig über die Breite verteilt, jede wird mit dem Umriss geschnitten. Je Zeilenende werden 2 m Vorgewende abgezogen.
  - **Ergebnis:** Breite, Länge, kürzeste, längste und mittlere Zeile, Zeilenmeter und Stöcke (Zeilenmeter ÷ Stockabstand).
  - **Spitze:** Werden die Zeilen zu einem Rand hin kürzer als 80 % einer vollen Zeile und ist die äußerste höchstens 60 % lang, läuft der Schlag spitz zu. Angegeben werden die Himmelsrichtung, die Zahl der kürzeren Zeilen und die kürzeste Zeile.
- **Migration 0037:**
  - Ein vorhandenes Erziehungsfeld wird zum Eintrag des letzten Weinjahrs, ab März ist das das laufende Jahr. Passt der Text zu keiner festen Auswahl, bleibt er als eigene Angabe stehen.
  - Betriebe, die eines der Zusatzfelder genutzt haben, bekommen das Modul eingeschaltet.

**Folgen:**
- Das alte Feld `plots.training_system` bleibt in der Datenbank, wird aber nicht mehr bearbeitet.
- **Datenspende** (Schema 2): Die neue Datei `plot_seasons.csv` enthält je Schlag und Weinjahr die Erziehung mit Ruten, die Bodenpflege bzw. Bodenbearbeitung und die Zwischenfrucht.
  - Gesendet werden nur die festen Schlüssel. Eigene Angaben gehen nur als `own` hinaus, weil darin Namen oder Orte stehen können. Notizen gehen nie hinaus.
  - `plots.csv/training_system` trägt die Erziehung des letzten Weinjahrs, sonst wie bisher die alte feste Angabe.
  - Bodenpflege und Zwischenfrucht nennt erst die Einwilligungsfassung `2026-12-14`. Betriebe mit einer älteren Fassung senden davon nichts, nur die Erziehung, die ihr Text schon nannte.
  - Der Forschungs-Eingang nimmt die neue Datei an. Er muss deshalb **vor** den Betrieben aktualisiert werden, sonst lehnt er deren Datensätze ab, und sie senden am nächsten Tag erneut.
- **Betriebsvergleich nach Erziehung:**
  - Je Arbeitsart gibt es zusätzlich Werte je Erziehungsgruppe: Bogen (Flach- und Halbbogen zusammen), Kordon, Minimalschnitt und Umkehrerziehung.
  - Ein Arbeitsgang zählt zu der Gruppe, die sein Schlag im Weinjahr hatte.
  - Es gelten dieselben Grenzen wie für den Gesamtwert, jetzt je Gruppe: mindestens fünf freigegebene Betriebe und mindestens 0,5 ha.
  - Der Betrieb sieht nur die Gruppen, die er selbst hat, als Zeile „nur Minimalschnitt“ unter der Arbeitsart.
- Die Schätzung braucht den Server. Auf dem Handy ohne Netz fehlt sie, die Jahreswerte sind dagegen da.

## ADR-100 · Einrichtung ohne Terminal: Cloud-Init-Text, Storage Box mit Passwort, Flurstücke im Browser (14.12.2026)

**Kontext:** Ab dem Einrichtungslink läuft die Einrichtung im Browser (ADR-092). Davor brauchte der übliche Weg ein Terminal: SSH-Schlüssel erzeugen, am Server anmelden, Befehl einfügen. Der Weg über Cloud-Init ohne Terminal war nur ein Nebenweg, und der Einrichtungscode musste selbst ausgedacht und in eine YAML-Vorlage geschrieben werden. Für die Sicherung mussten Laien eine sftp-Adresse mit Port 23 und doppeltem Schrägstrich abtippen und einen Schlüssel ins Kundenkonto der Storage Box kopieren. Flurstücke nach Teilungen nachzuladen ging nur per `app.cli fetch-cadastre` auf dem Server. Der Einrichtungslink galt nur einen Tag.

**Entscheidung:**
- **Cloud-Init ist der Hauptweg.** Die Webseite `/einrichten` erzeugt aus der Adresse den fertigen Text für das Feld „Cloud-Init“ / „User Data“, mit einem zufälligen Einrichtungscode (16 Zeichen ohne verwechselbare, `crypto.getRandomValues`) und dem fertigen Einrichtungslink zum Aufschreiben. Das läuft nur im Browser (`static/vorlage.js`), nichts wird verschickt. Die Webseite erlaubt dafür eigene Skripte (`script-src 'self'`). Ein SSH-Schlüssel ist auf diesem Weg nicht nötig. Der Terminal-Weg bleibt als aufklappbarer Abschnitt für Anbieter ohne Cloud-Init-Feld und für den eigenen Rechner mit Tunnel.
- **Der Einrichtungscode gilt 7 Tage** statt einem Tag. Beim Cloud-Init-Weg zählt das ab dem ersten Start des Servers, Bestellung und DNS-Eintrag dürfen sich also hinziehen. Er gilt weiterhin nur, bis es eine Betriebsleitung gibt.
- **Hetzner Storage Box mit Benutzerkennung und Passwort:** Unter Mehr → Betrieb → Server und Sicherung gibt es dafür einen eigenen Weg neben „Anderes Ziel“. `POST /api/v1/admin/server/storage-box` (eigenes Passwort zur Bestätigung, wie beim Ziel) legt einen Auftrag `storage_box` für den Server-Helfer ab. Der Helfer baut das Ziel `sftp://<kennung>@<hauptkonto>.your-storagebox.de:23//schlagkartei`, legt Schlüssel und known_hosts an wie bisher und hinterlegt den Schlüssel einmal mit dem Passwort der Box über deren Befehl `install-ssh-key`. Das Passwort geht nur über die Umgebung an ein kurzlebiges `SSH_ASKPASS`-Skript (OpenSSH ≥ 8.4, `SSH_ASKPASS_REQUIRE=force`). Danach folgt gleich die Probesicherung. Ist der Schlüssel schon hinterlegt, wird das Passwort nicht benutzt.
- **Flurstücke im Browser:** Mehr → Betrieb → Flurstücke listet die geladenen Gemarkungen mit Anzahl und Stand. Eine Gemarkung lässt sich suchen und laden, eine geladene neu laden (`GET/POST /api/v1/admin/cadastre/districts[/{nummer}]`, nur Betriebsleitung). Der Ablauf ist derselbe wie bei `fetch-cadastre`.

**Folgen:**
- Das Passwort der Storage Box liegt kurz als Auftragsdatei (0600) im Auftragsordner, bis der Helfer sie liest und löscht. Es landet nicht in `.env`, im Zustand oder im Protokoll. Ohne „SSH-Unterstützung“ und „Externe Erreichbarkeit“ bei der Box scheitert die Anmeldung; die Meldung nennt beide Schalter.
- Mit echten Bestellungen bei Hetzner (Cloud-Init-Feld, Storage Box) ist der Ablauf noch nicht durchgespielt; die Tests spielen den Helfer mit nachgebildetem `ssh` durch.
- Domain und DNS-Eintrag bleiben die größte Hürde. Eigene Adressen unter open-schlagkartei.de sind als nächster Schritt in Diskussion.

## ADR-101 · Kostenlose Adressen unter open-schlagkartei.de (14.12.2026)

**Kontext:** Nach ADR-100 waren Domain und DNS-Eintrag die größte Hürde für Betriebe ohne Technikkenntnisse. Wer keine Domain hat, musste eine bestellen und dort einen A-Eintrag auf die IP-Adresse des Servers anlegen, die man erst nach der Bestellung kennt.

**Entscheidung:**
- Ein kleiner **Adressdienst** (`app.addresses`, eigener Container auf dem Server des Projekts unter `adressen.open-schlagkartei.de`) vergibt Namen wie `weingut-mueller.open-schlagkartei.de`. Er setzt nur DNS-Einträge bei Cloudflare (A/AAAA, „DNS only“, Kommentar `schlagkartei-adressen`). Betriebsdaten laufen nie über ihn, der Betrieb spricht direkt mit seinem Server, der sein Zertifikat wie bisher selbst holt (ADR-072).
- **Freie Anmeldung, frei wählbare Namen, keine Dopplungen** (Entscheidung des Nutzers):
  - 3 bis 40 Zeichen aus Kleinbuchstaben, Ziffern und Bindestrichen. Umlaute werden ausgeschrieben, Leerzeichen werden zu Bindestrichen.
  - Namen, die sich nur durch Bindestriche unterscheiden, gelten als derselbe Name (`weingut-mueller` = `weingutmueller`).
  - Gesperrt sind Namen des Projekts (www, demo, forschung, mail, …) und Bestandteile, die nach fremden Anmeldeseiten aussehen (bank, paypal, sparkasse, `xn--` …).
  - Ein Name, für den es in der Zone schon fremde Einträge gibt, gilt als vergeben.
- **Ablauf:**
  1. Auf `/einrichten` prüft die Webseite den Wunschnamen beim Tippen (`GET /v1/names/{name}`) und reserviert ihn auf Knopfdruck für 7 Tage (`POST /v1/reservations`). Die Antwort enthält einen Reservierungscode, der mit `SK_NAME` und `SK_NAME_CODE` in den Cloud-Init-Text geht.
  2. Beim ersten Start holt `install.sh` den Namen mit dem Code ab (`POST /v1/names`, über IPv4). Der Dienst legt den Eintrag auf die Absenderadresse und gibt einen Schlüssel zurück, der als `ADRESSE_TOKEN` in `infra/.env` steht.
  3. Mit dem Schlüssel meldet der Server über IPv6 zusätzlich einen AAAA-Eintrag und bei jedem erneuten Lauf von `install.sh` seine aktuellen Adressen (`PUT`). Er kann den Namen damit auch aufgeben (`DELETE`).
  - Auf dem Terminal-Weg fragt `install.sh` bei direktem Zugang zuerst nach einer kostenlosen Adresse; dort geht es ohne Reservierung, wenn der Name frei ist.
- Gespeichert werden nur Name, Prüfwerte von Code und Schlüssel sowie die IP-Adressen der Server, in einer SQLite-Datei, die mit dem Forschungs-Eingang gesichert wird. Die IP-Adressen der Besucher zählt der Dienst nur im Arbeitsspeicher für die Mengenbegrenzung: 10 Reservierungen und 10 Übernahmen je Stunde und Adresse, 60 Prüfungen je Minute.
- Nur private oder interne Adressen werden abgelehnt; der Eintrag zeigt immer auf den anfragenden Rechner selbst.
- Ohne Cloudflare-Token reserviert der Dienst nichts und antwortet mit `dns_unavailable`. Die Webseite sagt dann, dass der Dienst gerade nicht erreichbar ist.
- Pflege auf dem Server: `python -m app.addresses.admin list | delete <name> | block <name>`.

**Folgen:**
- Das Projekt steht dafür gerade, dass die Domain bestehen bleibt. Ein späterer Umzug eines Betriebs auf eine eigene Domain heißt: Handys neu anmelden.
- Namen sind öffentlich, im DNS und in den Zertifikats-Logs. Man kann also sehen, welche Betriebe einen Namen haben.
- Wer einen Server neu aufsetzt, ohne die alte `infra/.env` zu behalten, verliert den Schlüssel. Den Namen gibt dann die Projektleitung von Hand frei (`admin delete`).
- Ein fremder Server unter `*.open-schlagkartei.de` könnte Cookies für die ganze Domain setzen. Die Webseite setzt keine Cookies. Betroffen wäre höchstens der Demo-Server mit seinen Beispieldaten; echte Betriebe haben eigene Adressen. Soll das ausgeschlossen sein, braucht der Dienst eine eigene Domain (Zone per Einstellung `ADDRESSES_ZONE`).
- Let's Encrypt stellt je Domain höchstens 50 neue Zertifikate pro Woche aus. Bei vielen neuen Betrieben in einer Woche könnte das knapp werden; dann hilft eine eigene Domain nur für die Betriebe.
- Die Webseite darf dafür den Adressdienst anfragen (`connect-src`). Die Datenschutzerklärung nennt den Dienst.

## ADR-102 · Neben einem vorhandenen Webserver einrichten (14.12.2026)

**Kontext:** Betriebe haben teils schon einen eigenen Server, auf dem eine Webseite oder ein Shop läuft. Das Einrichtungsskript ging bisher von einem leeren Server aus: Auf einem gemieteten Server belegte caddy die Ports 80/443 (Konflikt mit nginx/Apache), `ufw` ließ nur noch SSH und HTTPS durch (Mail, FTP oder ein Panel wären von außen zu) und mit hinterlegtem Schlüssel wurde die Passwort-Anmeldung abgeschaltet.

**Entscheidung:**
- `infra/install.sh` erkennt einen belegten Port 80/443 und den Webserver (`ss -ltnp`). Dann fragt es „neben oder tunnel?“ (Vorgabe neben); `SK_ZUGANG=direkt` bricht in diesem Fall mit Erklärung ab.
- **neben** (`SK_ZUGANG=neben`, `ZUGANG=neben` in `infra/.env`): kein caddy, kein Tunnel (`TUNNEL_SCALE=0`). Die API lauscht wie immer nur auf `127.0.0.1`; ist Port 8000 belegt, nimmt das Skript den nächsten freien bis 8099 (`API_PORT`, gilt bei jeder Erstinstallation).
- Firewall, fail2ban und SSH-Härtung entfallen bei neben. Der vorhandene Server gehört dem Betrieb, das Skript ändert dort nichts außer Docker und dem eigenen Ordner.
- Das Skript schreibt Vorlagen für nginx und Apache nach `infra/webserver/` (nicht im Git), zeigt die passende an und wartet, bis der Webserver eingerichtet ist. Beide setzen `CF-Connecting-IP` immer selbst auf die Adresse des Aufrufers (die API liest die Absenderadresse daraus, `client_ip`), erlauben Uploads bis 64 MB (größte Datei 50 MB) und reichen `X-Forwarded-Proto` weiter. Zertifikat per certbot; bei Panels (Plesk, ISPConfig) eine Weiterleitung mit denselben Werten.
- Kostenlose Adressen (ADR-101) gibt es dabei nicht, nur die eigene Domain: Der vorhandene Webserver müsste sonst ein Zertifikat für einen Namen unter fremder Domain pflegen.
- Die Webseite `/einrichten` hat dafür eine dritte Auswahl „Vorhandener Server, z. B. mit Shop“ mit Vor- und Nachteilen und einem Prüfschritt.

**Folgen:**
- Die Verantwortung für TLS, Firewall und Weiterleitung liegt beim Betrieb bzw. seinem Webserver. Fehlt `CF-Connecting-IP`, sieht die API alle Anfragen als 127.0.0.1 und die Anmelde-Bremse trifft alle gemeinsam.
- Ein Update oder eine Panne am Shop kann die Schlagkartei treffen und umgekehrt. Die Seite empfiehlt deshalb weiterhin einen eigenen kleinen Server.
- Nicht automatisch getestet: die Vorlagen sind in Containern mit nginx und Apache geprüft (Kopfzeilen, 30-MB-Upload), der ganze Lauf auf einem echten Server mit Shop noch nicht.

## ADR-103 · Mehrere Betriebe in einer App (14.12.2026)

**Kontext:** Jeder Betrieb hat seinen eigenen Server (ADR-056), die App war aber nur bei einem angemeldet. Wer in zwei Betrieben arbeitet, etwa im eigenen und beim Nachbarn oder in zwei Betrieben der Familie, musste sich abmelden und verlor dabei alle Daten auf dem Gerät. Die Web-Version ging nur mit Netz und ohne GPS.

**Entscheidung:**
- Die App für alle Betriebe (ohne `SERVER_URL`) kann bei **mehreren Betrieben** angemeldet sein. Geöffnet ist immer genau einer. Eine Mandantentrennung auf dem Server gibt es weiterhin nicht, jeder Betrieb bleibt eine eigene Instanz.
- **Getrennt je Betrieb:**
  - Tokens im Schlüsselbund unter eigenen Schlüsseln;
  - Datenbank und Fotos in einem eigenen Ordner `farms/<id>`.
- **Ältere Installationen:** Der Betrieb einer Installation von vor dieser Entscheidung behält seine Schlüssel (`session`, `refresh_token`) und seinen Ordner `data`. Beim Update wird nichts verschoben. Kartenstil und Kachel-Speicher bleiben in `data` und gelten für alle Betriebe.
- **Liste der Betriebe:** Sie steht im Schlüsselbund (`farm_profiles`) mit Server, Name der Person, Betriebsname (neu in `GET /auth/me` als `farm_name`) und der Zahl der beim Verlassen nicht gesendeten Einträge.
- **Wechseln** unter Mehr → Betrieb, auf dem Tablet im Seitenmenü:
  - Nur ohne laufende Arbeit, sonst lehnt die App ab. GPS-Aufzeichnung und Live-Standort gehören zur offenen Arbeit.
  - Vor dem Wechsel wird abgeglichen, soweit das Netz reicht. Was übrig bleibt, wird gesendet, wenn der Betrieb wieder geöffnet ist. Die Auswahl zeigt die Zahl der nicht gesendeten Einträge.
  - Abgeglichen wird nur der offene Betrieb, im Hintergrund nicht die anderen.
- **Hinzufügen:** Der Anmeldecode eines weiteren Betriebs wird über „Weiteren Betrieb hinzufügen“ gescannt. Ein Anmelde-Link, der bei geöffneter App ankommt, führt auf dieselbe Seite. Die Rückfrage mit der Server-Adresse bleibt (ADR-056). Ein Server, der schon angemeldet ist, wird abgelehnt.
- **Name des Betriebs:** Bei mehr als einem Betrieb steht der Name des offenen Betriebs als Titel der Übersicht, damit niemand im falschen Betrieb bucht.
- **Abmelden und Sperren** betreffen nur den offenen Betrieb. Danach öffnet sich der zuletzt genutzte andere Betrieb, und ein Hinweis nennt den entfernten. Erst beim letzten Betrieb wird wie bisher alles gelöscht.
- Builds für einen Betrieb (`SERVER_URL`) und die Web-Version bleiben bei genau einem Betrieb.
- **Schließen der Datenbank:** `db.close()` wartet, bis jeder Abfrage-Stream sein Ende bestätigt hat. Riverpod pausiert aber die Streams nicht sichtbarer Seiten, und ein pausierter Stream bestätigt nie. Deshalb wird nur die Verbindung zur Datei geschlossen (`executor.close()`), die Streams verschwinden mit ihren Providern.
  - Das betraf schon das bisherige Abmelden: Datenbank, Fotos und Anmeldung blieben dann auf dem Gerät, und nach einem Neustart war das Gerät wieder angemeldet.
  - Gefunden beim Test mit zwei Servern im Simulator (`integration_test/farm_switch_test.dart`, wird von Hand gestartet).
- Nach dem Hinzufügen und nach dem Wechsel öffnet die App die Übersicht des neuen Betriebs.

**Folgen:**
- Der Chatverlauf des KI-Assistenten und der Gruppenfilter der Schläge beginnen je Anmeldung neu.
- Nicht gesendete Einträge eines nicht geöffneten Betriebs warten, bis er geöffnet wird.
- Eine Person mit vielen Betrieben muss für jeden Betrieb einen eigenen Anmeldecode haben.


## ADR-104 · Robustheit nach dem Bug-Test: Abgleich, Anmeldesperre, Eingaben (15.12.2026)

**Kontext:** Ein Bug-Test von Server und Web-App am 15.12.2026 fand drei Schwachstellen:
- Ein einzelner Wert, den PostgreSQL ablehnt, ließ `POST /sync/push` für die ganze Sendung mit 500 scheitern. Beispiele sind ein Nullzeichen in einer aus einem PDF kopierten Notiz oder eine Zahl über der Spaltengrenze. Die App brach danach auch das Holen ab und schickte beim nächsten Mal dieselbe Sendung. Das Gerät bekam keine neuen Daten mehr.
- Zehn falsche Passwörter von irgendwoher sperrten einen Benutzernamen für 15 Minuten (ADR aus der Prüfung vom 29.11.). Wer den Namen der Betriebsleitung kannte, konnte sie so dauerhaft aus der Web-Oberfläche aussperren.
- Admin-Formulare mit Nullzeichen und Auswertungen mit unmöglichem Zeitraum antworteten mit 500.

**Entscheidung:**
- **Abgleich:** Jede Änderung einer Sendung läuft in einem eigenen Sicherungspunkt (Savepoint).
  - Ein Nullzeichen irgendwo im Inhalt wird vorab abgelehnt (`invalid_payload:nul_character`).
  - Lehnt die Datenbank einen Wert selbst ab (Datenfehler, SQLSTATE-Klasse 22 oder Umwandlungsfehler von asyncpg), wird nur diese Änderung abgelehnt (`invalid_value`). Der Rest der Sendung geht durch.
  - Andere Datenbankfehler (Verbindung, Sperren) bleiben ein 500, damit die App die Sendung später erneut schickt und nichts verliert.
- **App:** Antwortet der Server beim Senden mit einem Fehler, holt die App trotzdem die neuen Daten ab. Die Ausgangsliste bleibt erhalten, und der Lauf wird als fehlgeschlagen gemeldet.
- **Anmeldesperre:**
  - Nach 10 Fehlversuchen je Benutzername und Absenderadresse in 15 Minuten wird nur diese Adresse gesperrt.
  - Über alle Adressen zusammen wird der Name erst nach 100 Fehlversuchen gesperrt. Das bremst weiter verteilte Angriffe, Aussperren kostet aber viele Anfragen von vielen Adressen.
  - Eine erfolgreiche Anmeldung setzt die Zählung wie bisher zurück.
- **Eingaben:** Lehnt die Datenbank einen Wert ab, antwortet jede Schnittstelle mit 422 `{"code": "invalid_value"}` statt 500. Die Auswertung nimmt Saisons nur von 2000 bis 2100 und Zeiträume von 1900 bis 2200 an.
- **Musterbetrieb:** Lange Arbeiten werden auf Arbeitstage von höchstens 8 Stunden Feldzeit verteilt, die mit dem gezogenen Tag enden. Die Fläche wird anteilig aufgeteilt, damit sie je Durchgang einmal zählt. Bisher gab es Einträge wie Rebschnitt 7:30 bis 0:47.

**Folgen:** Ein abgelehnter Eintrag erscheint auf dem Gerät mit Grund, wie andere abgelehnte Einträge. Ältere App-Stände profitieren schon vom Server-Teil, denn dort scheitert die Sendung nicht mehr. Die Sperre je Name greift später als bisher. Ausgeglichen wird das durch die Sperre je Adresse, die Begrenzung je IP und die Mindestlänge von 12 Zeichen für Passwörter.


## ADR-105 · Ein Jahr für alles: November bis Oktober, benannt nach dem Oktober (15.12.2026)

**Kontext:** Die Übersicht zeigte im Dezember 2026 „Weinjahr 2026“ neben „Saison 2027“, die Düngung „Erntejahr 2026“. Drei Zählungen liefen nebeneinander:
- Auswertung und Betriebsvergleich: November bis Oktober (ADR-034).
- Schlagbeschreibung: März bis Februar (ADR-099).
- Düngung und Ackerkultur: das Kalenderjahr.

Außerdem nahm der Server Arbeit in jedem beliebigen Jahr an, etwa 2030 oder 0001.

**Entscheidung (mit der Betriebsleitung abgestimmt):**
- **Ein Jahr für alle Bereiche:** November bis Oktober, benannt nach dem Jahr des Oktobers, also der Ernte. Das gilt für Auswertung, Betriebsvergleich, Weinjahr der Schlagbeschreibung, Düngejahr, Ackerkultur und Pflanzjahr der Gruppen. Server und App haben dafür je eine einzige Funktion: `season_of` in `app/reports/service.py` und `seasonOf` in `app/lib/core/season.dart`.
- **Abfrage im März** (geändert durch ADR-109: ab 1. November)**:** Was man erst im Frühjahr weiß, wird bewusst erst ab März abgefragt. Die Karte „Weinjahr N: Schläge beschreiben“ erscheint von März bis Oktober, solange ein Schlag ohne Eintrag ist. Von November bis Februar erscheint sie nicht.
- **Düngung:** Das Düngejahr ist der gleiche 12-Monats-Zeitraum. Die DüV lässt einen vom Kalenderjahr abweichenden Zeitraum zu.
  - Tagesangaben der Regeln (`rules.day`) für November und Dezember liegen im Vorjahr des Düngejahrs.
  - Fristen im Frühjahr, etwa der 31.03. für Bedarf im roten Gebiet und für den Nährstoffvergleich des Vorjahres, bleiben im Jahr des Oktobers bzw. im Folgejahr.
  - Neue Aufzeichnungen bekommen das Düngejahr ihres Tages vorbelegt.
- **Arbeit nur von 2000 bis 2100:** Arbeitseinträge und Arbeitsgänge mit Zeiten außerhalb von 2000–2100 lehnt der Server beim Abgleich ab (`invalid_payload:…`). Die Zeilenzahl eines Arbeitsgangs ist auf 100 000 begrenzt.

**Folgen:**
- Gespeicherte Einträge behalten ihr Jahr. Bewegungsdaten werden nicht umgeschrieben (Regel 2).
- Eine Düngung, die im November oder Dezember 2026 schon mit dem Jahr 2026 aufgezeichnet wurde, bleibt bei 2026. Sie lässt sich bei Bedarf per Storno und Neuaufzeichnung umbuchen.
- Ältere App-Stände zeigen Düngung und Kultur bis zum Update noch nach Kalenderjahr.

## ADR-106 · Arbeit ohne Aufgabe starten, Aufgabe später anlegen (15.12.2026)

**Kontext:** Auf dem Handy ließ sich eine Arbeit nur aus einer Aufgabe heraus starten („Starten“ auf der Aufgabe). Wer spontan losfährt, musste erst eine Aufgabe anlegen lassen oder die Arbeit hinterher nachtragen. Die App selbst konnte schon ohne Aufgabe aufzeichnen, es fehlte nur der Einstieg.

**Entscheidung:**
- **Starten ohne Aufgabe:** Das „+“ auf dem Reiter „Arbeit“ bietet auf Android und iOS „Jetzt starten“ und „Nachtragen“. „Jetzt starten“ öffnet die bekannte Startseite ohne Aufgabe, mit Arbeitsart, Schlag, GPS und Helfern wie bisher. Das geht für alle Rollen und offline. Die Web-Version hat keine laufende Arbeit und trägt weiter nur nach.
- **Aufgabe später anlegen:** Eine gültige Arbeit ohne Aufgabe zeigt der Betriebsleitung „Aufgabe dazu anlegen“. Das Aufgaben-Formular ist vorausgefüllt mit Arbeitsart, Schlägen, beteiligten Personen und dem Tag der Arbeit. Aufgaben bleiben Stammdaten der Betriebsleitung und werden online angelegt (Regel 4).
- **Zuordnung:** Nach dem Speichern der Aufgabe wird die Arbeit storniert und unverändert, aber mit der Aufgabe, neu gebucht (Regel 2, wie „Arbeit ändern“, ADR-081). Danach zählt sie beim Fortschritt der Aufgabe mit. Wurde die Arbeit inzwischen geändert oder gelöscht, wird nur die Aufgabe angelegt.
- **GPS-Spur:** Die Rohpunkte bleiben beim ursprünglichen Eintrag. Die Spur eines Eintrags sucht der Server über `corrects_id` rückwärts, bis er Punkte findet. Das gilt ebenso für geänderte Einträge.

**Folgen:**
- Im Verlauf einer zugeordneten Arbeit stehen Storno und Neubuchung, „Erfasst von“ ist danach die Betriebsleitung.
- Ist eine Person der Arbeit inzwischen deaktiviert, lehnt der Server die Neubuchung ab („crew_inactive“). Die Aufgabe bleibt dann ohne die Arbeit.

## ADR-107 · FendtONE-Felder für den USB-Stick wie der Terminal-Export bauen (18.12.2026)

**Kontext:** Die ISO-XML-Datei aus ADR-090 kam am FendtONE-Terminal vom Stick als Task Doc an, nicht als Feld. Ein Feldexport vom Terminal (`Field_Ortega_11.zip`) zeigt, wie FendtONE Felder selbst schreibt: je Feld eine eigene ZIP-Datei `Field_<Name>.zip`. Darin liegt neben dem Ordner `TASKDATA` eine Datei `Field_<Name>.ini` (`ExportFormat=Iso`, `NAME`, `TYPE=12`, `UUID`, `Version=1.0`). Im Ordner `TASKDATA` liegen `TASKDATA.XML` (ISO-XML 4.3, ein `PFD`), `LINKLIST.XML` mit UUIDs je Element und die AGCO-eigene Datei `AGCOPROP.JSN`. Die UUID in der `.ini` ist die des Feldes aus der `LINKLIST.XML`.

**Entscheidung:**
- Neues Format `fendt` („FendtONE – Feld je Schlag“), in der App voreingestellt. Der Export ist eine ZIP-Datei mit einer `Field_<Name>.zip` je Schlag. Ihr Inhalt kommt auf den Stick, die einzelnen Feld-ZIPs bleiben gepackt.
- Jede Feld-ZIP ist wie die Vorlage aufgebaut: `.ini`, `TASKDATA.XML` mit genau einem `PFD` und der Feldgrenze (`PLN` Typ 1, Name „Feldgrenze“, äußerer Ring im Uhrzeigersinn), dazu `LINKLIST.XML`, eingebunden über `AFE`. Ohne `CTR`/`FRM`, wie beim Terminal.
- Die UUIDs werden aus der Schlag-ID abgeleitet (UUIDv5). Ein Schlag behält damit bei jedem Export dieselbe Feld-UUID, und das Terminal erkennt ihn als dasselbe Feld wieder.
- Nicht übernommen werden die Zusätze des Terminals: Vorgewende (`PLN` Typ 10), Spurlinien (`GGP`/`GPN`), Höhe je Punkt und `AGCOPROP.JSN`. Sie entstehen auf dem Terminal selbst.
- Kennungen bleiben positiv (`PFD1`, `DataTransferOrigin=1`), wie ISO 11783-10 es für Hofprogramme vorsieht. Die negativen Kennungen der Vorlage (`PFD-1`) vergibt nur das Terminal.
- Das bisherige ISO-XML bleibt für Claas, Müller-Elektronik, Topcon und andere ISOBUS-Terminals.

**Folgen:** Am Terminal noch zu testen. Kommt das Feld ohne `AGCOPROP.JSN` nicht an, wird diese Datei mit Vorgewende-Breite 0 ergänzt. Die Bedeutung von `TYPE=12` ist nicht dokumentiert; der Wert ist aus der Vorlage übernommen.

## ADR-108 · Studienaufzeichnung: GPS jede Sekunde mit Handysensoren (26.12.2026)

**Kontext:** Feld- und Wegzeit erkennt die App bisher nur daran, ob ein Punkt im Schlag liegt (§7). Wendezeit kennt sie nicht, und Wenden auf dem Vorgewende außerhalb des Flurstücks zählen als Wegzeit. Geplant ist eine Studie: Traktor-Telemetrie mit Kamera als Wahrheit teilt Fahrten in Feld-, Wende- und Wegzeit ein, und diese Einteilung wird über die Uhrzeit auf die gleichzeitig aufgezeichneten Handy-Punkte übertragen. Damit soll ein Modell lernen, das nur mit Handydaten in der App einteilt. Dafür sind die heutigen Punkte zu grob (alle 5 s bzw. 3 m, eine Wende im Weinberg dauert 10–25 s) und zu kurzlebig (90 Tage).

**Entscheidung:**
- Neuer Schalter **Studienaufzeichnung** in den GPS-Einstellungen (`study` in den GPS-Parametern, Standard aus). Ist er an, nimmt das Handy während GPS-Arbeit jeden Punkt, den das GPS liefert, etwa einen je Sekunde (Android: Intervall 1 s, Abstand 0; iOS: Abstand 0). Die eingestellten Werte für Intervall und Abstand gelten dann nicht.
- Je Punkt kommen dazu: **Fahrtrichtung** vom GPS (nur ab 0,5 m/s), **Drehrate** um die senkrechte Achse seit dem vorigen Punkt in °/s (Kreiselsensor, auf die Schwerkraftrichtung aus dem Beschleunigungssensor projiziert, damit unabhängig davon, wie das Handy liegt; positiv = Linkskurve) und **Vibration** (Standardabweichung der Beschleunigung). Die Sensoren laufen mit etwa 50 Hz über das freie Paket `sensors_plus` und nur während GPS-Arbeit mit eingeschalteter Studie (Regel 6).
- Pakete der Studie tragen `study: true` und sind von der 90-Tage-Löschung ausgenommen (Spalte `track_chunks.study`, Migration 0038). Unter den GPS-Einstellungen sieht `admin`, wie viel aufbewahrt ist, exportiert es als ZIP mit CSV (`punkte.csv`, `arbeitsgaenge.csv`, `schlaege.csv`, Zeiten in UTC, Personen nur als Kürzel) und beendet die Aufbewahrung („Nicht mehr aufbewahren“). Danach gilt wieder die normale Löschfrist.
- Die neuen Felder schickt die App nur in Studienpaketen. Server ohne Studie bekommen dieselben Pakete wie bisher.
- Während der Arbeit steht in der Statuszeile „Studienaufzeichnung“, damit die Fahrer sehen, dass ihre Punkte aufbewahrt werden.

**Folgen:** Mehr Akkuverbrauch während der Studie. Die Betriebsleitung muss die Mitarbeiter vorher informieren, der Hinweis steht beim Schalter. Für iOS steht ein Zweck-Text für die Bewegungssensoren in der Info.plist. Die Einteilung in Feld-, Wende- und Wegzeit selbst ist noch nicht gebaut; sie folgt, wenn beschriftete Daten vorliegen.

## ADR-109 · Kultur je Saison: richtige Kultur im Pflanzenschutz, Jahresabfrage ab November, Kulturliste (26.12.2026)

**Kontext:** Die App nahm für eine Pflanzenschutz-Anwendung die Kultur des Kalenderjahrs. Im November und Dezember war das die Kultur der abgelaufenen Saison, und eine Pflichtaufzeichnung wäre unter der falschen Kultur gespeichert worden. Fehlte die Kultur, sprang der feste Code des Schlags ein; auf Äckern stammt er nur aus dem letzten Import und kann die Vorjahreskultur sein. Außerdem erschien die Jahresabfrage erst ab März und fragte auf Äckern nicht nach der Kultur, der EPPO-Code musste getippt werden, und die Düngebedarfsermittlung kannte die Angaben am Schlag nicht.

**Entscheidung (mit der Betriebsleitung abgestimmt):**
- **Kultur einer Anwendung:**
  - Ab dem 1. November (Europe/Berlin) zählt die Kultur der neuen Saison.
  - Davor bleibt die Kultur der laufenden Saison voreingestellt. Ist auch die der nächsten Saison eingetragen, fragt das Formular je Schlag, für welche Kultur die Behandlung war, etwa beim Vorauflauf im Winterweizen im Oktober. Ist nur die der nächsten Saison eingetragen, gilt diese, und das Formular sagt es.
  - Fehlt die Kultur, bleibt die Erfassung gesperrt. Der feste Code eines Ackerschlags springt nicht mehr ein.
- **BVL-Anwendungen des Betriebs:** Die Kulturen der abgelaufenen Saison bleiben bis Neujahr dabei. So prüft die App auch Anwendungen vom Oktober richtig, die erst im November nachgetragen werden.
- **Jahresabfrage ab 1. November** für Weinberge und Äcker, bis alles beantwortet ist. Das ersetzt die März-Regel aus ADR-099 und ADR-105.
  - Betriebe mit beidem schalten zwischen Weinbau und Ackerbau um, jeweils mit der Zahl der offenen Schläge.
  - Ein Acker ist beantwortet, sobald er eine Kultur für die Saison hat und die Zwischenfrucht angegeben ist, auch mit „keine“. Ältere Einträge ohne Zwischenfrucht gelten als offen, sie bekommen keine erfundene Angabe.
  - Die Kultur bleibt in `plot_crops`, Zwischenfrucht und Bodenbearbeitung stehen in `plot_seasons`.
  - „Wie im Vorjahr“ übernimmt auf Äckern nur die Bodenbearbeitung. Kultur und Zwischenfrucht folgen der Fruchtfolge; die Vorfrucht steht zur Information dabei.
- **Zwischenfrucht** meint die vor der Kultur der Saison, also aus dem Winter davor. Zur Wahl stehen die Bezeichnungen des N-Düngeplaners RLP, weil die Bedarfsermittlung Art und Zeitpunkt der Einarbeitung braucht. Sie werden wie dort als Text gespeichert. Eigene Angaben bleiben möglich.
- **Kulturliste** `app/lib/plots/crop_catalog.dart`: 60 übliche Ackerkulturen in sieben Gruppen, mit Codes und Namen aus der BVL-Kodeliste 948 (ein Test vergleicht sie mit einem Auszug). Körner- und Silomais teilen sich `ZEAMX`, Kartoffel und Frühkartoffel `SOLTU`; sie unterscheiden sich im Namen. Alles andere findet die Suche in `bvl_crops` (`GET /admin/bvl/crops`).
- **Düngebedarf:** Für eine neue Ermittlung schlägt der Server aus den gewählten Schlägen Art, Kultur, Vorfrucht und Zwischenfrucht vor (`POST /admin/fertilising/needs/suggest`, Zuordnung in `app/fertilising/from_plots.py`).
  - Vorgeschlagen wird nur, wenn genau eine Bezeichnung der Mappe passt. Bei mehreren (Winterweizen A,B / C / E, Zuckerrüben mit oder ohne Blatternte) oder verschiedenen Schlägen bleibt das Feld leer und ist Pflicht.
  - Sammelbezeichnungen für Ganzpflanzensilage und Gemenge zählen dabei nicht als passend, weil keine Kulturangabe diese Nutzung verrät.
  - Weinberge: Aus „jede 2. Gasse begrünt“ folgt „jede zweite“ bei den Gassen. Mehr ist nicht eindeutig.
  - Jede Übernahme ist am Feld vermerkt und änderbar. Bestehende Ermittlungen werden nie verändert.
- **Ermittlungen aus dem Vorjahr übernehmen** (ändert ADR-091): Kultur, Vorfrucht und Zwischenfrucht kommen aus den Angaben der neuen Saison, nicht aus der alten Ermittlung.
  - Fehlt eine davon oder ist sie nicht eindeutig, wird die Einheit nicht übernommen. Die App nennt sie mit dem Grund, sie ist neu einzutragen. Sonst stünde eine Obergrenze für die falsche Kultur da.
  - Der Ertrag und andere Angaben zur Kultur bleiben nur bei gleicher Kultur stehen, der Humusgehalt immer. Bei anderer Kultur rechnet die Ermittlung mit dem Ertrag der Mappe, bis einer eingetragen ist.
  - Zweit- und Zwischenfrüchte werden nie übernommen, weil der Schlag nicht verrät, welche geplant ist. Weinberge und Grünland gehen wie bisher mit.
  - Ältere Apps bekommen weiter die einfache Liste und nennen die fehlenden Einheiten nicht.
- **Neue Kultur, Mittel sofort:** Kommt durch die Jahresabfrage oder am Schlag eine Kultur dazu, die der Betrieb noch nicht hatte, zieht der Server die Anwendungen der Mittelliste gleich nach, aus den schon geladenen BVL-Daten. Sonst hieße es bis zum nächsten Morgen „keine zugelassene Anwendung“. Scheitert das, bleibt die Kultur gespeichert und der nächtliche Abgleich holt es nach.

**Folgen:**
- Schon gespeicherte Anwendungen behalten ihre Kultur (Regel 2). Aufzeichnungen von November und Dezember auf Äckern sind einmal zu prüfen und bei Bedarf zu stornieren und neu zu erfassen.
- Keine Schemaänderung. Neue Felder der Schnittstelle sind freiwillig: Ältere Apps laufen weiter. Neuere Apps erkennen an der Antwort einen älteren Server und bieten die Kultur in der Abfrage dann nicht an, sondern nur am Schlag.
- Die Datenspende schickte die Zwischenfrucht bisher als freien Text, entgegen ADR-099. Jetzt gehen nur die festen Bezeichnungen hinaus, alles andere als `own`.
- Der Spritzplan speichert noch keine Kultur je Schlag und rechnet vor November mit der laufenden Kultur.

## ADR-110 · Materialbedarf, Dünger aus dem Lager, feste Preise (26.12.2026)

**Kontext:** Beim Planen fehlte der Blick aufs Material: was wird gebraucht, was liegt im Lager, was muss gekauft werden. Ein neues Mittel ließ sich nur außerhalb des Formulars anlegen. Düngeaufzeichnungen (ADR-091) buchten nichts vom Lager ab und fehlten in den Kosten. Mittel ohne gebuchten Einkauf hatten keinen Preis.

**Entscheidung:**

*Verbrauch von Dünger bucht der Server.*
- Beim Speichern einer Aufzeichnung legt der Server in derselben Transaktion den Verbrauch an, beim Storno die Gegenbuchung (`stock_movements.fertiliser_record_id`, eindeutig). Das unterscheidet sich von den Spritzanwendungen (ADR-028), bei denen das Gerät bucht. Grund sind ältere Apps: Sie schicken Aufzeichnungen ohne Lagerbuchung. Würde das Gerät buchen, fehlte deren Verbrauch, und würden beide buchen, zählte er doppelt. So führt jede App zu genau einer Buchung. Eine wiederholte Übertragung ist ein Duplikat und bucht nicht noch einmal.
- Geräte können `fertiliser_record_id` nicht schicken (unbekanntes Feld, abgelehnt) und die Buchung nicht einzeln stornieren (`belongs_to_fertiliser_record`). Wer aufzeichnen darf, prüft wie bisher `check_record`; Mittel und Menge kommen aus der Aufzeichnung selbst.
- Offline rechnet die App den Verbrauch noch nicht übertragener Aufzeichnungen nach derselben Regel dazu und zeigt ihn als ausstehend. Gespeichert wird davon nichts.
- **Bestehende Aufzeichnungen** buchen nichts nach (`fertiliser_records.books_stock` = false nach der Migration). Ihre Korrekturen erben das, und ihr Storno bringt nichts zurück. Der heutige Bestand ändert sich also nicht von selbst.
- „Aufzeichnungen anpassen“ (Gehalt eines Düngers geändert) schreibt Storno und neue Zeile und bucht jeweils mit. Es erfasst jetzt auch Aufzeichnungen, deren Buchung nicht zur heutigen Dichte passt. So lässt sich der Verbrauch nachholen, wenn die Dichte erst später eingetragen wird.
- **Einheiten:** Mengen stehen in kg/ha. Für Dünger in Litern gibt es `density_kg_per_l` (0,1–10). Ohne Dichte und bei Stück wird nichts gebucht. Formular, Bedarfstabelle und Auswertung sagen das.

*Materialbedarf.* Eine gemeinsame Tabelle (`MaterialNeedCard`, Rechnung in `stock/material_need.dart`) für Spritzpläne, Düngepläne und Aufgaben, live beim Eintippen. Noch zu kaufen = gebraucht + andere offene Pläne − Bestand, mindestens 0. Es zählen nur Schläge ohne Anwendung bzw. Aufzeichnung, denn deren Verbrauch ist schon gebucht. Offen sind Entwürfe und freigegebene Pläne. Die Bestandswarnung am Spritzplan entfällt dafür. Die Übersicht rechnet mit denselben Zahlen.

*Neu hinzufügen.* Mittel und Dünger lassen sich aus dem Formular heraus anlegen, nur `admin` und nur online (Regel 4). Die App fragt den Server zuerst, damit ohne Verbindung nichts umsonst eingetippt wird.

*Feste Preise* (`product_prices`, € je Einheit, gültig ab). Nur `admin`, nur online, nicht im Sync, wie `cost_rates`. Reihenfolge des Preises: gleitender Durchschnitt der Einkäufe bis zu dem Tag, dann der an dem Tag gültige feste Preis, dann der erste spätere Einkaufspreis. Ein Einkauf am selben Tag geht dem festen Preis vor. Ohne feste Preise bleibt diese Reihenfolge wie vorher.

*Düngerkosten.* Gültige Aufzeichnungen zählen als Material je Schlag und Mittel, mit der gebuchten Menge, sonst mit der umgerechneten. Mengen ohne Dichte stehen in `kg_not_converted`.

**Kompatibilität:** Alle neuen Felder sind zusätzlich. Der Server meldet `material_costs` in `features`; nur dann zeigt und schickt die App Einheit, Gebinde, Dichte und Preise und rechnet ausstehenden Verbrauch dazu. Beim Ändern eines Düngers bleiben Felder, die eine ältere App nicht schickt, wie sie sind.

**Folgen:**
- Auswertungen vergangener Jahre enthalten jetzt auch Düngerkosten, sobald Preis und Einheit bekannt sind, sonst einen Hinweis.
- Betriebsvergleich und Forschungsdaten (ADR-094) enthalten nur Arbeitszeiten und ändern sich nicht. Ein Test sichert das ab.
- Ein Blattdünger, der als Spritzanwendung und als Düngeaufzeichnung erfasst wird, zählt doppelt, im Lager wie in den Kosten.
- Beim gleitenden Durchschnitt verteilte ein Einkauf bei negativem Bestand seinen Betrag bisher auf zu wenig Menge, der Preis wurde zu hoch. Beispiel: Bestand −4 l, Einkauf 10 l zu 12 €/l ergab 20 €/l statt 12 €/l. Das ist für alle Mittel behoben: Ein negativer Bestand zählt beim Mitteln als 0, es gilt also der bezahlte Preis. Die Betriebsleitung hat das am 26.12.2026 so entschieden. Auswertungen vergangener Jahre können sich dadurch ändern, wenn ein Mittel vor dem Einkauf ins Minus gebucht war; die Mittelkosten sinken dann.
- Ein stornierter Einkauf zählt beim Durchschnittspreis nicht mehr, weder er noch sein Storno, auch nicht für die Zeit dazwischen. Vorher blieb sein Preis im Durchschnitt: 10 l versehentlich zu 100 €/l, 10 l zu 10 €/l, den ersten storniert, ergab 55 €/l statt 10 €/l. War der einzige Einkauf storniert, galt sein Preis weiter statt des festen Preises.
- Bestand ohne bekannten Preis zählt nicht mehr als 0 €. Der erste Einkauf mit Preis bestimmt den Durchschnitt: Inventur 10 l, dann Einkauf 10 l zu 20 €/l, ergibt 20 €/l statt 10 €/l. Ein Einkauf ohne Preis, nachdem es einen Durchschnitt gibt, zählt wie bisher zum Durchschnitt.
- Auch diese beiden Punkte hat die Betriebsleitung am 26.12.2026 entschieden; auch dadurch können sich vergangene Auswertungen ändern.
- Migration 0040, Drift-Schema 22 (Spalte `fertiliser_record_id`).

## ADR-111 · Spritzplan nach Kultur, BBCH-Listen, Anwendungsbestimmungen prüfen (26.12.2026)

**Kontext:** Ein Spritzplan bot alle Schläge und Mittel des Betriebs an und merkte sich nicht, für welche Kultur er gilt. Im September und Oktober rechnete er deshalb mit der stehenden Kultur, auch wenn die nächste gemeint war (offener Punkt aus ADR-109). Das BBCH-Stadium war eine Zahl ohne Erklärung. Die Bestimmungen der Zulassung standen nur am Mittel, geprüft wurden Aufwand und, in der Anwendung, das Stadium. Bei der Übernahme von Düngeermittlungen blieb jeder Winterweizen liegen, weil die Qualität (A,B / C / E) nicht am Schlag steht.

**Entscheidung:**

*Auswahl.* Plan und Anwendung fragen zuerst, wofür sie sind: Weinbau oder Ackerbau (Schalter nur bei Betrieben mit beidem, Vorgabe aus den Schlägen), im Ackerbau dann Erntejahr und Kulturen, einzeln oder als Gruppe. Zuerst stehen die Kulturen, die der Betrieb in dieser Saison hat.
- Die Schlagauswahl zeigt nur passende Schläge, die Mittelauswahl nur Mittel mit Zulassung für die Kultur, mit einem Schalter für alle. Eigene Mittel und Mittel ohne Anwendungsdaten bleiben wählbar, mit dem Vermerk „nicht geprüft“.
- Passt etwas schon Eingetragenes nicht mehr zur Auswahl, nennt die App es und bietet „Entfernen“ an. Von selbst verschwindet nichts.
- Äcker ohne Kultur für das Erntejahr werden genannt, mit Verweis auf die Jahresabfrage oder den Schlag.
- Körner- und Silomais (beide `ZEAMX`) unterscheidet der Name. Ein eigener Name, den die Kulturliste nicht kennt, passt zu beiden.

*Gespeicherte Kultur.* `spray_plans.plot_crops` hält je Ackerschlag Saison und EPPO-Code, `bbch_stage` das erwartete Stadium (freiwillig), `spray_plan_items.use_ids` die gewählte BVL-Anwendung, höchstens eine je Kultur. Aufgabe und Anwendung aus dem Plan nehmen dieselbe Kultur. Wurde sie am Schlag inzwischen geändert, sagt es das Formular. Aufgezeichnet wird weiter die Kultur, die am Schlag steht.

*BBCH-Stadien.* Skalen für Rebe, Getreide, Mais, Rübe, Raps und Kartoffel, sonst die allgemeine (`app/lib/spray/bbch_scales.dart`).
- Quelle der Codes und Bedeutungen: U. Meier (Bearb.), Entwicklungsstadien mono- und dikotyler Pflanzen, BBCH Monografie, Julius Kühn-Institut 2018, doi:10.5073/20180906-075119, CC BY 4.0. Gegengeprüft mit den Kodelisten 150–153, 156, 157 und 164 der BVL-Schnittstelle (Stand 01.12.2026). Ein Test vergleicht die Codes mit einem Auszug davon. Die Texte sind selbst formuliert und gekürzt.
- Das BVL führt für die Rebe zusätzlich Stadium 39, die Monografie nicht. Es fehlt in der Liste, bleibt aber eingebbar, wie jeder zweistellige Code. Die Eingabe bleibt Pflicht (Regel 8).
- Bei mehreren Kulturen gilt die Skala der Kultur mit der größten Fläche; die Liste lässt sich umschalten, und das Feld sagt, welche es ist.
- Die Beschreibungen gibt es nur auf Deutsch, wie die Texte des BVL; in den anderen Sprachen steht das dabei.

*Anwendungsbestimmungen.* Am Mittel stehen für jede gewählte Kultur die passenden Anwendungen: Stadium, Aufwand, Höchstzahl, Abstand, Wartezeit, dazu die Anwendungsbestimmungen, getrennt von den übrigen Auflagen.
- Unterscheiden sich die Anwendungen je Schaderreger, stehen sie nebeneinander, und man kann eine wählen. Ohne Wahl warnt die App nur, wenn keine der Anwendungen passt. Passt nur ein Teil, bittet sie um die Wahl. Eine gemischte Regel, die niemand zugelassen hat, gibt es nicht.
- **Aufwand** im Weinbau nach Stadium (Basisaufwand, ES 61, ES 71, ES 75). Jahreshöchstmengen und Angaben je Laubwandfläche zählen nicht als Aufwand je Behandlung.
- **Stadium** jetzt auch im Plan. Makrostadien („7“ = 70 bis 79) und Bereiche über den Winter („91 bis 53“) werden verstanden.
- **Höchstzahl:** `anwendungen_max_je_vegetation` ist laut Erläuterung des BVL die Höchstzahl in der Kultur, bei mehrjährigen Kulturen im Kalenderjahr, über alle Schaderreger zusammen. Gezählt werden die gültigen Anwendungen je Schlag und Kultur mit dieser. Reben und andere Dauerkulturen zählen nach Kalenderjahr, einjährige nach Erntejahr, bei Futterbau und unbekannten Kulturen die höhere Zahl. Stand dieselbe Kultur zweimal hintereinander, zählt eine Anwendung bis Juni zur stehenden, ab Juli vorsichtshalber zu beiden.
- **Dasselbe Mittel** ist es bei gleicher Zulassungsnummer, ohne die Ziffern nach dem Bindestrich (Vertriebserweiterung). Eine erneute Zulassung mit neuer Nummer zählt für sich, auch bei gleichem Namen (Entscheidung der Betriebsleitung vom 26.12.2026). Nur wo eine Nummer fehlt, gilt der Eintrag. Der Vorgängerschlag zählt mit.
- **Mindestabstand** zu früheren und späteren Anwendungen, in Tagen, Wochen oder Monaten.
- **Sperrzeiten:** Unter den Codes zugelassener Mittel nennen nur NG316 (nicht nach dem 15.9.), NG317 (1.10.–31.3.), NG403 und NW800 (gedrainte Flächen, 1.11.–15.3.) und NT820-1 bis -4 (Vorkommen geschützter Arten, 1.3.–31.10.) feste Zeiträume. Genau diese sind hinterlegt. NG403, NW800 und NT820 sind Hinweise zum Nachsehen, weil die App die Bedingung nicht kennt. Nennt ein anderer Code ein Datum, gilt er als nicht geprüft.
- **Wartezeit** steht als Angabe da. Ein Erntedatum kennt die App nicht, also rechnet sie keins aus.
- Alles sind Hinweise, nichts sperrt. Was die App nicht prüfen kann, steht als „Nicht geprüft“ am Mittel, etwa ohne Stadium, bei fremden Einheiten, bei abgelaufenen Mitteln ohne Anwendungsdaten oder im Browser ohne Zugriff auf die Aufzeichnungen. Dazu der Satz, dass die Gebrauchsanleitung maßgeblich ist.

*Düngeermittlungen übernehmen* (ergänzt ADR-109). Fehlt nur die Wahl zwischen mehreren passenden Bezeichnungen, fragt der Dialog danach und legt die Einheit auf Knopfdruck an (`choices` in `needs/copy`). Die Angabe des Vorjahrs ist nur vorgewählt, wenn sie noch passt. Der Server nimmt nur passende Bezeichnungen an und ändert bestehende Ermittlungen nie. „Übernehmen“ bleibt sichtbar, solange Einheiten des Vorjahrs fehlen.

**Kompatibilität:** Alle Felder sind zusätzlich. Schickt eine ältere App beim Ändern eines Plans die neuen Felder nicht, bleiben sie stehen; nur entfernte Schläge fallen heraus. Der Server meldet `spray_plan_crops`; fehlt das, sagt die App, dass Kultur, Stadium und Anwendung nicht gespeichert werden. An den Aufzeichnungen ändert sich nichts: Die gewählte Anwendung wird dort nicht gespeichert.

**Folgen:**
- Pläne ohne gespeicherte Kultur rechnen wie bisher.
- Nicht geprüft werden Abstände zu Gewässern und Rändern, Vorgaben zu Fruchtfolge, Wirkstoffmengen und Kupfer, die Höchstzahl je Befall, die Höchstmenge je Jahr und Anwendungen außerhalb der Schlagkartei.
- Der Aufwand im Weinbau hängt an der Laubwandfläche, wo das BVL ihn so angibt; das rechnet die App nicht um.
- Migration 0041, Drift-Schema 23 (Spalte `use_ids`).

## ADR-112 · Aufgaben als schon erledigt anlegen (26.12.2026)

**Kontext:** Vieles wird erst nach der Arbeit eingetragen, vor allem Düngung und Pflanzenschutz, weil dort dokumentiert werden muss. Bisher waren das mehrere Schritte: Aufgabe anlegen, Arbeit nachtragen, Aufzeichnung erfassen, abhaken. Die Uhrzeiten sind dabei oft nicht mehr bekannt.

**Entscheidung:**

*Eine Anfrage, eine Transaktion.* `POST /api/v1/admin/tasks/done` bringt die Aufgabe und die Zeilen mit, die sie erledigen: Arbeit, Anwendung mit Lagerbuchungen oder Düngeaufzeichnungen, im selben Format wie beim Sync-Push. Der Server prüft und speichert sie mit denselben Funktionen wie einen Push. Wird eine Zeile abgelehnt, wird nichts gespeichert. So kann keine erledigte Aufgabe ohne ihre vorgeschriebene Aufzeichnung entstehen.
- Alle IDs kommen von der App, auch die der Aufgabe. Dieselbe Anfrage noch einmal ändert nichts (200 statt 201). Anderer Inhalt unter derselben Aufgaben-ID ist ein Konflikt (409) und steht im Konfliktprotokoll. Zum Vergleich gehört, dass genau diese Zeilen mit der Aufgabe angelegt wurden.
- Die App behält die Anfrage, solange das Formular offen ist. Ging nur die Antwort verloren, schickt sie dieselbe Anfrage mit denselben IDs. Wurde inzwischen etwas geändert, bleibt nur die Aufgaben-ID gleich, und der Server meldet den Konflikt, statt doppelt zu speichern.
- Geprüft wird auch, was zusammengehört: gleicher Tag, gleiche Schläge, nichts in der Zukunft, je Mittel genau ein Verbrauch, höchstens ein Arbeitseintrag.
- Nur `admin` und nur online, wie bisher bei Aufgaben (Regel 4). Ohne Verbindung bleiben die Eingaben im Formular.

*Arbeitszeit.* Die Aufteilung ist die des Nachtragens (ADR-031): Alle Personen bekommen dieselben Schläge und Zeiten, die Angabe gilt also **je Person**; das Formular zeigt zusätzlich die Summe. Die Zeit wird gleichmäßig auf die Schläge verteilt, bei von–bis nacheinander, wie es das Formular schon bei vorgeschlagenen Stunden macht.
- **Nur eine Stundenzahl** ist eine neue Quelle `hours`. Das Datenmodell verlangt Beginn und Ende. Ein erfundenes „7:00 bis 10:00“ sähe später aus wie eine echte Angabe. Darum stehen Beginn und Ende auf demselben Zeitpunkt, 12 Uhr des Tages, und die Stunden stehen nur in `field_time_s`. Der Server nimmt eine Zeit ohne Dauer nur bei dieser Quelle an. Die App zeigt „nur Stundenzahl, keine Uhrzeit“, die Forschungsdaten lassen Beginn und Ende leer. In der Auswertung zählen die Stunden wie andere, ohne Schätzung.
- **Leer** ist wie abgehakte Arbeit (`check`, ADR-047): Stunden unbekannt, Kosten höchstens geschätzt (ADR-080). Bei Pflanzenschutz und Düngung entsteht dann gar kein Arbeitseintrag, die Aufzeichnung genügt.
- In die Aufzeichnung für die Behörde gelangt keine angenommene Uhrzeit. Ist der Beginn nicht bekannt, muss er im Formular der Anwendung gewählt werden.

*Pflanzenschutz und Düngung* laufen bei eingeschaltetem Modul über ihr vorhandenes Formular, das am Ende alles zusammen speichert. Beim Düngen sind mehrere Dünger möglich. `spray_applications.task_id` verknüpft Anwendung und Aufgabe, bei Düngeaufzeichnungen gibt es das seit ADR-091. Ohne Modul sind es gewöhnliche Arbeiten.

*Rückgängig machen.* Gewöhnliche Aufgaben bekommen kein `done`-Ereignis: Sie sind erledigt, weil die Arbeit alle Schläge abdeckt. Wird die Arbeit storniert, ist die Aufgabe wieder offen.
- Aufgaben mit Aufzeichnung tragen `needs_record`. Bei ihnen setzt der Server die Haken je Schlag (`plot_done`), solange eine gültige Anwendung oder Düngeaufzeichnung den Schlag abdeckt, und nimmt sie mit dem letzten Storno zurück. Von Hand abhaken oder abschließen geht nicht (`record_decides`), Arbeit allein genügt auch nicht. Die offene Aufgabe bietet die Aufzeichnung direkt an.
- Haken statt einer Regel in der App, weil nicht alle die Aufzeichnungen sehen: Saisonkräfte, Mitarbeiter im Browser und ältere Apps. Bei einem Storno gilt die Aufgabe des Originals, weil ältere Apps `task_id` nicht mitschicken.
- Wird nur die Arbeit storniert, bleibt die Aufgabe erledigt, denn die Aufzeichnung gilt weiter.

*Keine doppelte Zählung.* Anwendung und Düngeaufzeichnung liefern der Auswertung nur Mittel, der Arbeitseintrag nur Stunden, Maschine und Fläche. Tests sichern das ab.

**Kompatibilität:** Der Server meldet `done_tasks` in `features`; ohne das fehlt der Schalter. `task_id` schickt die App nur, wenn es gesetzt ist.

**Folgen:**
- Ein Storno, das offline gebucht wird, öffnet die Aufgabe erst nach der Übertragung wieder.
- Ältere Apps zeigen bei `hours` „12:00–12:00“ mit den richtigen Stunden.
- Aufgaben aus Spritz- und Düngeplänen und von Hand angelegte Aufgaben verhalten sich wie bisher, auch dort, wo sie sich ohne Aufzeichnung abhaken lassen.
- Der Tag gilt für die ganze Aufgabe. Arbeit über Mitternacht oder über mehrere Tage wird wie bisher einzeln nachgetragen.
- Migration 0042, Drift-Schema 24.
- Ergänzung: Zu Pflanzenschutz zählen auch die Arbeitsarten Herbizid und Pheromon-Dispenser, zu Düngung auch Gülle/Gärrest und Kompost/Mist, siehe ADR-114. `done_tasks` wurde bis dahin nirgends ausgeliefert und braucht deshalb kein zweites Merkmal.

## ADR-113 · Verwendungszweck der Kultur (26.12.2026)

**Kontext:** Körnermais und Silomais sind zweierlei, haben aber denselben EPPO-Code. Die Prüfung der Zulassung (ADR-111) unterschied sie nicht, der Düngebedarf nur nach dem Namen. Die Qualität von Winterweizen musste bei jeder Bedarfsermittlung neu gewählt werden. Das BVL beschränkt Anwendungen auf Verwendungszwecke (Tabelle `awg_verwendungszweck`, Kodeliste 31); die Schlagkartei las das nicht.

**Entscheidung:**

*Eigenes Feld, der Name zählt weiter.* `plot_crops.purpose` hält einen festen Schlüssel (`grain`, `silage`, `quality_e` …), freiwillig.
- Nur der Name hätte nicht gereicht: Er ist frei („Mais“ aus dem Flächennachweis), in der Sprache des Betriebs, und für Weizenqualität oder Pflanzkartoffeln gäbe es lauter neue Einträge in der Kulturliste.
- Nur das Feld hätte bestehende Einträge entwertet. Darum gilt: was eingetragen ist, sonst was der Name sagt (Körnermais, Silomais, CCM, Speise-, Stärke-, Pflanzkartoffel, Öllein, Faserlein, Braugerste), sonst unbekannt. Gespeichert wird nur, was vom Namen abweicht oder ihn ergänzt. „Mais“, „Kartoffel“ und „Frühkartoffel“ sagen nichts über den Zweck.
- Angeboten wird der Zweck nur, wo eine Anwendung im Ackerbau oder der Bedarfsrechner davon abhängt. Bei Körnermais fehlt Silomais in der Liste, das ist eine eigene Kultur.
- Gewählt wird er in der Jahresabfrage (je Schlag oder für mehrere), beim Hinzufügen einer Kultur und durch Antippen der Kultur am Schlag. Ob ein Schlag in der Jahresabfrage als beantwortet gilt, hängt nicht davon ab.

*Daten des BVL.* `products.uses[].purposes` nennt Code und Text aus Kodeliste 31. Dieselben Codes stehen auch in anderen Listen mit anderem Sinn (KO003).
- Eine leere Liste heißt „keine Beschränkung“. Fehlt der Schlüssel, sind die Daten älter, und der Zweck gilt als nicht bekannt. Der Server lädt solche Daten beim nächsten nächtlichen Lauf einmal neu, auch wenn das BVL keinen neuen Stand hat. Liefert das BVL die Tabelle leer, bleibt der Schlüssel weg.

*Passt, passt nicht, offen* (`app/lib/plots/crop_purpose.dart`). Hinterlegt ist je Code nur, was sicher ist. Alles andere, auch jeder nicht hinterlegte Code, ist offen.
- Mehrere Zwecke einer Anwendung sind Alternativen (22 Anwendungen nennen Pflanz-, Speise- und Stärkekartoffel). „Ausgenommen …“ gilt immer zusätzlich. „Nicht für die Erzeugung von Nahrungsmitteln“ kann die App nicht beurteilen, das bleibt offen. Steht Saatguterzeugung neben einem anderen Zweck und passt nur einer von beiden, ist es auch offen.
- Anwendungen, die sicher nicht passen, fallen weg: aus Mittelauswahl, Aufwandvorschlägen, Regeln und Prüfung. Bleibt keine übrig, warnt die App und nennt die Zwecke aus den Daten.
- Offene bleiben sichtbar, machen aber für sich genommen nichts in Ordnung. Erlaubt nur eine offene Anwendung etwas, steht „Nicht geprüft“ da, mit dem Grund: am Schlag nicht angegeben, Angabe des BVL nicht eindeutig oder Daten zu alt. Überschreitet der Aufwand jede Anwendung, bleibt es bei der Warnung.

*Weinberge* gelten als Keltertrauben. Die App kennt keine Tafeltrauben. „Tafel- und Keltertraube“ und „Keltertraube“ passen, „Tafeltrauben“ und „Pflanzguterzeugung“ nicht, „zur Rodung vorgesehen“ ist offen. Diese Annahme steht nicht in der Aufzeichnung.

*Aufzeichnung.* `spray_application_plots.crop_purpose` ist eine Kopie, damit eine spätere Änderung am Schlag sie nicht berührt. Bestehende Aufzeichnungen bleiben ohne. Im Export steht der Zweck bei der Kultur („Mais, Körnermais“), in der CSV zusätzlich als neue letzte Spalte, im JSON als `verwendungszweck` bei `kulturen` und `einsatzorte`, nur wo er bekannt ist. Zwei Zwecke einer Kultur sind dort zwei Einträge.

*Düngebedarf.* Der Zweck wählt die Bezeichnung der Mappe: Mais (Körner, Silo, CCM), Weizen nach Qualität, Brauweizen, Ganzpflanzensilage, Lein, Sonnenblume, Hirse und Gras zu Futter oder Saatgut. Wo er nichts entscheidet, etwa bei Mais für Biokraftstoff oder Weizen zur Saatguterzeugung, bleibt es bei der Frage. Die Übernahme aus dem Vorjahr nimmt denselben Weg. Für die Vorfrucht macht der Zweck in der Mappe keinen Unterschied; er steht nur dabei.

**Kompatibilität:** Der Server meldet `crop_purpose`. Ohne das fehlt die Auswahl, und die App schickt den Zweck nicht mit. Ändert eine ältere App die Kultur eines Schlags, fällt der alte Zweck weg; bei derselben Kultur bleibt er. Ein Storno aus einer älteren App ohne Zweck wird angenommen.

**Offen, bis dahin vorsichtig behandelt:**
- „Futtermais“ (KO005) und „Körner- und Futtermais“ (KO001) erklärt das BVL nicht. Für Silomais gelten beide als offen.
- Ob Mais für Biogas unter „zur Biokraftstoffproduktion“ fällt.
- Ob „Hülsenfrüchte trocken“ auch Ackerbohnen und Lupinen für Futter umfasst.
- Ob Pommes- und Chipskartoffeln unter „Speisekartoffel“ fallen. Bei Wirtschafts-/Industriekartoffel ist das offen.

**Folgen:**
- Bei Kartoffeln und „Mais“ ohne Angabe steht öfter „Nicht geprüft“ als bisher.
- Vom Update des Servers bis zum nächsten BVL-Abgleich fehlt der Zweck in den Mitteldaten; so lange steht das bei jedem Mittel.
- Die Forschungsdaten bleiben unverändert, ohne Zweck.
- Migration 0043, Drift-Schema 25.

## ADR-114 · Vom Erledigen zur Aufzeichnung (26.12.2026)

**Kontext:** Wer eine Pflanzenschutz- oder Düngeaufgabe abhakt, erwartet, dass die Aufzeichnung damit entsteht. Bisher entstand keine, und niemand wurde darauf hingewiesen. Ganz von selbst geht es nicht: BBCH-Stadium und Beginn sind Pflichtangaben und dürfen nicht geraten werden (Regel 8).

**Entscheidung:**

*Beim Erledigen geht es zur Aufzeichnung.* Das gilt für Aufgaben der Arbeitsarten Pflanzenschutz und Düngung mit eingeschaltetem Modul, aus einem Plan oder von Hand angelegt: beim Haken an einem Schlag, bei „Als erledigt markieren“ und wenn Live-Arbeit oder ein Arbeitseintrag Schläge fertig macht.
- Eine Düngung nach Plan braucht nur eine kurze Bestätigung mit Tag, Menge je ha und Schlägen; alles lässt sich ändern.
- Sonst öffnet sich das vorhandene Formular, ausgefüllt mit Schlägen, Mitteln und Aufwand des Plans. Tag, Beginn, Ende und Person kommen aus der erfassten Arbeit. Gibt es keine mit Uhrzeit, muss der Beginn gewählt werden, auch bei einer Anwendung direkt aus dem Spritzplan; dort war bisher eine Zeit vorbelegt. Das BBCH-Stadium bleibt immer leer, das geplante steht darunter.
- Wurde an mehreren Tagen gearbeitet, ist nur der letzte Tag angehakt: Jeder Tag braucht seine eigene Aufzeichnung.

*Welche Arbeitsarten.* Maßgeblich ist, ob eine Aufzeichnung fällig ist, nicht der Name. Eine Anwendung verlangen `plant_protection`, `herbicide` und `mating_disruption`, Düngeaufzeichnungen `fertilising`, `slurry_spreading` und `manure_spreading`. Die Listen stehen je einmal im Server (`models/work.py`) und in der App (`work_master.dart`) und gelten auch für ADR-112. Die roten und gelben Gebiete auf der Karte folgen derselben Düngeliste.
- Pheromon-Dispenser sind zugelassene Pflanzenschutzmittel (z. B. RAK 1+2 M, 044170-00). Das BVL gibt 500 „Dispenser je ha“ an, Weinrebe, ab BBCH 12. Das passt in das Formular: Einheit Stück, ohne Wasser. Beim Übernehmen aus dem BVL-Verzeichnis wird dafür jetzt Stück statt Liter vorgeschlagen, und der Aufwand wird vorgegeben und geprüft. Früher übernommene Mittel behalten ihre Einheit und sind beim Mittel zu ändern.
- Kalken, Vogelschutznetze und eigene Arbeitsarten bleiben gewöhnliche Arbeit. Eigene haben keinen Schlüssel, und aus dem Namen wird nichts geschlossen.
- Aufgaben aus Plänen entstehen weiter als Pflanzenschutz oder Düngung.

*Die Aufzeichnung erledigt die Aufgabe.* Die App schreibt nach dem Speichern je Schlag ein gewöhnliches `plot_done`. So sehen es auch alle, die Aufzeichnungen nicht bekommen (Saisonkräfte, Mitarbeiter im Browser, ältere Apps), und der Server bleibt unverändert. Erst kommt die Aufzeichnung, dann der Haken. Bricht es dazwischen ab, bleibt höchstens der Schlag offen, und beim nächsten Haken wird nicht noch einmal gefragt. Bei `needs_record` bleibt es bei ADR-112: Dort setzt der Server die Haken.

*Ohne Aufzeichnung* geht es nach ausdrücklicher Wahl weiter („Ohne Aufzeichnung abhaken“, nach einer Arbeit „Später erfassen“).

*„Aufzeichnung fehlt“ wird abgeleitet, nicht gespeichert:* Die Aufgabe ist erledigt, und Schläge haben keine gültige Anwendung oder Düngeaufzeichnung der Aufgabe oder ihres Plans. Nach einem Storno erscheint der Hinweis deshalb von selbst wieder; die Aufgabe bleibt erledigt, denn die Arbeit ist getan. An der Aufgabe lässt sich die Aufzeichnung nachtragen.
- Der Hinweis gilt nur für Aufgaben, die **ab dem 26.12.2026** erledigt wurden. Ein fester Tag statt eines gleitenden Zeitraums, weil eine Pflichtaufzeichnung nicht dadurch entbehrlich wird, dass Zeit vergeht. Ältere Aufgaben wurden abgehakt, ohne dass die App danach fragte.
- In der Aufgabenliste stehen solche Aufgaben 30 Tage lang in einer eigenen Gruppe, danach mit dem Hinweis unter den erledigten. So füllt sich die Liste nicht, wenn jemand seine Aufzeichnungen woanders führt.
- Behauptet wird es nur, wo das Gerät die Aufzeichnungen hat und sie geladen sind: `admin` überall, `staff` in der App. Saisonkräfte dürfen keine Aufzeichnung machen und haken ab wie bisher; `admin` sieht dann, dass sie fehlt.

*Nichts doppelt.* Schläge mit Aufzeichnung werden nicht noch einmal angeboten. Den Verbrauch bucht nur die Aufzeichnung, nie Haken oder Arbeit. Gibt es am selben Tag eine Aufzeichnung ohne Aufgabe und Plan für den Schlag, weist die App vor dem Erfassen darauf hin. Ob sie gemeint ist, entscheidet der Mensch; der Hinweis „fehlt“ unterbleibt dann.

**Kompatibilität:** Keine Migration, kein neues Feld, keine Änderung am Server. Ein Server ohne `done_tasks` kann eine Anwendung nicht mit einer von Hand angelegten Aufgabe verknüpfen; dort wird abgehakt wie bisher.

**Folgen:**
- Erfassen zwei Personen denselben Schlag, ohne dass ihre Geräte dazwischen synchronisiert haben, entstehen zwei Aufzeichnungen, und der Verbrauch wird zweimal gebucht. Eine davon ist zu stornieren. Automatisch verwerfen darf der Server keine, denn zwei Durchgänge am selben Schlag sind möglich.
- Wurde bei einer Aufgabe nur ein Teil gemacht und sie trotzdem abgeschlossen, fehlt die Aufzeichnung für die übrigen Schläge. Dann ist die Aufgabe zu ändern oder abzubrechen.
- Im Browser werden Düngeaufzeichnungen je Erntejahr gelesen, für den Hinweis das Jahr der Erledigung und je eines davor und danach.

## ADR-115 · Jahresabfrage auf der Karte und nach Gruppen (26.12.2026)

**Kontext:** Die Jahresabfrage (ADR-109) gab es nur als Liste. Wer weiß, wo seine Schläge liegen, findet sie auf der Karte schneller, und viele Schläge bekommen dieselben Angaben. Außerdem ersetzte „setzen“ für mehrere Schläge schon eingetragene Werte ohne Hinweis.

**Entscheidung:**
- **Karte und Liste** lassen sich jederzeit umschalten, im Weinbau und im Ackerbau. Auswahl und Aktionen sind in beiden dieselben. Die Teile dafür (Umschalter, Gruppen, Karte) teilt sich die Abfrage mit der Schlagauswahl (`plot_choice.dart`).
  - Die Abfrage beginnt wie bisher mit der Liste. Gemerkt wird die Ansicht nur, solange die Seite offen ist, wie in der Schlagauswahl.
  - Offen, eingetragen und ausgewählt unterscheiden sich durch Zeichen und Rand, nicht nur durch die Farbe.
  - Schläge ohne Umriss werden über der Karte gezählt; ein Tipp zeigt genau sie in der Liste.
- **Gruppen:** Ein Tipp wählt alle Schläge, ein weiterer nimmt sie heraus. Zur Wahl stehen die offenen Schläge, die eigenen Gruppen, auf Äckern Kultur und Vorfrucht, in Weinbergen Rebsorte und Pflanzjahr. Es zählen nur Schläge des gewählten Zweigs. An jeder Gruppe steht, wie viele gewählt und wie viele noch offen sind.
- **Nichts wird ungefragt ersetzt.** Vor dem Setzen liest die App den Stand vom Server neu. Steht irgendwo etwas anderes, nennt sie die Werte mit den Schlägen und fragt: nur leere füllen, überschreiben oder abbrechen. Schläge, bei denen es schon so steht, bleiben unberührt. Ein Verwendungszweck, der zur selben Kultur dazukommt, ist eine Ergänzung und wird nicht nachgefragt.
- **Die Auswahl bleibt nach dem Setzen stehen**, jetzt auch in Weinbergen, damit Erziehung und Bodenpflege für eine Gruppe nacheinander gehen. Ein Kreuz hebt sie auf. Beim Wechsel von Zweig oder Jahr ist sie leer.

**Folgen:**
- Keine Änderung am Server. Ändert ein zweites Gerät einen Wert in den Sekunden zwischen Rückfrage und Speichern, gewinnt der letzte; die Sammeländerung prüft keine Versionen.
- Im Weinbau übernimmt „setzen“ bei Schlägen ohne Eintrag wie bisher auch die übrigen Angaben des Vorjahrs.

## ADR-116 · Einstellungen getrennt von der täglichen Arbeit, GPS unter „Erweitert“ (26.12.2026)

**Kontext:** Seitenleiste und „Mehr“ mischten Bereiche für jeden Tag mit solchen, die man einmal einrichtet. Die GPS-Einstellungen standen gleichrangig dazwischen, obwohl sie kaum jemand braucht und falsche Werte die Schlagerkennung aller Geräte verschlechtern. Die Seiten waren unterschiedlich aufgebaut, und wichtige Aktionen gab es oft nur als Symbol ohne Text.

**Entscheidung:**
- **Eine Seite „Einstellungen“** (`/settings`), in der Seitenleiste unten, auf dem Handy unter „Mehr“. Oben steht „Mein Konto“ für alle Rollen. Für `admin` folgen Betrieb, Arbeit und Auswahllisten, Verbindungen und Server, zuletzt Erweitert. Jede Zeile sagt in einem Satz, was dort zu finden ist. In Seitenleiste und „Mehr“ bleiben die täglichen Bereiche und die Auswertungen.
- **Sprache und Abmelden** stehen zusätzlich direkt in der Seitenleiste und unter „Mehr“, damit auch Saisonkräfte sie ohne Umweg finden.
- **Betriebsdaten und Module** sind getrennte Seiten (`/admin/farm`, `/admin/farm/modules`).
- **GPS nur unter Einstellungen → Erweitert** (`/admin/advanced`). Dort und auf der GPS-Seite steht, dass die Vorgaben für die meisten Betriebe passen. Jeder Wert ist kurz erklärt und nennt seine Vorgabe. „Vorgaben eintragen“ füllt nur die Felder; es gilt erst nach dem Speichern. Die Studienaufzeichnung (ADR-108) bleibt dabei, wie sie ist.
- **Alle bisherigen Adressen gelten weiter**, die Berechtigungen sind unverändert. Auf jeder Unterseite ist „Einstellungen“ hervorgehoben, und der Zurück-Pfeil führt auch dann dorthin, wenn die Seite über einen Link geöffnet wurde.
- **Ein Seitenrahmen:** `AppPage` für Listen und Übersichten, `PageBar` für Formulare. Neben der Seitenleiste (ab 900 px) steht die Hauptaktion als Knopf mit Text, auf dem Handy als Plus. Symbole ohne Text haben einen Tooltip. Leere Listen sagen in einem Satz, was hineingehört, und bieten den Knopf dazu an.

**Aussehen (ändert ADR-042 in diesen Punkten, das Übrige gilt weiter):**
- Eingabefelder sind weiß mit sichtbarem Rand, die Beschriftung steht im Feld.
- Gewählte Abschnitte und Filter sind grün getönt, fett und umrandet, also nicht nur an der Farbe zu erkennen.
- Nebentexte haben 13 statt 12 Punkt. Bedienelemente zeigen, wenn die Maus oder der Tastaturfokus darauf steht.
- Bei großer Schrift verkleinern sich lange Namen in der Seitenleiste, statt mitten im Wort umzubrechen.

**Folgen:**
- Keine Änderung an Server, Datenbank oder Abgleich.
- Ist das Modul GPS aus, entfällt „Erweitert“, weil es sonst nichts enthält.
- Anleitungen, die „Mehr → Betrieb“ nennen, sind auf den neuen Weg umgestellt. In der Verbindungsseite des Servers für KI-Programme steht noch „Mehr → KI-Verbindungen“.
- Einzelne Listen und Formulare sind noch nicht überarbeitet.

---

## ADR-117 · Übersicht: erst aufzeichnen, dann was ansteht (26.12.2026)

**Kontext:** Die Betriebsleitung wünscht sich App und Weboberfläche einfacher und schöner. Auf der Übersicht (ADR-067) füllte die Einrichtungs-Checkliste am Handy einen ganzen Bildschirm. Was dringend ist, stand verteilt in fünf Blöcken, daneben Meldungen wie „Bestand reicht“, und das häufigste Vorhaben, etwas aufzuzeichnen, fehlte ganz. Im Browser blieb die Breite ungenutzt.

**Entscheidung** (ändert die Blöcke aus ADR-067, die Rollen bleiben):

*Schnellzugriffe ganz oben*, höchstens sechs große Kacheln. Angeboten wird nur, was auf diesem Gerät geht: Live-Arbeit gibt es nur in der App, Pflanzenschutz und Düngung nur für die, die Aufzeichnungen machen dürfen und sehen (`mayRecord`, ADR-114), also nicht für Saisonkräfte und im Browser nur für `admin`. Läuft Arbeit, steht sie an dieser Stelle statt „Arbeit starten“.

*Eine Liste „Das steht an“* statt eines Blocks je Bereich. Die Reihenfolge ist fest (`AttentionKind`): überfällig, gescheiterte Sicherung, Hinweise ab Stufe 4, heute fällig, übrige offene Hinweise, fehlende Aufzeichnung, Mängel und Wartung, Lager, fällig in den nächsten sechs Tagen, Wartung bald fällig, gesehene Hinweise.
- Die Sicherung steht weit oben, weil sie nur eine Zeile braucht und alles andere davon abhängt.
- Jede Zeile nennt ihren Grund in Worten („Seit 3 Tagen überfällig“). Farbe und Symbol kommen nur dazu.
- Je Art höchstens drei Zeilen, dann „Noch 4 weitere“; insgesamt fünf, dann „Alle anzeigen“ mit der Zahl.
- Aufgaben ohne oder mit späterem Datum stehen darunter unter „Weitere Aufgaben“, begonnene zuerst.

*„Gerade ist nichts fällig“ nur, wenn es stimmt.* Die Seite wird an einer Stelle berechnet (`overview_state.dart`) und erscheint in einem Zug, bis dahin stehen Platzhalter. Schlägt etwas fehl, nennt sie es und bietet „Erneut versuchen“ an. Ein Gerät ohne ersten vollständigen Abgleich sagt, dass noch keine Daten da sind. Die Zeile nennt, was geprüft wurde; im Browser sind das für `staff` weder Lager noch Maschinen, weil der Server sie dort nicht herausgibt.

*Kurz statt vollständig:* Die Checkliste zeigt Fortschritt und nächsten Schritt, den Rest auf Tippen; Ausblenden bleibt. Die Jahresabfrage bleibt eine eigene Zeile, bis sie vollständig ist (ausdrücklicher Wunsch), und wird nie eingeklappt. Die Kennzahlen stehen als kleine Tabelle am Ende.

*Zwei Spalten* ab 900 Punkten Seitenbreite, zusammen höchstens 1240. Dort hat die Seite einen eigenen Rahmen statt `AppPage`, weil deren Titel mit der mittigen Lesebreite (ADR-042) ausgerichtet ist.

**Weggefallen:**
- Die Zeilen „Keine offenen Hinweise“, „Bestand reicht“, „Keine Wartung fällig“ und „Keine offenen Spritzpläne“; sie sind in einer Zeile zusammengefasst.
- Die Zählzeilen unter den Blöcken. „Neu seit gestern“ steht jetzt als „Neuer Hinweis“ an der Zeile.
- Kosten in den Kennzahlen, wenn das Modul Kosten aus ist (wie in den Auswertungen, ADR-093).

**Folgen:**
- Keine Änderung an Server, Datenbank oder Schnittstelle.
- Hängt im Browser eine einzige Anfrage, bleiben die Platzhalter bis zu ihrer Antwort stehen. Die Schnellzugriffe gehen trotzdem.
- Auf Android kann der Hinweis auf eine neue Version (ADR-074) später dazukommen, weil er aus dem Internet kommt. Er steht deshalb unter „Das steht an“, damit sich dort und bei den Schnellzugriffen nichts verschiebt.

---

## ADR-118 · Formulare und Listen für Arbeit, Schläge, Maschinen und Pacht (26.12.2026)

**Kontext:** Die Betriebsleitung wünscht sich App und Weboberfläche einfacher (ADR-116, ADR-117). Die Formulare waren lange Reihen gleich wichtiger Felder; die Aufgabe begann mit dem freiwilligen Titel. Fehler erschienen teils nur als kurze Meldung am Rand. In den Listen brachen Zeilen wie „fällig 16.1.2027 · 0,00 von 1,51 ha · offen“ am Handy ungünstig um, und die Schläge-Seite brauchte dort drei Zeilen Filter.

**Entscheidung:**

*Ein Aufbau für alle Formulare* (`lib/ui/widgets/form_parts.dart`, die einzigen Formular-Bausteine der App, auch für ADR-119), in der Reihenfolge was, wo, wann, wer, womit:
- Seltene freiwillige Felder liegen in einer weißen Karte „Weitere Angaben“, die zugeklappt nennt, was darin liegt. Sie ist offen, wenn ein Feld darin etwas enthält, und geht beim Speichern auf, wenn dort ein Fehler ist. Pflichtfelder stehen nie darin.
- Speichern bleibt anwählbar, nennt den Fehler am Feld und springt zum ersten. Alle Felder werden aufgebaut (keine träge Liste), sonst würden weiter unten liegende nicht geprüft.
- Ein Zeichenzähler erscheint erst kurz vor der Grenze.
- Am Handy steht Speichern oben und am Ende langer Formulare noch einmal in voller Breite.
- Scheitert das Speichern, während ein Blatt oder Dialog offen ist, steht der Fehler in einem Dialog darüber. Eine Meldung am unteren Rand läge verdeckt dahinter.

*Listen* nennen zuerst was, dann wo und wann, den Stand in Worten. Nahe Tage heißen „Heute“, „Gestern“, „Morgen“ (`lib/ui/day_text.dart`). Aufgaben sind nach Fälligkeit gruppiert, mit derselben Einteilung wie in der Übersicht; einen Balken gibt es erst, wenn begonnen wurde. Eine Zeile nennt Titel, Fälligkeit und Stand, Schläge mit Fläche; zugewiesene Personen sieht dort nur `admin`. Arbeitsgänge stehen nach Tagen.

*Detailseiten* zeigen die nächste Handlung als Knopf statt im Menü: „Als erledigt markieren“ und „Bearbeiten“ bei der Aufgabe (hervorgehoben ist nur eine Handlung: das Aufzeichnen, wo eine Aufzeichnung dazugehört, sonst die Arbeit), „Arbeit nachtragen“ und „Neuer Hinweis“ beim Schlag, „Wartung erledigt“ bei der Maschine.

*Schläge am Handy:* Umschalter Karte/Liste, darunter eine Zeile mit Suche und einem Knopf, der den aktiven Filter nennt. Seltene Aktionen stehen mit Namen im Menü.

**Folgen:**
- Keine Änderung an Server, Datenbank, Berechnungen, Rechten oder Pflichtangaben. Der Weg vom Abhaken zur Aufzeichnung (ADR-114) und die Jahresabfrage (ADR-115) bleiben, wie sie sind, ebenso die großen Knöpfe der laufenden Arbeit.
- Bei Pacht und Pflugtausch wurde eine unlesbare Zahl bisher still als leer gespeichert. Jetzt steht der Fehler am Feld.
- Aufgaben und Buchungen nennen auch Schläge, deren Zeitraum beendet ist („Neuer Zeitraum“), mit Name und Fläche statt „Unbekannt · 0,0 a“. Ausgewählt werden können sie weiterhin nicht.
- Vom „Wingert“ ist nur noch als „Schlag“ die Rede, weil es auch Äcker sind.

---

## ADR-119 · Pflanzenschutz, Düngung, Mittel und Auswertungen: Formulare in der Reihenfolge der Arbeit (26.12.2026)

**Kontext:** Die Anwendung war das längste Formular und begann mit dem Anwender, die Mittel kamen fast am Ende, die Hinweise dazu noch weiter unten. Die langen Formulare lagen außerdem in einer Liste, die nur baut, was zu sehen ist. Ein leeres Pflichtfeld, das aus dem Bild gescrollt war, wurde beim Speichern deshalb nicht geprüft. Fehlende Preise und Dichten fielen erst als Zahl in den Auswertungen auf.

**Entscheidung:**

*Reihenfolge:* Mittel mit Menge, Schläge, wann und wer, Stadium und Wetter, dann „Weitere Angaben“. Ebenso Spritzplan und Düngung. Die Bausteine stehen in `ui/widgets/form_parts.dart` (ADR-118).
- Die Hinweise zu einem Mittel (ADR-110, ADR-111) stehen in seiner Karte direkt unter der Menge und lassen sich nicht einklappen. Am Ende erinnert eine Zeile an ihre Zahl.
- Unter „Weitere Angaben“ liegt nur Freiwilliges: Schaderreger, Pflanzenhöhe, Notiz. Der Bereich ist offen, wenn etwas darin steht oder falsch ist. Pflichtfelder nach SPEC §8 stehen nie dort.

*Prüfen:* Alle Felder eines Formulars sind immer vorhanden (`FormBody`) und werden geprüft. „Speichern“ bleibt bedienbar, springt zum ersten Fehler und nennt, wie viele Angaben fehlen. Ein ungültiger Text bei der gedüngten Fläche oder beim festgelegten Bedarf ist jetzt ein Fehler. Vorher galt still der ganze Schlag bzw. der berechnete Wert.

*Eingaben bleiben geschützt:* Wer ein geändertes Formular verlässt, wird gefragt, nicht nur bei „Schon erledigt“.

*Fehlendes für die Kosten:* Mittelliste und Mittelseite zeigen Bestand und Preis. Ohne Preis oder Dichte steht das dort, auf der Mittelseite und in der Düngung mit dem Weg zum Eintragen. Die Auswertungen verlinken die betroffenen Mittel und die Stundensätze. Preise sieht weiterhin nur `admin` mit dem Modul Kosten. Ohne Verbindung heißt nichts „fehlt“. Die Liste nennt den letzten Einkaufspreis, sonst den festen Preis; die Auswertung rechnet wie bisher mit dem Durchschnitt.

*Auswertungen:* Die Ansichten brechen um, statt aus dem Bild zu laufen. In der Tabelle bleibt die erste Spalte stehen. Geht es rechts weiter, sagt sie das.

**Folgen:**
- Keine Änderung an Server, Datenbank, Rechnung oder Rechten.
- Eine Anwendung speicherte keine Maschine; seit ADR-120 geht das freiwillig.
- Die Mittelliste fragt im Browser für jedes sichtbare Mittel die Buchungen ab, um den Einkaufspreis zu kennen.

---

## ADR-120 · Maschine bei einer Pflanzenschutz-Anwendung (27.12.2026)

**Kontext:** Eine Anwendung hielt nicht fest, womit gespritzt wurde. Die Betriebsleitung möchte es eintragen können, aber nicht müssen.

**Entscheidung:**
- `spray_applications.machine_id` und `implement_id`, beide leer erlaubt, wie beim Arbeitseintrag (ADR-031). Der Server prüft nur, dass es die Maschine gibt (`machine_unknown`).
- Das Formular fragt im Abschnitt „Womit“ nach Maschine und Anbaugerät, wenn das Modul Maschinen an ist und es Maschinen gibt. Wurden sie bei der Arbeit zur Aufgabe oder bei „Schon erledigt“ gewählt, sind sie übernommen und änderbar. Sonst bleibt das Feld leer; vorgeschlagen wird nichts.
- Die Detailseite zeigt sie, wenn etwas eingetragen ist. Ein Storno übernimmt sie.
- **Keine Stunden:** Betriebsstunden und Maschinenkosten kommen weiter nur aus der Arbeit, sonst zählten sie doppelt.
- **Nicht im Export:** Die Angabe ist keine Pflicht nach SPEC §8, die Exportdateien bleiben unverändert.
- Fähigkeit `spray_machines` im Pull (ADR-076): Die App zeigt die Felder nur, wenn der Server sie kennt.

**Folgen:** Migration 0044, lokales Schema 26 (zieht einmal alles neu). Frühere Anwendungen bleiben ohne Angabe; ändern lassen sie sich nicht (Regel 2), nur stornieren und neu erfassen.

---

## ADR-121 · Auswahl immer in einem Blatt mit sichtbarem Ausweg (27.12.2026)

**Ergänzt:** ADR-042, ADR-118

**Anlass:** Aus der Liste der Arbeitsarten kam man auf dem Handy nicht mehr heraus. Ein Aufklappmenü mit rund 55 Einträgen füllt den ganzen Bildschirm, daneben bleibt kein Rand zum Tippen, und das iPhone hat keine Zurück-Taste.

**Entscheidung:**
- **Ein Auswahlfeld für alles:** `SelectField` (Formular), `SelectButton` (über Listen) und `pickOption` (frei) in `lib/ui/widgets/select_field.dart`. Sie öffnen ein Blatt mit „Abbrechen“, das beim Blättern stehen bleibt. Die geltende Wahl trägt einen Haken und ist im Blick, ein Tipp wählt und schließt. Ab 12 Einträgen gibt es eine Suche, die Groß- und Kleinschreibung, Umlaute und Akzente übergeht und auch Gruppennamen findet; die Tastatur öffnet sich dafür auf dem Handy nicht von selbst.
- **Verschwundene Werte** (stillgelegte Maschine oder Arbeitsart) bleiben im Feld und in der Liste stehen, statt einen Fehler auszulösen.
- **Jedes Blatt hat einen Ausweg:** `SheetForm` und `SheetList` zeigen links oben immer „Abbrechen“, neben einem einzelnen Knopf „Schließen“, auch wenn der eigene Knopf gerade gesperrt ist. Auf dem Handy bleiben über einem Blatt mindestens 48 Punkte frei.
- **Jede Seite hat einen Ausweg:** Seiten, die über eine Adresse geöffnet werden, haben einen Zurück-Pfeil oder die Tableiste, auch solange sie laden.
- **Tests wachen darüber:** `select_field_test.dart` verbietet `DropdownButton`, `DropdownButtonFormField`, `DropdownMenu`, `showMenu`, `SimpleDialog` und ein eigenes `showModalBottomSheet`. `way_out_test.dart` öffnet jede Adresse und die Blätter auf 360 × 640 Punkten, die Blätter auch mit 1,6-facher Schrift und offener Tastatur.

**Verworfen:** Die Höhe der Aufklappmenüs zu begrenzen. Dann bliebe ein Rand, aber kein sichtbarer Ausweg und keine Suche. Kurze Aktionsmenüs („…“) bleiben, sie füllen nie den Bildschirm.

---

## ADR-122 · Aufgabe und Zweig beim Nachtragen von Arbeit (27.12.2026)

**Kontext:** „Arbeit nachtragen“ gehörte nur zu einer Aufgabe, wenn man es auf deren Seite öffnete. Von der Übersicht aus blieb die Arbeit ohne Aufgabe, und der Fortschritt der geplanten Aufgabe stimmte nicht. Außerdem standen Arbeitsarten und Schläge beider Zweige durcheinander.

**Entscheidung:**
- Das Formular bietet im Abschnitt „Was“ das freiwillige Feld „Aufgabe“ mit den offenen Aufgaben an, die die Person bearbeiten darf, die dringendsten zuerst. Aufgaben eines Spritzplans fehlen; sie werden nur durch Anwendungen erledigt.
- Die Wahl setzt Arbeitsart und Zweig. Schläge kommen nicht von selbst dazu, weil oft nur ein Teil bearbeitet wurde; ein Knopf übernimmt die noch offenen Schläge der Aufgabe. Wird die Aufgabe entfernt, bleiben Arbeitsart und Schläge.
- Betriebe mit beiden Zweigen wählen „Beides“, „Weinbau“ oder „Ackerbau“ wie bei der Aufgabe (ADR-086); das grenzt Aufgaben, Arbeitsarten und Schlagauswahl ein und wird nicht gespeichert. Ein Wechsel nimmt eine unpassende Aufgabe und Arbeitsart heraus. Schon gewählte Schläge bleiben mit ihren Zeiten stehen.
- Beim Ändern eines Eintrags zeigt das Feld seine Aufgabe, auch wenn sie erledigt ist; sie lässt sich ändern oder entfernen (Storno und Neubuchung).

**Folgen:** Server und Datenmodell bleiben unverändert, `task_id` gab es schon.

---

## ADR-123 · Schneller Abgleich und lange Listen (27.12.2026)

**Kontext:** Gemessen mit 128 Schlägen, 479.099 Flurstücken und dem BVL-Bestand, einmal in heutiger Größe und einmal mit fünf Jahren Arbeit (5.091 Buchungen, 32.420 Arbeitsgänge). Der Erstabgleich eines Handys brauchte mit fünf Jahren am Server 44 s und in der App weitere 10 s, die Arbeitsliste im Browser 2,6 s, die Katasterkarte schon heute 0,4 s. Ursachen:
- Jede Seite des Abgleichs las aus jeder der rund 30 Tabellen bis zu 501 Zeilen samt Unterzeilen und verwarf fast alles.
- Lange Listen wurden zu Python-Objekten, dann zu Antwortmodellen, dann zu JSON.
- Die App schickte jede Zeile einzeln an den Hintergrund-Thread der Datenbank.
- Pythons Speicherbereinigung durchsuchte während einer Anfrage mehrfach das ganze Programm.

**Entscheidung:**
- *Abgleich in zwei Schritten:* erst nur die Nummern (`server_seq`) aller Tabellen, dann genau die Zeilen der Seite, beides in derselben Momentaufnahme. Ist die zuletzt vergebene Nummer nicht größer als der Cursor, gibt es nichts Neues und keine weitere Abfrage.
- *Seiten mit 2000 statt 500 Zeilen.* Die App fragt ohne Angabe, bestehende Installationen profitieren also sofort.
- *PostgreSQL schreibt das JSON* (`app/json_sql.py`) für Abgleich, Arbeit, Anwendungen, Aufgaben, Ereignisse und Katasterkarte. Die Felder kommen weiter aus den Antwortmodellen bzw. `SYNC_TABLES`. Nur für reines Lesen; wo gerechnet wird, bleibt es bei Python.
- *Die Auswertung* liest nur die Spalten, die sie braucht.
- *Die App* schreibt eine Seite als einen Stapel.
- gzip mit Stufe 6 statt 9; nach dem Start nimmt `gc.freeze()` das geladene Programm von der Speicherbereinigung aus.

**Gemessen** (alt und neu abwechselnd auf demselben Rechner, Mediane):

| | heute alt | heute neu | 5 Jahre alt | 5 Jahre neu |
|---|---|---|---|---|
| Erstabgleich, Server | 273 ms | 73 ms | 43,7 s | 2,2 s |
| Erstabgleich, App (Speichern) | – | – | 9,8 s | 1,4 s |
| Abgleich ohne Neues | 39 ms | 10 ms | 55 ms | 13 ms |
| Arbeitsliste | 17 ms | 11 ms | 2587 ms | 440 ms |
| Anwendungen | 11 ms | 9 ms | 432 ms | 66 ms |
| Katasterkarte | 454 ms | 58 ms | 426 ms | 66 ms |
| Auswertung einer Saison | 45 ms | 42 ms | 748 ms | 365 ms |

**Folgen:**
- Inhalt und Format der Antworten bleiben gleich; Zeiten enden bei den Listen auf `+00:00` statt `Z`. Alte Apps und neuer Server passen zusammen und umgekehrt. Keine Migration.
- Die Verbindung zur Datenbank läuft fest in UTC, weil die Datenbank jetzt Zeiten als Text schreibt.
- Die Antworten sind gepackt bis zu 10 % größer (gzip-Stufe, Leerzeichen im JSON).
- Eigene Auswertungen über `SyncTable.serialize` gibt es nicht mehr; neue Tabellen brauchen weiter nur einen Eintrag in `SYNC_TABLES`.

---

## ADR-124 · Mittel und Menge stehen in der Aufgabe, Spritz- und Düngepläne entfallen (27.12.2026)

**Kontext:** Für eine Spritzung gab es vier Stellen: Spritzplan, Aufgabe, Arbeit und Anwendung. Mittel und Menge standen nur im Plan, eine von Hand angelegte Aufgabe konnte sie nicht nennen. Die Betriebsleitung wünscht einen einzigen Weg: Aufgabe anlegen, machen, erledigen. Eigene Pläne hat sie noch nicht.

**Entscheidung:**

*Die Aufgabe trägt das Mittel* (ersetzt ADR-026 und die Pläne aus ADR-091, ändert ADR-032, ADR-110, ADR-111 und ADR-114). Drei neue Felder an `tasks`:
- `materials`, JSON-Liste in der Reihenfolge der Eingabe, leer erlaubt: `product_id`, `amount_per_ha`, `use_ids`, dazu vom Server gesetzte Kopien `product_name` und `unit`. Bei Pflanzenschutz gilt `amount_per_ha` in der Einheit des Mittels, bei Düngung immer in kg (`unit` ist dann `kg`). Jedes Mittel höchstens einmal.
- `treatment`, JSON oder null, nur bei Pflanzenschutz: `treated_share_pct` (Vorgabe 100), `water_l_per_ha`, `tank_volume_l`, `bbch_stage` (erwartet), `plot_crops` (je Ackerschlag `plot_id`, `season`, `crop_eppo_code`). Alles außer dem Anteil ist freiwillig.
- `released`, Vorgabe wahr. Falsch ist ein Entwurf, den nur `admin` sieht.

*Regeln am Server:*
- Mittel nur bei Arbeitsarten, die eine Aufzeichnung verlangen (`is_plant_protection`, `is_fertilising`), sonst `materials_not_allowed`. Bei Düngung nur Produkte mit `kind = fertilizer`, sonst `product_not_fertiliser`. Behandlung nur bei Pflanzenschutz, sonst `treatment_not_allowed`. Unbekannte oder inaktive Mittel: `product_not_found`; ein schon eingetragenes, inzwischen inaktives Mittel bleibt erlaubt.
- Schickt eine ältere App beim Ändern die drei Felder nicht, bleiben sie stehen. Wechselt sie dabei die Arbeitsart, sodass sie nicht mehr passen, werden Mittel und Behandlung geleert. `plot_crops` entfernter Schläge fallen heraus.
- Die Namenskopien sind nötig, weil Saisonkräfte keine Mittel bekommen, aber Mittel und Menge ihrer Aufgaben sehen sollen. Aufzeichnen dürfen sie weiter nicht.
- Entwürfe gehen beim Abgleich mit (`released` steht dabei) und werden in der App ausgeblendet, damit ein zurückgezogener Entwurf vom Gerät verschwindet. `GET /tasks` lässt sie für andere als `admin` weg.
- Der Server meldet `task_materials` in `features`.

*Aufzeichnungen* bleiben eigene, unveränderliche Einträge (Regel 2). Neue verweisen nur noch mit `task_id` auf die Aufgabe; `plan_id` bleibt für alte Einträge und ältere Apps. Eine Änderung an der Aufgabe ändert nie eine Aufzeichnung.

*Bestehende Pläne* wandelt Migration 0045 um: Die Aufgabe eines Plans bekommt dessen Mittel und Angaben, ein Entwurf wird eine Aufgabe mit `released = false`. Die Tabellen `spray_plans`, `spray_plan_items` und `fertiliser_plans` sowie `tasks.spray_plan_id` und `tasks.fertiliser_plan_id` bleiben lesbar, damit ältere Apps weiterlaufen und alte Anwendungen ihre Aufgabe finden. Schreiben lassen sie sich nicht mehr (410, `plans_replaced`). Schläge, Termin und Arbeitsart solcher Aufgaben sind jetzt frei änderbar.

**Folgen:**
- Ältere Apps zeigen Entwürfe wie gewöhnliche Aufgaben und nennen keine Mittel. Aufzeichnen und Abhaken gehen dort wie bisher.
- Eine neue App an einem älteren Server zeigt den Abschnitt „Mittel und Menge“ nicht und kann keine Pläne anlegen. Zuerst also den Server ausliefern, dann die App.
- Die Warnung zum Lager rechnet bei `staff` ohne Entwürfe, bei `admin` mit.
- Migration 0045, Drift-Schema 27.

## ADR-125 · Ein Blatt zum Erledigen, eine Liste für offen und erledigt (27.12.2026)

**Kontext:** An einer Aufgabe standen bis zu drei Knöpfe, die alle „fertig“ bedeuten: Aufzeichnung, „Arbeit nachtragen“ und „Als erledigt markieren“. Welcher der richtige war, hing von der Arbeitsart ab. Aufgaben und Arbeitsgänge standen in zwei Listen, erledigte Aufgaben hinter einem Schalter.

**Entscheidung:**

*Ein Knopf, ein Blatt* (ändert ADR-114 und ADR-118). „Erledigt“ öffnet für jede Aufgabe dasselbe Blatt mit den Feldern der schon erledigten Aufgabe (ADR-112): Schläge, Tag, Zeit, Personen, Maschine.
- Gespeichert wird ein Arbeitseintrag statt einzelner Haken, ohne Zeit mit `source = check` (ADR-047). So steht fest, wer es wann war, und es lässt sich an einer Stelle berichtigen oder stornieren. Neue Tabellen, Felder oder Endpunkte braucht es nicht; alles läuft über die lokale Datenbank (Regel 1).
- Dünger mit Menge aus der Aufgabe werden im selben Blatt aufgezeichnet. Die kurze Bestätigung aus ADR-114 ist dasselbe Blatt ohne Arbeitsteil, wenn die Arbeit schon gespeichert ist.
- Bei Pflanzenschutz und bei Düngung ohne Dünger folgt das volle Formular. Tag, Personen, Maschine und Zeit des Blatts gehen mit. Eine angegebene Arbeitszeit wird vorher gespeichert: Wird das Formular abgebrochen, bleibt die Arbeit erhalten und die Aufzeichnung fehlt sichtbar, wie nach Live-Arbeit.
- Mit einem Arbeitseintrag entstehen keine zusätzlichen Haken, sie würden dessen Storno überdauern.
- Scheitert das Speichern, schickt der nächste Versuch dieselben Zeilen mit denselben IDs, eine schon gespeicherte Arbeit nicht noch einmal (Regel 3).
- „Als erledigt markieren“ bleibt im Menü der Betriebsleitung für Aufgaben, deren restliche Schläge niemand mehr bearbeitet.

*Eine Liste.* „Aufgaben“ und „Arbeitsgänge“ werden „Offen“ und „Erledigt“. Eine Aufgabe mit Arbeitseinträgen steht unter „Erledigt“ nur mit diesen, sonst stünde sie doppelt da. Das „+“ bietet in beiden Hälften dasselbe an. Die Adressen `/tasks` und `/work` bleiben.

**Folgen:** Nur die App ändert sich. Abgehakte Einträge erscheinen häufiger in der Liste; in die Auswertungen gehen sie weiterhin nicht ein.

## ADR-126 · Feste Mitarbeiter legen Aufgaben an, Aufzeichnungen nur noch aus Aufgaben (27.12.2026)

**Kontext:** Nach ADR-124 und ADR-125 läuft alles über Aufgaben. Trotzdem boten Startseite, „+“ und leere Listen weiter eine Aufzeichnung ohne Aufgabe an. Für `staff` war das der einzige Weg, etwas Ungeplantes aufzuzeichnen, weil nur `admin` Aufgaben anlegte. Die Betriebsleitung wünscht: Diese Wege fallen für alle weg, feste Mitarbeiter legen selbst Aufgaben an, diese stehen 7 Tage unter Vorbehalt und lassen sich so lange restlos löschen, danach stehen sie fest.

**Entscheidung** (ändert ADR-032, ADR-106, ADR-112, ADR-117 und ADR-124):

*Anlegen.* `staff` schickt neue Aufgaben über den Abgleich (`tasks` in `POST /sync/push`), also auch offline und mit ID vom Gerät (Regeln 1 und 3). Die Aufgabe steht in der Ausgangsliste vor Arbeit, Anwendung und Aufzeichnung, die auf sie verweisen. `admin` legt weiter online an; Ändern bleibt allein bei `admin` (Regel 4). Ein wiederholter Eingang ist kein Konflikt, wenn die Aufgabe inzwischen geändert oder gelöscht wurde. Im Browser legt `staff` nichts an, dort fehlen Schläge und Mittel.

*Schon erledigt.* Die App speichert Aufgabe, Aufzeichnung mit Lagerbuchung und Arbeit in einem Schritt. `needs_record` bleibt dabei falsch: Die Schläge schließt die Arbeit, ohne Arbeit ein Haken je Schlag.

*Vorbehalt.* Der Server setzt `created_by` und `provisional_until` = Eingang + 7 Tage. Er zählt ab Eingang, weil `admin` die Aufgabe vorher nicht sehen kann.

*Löschen.* `DELETE /admin/tasks/{id}` geht nur vor `provisional_until`, sonst 409 `task_fixed`; das Ausblenden über `active` ist danach ebenso gesperrt. In einer Transaktion storniert der Server jede gültige Anwendung mit ihrem Verbrauch, jede Düngeaufzeichnung und jede Arbeit der Aufgabe, löscht `live_tracks` und leert zuletzt die Aufgabe (`erased_at`). Bewegungsdaten bleiben nur anfügbar (Regel 2): In der Datenbank stehen Originale und Stornos weiter, sonst zeigt sie niemand mehr. Die App löscht Aufgabe und zugehörige Zeilen vom Gerät, die Listen für den Browser lassen sie weg, auch bei „Gelöschte Arbeiten“ und im Lagerverlauf.

*Was später eintrifft.* Arbeit, die ein Gerät erst nach dem Löschen schickt, wird angenommen und bleibt sichtbar. Niemand verliert Stunden, die `admin` beim Löschen nicht sehen konnte.

*Wege ohne Aufgabe.* „Pflanzenschutz aufzeichnen“, „Düngung aufzeichnen“ und „Aufzeichnung ohne Aufgabe“ entfallen. An ihre Stelle tritt „Erledigte Aufgabe erfassen“. „Aufgabe dazu anlegen“ an einer Arbeit gibt es jetzt auch für `staff`.

**Folgen:**
- Neues Feature `staff_tasks`. An einem älteren Server behält die App „Aufzeichnung ohne Aufgabe“, sonst könnte `staff` dort keine Pflichtaufzeichnung machen (Regel 8).
- Ältere Apps zeigen Aufgaben von `staff` wie gewöhnliche und behalten den alten Weg ohne Aufgabe. Eine gelöschte Aufgabe blenden sie aus, zeigen Arbeit und Aufzeichnungen aber als storniert.
- GPS-Rohpunkte einer gelöschten Aufgabe laufen über ihre normale Frist ab.
- Migration 0046, Drift-Schema 28.

## ADR-127 · Arbeit starten führt, Aufgabe beim Start wählen, Schläge auf jeder Karte erkennbar (28.12.2026)

**Kontext:** „Arbeit starten“ auf der Startseite ließ keine Aufgabe wählen. In der Aufgabe war „Erledigt“ der hervorgehobene Knopf, obwohl das der seltenere Weg ist. Auf der Karte gingen helle Farben auf dem hellen Grund und dunkle auf dem Luftbild unter.

**Entscheidung** (ändert ADR-106, ADR-122 und ADR-125):

*Aufgabe beim Start.* Ohne bekannte Aufgabe fragt „Arbeit starten“ zuerst, woran gearbeitet wird: „Ohne Aufgabe“ oder eine offene Aufgabe, die dringendste oben. Ein Tipp führt ins Formular, die Arbeitsart ist dann gesetzt. Dort lässt sich die Aufgabe noch wechseln. Gibt es keine offene Aufgabe, kommt gleich das Formular. Ohne Aufgabe weist es bei Arbeitsarten mit Pflichtaufzeichnung darauf hin, dass dafür eine Aufgabe nötig ist.

*Der hervorgehobene Knopf ist der übliche nächste Schritt.*
- Aufgabe: „Arbeit starten“ zuerst und gefüllt, „Erledigt“ daneben. Ist alles bearbeitet und fehlt nur die Aufzeichnung, führt „Erledigt“. Im Browser gibt es keine Live-Arbeit, dort bleibt „Erledigt“ der Hauptknopf.
- Live-Arbeit ohne Buchung beendet: „Weiter arbeiten“ statt „Verwerfen“.
- Keine laufende Arbeit: „Arbeit starten“ statt nur „Aufgaben“.
- „+“ bei laufender Arbeit: öffnet diese, statt auf eine Hinweisseite zu führen.
- Schlag: „Arbeit starten“ gibt es auch dort, mit den Aufgaben dieses Schlags und dem Schlag als Beginn.

*Karte.* Jede Umrandung bekommt einen Gegenrand: dunkel um helle, weiß um dunkle Farben (`CasedPolygonLayer`). So steht mindestens eine der beiden Linien klar vor jedem Hintergrund, ohne dass Farben ihre Bedeutung wechseln. Die Füllung steigt von 35 auf 45 %. Alle Karten mit Schlägen oder Flurstücken nutzen diese Ebene.

**Folgen:** Nur die App ändert sich.

## ADR-128 · Große Dateien der Web-App dürfen bei Cloudflare und im Browser bleiben (28.12.2026)

**Kontext:** Im Browser lud die Web-App vom Heimserver zeitweise minutenlang. Gemessen: Der Server braucht für `main.dart.js` 0,01 s, der Anschluss hat aber nur 2 Mbit/s Upload, und den lastete ein anderes Gerät im Haus aus. Durch diesen Upload mussten beim ersten Öffnen etwa 3,6 MB. Weil Flutter seine Dateien in jedem Build gleich nennt, galt für alles `no-cache`; `.wasm` legt Cloudflare ohnehin nicht ab. Trotz `no-cache` lieferte Cloudflare zwei Tage nach einem Update noch die alte `main.dart.js` aus (`cf-cache-status: STALE`).

**Entscheidung** (ergänzt ADR-096):
- `infra/version_web.py` verschiebt beim Image-Bau die großen Dateien nach `v/<Prüfsumme>/…`. App, Engine (CanvasKit) und Assets haben je eine eigene Prüfsumme; Engine und Assets bleiben bei den meisten Updates gleich. Passt der Flutter-Build nicht zum Erwarteten, bricht der Bau ab.
- `WebFiles` liefert `v/…` mit `max-age` von einem Jahr und `immutable`. Alles andere bleibt `no-cache`. `index.html` nennt die aktuellen Adressen und wird von Cloudflare nicht abgelegt, deshalb kann keine alte Version mehr erscheinen.
- `canvaskit.wasm` heißt dort `canvaskit.wasm.bin`, weil Cloudflare nach Dateiendung entscheidet. So braucht kein Betrieb eine eigene Cache-Regel. Der Inhaltstyp bleibt `application/wasm`.
- Fragt eine vor dem Update geöffnete Seite nach einer alten Adresse, bekommt sie die heutige Datei mit `no-store`.
- `infra/deploy.sh` ruft die Startdateien nach dem Einspielen einmal über die öffentliche Adresse ab (`app.warm_web`), aber nur, wenn Cloudflare davorsteht.

**Folgen:** Durch den Upload zu Hause gehen beim Öffnen nur noch die kleine Startseite und die Daten des Betriebs. Diese bleiben von einem ausgelasteten Anschluss abhängig. Lokal (`flutter run`, `app/build/web` per Volume) ändert sich nichts.

## ADR-129 · Musterbetrieb mit Fruchtfolge auf sieben Äckern (30.12.2026)

**Kontext:** Der Musterbetrieb (ADR-062) hatte zwei Ackerschläge mit wenigen Einträgen. Wer die Demo als Ackerbaubetrieb ansah, fand kaum etwas zu Kulturen, Pflanzenschutz und Düngung.

**Entscheidung:**
- `app/demo_fields.py` legt fünf weitere Ackerschläge an, auf echten Flurstücken neben den vorhandenen. Sie zeigen eine Fruchtfolge über zwei Erntejahre: Zuckerrübe, Raps, Gerste, Weizen und Kartoffel.
- Je Schlag entstehen Arbeiten von der Saat bis zur Ernte, Pflanzenschutz, Bedarfsermittlung und Düngeaufzeichnung, Einkauf und Verbrauch im Lager, Flurstück und Pacht. Dazu kommen Ackermaschinen, Meldungen und Aufgaben für das Frühjahr.
- Alle Anwendungen sind gegen die BVL-Daten geprüft: Kultur, Schaderreger, BBCH, Aufwand, Wassermenge und Zahl der Anwendungen.
- Angelegt wird nur, was am Tag des Einspielens schon vergangen wäre. Späteres steht als Aufgabe da.
- `demo-seed` legt die Schläge gleich mit an. `demo-extras` ergänzt sie in einem bestehenden Musterbetrieb, wiederholbar und ohne Doppeltes.
- Silomais wird im Musterbetrieb im September gehäckselt statt im Juli gedroschen. In einer bestehenden Demo geschieht das als Storno mit Neueintrag (Regel 2).

**Folgen:** Nur Server mit `DEMO_MODE=true` sind betroffen.

## ADR-130 · Öffentliche Demo: gesperrte Verwaltung, Grenzen, Hinweis (30.12.2026)

**Kontext:** Andere Betriebe sollen den Zugang `demo` mit den Rechten der Betriebsleitung bekommen. Damit konnte man bisher Passwörter ändern, andere aussperren, einen fremden KI-Schlüssel mitbenutzen und mit präparierten oder vielen Dateien Arbeitsspeicher und Platte des Servers füllen.

**Entscheidung** (gilt nur mit `DEMO_MODE=true`, ergänzt ADR-062):
- `app/demo_guard.py` lehnt vor jeder Verarbeitung Schreibzugriffe ab auf Benutzer, Passwörter, Anmelde-Links, Geräte, KI-Assistent, Datei-Importe, Vertragsdateien, Kataster-Abruf, Server-Verwaltung und Datenspende (`demo_locked`). Lesen und alle Arbeiten des Betriebs bleiben offen.
- Die KI-Verbindung (ADR-098) ist dort ganz aus, der automatische Kataster-Abruf (ADR-071) auch.
- Eine Anfrage darf 5 MB groß sein, ein Foto 10 MB. Alle Besucher zusammen dürfen bis zum nächsten Neustart 500 MB senden. Danach antwortet der Server mit 503 (`demo_full`); Handys behalten ihre Einträge und senden sie später. Anmelden geht weiter.
- `/api/v1/health` meldet `demo`. Die App zeigt dann über jeder Seite den Hinweis, keine echten Daten einzutragen.
- Der Betreiber der Demo setzt die Datenbank jede Nacht zurück und begrenzt Arbeitsspeicher und Rechenleistung der Container.

**Folgen:** Neue Endpunkte, die Konten, Schlüssel, Dateien oder fremde Dienste betreffen, gehören in die Liste `LOCKED`. Wer in der Demo ein Handy verbinden will, braucht einen Link vom Betreiber (`demo-codes`).

## ADR-131 · Ernte: Fuhren mit Gewicht, aufgeteilt auf die Schläge (30.12.2026)

**Kontext:** Erntemengen standen bisher nicht in der Schlagkartei. Gewogen wird die Fuhre, gebraucht wird der Ertrag je Schlag. Eine Fuhre kommt oft von mehreren Schlägen oder nur von einem Teil, im Weinbau nach Zeilen.

**Entscheidung:**
- `harvest_loads` hält je Fuhre das Gewicht und in `parts` die Schläge mit Anteil bzw. Zeilen, Fläche und kg. Eine Liste in der Zeile statt einer Untertabelle, weil Fuhre und Aufteilung nur zusammen gelten und die Summe stimmen muss. Der Server prüft Summe, Brutto minus Tara und die Schläge.
- `harvest_marks` hält „Fertig abgeerntet“ je Schlag und Erntejahr; der neueste Eintrag gilt. So bleibt auch das append-only (Regel 2).
- Ohne weitere Angabe verteilt die App nach geernteter Fläche und nennt den Ertrag dann geschätzt. Die App rechnet und speichert kg je Schlag; der Server rechnet nichts nach, damit offline und online dasselbe steht.
- Ändern ist Storno plus neue Fuhre. Haben zwei Geräte dieselbe Fuhre offline geändert, gilt die erste Änderung, die zweite wird abgelehnt (`already_corrected`), damit kein Gewicht doppelt zählt.
- Das Erntejahr ist nicht das Wirtschaftsjahr (November bis Oktober): Rüben und Körnermais aus dem November gehören zum Jahr, in dem sie gewachsen sind.
- Eigenes Modul `harvest`, ab Werk an. Ein älterer Server meldet es nicht; die App zeigt den Bereich dann nicht.

**Folgen:** Noch nicht enthalten sind die Übernahme alter Ernten, Auswertungen über mehrere Jahre, Kosten je Tonne und die Umrechnung auf eine Standardfeuchte.

## ADR-132 · Bei vielen Schlägen die fertigen wählen statt abwählen (01.01.2027)

**Kontext:** Aufgaben wie Rebschnitt oder Holz rausmachen laufen über alle Weinberge, im eigenen Betrieb über 100 Schläge. „Erledigt“ hakte sie alle schon an. Wer drei fertige eintragen wollte, musste 99 abwählen. „Arbeit nachtragen“ übernahm ebenso alle offenen Schläge der Aufgabe auf einmal.

**Entscheidung** (ändert ADR-122 und ADR-125):
- Ab mehr als acht Schlägen ist im Blatt „Erledigt“ keiner vorgewählt. „Fertige Schläge wählen“ öffnet die Auswahl auf Karte oder Liste (ADR-053) mit den offenen Schlägen der Aufgabe, „Alle offenen Schläge“ nimmt alle. Bis acht bleibt die Liste mit Haken, alle vorgewählt.
- Fehlt nur die Aufzeichnung zu schon gespeicherter Arbeit, bleiben die Schläge vorgewählt.
- „Arbeit nachtragen“ öffnet bei mehr als acht offenen Schlägen der Aufgabe dieselbe Auswahl.
- „Erledigte Aufgabe erfassen“ steht auch im „+“ von „Arbeit“, nicht nur auf der Startseite.

**Folgen:** Nur die App ändert sich, im Browser und auf dem Handy gleich.
