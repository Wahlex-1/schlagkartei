# Schlagkartei – Spezifikation

Stand: 25.10.2026 · Status: Entwurf v0.1

## 1. Ziel und Rahmen

Eine selbst gehostete Schlagkartei für einen Weinbaubetrieb, die Arbeiten im Weinberg mit möglichst wenig manueller Eingabe dokumentiert, die gesetzlich geforderte Pflanzenschutz-Dokumentation erfüllt und belastbare betriebliche Kennzahlen (Arbeitszeit und Kosten je Schlag) liefert.

Rahmenbedingungen:

- Nutzung ausschließlich durch den eigenen Betrieb (kein Mandantenbetrieb).
- Clients: Android, iOS, Web (PC für Planung und Auswertung).
- Server zunächst auf einem Heimserver, später Umzug in ein Rechenzentrum in Deutschland.
- Geräte gemischt: Betriebshandys und private Handys der Mitarbeiter und Saisonkräfte.
- Im Weinberg ist mit schlechter oder fehlender Netzabdeckung zu rechnen; die App muss vollständig offline erfassen können.

Nicht im Umfang: digitale Stempeluhr (arbeitsrechtliche Arbeitszeiterfassung), Telemetrie-Hardware, Beacons, Kundenabrechnung (Vollernter/Maischwagen läuft als separates Projekt).

## 2. Rollen und Berechtigungen

| Funktion | admin | staff | seasonal |
|---|---|---|---|
| Stammdaten (Schläge, Mittel, Maschinen, Arbeitsarten) pflegen | ✔ | – | – |
| Benutzer anlegen, QR-Codes erzeugen, Geräte sperren | ✔ | – | – |
| Aufgaben planen und zuweisen | ✔ | in der App, 7 Tage unter Vorbehalt (ADR-126) | – |
| Aufgaben ändern, löschen, als Entwurf anlegen | ✔ | – | – |
| Arbeitsmodus nutzen, Arbeitsgänge erfassen | ✔ | ✔ | ✔ |
| Arbeit für eine Kolonne (andere Personen) erfassen | ✔ | ✔ | mit Befugnis „Darf Kolonne führen“ |
| Eigene Arbeitsgänge sehen | ✔ | ✔ | ✔ |
| Arbeitsgänge aller Personen sehen | ✔ | ✔ | – |
| Pflanzenschutz-Anwendung erfassen | ✔ | ✔ | – |
| Mittel in Aufgaben festlegen, Lager buchen | ✔ | – | – |
| Ernte erfassen und ansehen (ADR-131) | ✔ | ✔ | – |
| Meldungen (Alerts) erfassen | ✔ | ✔ | ✔ |
| Auswertungen und Kosten | ✔ | – | – |
| GPS-Rohspuren einsehen | ✔ | – | – |

Saisonkräfte erhalten beim Sync nur die Daten, die sie zum Arbeiten brauchen: Schläge (Geometrie, Name), Arbeitsarten, Maschinen, eigene Aufgaben und eigene Arbeitsgänge. Wer eine Kolonne führen darf, bekommt zusätzlich die Namen aller Personen und die Arbeitsgänge der selbst erfassten Einträge (ADR-031). Keine Kosten, keine Lagerbestände, keine Daten anderer Personen.

## 3. Phasen und Abnahmekriterien

### Phase 0 – Gerüst

Umfang: Repository, Docker Compose, Backend-Grundgerüst, Flutter-App mit Lokalisierung, Authentifizierung (QR-Enrollment und Admin-Login), Sync-Mechanismus mit einer Testtabelle, CI (Lint und Tests).

Abnahme:
- Ein iPhone und ein Android-Gerät lassen sich per QR-Code anmelden.
- Ein offline angelegter Testdatensatz wird nach Wiederverbindung synchronisiert, ein doppelter Upload erzeugt keinen Duplikatdatensatz.
- Ein gesperrtes Gerät verliert den Zugriff und löscht seine lokalen Daten.

### Phase 1 – Schlagkartei, Pflanzenschutz, Lager

Umfang:
- Schläge anlegen, bearbeiten und auf der Karte anzeigen, inkl. Flurstückszuordnung. Der Bestand wurde einmalig aus der bisherigen Weingut.db übernommen; ein Dateiimport (GeoJSON, Shapefile, KML) ist auf Wunsch der Betriebsleitung entfallen.
- Mittelstamm aus der BVL-Zulassungsdatenbank plus manuelle Mittel (Dünger, sonstige Betriebsmittel).
- Lager: Zugänge, Verbrauch, Inventurkorrektur, Bestandsanzeige.
- Aufgaben mit Mitteln und Tankrechner (früher Spritzplan, ADR-124).
- Erfassung von Pflanzenschutz-Anwendungen (mobil und Web), Verbrauch wird automatisch aus dem Lager gebucht.
- Export der Pflanzenschutz-Aufzeichnungen (CSV, JSON, PDF).

Abnahme:
- Eine komplette Spritzsaison lässt sich mit Testdaten durchspielen.
- Der Export enthält für jede Anwendung alle Pflichtfelder aus §8.
- Der Lagerbestand stimmt nach Anwendungen, Zugängen und einer Inventurkorrektur.

### Phase 2 – Arbeitsmodus, Aufgaben, Auswertungen

Umfang:
- GPS-Arbeitsmodus mit automatischer Zuordnung zu Schlägen (§7).
- Manuelle Nacherfassung und Korrektur von Arbeitsgängen, immer mit Uhrzeit von–bis, auch für eine ganze Kolonne (ADR-031). Die Arbeit kann dabei einer offenen Aufgabe zugeordnet werden (ADR-122).
- Aufgaben mit Zuweisung, Fortschritt je Schlag; Live-Erfassung mit Start/Stopp für eine Kolonne, auch ohne GPS (ADR-032).
- Auswertungen und Kostenrechnung (§9).

Abnahme:
- Kalibrierung gegen Stoppuhr-Referenzmessungen: kein proportionaler Bias in der Bland-Altman-Analyse, ICC(A,1) ≥ 0,90 für die Feldzeit je Schlag. **Zurückgestellt** (Entscheidung der Betriebsleitung, 02.11.2026): wird später zusammen mit dem GPS-Gerätetest gemacht.
- Aufgabenfortschritt ist für die Betriebsleitung in Echtzeit (bei Netz) bzw. nach Sync sichtbar.

### Phase 3 – Meldungen, Maschinen, Sprachen

Umfang:
- Alerts mit Foto, Position, Kategorie und Befallsstärke; Kartenansicht; Status (offen, gesehen, erledigt).
- Maschinen: Betriebsstunden aus Arbeitsgängen, Wartungsintervalle, Defektmeldungen.
- Weitere UI-Sprachen für Saisonkräfte: Polnisch und Rumänisch (ADR-040).

## 4. Datenmodell

Gemeinsame Felder aller Tabellen: `id` (UUIDv7), `created_at`, `server_seq` (bigint, vom Server vergeben, für Sync). Stammdaten zusätzlich `updated_at`, `version`, `active`. Bewegungsdaten zusätzlich `created_by` (User), `device_id`, `corrects_id` (optional, verweist auf den stornierten Datensatz) und `is_reversal` (bool).

### Benutzer und Geräte

