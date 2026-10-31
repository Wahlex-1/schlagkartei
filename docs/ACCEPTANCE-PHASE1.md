# Abnahme Phase 1 – Checkliste und Testprotokoll

Abnahmekriterien: `docs/SPEC.md` §3, Phase 1:

1. Eine komplette Spritzsaison lässt sich mit Testdaten durchspielen.
2. Der Export enthält für jede Anwendung alle Pflichtfelder aus §8.
3. Der Lagerbestand stimmt nach Anwendungen, Zugängen und einer Inventurkorrektur.

Zeiten in `Europe/Berlin`. In der Spalte „Ergebnis“ eintragen: bestanden / nicht bestanden + Datum, bei Abweichung kurz notieren, was passiert ist.

## Vorbereitung

| | |
|---|---|
| Web-Verwaltung | Safari, `https://schlagkartei.example.de`, als Admin angemeldet. Vorher Websitedaten löschen oder Cache-TTL in Cloudflare umstellen, damit der neue Stand geladen wird. |
| Mobilgerät | Tablet P25L oder iPhone mit **neuem App-Build** (Stand ab Commit `db309ee`), angemeldet als Testperson `staff`. Ohne neuen Build Abschnitt F überspringen und nachholen. |
| Testmittel | Zwei Mittel in der Betriebsliste, z. B. ein Fungizid aus der BVL-Suche und Netzschwefel. Bei beiden die Gebindegröße eintragen. |
| Testschläge | Drei Weinberge, am besten als Gruppe „Abnahme“ angelegt. Ein Ackerschlag ohne Kultur für Schritt D5. |

**Wichtig:** Anwendungen und Lagerbuchungen sind Bewegungsdaten und lassen sich nicht löschen, nur stornieren (Regel 2). Am Ende werden deshalb alle Testbuchungen storniert (Abschnitt M). Vor dem Echtbetrieb werden die Testdaten ohnehin entfernt.

Hilfstabelle zum Mitrechnen (Mittel 1):

| Schritt | Buchung | Menge | Erwarteter Bestand | Angezeigter Bestand |
|---|---|---|---|---|
| Start | – | – | | |
| B1 | Zugang | | | |
| E3 | Verbrauch Anwendung 1 | | | |
| F3 | Verbrauch Anwendung 2 | | | |
| G1 | Verbrauch Anwendung 3 (Menge geändert) | | | |
| G3 | Storno Anwendung 3 | | | |
| I1 | Inventurkorrektur | | | |

## A · Stammdaten

| Nr. | Schritt | Erwartung | Ergebnis |
|---|---|---|---|
| A1 | Schläge-Ansicht öffnen, nach Gruppe „Abnahme“ filtern | Nur die drei Testschläge in Liste und Karte | |
| A2 | Testschlag öffnen | Flurstücke mit Gemarkung, Flur, Nummer und Anteil sichtbar | |
| A3 | Mittel 1 öffnen | Zulassungsnummer, Zulassungsende und Anwendungen für Weinrebe sichtbar | |

## B · Lager: Zugang

| Nr. | Schritt | Erwartung | Ergebnis |
|---|---|---|---|
| B1 | Mittel 1 → „Zugang“: 4 Gebinde × Gebindegröße, Preis eintragen | Bestand steigt um 4 × Gebindegröße | |
| B2 | Mittel 2 → Zugang buchen | Bestand von Mittel 2 steigt entsprechend | |

## C · Spritzplan und Tankrechner

| Nr. | Schritt | Erwartung | Ergebnis |
|---|---|---|---|
| C1 | „Spritzpläne“ → neuer Plan: Datum heute, Gruppe „Abnahme“ als Auswahl, Anteil 100 %, Wasser 400 l/ha, Tank 1000 l, beide Mittel mit zugelassener Aufwandmenge (Vorschlag antippen) | Plan wird gespeichert, Status „Entwurf“ | |
| C2 | Tankrechner prüfen: Gesamtfläche notieren | Mittelmenge = Aufwand × Fläche (ha), Wasser = 400 × Fläche, Füllungen = Wasser / 1000 aufgerundet, letzte als Restfüllung | |
| C3 | Aufwand von Mittel 1 über die zugelassene Höchstmenge setzen (nicht speichern) | Warnung „Aufwandmenge über …“ | |
| C4 | Plan freigeben | Status „Freigegeben“, Anzeige „0 von 3 Schlägen erfasst“ mit Knopf „Anwendung erfassen“ | |

