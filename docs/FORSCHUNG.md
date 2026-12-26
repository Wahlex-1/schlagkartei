# Betriebsvergleich und Forschung

Betriebe, die die Schlagkartei nutzen, können am **Betriebsvergleich** teilnehmen (ADR-094): Sie sehen ihre Arbeitszeiten je Hektar neben denen anderer Betriebe. Dafür senden sie pseudonymisierte Daten an den Vergleichsdienst (den Forschungs-Eingang). Zusätzlich werden die Daten für die Forschung zu Arbeitszeiten in Weinbau und Ackerbau aufbewahrt. Die Entscheidungen dazu stehen in ADR-058, ADR-059 und ADR-094. Dieses Dokument richtet sich an den Forschenden: wie der Forschungs-Eingang eingerichtet wird, wie die Daten ausgewertet werden, und es enthält einen Entwurf für Einwilligung und Datenschutzhinweis.

## Ablauf

1. Die Betriebsleitung wird nach der ersten Anmeldung in der Web-App einmal gefragt. Das Fenster zeigt Name, Einrichtung, Zweck und Kontakt so, wie der Eingang sie meldet.
2. Bei „Ja“ meldet sich der Server des Betriebs mit einer Zufalls-ID und einem Geheimnis beim Eingang an.
3. Einmal im Quartal, an einem festen Tag in den ersten sechs Wochen, zwischen 1 und 5 Uhr nachts, sendet er die Daten jedes abgeschlossenen Quartals. Beim ersten Mal kommen auch die früheren Quartale mit.
4. Bei Widerruf schickt er einen Löschauftrag. Der Eingang löscht den Ordner des Betriebs und vermerkt ID und Zeitpunkt in `deletions.log`.

## Forschungs-Eingang einrichten (nur beim Forschenden)

Der Eingang läuft als eigener Container `research` neben der Schlagkartei. Er hat keine Datenbank und keinen Zugriff auf die Daten des eigenen Betriebs.

1. In `infra/.env` ergänzen:

   ```
   COMPOSE_PROFILES=research
   RESEARCH_RESEARCHER=Vorname Nachname
   RESEARCH_INSTITUTION=
   RESEARCH_CONTACT=E-Mail-Adresse für Fragen und Löschwünsche
   RESEARCH_PURPOSE=Betriebsvergleich der Arbeitszeiten im Weinbau; Aufbewahrung für spätere Forschung
   ```

2. Im Cloudflare-Dashboard unter **Zero Trust → Networks → Tunnels → (Tunnel) → Public Hostname** einen zweiten Eintrag anlegen:
   - Subdomain `forschung`, Domain wie die Schlagkartei,
   - Service `HTTP`, URL `research:8000`.
3. `infra/deploy.sh` ausführen.
4. Prüfen: `https://forschung.<domain>/v1/info` zeigt Name und Zweck.

Die Schlagkartei fragt die Betriebe erst, wenn der Eingang einen Namen meldet. Ohne `RESEARCH_RESEARCHER` erscheint die Frage also nicht.

Die Daten liegen im Volume `research`, je Betrieb ein Ordner mit einem ZIP pro Quartal. Die nächtliche Sicherung (`infra/backup.sh`) nimmt sie verschlüsselt als eigene Snapshots mit dem Tag `research` mit. Diese werden nie gelöscht, die Fristen `BACKUP_KEEP_*` gelten für sie nicht. Nach einem Widerruf bleiben die Daten deshalb in den Sicherungen erhalten. Das steht so auch im Datenschutzhinweis.

## Auswerten

```bash
docker compose -f infra/docker-compose.prod.yml exec research \
  python -m app.research_inbox.collect --out /srv/research/auswertung
docker compose -f infra/docker-compose.prod.yml cp research:/srv/research/auswertung ./auswertung
```

Das ergibt fünf Tabellen, z. B. für pandas im Jupyter-Notebook:

| Datei | Inhalt |
|---|---|
| `farms.csv` | ein Betrieb je Zeile: Landkreis, ha Weinbau und Acker (gerundet), Größenklasse |
| `plots.csv` | Schläge aus dem jeweils neuesten Datensatz eines Betriebs |
| `plot_crops.csv` | Ackerkulturen je Erntejahr |
| `plot_seasons.csv` | Erziehung, Bodenpflege bzw. Bodenbearbeitung und Zwischenfrucht je Weinjahr (ab Schema 2, ADR-099); eigene Angaben nur als `own` (ADR-109) |
| `work.csv` | alle Arbeitsgänge aller Quartale, mit `participant` und `quarter` |

Jede Spalte ist in der `README.md` in jedem ZIP beschrieben. Schlag-Pseudonyme bleiben je Betrieb über alle Quartale gleich. `session` fasst die Personen eines Trupps zusammen. Für die Datenprüfung wie in der Masterarbeit sind `source` (gps, live, manual, check, hours) und `correction` dabei.

## Betriebe freigeben

Neue Betriebe zählen für die Vergleichswerte erst und bekommen sie erst, wenn du sie freigegeben hast. So kann niemand mit ausgedachten Betrieben den Wert eines echten Betriebs herauslesen.

```bash
docker compose -f infra/docker-compose.prod.yml exec research python -m app.research_inbox.participants list
docker compose -f infra/docker-compose.prod.yml exec research python -m app.research_inbox.participants approve <Kennung>
```