| Tabelle | Wichtige Felder |
|---|---|
| `users` | `username` (nur für Web-Login), `display_name`, `role` (`admin`/`staff`/`seasonal`), `language`, `password_hash` (nur für Web-Login, argon2id) |
| `auth_events` | `ts`, `kind`, `user_id`, `device_id`, `actor_user_id`, `ip`, `detail` (Protokoll für Anmeldungen und Sperrungen) |
| `devices` | `user_id`, `name`, `platform` (`android`/`ios`/`web`), `refresh_token_hash`, `previous_refresh_token_hash`, `last_seen_at`, `revoked_at` |
| `enrollment_tokens` | `user_id`, `token_hash`, `expires_at`, `used_at`, `created_by` |

### Stammdaten

| Tabelle | Wichtige Felder |
|---|---|
| `plots` | `name`, `kind` (`vineyard`/`arable`), `geometry` (MultiPolygon, 4326), `area_m2_calc`, `area_m2_official`, `variety_id`, `rootstock`, `planting_year`, `row_spacing_m`, `vine_spacing_m`, `row_count`, `row_azimuth_deg`, `training_system`, `crop_eppo_code` (Standard `VITVI`), `status` (`active`/`cleared`), `valid_from`, `valid_to`, `predecessor_id`, `geometry_needs_review`, `notes` |
| `plot_parcels` | `plot_id`, `cadastral_parcel_id` (Flurstückskennzeichen), `district_number`, `district` (Gemarkung), `flur`, `parcel_number`, `parcel_area_m2`, `share_m2`, `site_name`/`site_number` (Lage), `owned` (Eigentum/Pacht), `cooperative_delivery` (ZGM), `geometry` (Teil des Schlags im Flurstück) |
| `plot_crops` | `plot_id`, `season` (Erntejahr), `crop_eppo_code`, `crop_name`, `purpose` (Verwendungszweck, freiwillig; leer heißt: wie der Name sagt, sonst unbekannt, ADR-113) (nur Ackerbau, ADR-021) |
| `plot_seasons` | `plot_id`, `season`, `training`, `training_canes`, `soil` (Bodenpflege bzw. Bodenbearbeitung), `catch_crop` (Zwischenfrucht vor der Kultur, „keine“ ist eine Angabe), `notes` (ADR-099, ADR-109) |
| `districts`, `cadastral_parcels` | Gemarkungen und Flurstücke aus dem Kataster, nur auf dem Server (ADR-020) |
| `varieties` | `name`, `color` |
| `plot_groups` | `name`, `color` (`#RRGGBB`), `plot_ids` (ein Schlag kann in mehreren Gruppen sein; Nachfolge-Zeiträume werden übernommen, ADR-027) |
| `work_types` | `key` (optional, fest für vom Code genutzte Arten), `name_l10n` (JSON je Sprache, Deutsch Pflicht), `category` (`manual`/`machine`/`spray`/`harvest`/`other`), `counts_area` (ADR-030) |
| `machines` | `name`, `kind` (`tractor`/`implement`/`sprayer`/`harvester`/`vehicle`/`other`, leer bis gesetzt), `hour_meter_start`, `purchase_date`, `purchase_price`, `service_life_years`, `annual_hours` (geschätzte Stunden je Jahr; Kaufdaten nur auf dem Server), `notes` (ADR-030, ADR-034) |
| `products` | `kind` (`ppp`/`fertilizer`/`other`), `name`, `registration_number`, `manufacturer`, `unit` (`l`/`kg`/`pcs`), `package_size` (übliche Gebindegröße in `unit`), `density_kg_per_l` (nur Dünger in Litern, optional, ADR-110), `source` (`bvl`/`manual`), `approval_status` (`authorized`/`expired`/`unknown`), `authorized_until`, `use_by` (Aufbrauchfrist), `active_substances` (JSON), `restrictions` (JSON, Auflagen zum Mittel), `uses` (JSON, Anwendungen für die Kulturen des Betriebs mit Aufwand, BBCH, Wartezeit, Auflagen und Verwendungszweck), `bvl_synced_at`, `notes` (ADR-024) |
| `bvl_products`, `bvl_crops`, `bvl_restrictions` | Zulassungsdaten des BVL, nur auf dem Server (ADR-024) |
| `cost_rates` | `subject_type` (`role`/`user`/`machine`), genau eins von `role`/`user_id`/`machine_id`, `rate_per_hour` (€/h), `valid_from`; nur `admin`, nie auf den Geräten (ADR-034) |
| `product_prices` | Feste Preise: `product_id`, `price` (€ je Einheit), `valid_from`; nur `admin`, nie auf den Geräten (ADR-110) |

Schläge werden nie gelöscht. Rodung, Neupflanzung oder eine tatsächlich geänderte Fläche bilden einen neuen Gültigkeitszeitraum (`valid_from`/`valid_to`, Nachfolger über `predecessor_id`), damit alte Arbeitsgänge auswertbar bleiben. Korrekturen des Umrisses oder der Flurstücksliste ändern den laufenden Zeitraum (ADR-021).

**Jahresabfrage (Modul Schlagbeschreibung, ADR-109):** Vom 1. November an zeigt die Übersicht der Betriebsleitung die Karte, bis jeder Schlag für die laufende Saison beantwortet ist. Weinberge brauchen einen Eintrag (Erziehung, Bodenpflege), Äcker Kultur und Zwischenfrucht; die Bodenbearbeitung ist freiwillig. Betriebe mit Weinbau und Ackerbau schalten in der Abfrage um. Schläge werden in der Liste oder auf der Karte gewählt, einzeln oder als Gruppe, und gemeinsam beschrieben; schon Eingetragenes wird nur nach Rückfrage ersetzt (ADR-115). Kulturen werden aus einer Liste gewählt (EPPO-Codes der BVL-Kodeliste 948), nicht als Code getippt. Eine neue Kultur ergänzt sofort die Anwendungen der Mittelliste. Düngebedarfsermittlungen aus dem Vorjahr übernehmen Kultur, Vorfrucht und Zwischenfrucht aus diesen Angaben; unklare Einheiten werden nicht übernommen, sondern genannt.

### Arbeitserfassung

| Tabelle | Wichtige Felder |
|---|---|
| `work_sessions` | `crew_user_ids` (Kolonne, ADR-031), `helpers` (Helfer ohne Namen, ADR-049), `work_type_id`, `machine_id`, `implement_id`, `task_id`, `started_at`, `ended_at`, `source` (`gps`/`live`/`manual`/`check` nur abgehakt, ADR-047/`hours` nur Stundenzahl ohne Uhrzeit, ADR-112), `note` |
| `work_records` | `session_id`, `user_id`, `plot_id`, `work_type_id`, `machine_id`, `implement_id`, `task_id`, `started_at`, `ended_at`, `field_time_s`, `transit_time_s`, `worked_area_m2`, `source`, `note` |
| `track_chunks` | `session_id`, `started_at`, `ended_at`, `points` (JSON-Liste mit `ts`, `lat`, `lon`, `accuracy_m`, `speed_mps`; bis 1000 Punkte je Paket; nur Push, nur `admin` liest; Löschfrist §12, ADR-035) |
| `live_tracks` | `task_id`, `user_id`, `machine_id`, `points` (laufende GPS-Arbeit für eine Aufgabe, nicht synchronisiert; sehen alle auf der offenen Aufgabe; gelöscht nach dem Speichern bzw. spätestens nach 7 Tagen, ADR-087) |
| `farm_settings` | `key`, `value` (JSON), z. B. die GPS-Parameter; Stammdaten von `admin` (ADR-035) |
| `tasks` | `title`, `work_type_id`, `plot_ids`, `due_date`, `priority`, `assigned_user_ids`, `notes`, `materials` (Mittel mit `product_id`, `amount_per_ha`, `use_ids`, Kopien `product_name` und `unit`), `treatment` (nur Pflanzenschutz: `treated_share_pct`, `water_l_per_ha`, `tank_volume_l`, `bbch_stage`, `plot_crops`), `released` (falsch = Entwurf, nur für `admin` sichtbar) (ADR-124), `spray_plan_id`, `needs_record` (erst mit Anwendung bzw. Düngeaufzeichnung erledigt, ADR-112) ; `created_by`, `provisional_until` (Aufgaben von `staff`), `erased_at` (ganz gelöscht) (ADR-126) (Stammdaten-Charakter, ändern nur `admin`; ADR-032) |
| `task_events` | `task_id`, `user_id`, `kind` (`started`/`plot_done`/`done`/`comment`/`cancelled`), `plot_id`, `ts`, `text` |