## D · Anwendung erfassen: Pflichtfelder (Web, Admin)

| Nr. | Schritt | Erwartung | Ergebnis |
|---|---|---|---|
| D1 | Im Plan „Anwendung erfassen“ | Maske aus dem Plan vorbelegt: Schläge angehakt, Fläche, Mittel, Aufwand, Gesamtmenge berechnet | |
| D2 | Ohne BBCH speichern | Fehler „Bitte ein zweistelliges BBCH-Stadium eingeben“, nichts gespeichert | |
| D3 | Ende vor den Beginn legen | Hinweis „Das Ende liegt vor dem Beginn“, Speichern nicht möglich | |
| D4 | Anwender-Auswahl öffnen | Admin und feste Mitarbeiter wählbar, keine Saisonkräfte | |
| D5 | Ackerschlag ohne Kultur dazunehmen | Roter Hinweis „keine Kultur eingetragen“, Speichern gesperrt; Schlag wieder abwählen | |

## E · Anwendung 1 (Web, Admin)

| Nr. | Schritt | Erwartung | Ergebnis |
|---|---|---|---|
| E1 | Nur Schlag 1 angehakt lassen, BBCH 61, Schaderreger „Peronospora“, Wetter eintragen, speichern | Ansicht der Anwendung mit allen Angaben, Gesamtmenge = Aufwand × Fläche Schlag 1 | |
| E2 | Zurück zum Plan | „1 von 3 Schlägen erfasst“, Status weiter „Freigegeben“ | |
| E3 | Mittel 1 öffnen → Lager | Verbrauchsbuchung mit Menge der Anwendung, Bestand entsprechend gesunken | |

## F · Anwendung 2 offline (Mobilgerät, `staff`)

| Nr. | Schritt | Erwartung | Ergebnis |
|---|---|---|---|
| F1 | App öffnen, synchronisieren, dann Flugmodus an | Plan und Mittel sind auf dem Gerät vorhanden | |
| F2 | Bereich „Anwendungen“ bzw. Plan → „Anwendung erfassen“ | Schlag 1 als „bereits erfasst“ markiert und nicht angehakt; Anwender fest die angemeldete Person | |
| F3 | Schläge 2 und 3, BBCH 61, speichern | Anwendung sofort in der Liste mit Wolken-Symbol („noch nicht übertragen“) | |
| F4 | App beenden und neu öffnen | Anwendung noch da | |
| F5 | Flugmodus aus, synchronisieren | Wolken-Symbol weg; im Web erscheint die Anwendung genau einmal | |
| F6 | Plan im Web öffnen | „3 von 3“, Status automatisch „Erledigt“ | |

## G · Menge geändert und Storno

| Nr. | Schritt | Erwartung | Ergebnis |
|---|---|---|---|
| G1 | Neue Anwendung ohne Plan (Web): Schlag 1, Mittel 1, Gesamtmenge von Hand auf einen anderen Wert setzen | Hinweis „berechnet“ verschwindet, Rechner-Knopf erscheint; nach Speichern bucht das Lager genau den eingegebenen Wert | |
| G2 | Rechner-Knopf antippen (vor dem Speichern, in einer neuen Maske testen) | Menge springt auf den berechneten Wert zurück | |
| G3 | Anwendung aus G1 öffnen → „Stornieren“ | Anwendung „storniert“ durchgestrichen, Storno-Eintrag in der Liste, Lager: Gegenbuchung, Bestand wie vor G1 | |
| G4 | Anwendung 1 (E1) stornieren | Plan im Web wieder „Freigegeben“, „2 von 3“; danach Anwendung für Schlag 1 neu erfassen → wieder „Erledigt“ | |
| G5 | Auf dem Mobilgerät eine Anwendung einer anderen Person öffnen | Kein Storno-Knopf | |

