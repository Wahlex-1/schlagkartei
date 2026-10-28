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
**Nachtrag (28.10.2026):** Domain `schlagkartei.example.de` mit DNS bei Cloudflare, Umstellung auf einen benannten Tunnel. `cloudflared` läuft mit `tunnel run` und dem Token aus `infra/.env` (`TUNNEL_TOKEN`); Public Hostname und Ziel (`http://api:8000`) werden im Cloudflare-Dashboard gepflegt. Die Adresse bleibt über Neustarts gleich, Geräte müssen nur einmal neu angemeldet werden.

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

---

## Offen

### ADR-0xx · Hintergrund-Standortpaket für Flutter

**Optionen:**
- Kommerzielles Komplettpaket (Geofencing, Bewegungserkennung, Batterieoptimierung; nach bisherigem Stand für Android-Release-Builds lizenzpflichtig, vor Entscheidung prüfen).
- Eigene Lösung mit freien Paketen (mehr Arbeit, vor allem bei Energiesparmodi verschiedener Android-Hersteller).

**Entscheidung bis:** vor Beginn von Phase 2, nach einem Prototyp-Test auf je einem günstigen Android-Gerät und einem iPhone.