Der Aufgabenstatus wird aus `task_events` abgeleitet und nicht direkt gespeichert.

**Schon erledigte Aufgaben (ADR-112):** `admin` kann eine Aufgabe gleich als erledigt anlegen (nur online). Angegeben werden der Tag (höchstens heute), die Personen, auf Wunsch die Maschine und die Arbeitszeit: von–bis, eine Stundenzahl je Person oder nichts. Aufgabe, Arbeit und Aufzeichnung gehen in einer Anfrage an den Server (`POST /api/v1/admin/tasks/done`), entweder ganz oder gar nicht; dieselbe Anfrage noch einmal ändert nichts. Eine Stundenzahl bekommt keine erfundenen Uhrzeiten, ohne Angabe bleiben die Stunden unbekannt. Pflanzenschutz (auch Herbizid und Pheromon-Dispenser) und Düngung (auch Gülle/Gärrest und Kompost/Mist) verlangen bei eingeschaltetem Modul ihre Aufzeichnung; Kalken, Vogelschutznetze und eigene Arbeitsarten nicht. Eine solche Aufgabe ist nur so lange erledigt, wie eine gültige Aufzeichnung ihre Schläge abdeckt.

**Aufgaben von `staff` (ADR-126):** Feste Mitarbeiter legen in der App Aufgaben an, geplante und schon erledigte, auch offline. Entwürfe machen sie nicht, ändern und löschen können sie die Aufgaben nicht. Eine solche Aufgabe gilt sofort und für alle, steht aber 7 Tage ab Eingang am Server „unter Vorbehalt“. So lange kann `admin` sie ganz löschen (`DELETE /api/v1/admin/tasks/{id}`): Arbeit, Aufzeichnungen und Lagerbuchungen dazu werden storniert und verschwinden aus App und Web. Danach steht sie fest und lässt sich nur noch abbrechen. Die Übersicht der Betriebsleitung nennt die Aufgaben unter Vorbehalt.

**Kein Eintrag ohne Aufgabe (ADR-126):** Neue Pflanzenschutz- und Düngeaufzeichnungen entstehen aus einer Aufgabe, geplant oder schon erledigt. „Arbeit nachtragen“ mit einer Arbeitsart, zu der eine Aufzeichnung gehört, weist ohne gewählte Aufgabe auf „Erledigte Aufgabe erfassen“ hin.

**Erledigen (ADR-125):** Jede offene Aufgabe wird mit demselben Knopf „Erledigt“ abgeschlossen, auch offline. Das Blatt fragt Schläge (bis acht sind alle offenen angehakt, bei mehr werden die fertigen auf Karte oder Liste gewählt, ADR-132), Tag, Personen, auf Wunsch Maschine und Arbeitszeit (von–bis, Stundenzahl je Person oder nichts). Daraus wird ein Arbeitseintrag der Aufgabe, ohne Zeit ein abgehakter (ADR-047). Nicht angehakte Schläge bleiben offen. Zeiten je Schlag gehen über „Zeiten je Schlag eintragen“ (ADR-031). Ein einzelner Schlag lässt sich in der Aufgabe weiter antippen. Die Betriebsleitung kann eine Aufgabe mit offenen Schlägen über das Menü als erledigt markieren.

**Aufzeichnung beim Erledigen (ADR-114, ADR-125):** Gehört zur Aufgabe eine Aufzeichnung (dieselben Arbeitsarten wie bei ADR-112), führt „Erledigt“ dorthin, ausgefüllt mit allem, was aus Aufgabe, Arbeit und Blatt bekannt ist. Eine Düngung, deren Dünger in der Aufgabe stehen, wird gleich im Blatt aufgezeichnet; BBCH-Stadium und ein unbekannter Beginn werden immer abgefragt. Ohne Zeit entsteht dabei kein Arbeitseintrag. Mit dem Speichern der Aufzeichnung sind die Schläge fertig. Auch Live-Arbeit und ein Arbeitseintrag führen zur Aufzeichnung. Speichern ohne Aufzeichnung geht nach ausdrücklicher Wahl; die Aufgabe zeigt dann „Aufzeichnung fehlt“ (nur Aufgaben, die ab dem 26.12.2026 erledigt wurden, und nur für `admin` und in der App für `staff`). Saisonkräfte erledigen ohne Aufzeichnung.

**Arbeit starten (ADR-127):** Ohne bekannte Aufgabe fragt die App zuerst nach einer offenen Aufgabe oder „Ohne Aufgabe“ und geht von dort ins Startformular. In der Aufgabe ist „Arbeit starten“ der Hauptknopf, „Erledigt“ der zweite; fehlt nur noch die Aufzeichnung, ist es umgekehrt. Vom Schlag aus stehen dessen Aufgaben zur Wahl und die Arbeit beginnt dort.

**Schläge auf der Karte (ADR-127):** Umrandungen von Schlägen und Flurstücken tragen auf allen Karten einen hellen oder dunklen Gegenrand, damit sie auf Karte und Luftbild erkennbar sind.

**Eine Liste (ADR-125):** Der Bereich „Arbeit“ hat zwei Hälften. „Offen“ zeigt Aufgaben nach Dringlichkeit, Entwürfe und fehlende Aufzeichnungen. „Erledigt“ zeigt nach Tagen, was gemacht wurde: Arbeitseinträge sowie erledigte Aufgaben ohne Arbeitseintrag und abgebrochene Aufgaben. Eine Aufgabe mit Arbeit steht dort nur mit ihren Einträgen, Eintrag und Aufgabe verweisen aufeinander. Das „+“ ist in beiden Hälften gleich: Aufgabe anlegen und erledigte Aufgabe erfassen (`admin`, in der App auch `staff`), Fuhre eintragen (`admin` und `staff`, Modul Ernte), Arbeit starten (App), Arbeit nachtragen.

### Pflanzenschutz und Lager

