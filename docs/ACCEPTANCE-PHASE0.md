# Abnahme Phase 0 – Testprotokoll

Abnahmekriterien: `docs/SPEC.md` §3, Phase 0. Getestet vom 26. bis 29.10.2026, Zeiten in `Europe/Berlin`.

## Umgebung

| | |
|---|---|
| Server | iMac (Intel), Docker Compose: `postgis/postgis:18-3.6`, API (FastAPI), `cloudflare/cloudflared:2026.9.3` |
| Erreichbarkeit | Quick Tunnel (26.–28.10.), danach benannter Tunnel `https://schlagkartei.example.de` (ADR-015) |
| Android | Tablet P25L, Android 14, Debug-Build per USB |
| iOS | iPhone 17 Pro, iOS 26.7.2, Release-Build, kostenlose Signierung (ADR-018) |
| Web-Verwaltung | Safari auf macOS, Admin `alex` |
| Stand | Commit `1b7ea53`, CI grün |

## Ergebnisse

### 1. Anmeldung per QR-Code

| Gerät | Ablauf | Ergebnis |
|---|---|---|
| Android | Testperson „Tablet Test“ (`staff`), QR-Code in der Web-Verwaltung erzeugt, mit der Kamera in der App gescannt (zusätzlich per Deep Link `schlagkartei://enroll` geprüft) | bestanden (27.10.) |
| iOS | Testperson „Test_ios“ (`staff`), QR-Code über `https://schlagkartei.example.de` erzeugt und gescannt; Server protokolliert `enrolled` für Gerät „iPhone“ (`ios`) | bestanden (28.10., 13:02) |

### 2. Offline-Erfassung und Synchronisation

| Gerät | Ablauf | Ergebnis |
|---|---|---|
| Android | Zwei Einträge im Flugmodus angelegt („Offline im Weinberg“, „Zweiter Eintrag“), Netz wieder an | beide genau einmal auf dem Server, ein gemeinsamer Push (26.10.) |
| iOS | Flugmodus und WLAN aus, „iPhone offline 1“ (08:44:15) und „iPhone offline 2“ (08:44:21) angelegt, App beendet und neu geöffnet, Einträge noch vorhanden, Netz wieder an | beide genau einmal auf dem Server (08:44:36), keine Konflikte (29.10.) |
| iOS (Pull) | Einträge des Tablets erscheinen in der App auf dem iPhone | bestanden |

Doppelte Uploads: Nach Neustart und erneutem Sync liegen auf dem Server 5 Einträge mit 5 verschiedenen IDs, `sync_conflicts` ist leer. Das idempotente Verhalten (gleiche ID, gleicher Inhalt → `duplicate`; anderer Inhalt → `conflict`) ist zusätzlich durch Backend-Tests abgedeckt (`backend/tests/`).

### 3. Gerätesperre

| Gerät | Ablauf | Ergebnis |
|---|---|---|
| Android | Gerät in der Web-Verwaltung gesperrt | App wechselt zur Anmeldung mit Hinweis, lokale Datenbank und Secure Storage gelöscht (26.10.) |
| iOS | Gerät „iPhone“ von „Test_ios“ gesperrt (`device_revoked`, 08:45:42) | App verlangt neue Anmeldung, lokale Daten nicht mehr sichtbar (29.10.) |

## Befunde während der Abnahme

- Dialog-Controller wurde zu früh freigegeben und Scanner-Controller nach `dispose` benutzt – behoben vor Abschluss.
- Web-App über den Heim-Upload langsam: mit gzip von 39 s auf 5,6 s Ladezeit.
- Quick-Tunnel-Adressen verfallen nach Verbindungsabbrüchen – durch den benannten Tunnel mit eigener Domain gelöst.

## Offen / bekannte Einschränkungen

- iOS-Testbuild mit kostenloser Signierung läuft nach 7 Tagen ab (ADR-018).
- Das Tablet ist noch an der alten Quick-Tunnel-Adresse angemeldet und muss einmal neu angemeldet werden.
- Web-Build wird per Volume statt im Image ausgeliefert; App-Updates mit neuen Sync-Tabellen müssen den Pull-Cursor zurücksetzen.

## Ergebnis

Alle drei Abnahmekriterien von Phase 0 sind auf Android und iOS erfüllt. Phase 0 ist abgenommen.