## H · Warnungen später in der Saison

| Nr. | Schritt | Erwartung | Ergebnis |
|---|---|---|---|
| H1 | Neue Anwendung mit Mittel 1, BBCH außerhalb des zugelassenen Bereichs (z. B. 89) | Warnung „BBCH … liegt außerhalb des zugelassenen Bereichs“, Speichern trotzdem möglich (danach stornieren) | |
| H2 | Gesamtmenge über den Lagerbestand setzen | Warnung „Lagerbestand reicht nicht“ | |

## I · Inventur und Bestand

| Nr. | Schritt | Erwartung | Ergebnis |
|---|---|---|---|
| I1 | Mittel 1 → „Inventur“: einen gezählten Bestand eingeben, der vom angezeigten abweicht | Korrekturbuchung = gezählt − bisheriger Bestand; Bestand danach = gezählt | |
| I2 | Hilfstabelle oben nachrechnen: Start + Zugang − Verbräuche + Storno ± Korrektur | Ergebnis = angezeigter Bestand (**Kriterium 3**) | |
| I3 | Mobilgerät synchronisieren, Mittel 1 öffnen | Gleicher Bestand wie im Web | |

## K · Export

Zeitraum: heute, Schläge: Gruppe „Abnahme“.

| Nr. | Schritt | Erwartung | Ergebnis |
|---|---|---|---|
| K1 | „Anwendungen“ → Download-Symbol → PDF, nach Datum | PDF lädt herunter, Querformat, „Musterbetrieb GbR“, Zeitraum, Seitenzahl | |
| K2 | Im PDF jede Zeile prüfen: Anwender, Beginn/Ende, Schlag mit Flurstücken, Fläche, Kultur mit EPPO-Code und BBCH, Mittel mit Zulassungsnummer, Aufwand je ha, Menge | Alle Pflichtfelder aus §8 in jeder Zeile (**Kriterium 2**) | |
| K3 | Stornierte Anwendungen (G3, E1, H1) suchen | Nicht im Export, die Neuerfassung aus G4 schon | |
| K4 | PDF nach Schlag | Je Schlag ein Abschnitt mit Flurstücken als Überschrift | |
| K5 | CSV in Excel öffnen | Spalten richtig getrennt, Umlaute korrekt, Zahlen mit Komma, Zeiten in deutscher Zeit | |
| K6 | JSON herunterladen | Datei lesbar, Zeiten in UTC (`…+00:00`) | |
| K7 | Nur einen Schlag wählen | Nur Zeilen dieses Schlags | |
| K8 | Zeitraum ohne Anwendungen (z. B. Vorjahr) | PDF mit „Keine Anwendungen im Zeitraum“ | |
| K9 | Export auf dem Mobilgerät als Admin (optional) | „Teilen“-Menü öffnet sich mit der Datei | |

## L · Rechte

| Nr. | Schritt | Erwartung | Ergebnis |
|---|---|---|---|
| L1 | Als `staff` (Mobilgerät) | Kein Export-Symbol, kein Zugang/Inventur-Knopf im Lager | |
| L2 | Als `seasonal` (falls Testkonto vorhanden) | Nur Schläge, keine Bereiche Mittel, Spritzpläne, Anwendungen | |

## M · Aufräumen

| Nr. | Schritt | Erwartung | Ergebnis |
|---|---|---|---|
| M1 | Alle noch gültigen Testanwendungen stornieren | Export für den Testzeitraum ist leer | |
| M2 | Testzugänge und Inventurkorrektur im Lager stornieren | Bestand wie vor der Abnahme | |
| M3 | Testplan öffnen → Menü → „Spritzplan löschen“ | Plan verschwunden | |

## Ergebnis

| Kriterium | Ergebnis |
|---|---|
| 1. Spritzsaison durchgespielt (B–I) | |
| 2. Export mit allen Pflichtfeldern (K2) | |
| 3. Lagerbestand stimmt (I2) | |

Abgenommen am: ________ durch: ________

## Befunde während der Abnahme

-