| Tabelle | Wichtige Felder |
|---|---|
| `spray_plans` | Nur noch lesbar für ältere Apps, ersetzt durch `tasks.materials` (ADR-124). `planned_date`, `plot_ids`, `treated_share_pct` (behandelter Anteil der Schlagfläche, Standard 100), `water_l_per_ha`, `tank_volume_l`, `plot_crops` (je Ackerschlag `plot_id`, `season`, `crop_eppo_code`), `bbch_stage` (erwartet, freiwillig), `notes`, `status` (`draft`/`released`/`done`) (ADR-026, ADR-111) |
| `spray_plan_items` | Wie `spray_plans`. `plan_id`, `product_id`, `dose_per_ha`, `use_ids` (gewählte BVL-Anwendungen, höchstens eine je Kultur und Verwendungszweck, ADR-111, ADR-113), `position` |
| `spray_applications` | `plan_id` (optional), `task_id` (optional, ADR-112), `applicator_user_id`, `machine_id` (folgt in Phase 2), `started_at`, `ended_at` (optional), `bbch_stage` (zweistellig, Pflicht), `water_l_per_ha`, `target` (Schaderreger, optional), `weather_note`, `notes` (ADR-028) |
| `spray_application_plots` | `application_id`, `plot_id`, `treated_area_m2`, `crop_eppo_code`, `crop_purpose` (Kopie des Verwendungszwecks, leer wenn unbekannt, ADR-113); IDs vom Client |
| `spray_application_items` | `application_id`, `product_id`, `dose_per_ha`, `total_quantity`, `product_name` und `registration_number` (Stand bei der Aufzeichnung, vom Server); IDs vom Client |
| `stock_movements` | `product_id`, `kind` (`purchase`/`consumption`/`inventory_correction`/`return` = Rückgabe an den Händler/`disposal`), `quantity` (mit Vorzeichen, in der Einheit des Mittels), `package_count` und `package_size` (Eingabe als Gebinde × Größe), `unit_price` (€ je Einheit, optional), `counted_quantity` (bei Inventur), `ts`, `notes`, `spray_application_id` (Verbrauch einer Anwendung, ADR-028), `fertiliser_record_id` (Verbrauch einer Düngeaufzeichnung, bucht nur der Server, ADR-110) (ADR-025) |

### Ernte

| Tabelle | Wichtige Felder |
|---|---|
| `harvest_loads` | Eine Fuhre: `harvested_on`, `season` (Erntejahr), `net_kg`, `gross_kg` und `tare_kg` (voll und leer, optional), `parts` (JSON-Liste je Schlag: `plot_id`, `share` 0–1, `rows` von `rows_total`, `area_m2`, `kg`), `split` (`area` nach Fläche/`manual` selbst eingetragen), `oechsle`, `moisture_pct`, `protein_pct`, `sugar_pct`, `buyer`, `ticket_number`, `notes` (ADR-131) |
| `harvest_marks` | „Fertig abgeerntet“: `plot_id`, `season`, `finished`; es gilt der neueste Eintrag je Schlag und Erntejahr |

**Regeln (ADR-131):** Modul `harvest`, ab Werk an, für `admin` und `staff`, auch offline. Eine Fuhre kommt von einem oder mehreren Schlägen, je Schlag ganz, zu einem Anteil in % oder mit einer Zahl von Zeilen. Das Gewicht wird nach geernteter Fläche verteilt (dann gilt der Ertrag je Schlag als geschätzt) oder von Hand; die Summe der Teile ist immer genau das Gewicht der Fuhre. Mehrere Fuhren lassen sich auf einmal eintragen: Teilflächen verteilen sich dann nach Gewicht auf die Fuhren.
- Ertrag je Schlag = Σ kg ÷ geerntete Fläche (kg/ha im Weinbau, dt/ha im Ackerbau). Bis zum Vermerk „Fertig abgeerntet“ zählen die geernteten Teilflächen, höchstens der ganze Schlag, und der Wert gilt als vorläufig; danach zählt der ganze Schlag.
- Oechsle, Feuchte, Eiweiß und Zucker werden nach Menge gemittelt. Die Feuchte wird nur gespeichert, nicht umgerechnet.
- Erntejahr: Kalenderjahr des Erntetags, im Januar und Februar das Jahr davor (Eiswein, späte Rüben); änderbar.

### Meldungen und Maschinen

| Tabelle | Wichtige Felder |
|---|---|
| `alerts` | `created_by`, `ts`, `lat`/`lon` (auf der Karte getippt, ADR-038), `plot_id`, `category` (`disease`/`pest`/`damage`/`infrastructure`/`other`), `subtype_id` (Liste `alert_subtypes`) oder `subtype_text`, `severity` (0–5), `incidence_pct`, `description` |
| `alert_events` | `alert_id`, `user_id`, `kind` (`seen`/`resolved`/`comment`), `ts`, `text` |
| `alert_photos` | `alert_id`, `file_key`, `sha256`, `width`, `height` |
| `maintenance_items` | `machine_id`, `title`, `interval_hours`, `interval_days` (mindestens eins; Stammdaten, nur `admin`, ADR-039) |
| `machine_events` | `machine_id`, `kind` (`hour_meter_reading`/`maintenance_done`/`defect`/`defect_resolved`), `ts`, `hours`, `maintenance_item_id`, `defect_id` (der behobene Defekt), `text`; Zählerstand und Defekt melden alle Rollen, Wartung und Behebung nur `admin`/`staff` (ADR-039) |
| `machine_event_photos` | `machine_event_id` (nur Defekte), `sha256`, `width`, `height` (wie `alert_photos`) |

## 5. Synchronisation

Grundprinzip: Der Client hält eine vollständige lokale Datenbank für seinen Berechtigungsumfang. Schreibvorgänge landen sofort lokal und zusätzlich in einer Outbox-Tabelle.

**Push:** `POST /api/v1/sync/push` mit einem Stapel von Änderungen `{table, id, payload}` aus der Outbox. Der Server prüft Berechtigung und Pflichtfelder, legt neue Datensätze an und quittiert jede ID einzeln (`accepted`, `duplicate`, `conflict`, `rejected` mit Grund). Bestätigte Einträge werden aus der Outbox entfernt; abgelehnte werden dem Nutzer angezeigt.

**Pull:** `GET /api/v1/sync/pull?cursor=<server_seq>` liefert alle für den Nutzer sichtbaren Datensätze mit `server_seq > cursor`, seitenweise (2000 Datensätze, ADR-123). Der Client speichert den letzten Cursor.

**Konfliktregeln:**
- Bewegungsdaten sind append-only und haben clientseitig erzeugte IDs. Konflikte entstehen nur bei gleicher ID mit abweichendem Inhalt (Fehlerfall, wird protokolliert).
- Stammdaten werden ausschließlich online durch `admin` geändert; der Client übernimmt den Serverstand beim Pull.
- Korrekturen von Bewegungsdaten: Storno-Datensatz (`is_reversal = true`, `corrects_id` = Original) plus neuer Datensatz mit `corrects_id` = Original. Auswertungen ignorieren stornierte Originale.

**Fotos:** Nach erfolgreichem Push des zugehörigen Datensatzes separat als JPEG-Upload (ADR-038), mit SHA-256 zur Deduplizierung. Upload bevorzugt im WLAN (einstellbar).

**Auslöser:** App-Start, Rückkehr in den Vordergrund, Ende einer Arbeitssitzung, Netz wieder verfügbar, manueller Button, periodisch während die App aktiv ist.

## 6. Authentifizierung

**QR-Enrollment (alle Rollen auf Mobilgeräten):**