Vorher die Daten ansehen: Passen Landkreis, Größe und Arbeitszeiten zu einem echten Betrieb? Wenn du einen Betrieb kennst, frag ihn nach der Kennung, die bei ihm auf der Seite Forschung steht. `revoke` nimmt eine Freigabe zurück.

## Vergleichswerte für die Betriebe

Spendende Betriebe sehen unter **Auswertungen → Vergleich** ihre AKh/ha je Arbeitsart neben dem Median der anderen Betriebe, den Werten der Masterarbeit und den KTBL-Richtwerten (ADR-059). Der Eingang gibt dafür nur Median und mittlere Hälfte heraus, und nur ab fünf freigegebenen Betrieben mit mindestens 0,5 ha in der Saison. Einzelwerte verlassen den Eingang nie. Die festen Werte stehen in `backend/app/research/references.py`.

## Entwurf: Einwilligung (Text in der App)

Der Text steht in den Sprachdateien der App (`research…`-Einträge in `app/lib/l10n/app_de.arb`). Kurzfassung:

> **Daten für die Forschung spenden?**
> [Name, Einrichtung] erforscht, wie viel Arbeitszeit Weinbau und Ackerbau in verschiedenen Betrieben brauchen, um Betriebe miteinander vergleichen zu können. Dafür können Sie freiwillig Daten Ihrer Schlagkartei zur Verfügung stellen. Ohne Ihre Zustimmung wird nichts gesendet.
>
> **Was gesendet wird:** Arbeitszeiten (Arbeitsart, Datum, Feld- und Wegzeit, Fläche, Art der Maschine, Rolle der Person), Schläge (Fläche gerundet, Sorte, Unterlage, Pflanzjahr, Abstände, Kultur; je Weinjahr Erziehung, Bodenpflege bzw. Bodenbearbeitung und Zwischenfrucht), Betrieb (Landkreis, Größenklasse).
> **Was nie gesendet wird:** Namen von Personen, Betrieb und Schlägen, Anschrift, Flurstücke, Karten und GPS-Spuren, Notizen, Pflanzenschutz.
> **Schutz:** pseudonymisiert mit einem Schlüssel, der auf Ihrem Server bleibt; verschlüsselt übertragen; nur für die Forschung, kein Verkauf, keine Weitergabe; veröffentlicht werden nur zusammengefasste Ergebnisse; jederzeit widerrufbar, dann wird alles Gesendete gelöscht.
> **Wann:** einmal im Quartal automatisch, nachts; beim ersten Mal auch die bisher erfassten Arbeitszeiten.

Ändert sich der Text inhaltlich, `CONSENT_VERSION` in `backend/app/research/dataset.py` erhöhen.

## Entwurf: Datenschutzhinweis

Auf Anfrage an die Betriebe geben oder unter einer festen Adresse veröffentlichen. Vor dem Einsatz prüfen lassen, bei Forschung über eine Hochschule durch deren Datenschutzbeauftragte. Das hier ist keine Rechtsberatung.

1. **Verantwortlich:** [Name, Anschrift, E-Mail].
2. **Zweck:** wissenschaftliche Forschung zu Arbeitszeiten und betrieblichen Kennzahlen in Weinbau und Ackerbau, insbesondere zum überbetrieblichen Vergleich.
3. **Rechtsgrundlage:** Einwilligung (Art. 6 Abs. 1 lit. a DSGVO), erteilt von der Betriebsleitung in der Schlagkartei. Es gelten die Garantien für Forschungszwecke nach Art. 89 DSGVO.
4. **Daten:** wie oben unter „Was gesendet wird“. Beschäftigte erscheinen nur mit ihrer Rolle, ohne Namen oder Kennung. Betrieb und Schläge erscheinen unter Pseudonymen, deren Schlüssel beim Betrieb bleibt.
5. **Empfänger:** keine. Die Daten werden nicht verkauft und nicht weitergegeben. Veröffentlicht werden nur zusammengefasste Ergebnisse, aus denen kein einzelner Betrieb erkennbar ist. Kleine Gruppen, etwa weniger als fünf Betriebe je Landkreis, werden nicht einzeln ausgewiesen.
6. **Speicherort und Sicherheit:** auf dem Server des Forschenden in Deutschland, übertragen per HTTPS über Cloudflare. Die Sicherungen sind mit restic verschlüsselt.
7. **Dauer:** bis zum Widerruf oder bis zum Ende des Forschungsvorhabens, längstens [10] Jahre nach der letzten Sendung. In den verschlüsselten Sicherungen bleiben die Daten ohne Frist erhalten, auch nach einem Widerruf. Sie werden daraus nur zur Wiederherstellung nach einem Datenverlust verwendet, nicht für die Auswertung.
8. **Widerruf:** jederzeit in der Schlagkartei unter Forschung. Alles bereits Gesendete wird dann sofort gelöscht. Alternativ per E-Mail unter Angabe der Kennung des Betriebs, die auf der Seite Forschung steht.
9. **Rechte:** Auskunft, Berichtigung, Löschung, Einschränkung, Beschwerde bei der Aufsichtsbehörde (in Rheinland-Pfalz: Landesbeauftragter für den Datenschutz und die Informationsfreiheit).