1. `admin` wählt in der App oder im Web eine Person und erzeugt einen Anmeldecode.
2. Der Server erzeugt ein zufälliges Token (32 Byte), speichert nur den Hash, gültig 10 Minuten, nur einmal verwendbar.
3. Der QR-Code enthält `schlagkartei://enroll?server=<URL>&token=<Token>`.
4. Die App sendet `POST /api/v1/auth/enroll` mit Token, Gerätename und Plattform.
5. Antwort: gerätegebundenes Refresh-Token (in `flutter_secure_storage`) und ein kurzlebiges Access-Token (JWT, 15 Minuten).

**Web-Login (admin, optional staff):** Benutzername und Passwort (argon2id), später optional Passkeys. Der Web-Client arbeitet nur online (ADR-013).

**Sperren:** `admin` setzt `revoked_at` am Gerät oder deaktiviert die Person. Beim nächsten Refresh antwortet der Server mit einem eindeutigen Sperr-Code; die App löscht daraufhin lokale Datenbank, Fotos und Tokens.

**Abmelden:** löscht ebenfalls alle lokalen Daten, sofern keine ungesendeten Einträge in der Outbox sind. Andernfalls erst synchronisieren oder ausdrücklich bestätigen.

**Mehrere Betriebe auf einem Gerät (ADR-103):** Die App für alle Betriebe kann bei mehreren Betrieben angemeldet sein, jeder mit eigenen Tokens, eigener Datenbank und eigenen Fotos. Geöffnet ist immer genau einer. Sperren und Abmelden löschen nur die Daten dieses Betriebs, die anderen bleiben angemeldet.

**Schutz:** Rate-Limiting auf allen `/auth`-Endpunkten, Protokollierung von Enrollments und Sperrungen.

## 7. GPS-Arbeitsmodus

**Ablauf:** Person startet eine Sitzung, wählt Arbeitsart und optional Maschine, Anbaugerät und Aufgabe. Die App erfasst Standortpunkte, ordnet sie Schlägen zu und erzeugt daraus `work_records`. Am Sitzungsende sieht die Person eine Zusammenfassung je Schlag und kann bestätigen oder korrigieren.

**Erfassung:**
- Android: Foreground Service mit sichtbarer Benachrichtigung.
- iOS: Standortupdates im Hintergrund für eine im Vordergrund gestartete Sitzung, möglichst mit der Berechtigung „Beim Verwenden“ und sichtbarem Hintergrund-Indikator statt „Immer“ (vor Umsetzung verifizieren).
- Intervall etwa 5 s oder 3 m Bewegung (konfigurierbar).
- Punkte mit `accuracy_m` über einem Schwellwert (Start: 15 m) werden verworfen.

**Zuordnung (Zustandsautomat je Schlag, ADR-033):**
- Schlagpolygone (mit Löchern) werden nach EPSG:25832 projiziert, um einen Puffer erweitert (Start: 3 m, deckt Vorgewende ab) und in einem Raster lokal räumlich indexiert.
- Jeder Schlag hat einen eigenen Automaten. Dadurch können mehrere Schläge gleichzeitig bearbeitet sein, etwa die Grenzzeile zwischen zwei Weinbergen.
- `OUTSIDE → INSIDE(X)`, wenn mindestens `n` aufeinanderfolgende gültige Punkte (Start: 3) über mindestens `T_enter` (Start: 15 s) in X liegen. Startzeit ist rückwirkend der erste dieser Punkte. Ein gültiger Punkt außerhalb von X setzt die Zählung zurück; eine kurze Durchfahrt zählt also nicht.
- `INSIDE(X) → OUTSIDE`, wenn länger als `T_exit` (Start: 30 s) kein Punkt mehr in X liegt, auch bei Signalverlust. Endzeit ist der letzte Punkt in X.
- Ungenaue Punkte werden ignoriert: Sie zählen weder für das Hinein- noch für das Herausfahren.
- Wird an mehreren Schlägen gleichzeitig gearbeitet, teilt sich die gemeinsame Zeit zu gleichen Teilen auf. Die Summe der Feldzeiten entspricht so der tatsächlichen Zeit.
- Zeit, in der kein Schlag aktiv ist, wird als Wegzeit (`transit_time_s`) dem folgenden Arbeitsgang zugeordnet. Beginnen mehrere Schläge gleichzeitig, wird sie geteilt. Der Weg vom Sitzungsstart zum ersten Schlag gehört zum ersten Arbeitsgang.
- Der Server nimmt bei `source = gps` sich überschneidende Arbeitsgänge an. Er prüft, dass die Feldzeit je Arbeitsgang höchstens dessen Dauer ist und Feld- plus Wegzeit je Person höchstens die Sitzungsdauer.

**Bearbeitete Fläche:** Standard ist die volle Schlagfläche. Die Person kann am Sitzungsende „teilweise“ wählen und Zeilenanzahl oder Prozent angeben. Eine automatische Zeilenabdeckung aus der Spur ist ein späterer Ausbau.

**Kalibrierung:** Alle Parameter sind serverseitig konfigurierbar und werden an die Clients synchronisiert. Validierung gegen Stoppuhr-Referenzmessungen mit Bland-Altman-Analyse und ICC(A,1) (siehe Abnahmekriterium Phase 2). Ein konstanter Bias darf über einen konfigurierbaren Offset korrigiert werden; ein proportionaler Bias muss über die Erkennungslogik behoben werden.

**Umsetzung (ADR-035):** GPS ist eine Option des Live-Modus mit dem freien Paket `geolocator`. Am Ende prüft die Person die erkannten Schläge und speichert. Die Rohpunkte gehen in Paketen an den Server und werden nach 90 Tagen gelöscht. Die Parameter stellt `admin` unter Einstellungen → Erweitert → GPS-Einstellungen ein. Die Vorgaben passen für die meisten Betriebe; sie lassen sich dort wieder eintragen und gelten nach dem Speichern (ADR-116).

**Studienaufzeichnung (ADR-108):** Schaltet `admin` sie in den GPS-Einstellungen ein, nimmt das Handy während GPS-Arbeit jede Sekunde einen Punkt auf, dazu Fahrtrichtung, Drehrate um die senkrechte Achse (Kreiselsensor) und Vibration (Beschleunigungssensor). Diese Punkte sind von der 90-Tage-Löschung ausgenommen und lassen sich als CSV exportieren, bis `admin` sie freigibt. Sie dienen dazu, eine Einteilung in Feld-, Wende- und Wegzeit zu trainieren.

**Offen:** Test auf den Geräten (Energiesparmodi), Kalibrierung gegen Stoppuhr, Anzeige der Spur auf der Karte.

## 8. Pflanzenschutz-Dokumentation

Rechtsgrundlage: § 11 PflSchG, Art. 67 VO (EG) Nr. 1107/2009, Durchführungsverordnung (EU) 2023/564 in der Fassung der DVO (EU) 2025/2203.

**Pflichtangaben je Anwendung** (nach Unterlagen der Pflanzenschutzdienste; vor der Umsetzung gegen den Anhang der DVO und das Infoblatt auf ISIP abgleichen):

| Angabe | Umsetzung |
|---|---|
| Name des Anwenders | `applicator_user_id` → `display_name` |
| Verantwortliche/r | immer die Betriebsleitung aus der Einstellung „Betrieb“ (ADR-076) |
| Pflanzenschutzmittel: voller Name und Zulassungsnummer | `products.name`, `products.registration_number` |
| Anwendungszeitpunkt (Datum, bei Bedarf Uhrzeit) | `started_at`, `ended_at` |
| Aufwandmenge (l/ha bzw. kg/ha) | `spray_application_items.dose_per_ha` |
| Anwendungsfläche | `spray_application_plots` mit Schlagname, Flurstücken und behandelter Fläche |
| Kulturpflanze mit EPPO-Code, BBCH-Stadium | `crop_eppo_code` (auf Äckern die Kultur der Saison, ab November die neue; davor bei zwei möglichen Kulturen wählbar, ADR-109), `bbch_stage` (im Betrieb immer Pflicht) |
| Pflanzenhöhe in cm (freiwillig, wie in PSM-DOK) | `plant_height_cm` (ADR-076) |
| Maschine und Anbaugerät (freiwillig, nicht im Export) | `machine_id`, `implement_id` (ADR-120) |
| Lage des Einsatzorts | ein Punkt im Schlag (WGS 84, Breite/Länge), aus der Schlagform berechnet (ADR-076) |
| Zusatzstoffe mit Zulassungsnummer und Genehmigungsende | Mittel, deren Zulassungsnummer in der BVL-Liste der Zusatzstoffe steht (ADR-076) |
| Menge je Schlag | Anteil der Gesamtmenge nach behandelter Fläche (ADR-041) |
| Wirkstoffe, Bienengefährdung (B1–B4) | aus den BVL-Daten des Mittels (ADR-041) |
| Anwendungsbereich | immer „Freiland“ |
| Betrieb: Name, Anschrift (ohne Betriebsnummer, ADR-070) | Einstellung „Betrieb“ der Betriebsleitung (ADR-041) |

**Fristen und Pflichten:**
- Aufzeichnung unverzüglich, in der Regel innerhalb von 14 Tagen nach der Anwendung.
- Ab 01.01.2027 elektronisch in einem maschinenlesbaren Format.
- Die Betriebsleitung führt die Aufzeichnungen aller Anwender zusammen; Dienstleister müssen ihre Angaben bereitstellen (Import von Fremdanwendungen vorsehen).
- Aufbewahrung mindestens drei Jahre (Frist im PflSchG prüfen). Pflanzenschutzdaten sind von automatischen Löschfristen ausgenommen.

**Aufgabe schon erledigt (ADR-112):** Wird eine Pflanzenschutzaufgabe nachträglich als erledigt angelegt, füllt man dasselbe Formular mit allen Pflichtangaben aus. Leer bleiben darf nur die Arbeitszeit. Der Beginn wird nie vorgegeben, wenn er nicht bekannt ist, sondern muss eingetragen werden.

**Export (ADR-029):** Zeitraum und Schläge wählbar, innerhalb des Zeitraums auch einzelne Anwendungen (z. B. die, nach denen eine Kontrolle fragt). CSV (für deutsches Excel) und JSON (maschinenlesbar, UTC), eine Zeile je Anwendung, Schlag und Mittel, sowie PDF für Kontrollen, wahlweise nach Datum oder nach Schlag. Stornierte Anwendungen sind nicht enthalten. Die Wassermenge steht nicht im Export (ADR-041). Das JSON ist je Anwendung gegliedert und an den Dateien von PSM-DOK (DLR Rheinland-Pfalz) orientiert, ohne sie genau nachzubauen (ADR-076).

**Tankrechner:**
- Behandelte Fläche je Schlag = amtliche Fläche (Flurstücksanteile), ersatzweise die gezeichnete, × `treated_share_pct`.
- Gesamtfläche = Summe der behandelten Flächen in ha.
- Mittelmenge gesamt = `dose_per_ha` × Fläche.
- Wassermenge gesamt = `water_l_per_ha` × Fläche.
- Tankfüllungen = aufrunden(Wassermenge / `tank_volume_l`); Mittelmengen je Füllung anteilig, letzte Füllung als Restfüllung ausweisen (unter 0,5 l entfällt sie).

**Plausibilitätsprüfungen (Warnungen, keine Sperren):**
- Mittel nicht zugelassen oder Zulassung abgelaufen (`authorized_until`).
- Aufwandmenge über der zugelassenen Höchstmenge, sofern aus den BVL-Daten verfügbar.
- Lagerbestand würde negativ (nur beim Erfassen einer Anwendung; bei Plänen steht stattdessen die Tabelle „Materialbedarf“).
- Wartezeit bis zum geplanten Lesetermin unterschritten (ab Phase 2, wenn Lesetermine erfasst sind).

**Aufbau des Formulars (ADR-119):** Mittel mit Menge, Schläge, wann und wer, Stadium und Wetter. Hinweise stehen direkt unter der Menge des Mittels und lassen sich nicht einklappen. Nur freiwillige Angaben (Schaderreger, Pflanzenhöhe, Notiz) liegen eingeklappt unter „Weitere Angaben“. Beim Speichern werden alle Pflichtfelder geprüft, auch die gerade nicht sichtbaren.

**Auswahl nach Kultur (ADR-111):** Die Anwendung fragt zuerst nach Weinbau oder Ackerbau, im Ackerbau nach Erntejahr und Kulturen oder Kulturgruppe; in der Aufgabe ergibt sich die Kultur aus den Schlägen. Schlag- und Mittelauswahl richten sich danach. Eingetragenes verschwindet nie von selbst. Die Aufgabe speichert die Kultur je Ackerschlag; die Anwendung nimmt dieselbe.

**Verwendungszweck (ADR-113):** Eine Ackerkultur kann einen Verwendungszweck haben, etwa Körner- oder Silomais, Speise- oder Pflanzkartoffel, die Qualität von Weizen oder Saatguterzeugung. Angeboten wird er nur, wo Zulassung oder Düngebedarf davon abhängen, in der Jahresabfrage und am Schlag. Was der Name schon sagt (Körnermais, Silomais), gilt ohne weitere Eingabe. Aufgabe und Anwendung prüfen nur Anwendungen, deren Zweck passt; „ausgenommen …“ ist ein Ausschluss. Ist der Zweck nicht bekannt oder die Angabe des BVL nicht eindeutig, steht „Nicht geprüft“ da. Weinberge gelten als Keltertrauben. Die Aufzeichnung behält den Zweck.

**BBCH-Stadium (ADR-111):** Auswahl mit Beschreibung nach Kultur (Rebe, Getreide, Mais, Rübe, Raps, Kartoffel, sonst allgemein). Jeder zweistellige Code bleibt eingebbar.

**Bestimmungen der Zulassung (ADR-111):** Aufgabe und Anwendung zeigen je Mittel und Kultur Stadium, Aufwand, Höchstzahl, Abstand, Wartezeit und Anwendungsbestimmungen, getrennt von den übrigen Auflagen, je Schaderreger wählbar. Geprüft werden Aufwand, Stadium, Zahl und Abstand der erfassten Anwendungen und die festen Sperrzeiten. Das sind Hinweise, keine Sperren. Was sich nicht prüfen lässt, steht als „Nicht geprüft“ da; maßgeblich ist die Gebrauchsanleitung.

**Materialbedarf (ADR-110):** Aufgaben mit Mitteln zeigen je Mittel: gebraucht (nur Schläge ohne Anwendung bzw. Aufzeichnung), im Lager, für andere offene Aufgaben, noch zu kaufen, mit Gebindegröße auch in ganzen Gebinden. Bestandszahlen erscheinen nur mit Lager-Modul und nur für `admin` und `staff`, im Browser nur für `admin`; Saisonkräfte sehen die Tabelle nicht. Fehlt beim Planen oder Erfassen ein Mittel, legt `admin` es über „Neu hinzufügen“ an, ohne das Formular zu verlassen (nur online).

**Düngeaufzeichnungen und Lager (ADR-110):** Der Server bucht mit jeder Düngeaufzeichnung den Verbrauch ab und mit ihrem Storno zurück. Dünger in Litern braucht dafür die Dichte; ohne sie und bei Stück wird nichts gebucht und darauf hingewiesen. Aufzeichnungen von vor dieser Änderung buchen nichts, auch nicht bei Korrektur oder Löschung.

## 9. Auswertungen und Kosten

Nur `admin`, online (Web und App, Menü „Auswertungen“). Die Zahlen werden bei jedem Aufruf aus den Bewegungsdaten berechnet, nichts davon wird gespeichert. Stornierte Einträge und ihre Stornos fallen weg (ADR-034).

**Zeitraum:** Standard ist die Saison vom 1. November bis 31. Oktober. Sie heißt nach dem Jahrgang: „Saison 2026“ = 1.11.2025–31.10.2026. Zusätzlich ist ein freier Zeitraum von–bis wählbar (Tage in Europe/Berlin). Ein Arbeitsgang zählt zu dem Tag, an dem er beginnt.

**Ansichten** (jeweils Tabelle, Balkendiagramm der größten Werte, CSV-Export mit Semikolon und Dezimalkomma):
- **Schläge** und **Sorten:** Fläche, Arbeitsstunden, AKh/ha, Arbeits-, Maschinen- und Mittelkosten, Kosten gesamt und je ha. „Je ha“ bezieht sich auf die Schlagfläche (amtlich, sonst gezeichnet), also auf den Hektar im Zeitraum.
- **Arbeitsarten:** Arbeitsstunden, Wegzeit, Wegzeitanteil, bearbeitete Fläche, AKh/ha je bearbeitetem Hektar (also je Durchgang), Arbeits- und Maschinenkosten. Arbeiten ohne Schlag (z. B. Werkstatt) erscheinen nur hier und bei den Maschinen.
- **Maschinen:** Maschinenstunden und -kosten je Maschine und Arbeitsart. Schlepper und Anbaugerät zählen jeweils für sich. Nachgetragene Stunden stehen je Maschine in einer eigenen Zeile. Darunter die **Auslastung** je Maschine: geplante, erfasste und nachgetragene Stunden, Stand des Betriebsstundenzählers im Zeitraum, verrechneter und tatsächlicher Satz, Über- bzw. Unterdeckung (ADR-077).
- **Mittel:** Verbrauch und Kosten je Mittel. Je Schlag stecken die Mittelkosten in der Schlag-Ansicht.

Es gibt keine Auswertung je Person (§12).

**Kennzahlen:**
- Arbeitsstunden (AKh) = Σ `field_time_s` aller Personen. Bei einer Kolonne zählt jede Person, die bearbeitete Fläche aber nur einmal je Eintrag. Bei GPS-Einträgen, die sich überschneiden, wird die geteilte Feldzeit summiert, nicht Ende − Beginn (ADR-033).
- Wegzeitanteil = Wegzeit / (Feldzeit + Wegzeit).
- Maschinenstunden = Feldzeit (und je nach Schalter Wegzeit) eines Eintrags, einmal je Eintrag, nicht je Person.
- Mittelverbrauch je Schlag = Gesamtmenge der Anwendung, aufgeteilt nach behandelter Fläche, dazu die Menge der Düngeaufzeichnungen des Schlags (ADR-110).

**Kosten:**
- Arbeitskosten = Σ Zeit × Stundensatz. Der Satz der Person geht dem Satz ihrer Rolle vor; es gilt der Satz, der am Tag der Arbeit gültig ist. Die Rolle ist die heutige Rolle der Person.
- Maschinenkosten = Σ Einsatzzeit × Maschinensatz. Gilt ein eingetragener Satz (z. B. aus KTBL), wird er verwendet, sonst der berechnete Maschinensatz (ADR-077):
  - feste Kosten je Jahr = Abschreibung (Kaufpreis − Restwert) ÷ Nutzungsdauer + Zinsansatz (Kaufpreis + Restwert) ÷ 2 × Zinssatz + Unterbringung + Versicherung (je % vom Kaufpreis oder fester Betrag je Jahr)
  - variable Kosten je Stunde = Reparatur + Diesel l/h × Dieselpreis + Diesel l/h × Ölanteil × Ölpreis
  - Satz = feste Kosten ÷ geplante Stunden pro Jahr + variable Kosten je Stunde
  - Leere Felder der Maschine kommen aus den **Standardwerten** des Betriebs (gültig ab einem Datum; Start: Diesel 1,80 €/l, Öl 1 % zu 3 €/l, Zins 5 %, Unterbringung 1 %, Versicherung 0,5 %, Schlepper 6 l/h und 4 €/h Reparatur). Verbrauch und Reparatur haben nur für Schlepper einen Standardwert. Ohne Kaufpreis, Nutzungsdauer und Stunden pro Jahr gibt es keinen berechneten Satz.
- **Stunden nachtragen:** `admin` kann je Maschine Stunden mit Tag und Bemerkung nachtragen, z. B. wenn der Zähler am Jahresende mehr zeigt als erfasst. Sie zählen zu Maschinenstunden und -kosten (Satz am Tag des Eintrags), aber zu keinem Schlag und keiner Arbeitsart. Entfernen statt Ändern.
- **Auslastung:** Feste Kosten im Zeitraum = feste Kosten je Jahr × Anteil des Jahres; tatsächliche Kosten = feste Kosten im Zeitraum + variable Kosten × (erfasste + nachgetragene Stunden). Verrechnet minus tatsächlich ergibt die Über- bzw. Unterdeckung. Bei eingetragenem Satz werden nur die Stunden verglichen.
- Ein Schalter „Wegzeit in Kosten“ (Standard: an) gilt für Arbeits- und Maschinenkosten.
- Materialkosten = Σ Verbrauch × gleitender Durchschnittspreis der Einkäufe zum Zeitpunkt der Anwendung. Ein negativer Bestand zählt beim Mitteln als 0, stornierte Einkäufe zählen nicht, und Bestand ohne bekannten Preis übernimmt den Preis des ersten Einkaufs mit Preis (ADR-110). Gibt es bis dahin keinen Einkauf mit Preis, gilt der feste Preis, der an dem Tag gültig ist, sonst der erste spätere Einkaufspreis (ADR-110).
- Stunden ohne Satz, Mittel ohne Preis und Dünger ohne Dichte werden als Hinweis angezeigt, damit unvollständige Kosten auffallen. Der Hinweis führt direkt zu den Stundensätzen bzw. zum Mittel; auch Mittelliste und Mittelseite zeigen `admin`, wo Preis oder Dichte fehlt (ADR-119).

**Offen:** Arbeitszeit und Maschine einer PSM-Anwendung fließen nur ein, wenn dafür auch ein Arbeitseintrag erfasst ist. Bei einer schon erledigt angelegten Aufgabe entsteht er mit, sobald eine Arbeitszeit angegeben ist (ADR-112). Anwendung und Düngeaufzeichnung liefern nur Mittel, die Arbeit nur Stunden, Maschine und Fläche; nichts zählt doppelt.

**Übersicht** (Startseite, ADR-067, ADR-117), von oben nach unten:

1. **Schnellzugriffe:** Arbeit starten (nur in der App; läuft schon Arbeit, steht sie hier), Arbeit nachtragen, erledigte Aufgabe erfassen und Aufgabe anlegen (`admin`, in der App auch `staff`), Hinweis melden. Was Rolle, Module oder Gerät nicht erlauben, fehlt.
2. **Das steht an**, das Dringendste zuerst, je Zeile mit dem Grund in Worten: überfällige Aufgaben, gescheiterte Sicherung (`admin`, Web), Hinweise ab Stufe 4, heute fällige Aufgaben, übrige offene Hinweise, fehlende Aufzeichnungen, Mängel und fällige Wartungen, zu wenig im Lager (Bedarf aller offenen Aufgaben mit Mitteln), Aufgaben der nächsten sechs Tage, bald fällige Wartungen, gesehene Hinweise. Ist nichts fällig, steht das da, mit dem, was geprüft wurde. Was noch lädt, nicht geladen werden konnte oder auf dem Gerät noch nie ankam, gilt nie als erledigt.
3. **Jahresabfrage** (`admin`), bis sie vollständig ist, und **Einrichtung** (`admin`, Web) mit Fortschritt und nächstem Schritt.
4. **Ernte** des laufenden Erntejahres nach Sorte und Kultur (`admin` und `staff`), sobald es eine Fuhre gibt (ADR-131).
5. **Weitere Aufgaben** ohne oder mit späterem Datum und für `admin` die Kennzahlen der laufenden Saison bis heute (Arbeitsstunden, Fläche, Wegzeitanteil, mit dem Modul Kosten auch Kosten gesamt und je ha).

Lager und Maschinen sehen `admin` und in der App `staff`; Saisonkräfte sehen ihre Aufgaben und die Hinweise. Ab 900 Punkten Seitenbreite neben der Seitenleiste zweispaltig. Alles außer den Kennzahlen funktioniert offline.

**Formulare und Listen (ADR-118):** Formulare fragen in der Reihenfolge was, wo, wann, wer, womit. Pflichtangaben stehen zuerst, Seltenes unter „Weitere Angaben“, das bei einem Eintrag oder Fehler von selbst aufgeht. Speichern zeigt, was fehlt, und springt zum ersten Fehler. Eine Aufgabe braucht nur Arbeitsart und Schläge. Die Aufgabenliste ist nach Fälligkeit gruppiert und nennt den Stand in Worten, zugewiesene Personen nur für `admin`. Schläge mit beendetem Zeitraum behalten in Aufgaben und Buchungen Namen und Fläche. Arbeitsgänge stehen nach Tagen.

**Auswahlfelder (ADR-121):** Jede Auswahl öffnet ein Blatt mit „Abbrechen“, der geltenden Wahl mit Haken und ab 12 Einträgen einer Suche. Jedes Blatt und jede Seite lässt sich über einen sichtbaren Knopf verlassen, ohne etwas zu ändern.

## 10. Karten und Stammdatenquellen

- **Hintergrundkarte:** basemap.de mit Schummerung (BKG, CC BY 4.0), umschaltbar auf die Digitalen Orthophotos DOP20 Rheinland-Pfalz (dl-de/by-2.0) mit Ortsnamen aus GN250 (ADR-023).
- **Offline-Karten:** Geladene Kacheln werden auf dem Gerät zwischengespeichert. Unter „Einstellungen → Karten offline speichern“ lädt die App Luftbild und Karte rund um alle Schläge (50 m Rand) in allen Zoomstufen vorab (ADR-068). Beide Lizenzen erlauben das mit Quellenangabe.
- **Flurstücke:** INSPIRE-Flurstücke des LVermGeo RLP (dl-de/by-2.0) für die Kreise des Betriebs, auf dem Server importiert (ADR-020, `tools/flurstuecke_extrahieren.py`).
- **Schlaggeometrien:** aus den Flurstücken abgeleitet oder im Umriss-Editor gezeichnet; Flächenberechnung in EPSG:25832. Kein Dateiimport (entfallen am 29.10.2026).
- **Pflanzenschutzmittel:** BVL-Zulassungsdaten über die PSM-API des BVL (`psm-api.bvl.bund.de`, dieselben Daten wie der monatliche Datenbank-Export). Der Server prüft nachts den Datenstand und lädt nur bei neuem Stand neu (ADR-024).

## 11. Infrastruktur und Betrieb

- Docker Compose mit den Diensten `db` (PostGIS), `api` (FastAPI/Uvicorn), `tunnel` (cloudflared, ADR-015), `backup`.
- Von außen erreichbar sind nur API und Web-Oberfläche über HTTPS. Keine Portfreigaben für Datenbank oder andere Heimnetzdienste.
- Backups: nächtlich `pg_dump` und Fotoverzeichnis, verschlüsselt mit restic an einen externen Speicherort. Wiederherstellung mindestens einmal pro Quartal testen.
- Monitoring: Healthcheck-Endpunkt, externer Uptime-Ping, Log-Rotation.
- Updates: automatische Sicherheitsupdates auf dem Host, Container mit festen Versionen, Updates bewusst einspielen.
- Umzug: dieselbe Compose-Konfiguration auf einem Server in Deutschland starten, Datenbank und Fotos zurückspielen, DNS umstellen. Die App kennt nur die Server-URL; Geräte müssen nicht neu angemeldet werden, solange die URL gleich bleibt.

## 12. Datenschutz

Hinweis: Dies ist ein technisches Konzept und keine Rechtsberatung. Vor dem Echtbetrieb mit Beschäftigten fachlich prüfen lassen.

- **Zweck:** Dokumentation von Arbeiten und Pflanzenschutzanwendungen, betriebliche Kostenrechnung. Keine Leistungs- oder Verhaltenskontrolle außerhalb dieses Zwecks.
- **Standortdaten:** nur während einer aktiv gestarteten Arbeitssitzung, mit sichtbarer Anzeige auf dem Gerät. Keine Erfassung von Pausen oder Fahrten außerhalb einer Sitzung. GPS-Arbeit für eine Aufgabe wird währenddessen an den Server gesendet (ADR-087).
- **Information:** Ein eigenes Merkblatt in der App entfällt (Entscheidung der Betriebsleitung, 02.11.2026); die Betriebsleitung informiert die Personen selbst.
- **Löschfristen (Vorschlag):** GPS-Rohpunkte 90 Tage, danach nur noch die aggregierten Arbeitsgänge. Ausnahme: Punkte der Studienaufzeichnung bleiben, bis `admin` sie freigibt (ADR-108). Konten von Saisonkräften nach Saisonende deaktivieren. Pflanzenschutz-Aufzeichnungen gemäß gesetzlicher Aufbewahrungsfrist.
- **Zugriff:** Rohspuren nur für `admin`. Ausnahme (ADR-087): Solange eine Aufgabe offen ist, sehen alle, die daran arbeiten dürfen, auf ihrer Arbeitskarte die Fahrlinien der Aufgabe und den aktuellen Standort der anderen (Maschinensymbol und Vorname).
- **Private Geräte:** keine Geräteverwaltung; beim Abmelden oder Sperren werden alle lokalen Daten gelöscht.

## 13. Offene Punkte

- Hintergrund-Standortpaket für Flutter festlegen (vor Phase 2).
- Pflichtfeldliste gegen den Verordnungstext abgleichen; Kompatibilität mit PSM-DOK prüfen.
- Ablauf für die nicht gelistete Verteilung im App Store prüfen und beantragen.
