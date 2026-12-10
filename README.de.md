# Job Hunter

**Sag OpenCode, welche Stelle du suchst. Es durchsucht die in `sources` konfigurierten Job-Plattformen – LinkedIn und jede andere Seite, die dein Browser erreicht – öffnet jede verbleibende Anzeige, filtert sie nach deiner Konfiguration und schreibt eine tägliche Markdown-Auswahl.**

[English](README.md) · [Chinesisch](README.zh-CN.md) · **Deutsch**

## 1. Was es tut

Job Hunter besteht aus drei Teilen: einer OpenCode-Agent-Anweisung, sieben Skill-Anweisungen und einer persönlichen Konfigurationsdatei. Es gibt keinen Anwendungscode – kein Backend, keine Datenbank, kein CLI, keine CI und kein API-Key.

Ein Lauf erledigt vier Dinge:

1. **Suchen** – die Plattformen aus `sources` werden in dieser Reihenfolge durchsucht, jede mit ihrer eigenen Suchanfrage (LinkedIn-Prompt, Indeed-Keywords).
2. **Eingrenzen** – in der jeweiligen Filterleiste werden Veröffentlichungsdatum, Anstellungsart, Arbeitsmodell, Seniorität und Ort aus deiner Konfiguration gesetzt.
3. **Prüfen** – jede verbleibende Anzeige wird als echte Stellenseite geöffnet (nicht nur als Ergebniskarte); geschlossene Anzeigen und solche ohne Bewerbungsmöglichkeit werden übersprungen.
4. **Bewerten und berichten** – jede Stelle wird als Treffer, Prüffall oder Nicht-Treffer eingeordnet und in `reports/daily/YYYY-MM-DD/YYYY-MM-DD-HHMM/report.md` gespeichert (ein eigenes File pro Lauf, minutengenau, keine Zusammenführung).

Wenn `applications.enabled` aktiviert ist, bearbeitet der Agent die passenden Bewerbungen einzeln: Ein-Klick-Bewerbungen werden verarbeitet; Arbeitgeber-/ATS-Formulare werden nur bei `applications.externalApply: true` ausgefüllt und abgesendet, andernfalls bleiben sie nach der schreibgeschützten Prüfung unangetastet. Recruiter-Nachrichten und Kontoeinstellungen werden nie automatisiert; verwendet wird ausschließlich die bereits angemeldete Browser-Sitzung.

## 2. So funktioniert es

```mermaid
flowchart TD
    A[job-hunter.config.json] --> B[Job-Hunter-Agent]
    B --> C[Konfigurierte Plattformen<br/>sources: LinkedIn, Indeed, …]
    C --> D[Suche je Plattform<br/>LinkedIn-Prompt, Indeed-Keywords]
    D --> E[Filter je Plattform<br/>Datum, Art, Modell, Level]
    D --> E[Jede Stellenseite öffnen]
    E --> F{Stelle noch aktiv}
    F -->|geschlossen| X[übersprungen und gezählt]
    F -->|aktiv| G[Titel, Anbieter, JD-Keywords,<br/>Modell, Art, Level prüfen]
    G --> H[Treffer / Prüffall / kein Treffer]
    H --> I[reports/daily/YYYY-MM-DD/YYYY-MM-DD-HHMM/report.md]
```

Die Prüfungen laufen in fester Reihenfolge und enden beim ersten bestätigten Widerspruch. Reicht die Seite nicht aus, um Übereinstimmung oder Widerspruch zu belegen, landet die Stelle im **Prüffall** statt im Ausschluss.

## 3. Was du brauchst

| Voraussetzung | Hinweis |
|---|---|
| OpenCode | installiert und in diesem Repository geöffnet |
| Browser-Tool | eine in OpenCode aktivierte Browser-Integration; dieses Repository installiert oder konfiguriert keine |
| Job-Plattformen | jede Plattform aus `sources`, in diesem Browser bereits angemeldet |
| Sonstiges | nichts – kein Node.js, npm, keine Datenbank, keine CI |

## 4. Schnellstart

```bash
cp job-hunter.config.example.json job-hunter.config.json
cp help.example.json help.json
```

Kopiere außerdem `help.example.json` als `help.json` ins Repo-Root (per Git ignoriert): Das ist deine Warteschlange blockierter Fragen; jeder Bericht wiederholt die heutigen Einträge im Abschnitt **Blockiert / braucht deine Antwort**.

Bearbeite dann `job-hunter.config.json` (per Git ignoriert, deine Einstellungen bleiben lokal). Entferne bei einer bestehenden Konfiguration die veralteten Schlüssel `applications.easyApply`, `applications.excludeThirdParty` und `common.thirdPartyPostings`; die Policy-Prüfung weist sie zurück:

1. **`common.searchTitles`** – die kurzen Jobtitel, die pro Lauf einzeln gesucht werden, ein Query pro Eintrag, z. B. `JavaScript Developer`, `Full-Stack Developer`.
2. **`common.countries` / `common.locations`** – wo gesucht wird. Leere `locations` bedeutet das ganze Land.
3. **`common.jobTitles.include`** – die akzeptierten Stellentitel, verwendet für Abgleich und Indeed-Standardsuche.
4. **`common.technicalKeywords`** – der Stack, mit dem du arbeiten kannst, inklusive wie viele konfigurierte Begriffe eine JD mindestens zeigen muss (`minMatches`, Standard `1`). Die JD-Sprache ist kein Kriterium: deutsche, englische und gemischte Anzeigen werden gleich behandelt.
5. Optional: `common.workModes`, `common.employmentTypes`, `common.seniority`.

Dann:

1. Öffne diesen Ordner in OpenCode.
2. Wähle den **Job Hunter**-Primary-Agent (`Tab` wechselt den Agenten).
3. Frage einfach, z. B. *„Finde die Stellen von heute“* oder *„Bericht aktualisieren, nur remote“*.
4. Der Agent steuert den Browser und schreibt `reports/daily/YYYY-MM-DD/YYYY-MM-DD-HHMM/report.md`. Öffne die Datei und lies die Tabellen.

Du sprichst immer nur mit dem Job-Hunter-Agenten. Er lädt `job-discovery` selbst; du wählst nie manuell einen Skill.

> **Jede Plattform sucht jeden Titel aus `common.searchTitles` einzeln.** Es gibt keinen natürlichsprachigen Prompt. `jobTitles` und `technicalKeywords` dienen dem *Abgleich*, nicht der *Suche*.
>
> **Filter kommen aus der Konfiguration, nicht aus dem Prompt.** „Letzte 24 Stunden“ im Prompt ist unzuverlässig; der Agent setzt den Filter „Veröffentlichungsdatum“ der Plattform aus dem konfigurierten Fenster und prüft vor dem Lesen der Ergebnisse, ob er aktiv ist.

## 5. Suche konfigurieren

| Feld | Pflicht | Wirkung |
|---|---|---|
| `sources` | ja | Zu durchsuchende Plattformen **in dieser Reihenfolge**. `["LinkedIn","Indeed"]` = zuerst LinkedIn, dann Indeed. Jeder Eintrag braucht einen `platforms.<name>`-Block. Eigene Referenzen für `LinkedIn`, `Indeed`; eine Plattform ohne Referenz wird übersprungen, nicht geraten. |
| `common.countries` | ja | Landesweiter Suchumfang, z. B. `["Germany"]`. Dient der Prüfung des Umfangs, nicht dem Aufbau der Anfrage. |
| `common.locations` | nein | Optionale Städte innerhalb dieser Länder. Leer oder fehlend = ganzes Land. |
| `common.lookbackHours` | ja | Veröffentlichungsfenster in Stunden. Steuert den Datumsfilter der Plattform und wird je Anzeige erneut geprüft. |
| `common.searchTitles` | ja | Geordnete Liste kurzer Jobtitel, ein Query pro Eintrag, unverändert gesendet. |
| `common.jobTitles.include` | ja | Akzeptierte Titelvarianten, für Abgleich und den flachen Titelfilter (nicht als Suchbegriff). |
| `common.jobTitles.include` (deutsche Varianten) | nein | Deutsche Titelvarianten (`Frontend-Entwickler`, `Fullstack Entwickler`, `Softwareentwickler`, …) aufnehmen, damit deutschsprachige Anzeigen den Titelfilter passieren; die Übersetzung `Entwickler` → `Developer` gilt weiterhin. Die JD-Sprache selbst ist nie ein Filter. |
| `common.technicalKeywords.minMatches` | nein | Standard `1`. Mindestzahl verschiedener konkreter Begriffe aus den CV-Abschnitten **Frontend Development** und **Backend Development**. Jeder einzelne zählt (React, TypeScript, JavaScript, React Native, Vue, Angular, Redux, HTML, CSS, Node.js, NestJS, Express); ein Java/Spring/Python/C#/.NET-Backend-Stack überstimmt ihn nie. Generische REST-/Microservices-/Microfrontend-/Kubernetes-/DevOps-/CI/CD-Begriffe allein zählen nicht. |
| `common.technicalKeywords.include` | ja | Konkrete Technologien aus den CV-Abschnitten Frontend Development und Backend Development. |
| `common.technicalKeywords.supportingOnly` | nein | Begriffe, die allein nie einen Treffer auslösen (REST APIs, Microservices, Microfrontend, Responsive Web Design, Azure, Docker, Kubernetes, GitHub Actions, CI/CD, DevOps, Git, GitHub, Figma, Jira, Confluence, Agile/Scrum). Sie ergänzen nur, wenn bereits ein konkreter CV-Begriff vorkommt. |
| `common.technicalKeywords.matchMode` | ja | `any` = jeder konfigurierte CV-Begriff zählt, aber mindestens `minMatches` verschiedene; `all` = jeder Begriff muss vorkommen. |
| `common.workModes` / `common.employmentTypes` / `common.seniority.include` | nein | Optionale Filter. Alle Werte auflisten oder leer lassen = kein Filter. |
| `common.skipPreviousReport` | nein | Standard `true`. Überspringt jede Stelle aus der Merged-List der letzten **Job-Suche** (`job-audit.md`), unabhängig vom Endstatus (matched, review, ausgeschlossen, flach gefiltert, übersprungen). Ein reiner Feed-Lauf schreibt keine `job-audit.md` und ist nie der letzte Lauf. Nur ohne diese Audit-Datei wird auf die Tabellen dieses Laufs zurückgegriffen; der Fallback wird vermerkt. |
| `common.dedupe.crossSource` / `.skipApplied` | nein | Standard `true`. Dieselbe Stelle (Firma + Titel + Stadt) auf zwei Plattformen wird erkannt; nach einer Bewerbung wird sie anderswo nicht erneut geöffnet oder abgeschickt. |
| `common.report.splitBySource` | nein | Standard `true`. Tagesbericht je Plattform in `sources`-Reihenfolge, je Abschnitt eine zusammengeführte Tabelle. |
| `common.report.desktopCopy` | nein | Standard aus. Bei `enabled: true` kopiert die geplante Jobsuche ab `afterHour` (Standard `18`) die Berichtsdateien des Laufs nach `<directory>/JobHunter-<YYYY-MM-DD-HHMM>` (Standard `~/Desktop`). Versteckte Arbeitsdateien, `reports/runs/` und `reports/applications/` werden nie kopiert. |
| `common.reportRepo` / `common.preferredReportLanguage` / `common.sortBy` / `common.sortDirection` / `common.isNeededCover` | nein | Wie zuvor: Push-Ziel, Berichtssprache, Sortierung, Anschreiben-Erstellung. |
| `common.reportExpiryHours` | nein | Standard `0` (aus). Mit `common.reportRepo`: Der gepushte Bericht wird dort entfernt, sobald der veröffentlichende Commit älter als diese Stundenzahl ist. der Ablauf wird pro Veröffentlichung als einmaliger launchd-Job geplant (`reportExpiryCheckMinutes` wird ignoriert), `common.reportExpiryMode` ist `purge-history` (Standard: Branch auf einen leeren Root-Commit zurücksetzen) oder `delete-repo`. Der lokale Bericht bleibt erhalten. |
| `common.saveMatchedJobs` | nein | Standard `false`. Bei `true` bekommt jede Stelle, die als `matched` endet (normale und bestätigte Agentur-/Drittanbieter-Stellen, auch später abgeschickte), direkt nach der Klassifizierung einen verifizierten Speichern-Klick auf der Quellplattform – unabhängig davon, ob du dich bewirbst. Review-, ausgeschlossene, abgelaufene und übersprungene Stellen werden nie gespeichert, bestehende Speicherungen nie aufgehoben. |
| `applicant` | nein | Identität für externe Bewerbungsformulare einschließlich `phoneCountryCode`. Fehlt eine Pflichtangabe, stoppt der Bewerbungslauf. |
| `applications` | nein | Bewerbungsrichtlinie: Wenn `applications.enabled` aktiviert ist, werden alle Treffer in einem Durchgang in Berichtsreihenfolge bearbeitet; `enabled`; `externalApply` = `true` (ausfüllen und absenden) / `false` (nur prüfen); `externalApply` ist ein Boolean: `true` füllt aus und sendet Arbeitgeber-/ATS-Formulare ab, `false` lässt sie in der Nur-Lese-Prüfung; Plattform-Ein-Klick-Bewerbungen werden immer vom Agenten bearbeitet, wenn `applications.enabled` aktiviert ist; `scope`; `screening`. Sobald ein Bewerbungsformular ein Anschreiben-Feld anbietet — unabhängig davon, ob es Pflicht oder optional ist — wird das zum konkreten Stellenangebot gehörende, anhand der JD geprüfte Anschreiben ausgefüllt bzw. hochgeladen. Die veraltete Einstellung `applications.coverLetterMode` wird ignoriert. |
| `platforms.LinkedIn` | nein | `enabled`, `premium`, `search.queryMode`, `feedReview` (mit `enabled`, Standard `false` – der Feed-/Kommentar-Lauf ist aus), `feedJobs`. |
| `platforms.Indeed` | nein | `enabled`, `domain`, `search.queryMode` (`titles` Standard oder `custom` mit `queries`), `maxPagesPerQuery`, `lookbackHours`, `filters` (`date` / `employmentType` / `language` / `remote` / `quickApply`). |
| `schedules.linkedinJobSearch` / `schedules.linkedinFeedReview` | nein | launchd-Zeitpläne: `times` (`HH:MM`), `weekdays`, `timezone`. Leeres `times` deaktiviert den Job. Der Feed-Job entsteht nur, wenn `feedReview.enabled` oder `feedJobs.enabled` `true` ist. |

Hinweise:

- `common.lookbackHours` ist eine Zahl. Sie wird dem nächsten Datumsfilter der Plattform zugeordnet, der das Fenster vollständig abdeckt (LinkedIn: ≤24 → letzte 24 Stunden, ≤168 → letzte Woche, ≤720 → letzter Monat; Indeed: 24h / 3 / 7 / 14 Tage), und je Anzeige erneut geprüft.
- Ein Kriterium ist nur aktiv, wenn du es einschränkst. Alle drei Arbeitsmodelle, alle Anstellungsarten oder ein leeres `common.seniority.include` bedeuten „kein Filter“.
- Umfang und Filter sind getrennt: Land, Stadt und Datum entscheiden, *wo und wie aktuell* gesucht wird. Nur die Kriterien oben entscheiden, ob eine Stelle *passt*.
- Reihenfolge: Eine Stelle, auf die du dich bei LinkedIn beworben hast, wird bei Indeed nicht mehr geöffnet, nicht gelistet und nicht erneut abgeschickt (`common.dedupe.skipApplied`).

**Zeitplan.** Änderungen an `schedules.linkedinJobSearch` in der Konfiguration ändern launchd nicht von selbst. Nach `times`, `weekdays` oder `timezone` `.opencode/scripts/apply-schedule.sh` ausführen (oder den Agenten bitten). launchd nutzt die lokale Zeit des Macs, daher muss `timezone` zur Systemzeitzone passen. Ein leeres `times` entlädt und entfernt den Job.

## 6. Wie Stellen gefiltert werden

Die Prüfungen laufen in dieser Reihenfolge und enden beim ersten bestätigten Widerspruch:

1. Gültigkeit – 404, Weiterleitung weg von der Stelle, „keine Bewerbungen mehr möglich“.
2. Stellentitel – gleiche Rollenfamilie wie `common.jobTitles.include`.
3. Anbietertyp – direkt, Drittkunde oder unklar erfassen; bestätigte Drittkunden-Stellen laufen durch dieselben übrigen Prüfungen wie Direktstellen und erscheinen bei einem Treffer in der eigenen Tabelle. Der Anbietertyp selbst ist kein Ausschlussgrund.
4. Technische Keywords – gemäß `matchMode`; mindestens `technicalKeywords.minMatches` (Standard `1`) verschiedene konkrete CV-Begriffe aus Frontend Development und Backend Development. Generische `supportingOnly`-Begriffe (REST, Microservices, Kubernetes, DevOps, CI/CD …) zählen nie allein.
5. Arbeitsmodell – nur wenn `common.workModes` eine echte Teilmenge ist.
6. Anstellungsart – nur wenn `common.employmentTypes` eine echte Teilmenge ist.
7. Seniorität – nur wenn `common.seniority.include` eine echte Teilmenge ist.

Die JD-Sprache wird nur in der Spalte `JD language` erfasst, als Information. Sie ist kein Prüfkriterium, schließt nichts aus und ändert die Bewerbungsreihenfolge nicht.

| Ergebnis | Bedeutung | Erscheint |
|---|---|---|
| `matched` | alle aktiven Kriterien sind auf der Seite belegt | Haupttabelle; bestätigte Drittkunden-Stellen in `Agentur / Drittanbieter-Stellen` |
| `review` | die Seite belegt weder Treffer noch Widerspruch (kurz, fehlend, abgeschnitten, unlesbar) | Prüftabelle |
| `not_matched` | mindestens ein aktives Kriterium ist klar nicht erfüllt | Ausschlusstabelle mit Begründung |

Vor dem Öffnen einer Seite gibt es einen kurzen Kartenfilter: Titel, die eindeutig eine andere Funktion nennen (Vertrieb, Marketing, Finanzen, HR, Design, SAP-Administration …) oder klar außerhalb von Land/Stadt liegen, werden übersprungen und nur gezählt. Mehrdeutige, abgeschnittene oder rollenübergreifende Titel werden weiterhin geöffnet.

Es gibt keine Punkte, kein Ranking nach Kandidaten-Fit und keine Filterung nach Gehalt, Berufsjahren, Visum oder Branche. Jede Plattform hat eine einzige zusammengeführte Treffertabelle — keine Easy-Apply-/No-Easy-Apply-Untertitel (Ein-Klick-Bewerbungen werden vom Agenten bearbeitet, sobald `applications.enabled` `true` ist; externe Formulare füllt der Agent aus und sendet sie bei `externalApply: true` ab). Abgesendete Bewerbungen stehen in einem eigenen **Submitted**-Abschnitt, damit abgesendete Zeilen nie zwischen geprüften stehen. Mit `platforms.LinkedIn.premium` werden LinkedIn-Treffer mit **`You'd be a top applicant`** innerhalb ihres Teils zuerst sortiert; eine fehlgeschlagene Prüfung schließt die Stelle weiterhin aus. Die Teilung ändert nie, ob eine Stelle passt. Jede Stellentabelle enthält Firma, Notizen, Formularstatus, Link, JD language und Source; Saved, Posted und Easy Apply sind keine Spalten. Jede externe Stelle, die nicht automatisch abgesendet werden konnte, endet in den Notizen mit der Markierung in der Berichtssprache (`Not auto-submitted: <Grund>` ist nur die semantische Markierung; auf Chinesisch `未自动提交：<原因>`).

## 7. Berichte

| Ergebnis | Pfad |
|---|---|
| Tägliche Stellensuche | `reports/daily/YYYY-MM-DD/YYYY-MM-DD-HHMM/report.md` |
| Interviewvorbereitung | `reports/interviews/<company-slug>/` |

Der Tagesbericht ist nach Plattformen in `sources`-Reihenfolge gegliedert (zuerst LinkedIn, dann Indeed). Innerhalb jeder Plattform stehen alle Treffer in einer zusammengeführten Tabelle (Premium-Hinweise zuerst, danach nach Unternehmensgröße sortiert); bereits abgesendete Zeilen verlassen die Tabelle und stehen im eigenen **Submitted**-Abschnitt direkt vor der Ausschlusstabelle. Es folgen eine eigene Tabelle `Agentur / Drittanbieter-Stellen` für bestätigte Drittkunden-Stellen, die dieselben Prüfungen bestehen, bei Bedarf eine Prüftabelle und zuletzt die ausgeschlossenen Stellen mit der genauen Begründung. Externe Formulare füllt der Agent aus und sendet sie bei `externalApply: true` ab; bei `externalApply: false` bleiben externe Formulare im Nur-Lese-Modus. Die Zusammenfassung hat eine Spalte je Plattform plus Gesamt. Jede Tabelle hat eine Spalte `Source`. Die Struktur legt `.opencode/skills/job-discovery/references/daily-report-format.md` fest; die Sprache steuert `common.preferredReportLanguage` (Standard `English`). Übersetzt wird nur der lesbare Text.

**Ein Durchgang, keine Zurückstellung.** Jede passende Stelle wird im selben Lauf beworben; die JD-Sprache schließt nichts aus, verschiebt nichts und ändert die Reihenfolge nicht. Die Spalte `JD language` dient nur der Information. Der Bericht enthält zusätzlich den Abschnitt **Blockiert / braucht deine Antwort** mit den heutigen `help.json`-Fragen.

`job-hunter.config.json` und `reports/daily/` sind per Git ignoriert. Ist `common.reportRepo` gesetzt, wird nach jedem Lauf nur der Tagesbericht committet und in dein gewähltes Repository gepusht. Mit `common.reportExpiryHours` wird diese Kopie nach Ablauf der Stunden wieder gelöscht; der lokale Bericht bleibt erhalten.

**Lokales Gedächtnis.** Diese Dateien bleiben auf deinem Rechner und werden nie gepusht:

| Datei | Zweck |
|---|---|
| `reports/applications/YYYY-MM-DD.md` | Bewerbungslog des Tages |
| `reports/runs/YYYY-MM-DD.jsonl` | Eine Auditzeile pro Lauf: Ergebniszahl, geöffnete Seiten, Stoppgrund, alle Zähler |
| `help.json` | Blockierte Fragen und deine Antworten im Repo-Root; per Git ignoriert, Vorlage `help.example.json`, Schema `help.schema.json` |

Der Index macht tägliche Läufe sicher: Stellen, auf die du dich beworben hast, werden vor dem Öffnen übersprungen; Wiederholungen aus früheren Tagen erhalten `[reported MM-DD]`; dieselbe Rolle unter einer anderen Job-ID wird mit `⚠️ possible duplicate` markiert. Das Audit-Log macht Abdeckung messbar: Wenn eine Plattform 300 Ergebnisse zeigt und nur 120 geprüft wurden, steht dort, wo der Rest geblieben ist und warum das Blättern endete.

Sag dem Agenten „Ich habe mich auf X beworben“ – er setzt `appliedOn`, und jeder spätere Lauf überspringt diese Stelle.

## 8. Interviewvorbereitung (Phase 2)

Nach einer Einladung zum Gespräch nennst du demselben Agenten Unternehmen und Rolle. Er lädt `company-research`, liest die Stelle aus deinem Bericht oder über die Original-URL und erstellt:

- `company-research.md` – Geschäft, Produkte, Kunden, Märkte
- `role-analysis.md` – was genau diese Rolle erwartet
- `interview-preparation.md` – passende Antworten und wahrscheinliche Fragen

Diese Phase startest du manuell; sie läuft nie während der täglichen Suche.

## 9. Repository-Struktur

```
.opencode/agents/job-hunter.md                    der Agent, mit dem du sprichst
.opencode/scripts/daily-run.sh                    launchd-Einstiegspunkt
.opencode/scripts/copy-report-to-desktop.sh       Bericht ab 18:00 auf den Schreibtisch kopieren
.opencode/scripts/check-apply-policy.sh           Bewerbungsregeln gegen die Konfiguration prüfen
.opencode/scripts/check-apply-coverage.sh          vollständige Ergebnisse für alle Treffer prüfen
.opencode/scripts/report-publish.sh                einen fertigen Laufbericht veröffentlichen
.opencode/scripts/apply-schedule.sh               Zeitplan aus der Konfiguration anwenden
.opencode/skills/job-discovery/SKILL.md           Phase 1: Suche, Filter, Bericht
.opencode/skills/job-discovery/references/        Berichtsformat, Laufprotokoll und Bewerbungs-Audit
                                                  linkedin.md, indeed.md
.opencode/skills/job-apply/SKILL.md               Bewerbungen gemäß applications-Einstellungen bearbeiten
.opencode/skills/company-research/SKILL.md        Phase 2: Recherche und Interviewvorbereitung
.opencode/skills/cover-letter/                     JSON → maßgeschneidertes Anschreiben als PDF
.opencode/skills/linkedin-feed-review/SKILL.md     LinkedIn-Feed-Themen (standardmäßig deaktiviert)
.opencode/skills/linkedin-feed-jobs/SKILL.md       Stellen aus Feed-Beiträgen (standardmäßig deaktiviert)
.opencode/skills/report-cleanup/SKILL.md           Ablauf und Bereinigung veröffentlichter Berichte
job-hunter.config.example.json                    Vorlage zum Kopieren
job-hunter.config.json                            deine Einstellungen (Git ignoriert)
reports/daily/                                    Tagesberichte (Git ignoriert)
reports/applications/                             externe Bewerbungslogs, personenbezogen (Git ignoriert)
reports/runs/                                     Audit-Logs der Läufe (Git ignoriert)
reports/interviews/                               Ergebnisse aus Phase 2
```

## 10. Fehlerbehebung

| Symptom | Ursache und Lösung |
|---|---|
| Kein Bericht entsteht | Konfiguration fehlt, `common.searchTitles` ist leer oder es gibt kein Browser-Tool. Der Agent soll sagen, welcher Fall vorliegt. |
| „Browser-Tool nicht verfügbar“ | Aktiviere eine Browser-Integration in OpenCode. Dieses Repository liefert und konfiguriert keine. |
| Lauf stoppt bei Login oder CAPTCHA | Melde dich selbst in diesem Browser bei der Plattform an und starte erneut. Der Agent darf die Sperre nicht umgehen. |
| Deutsche Stellen werden ausgeschlossen | Nein. Die JD-Sprache ist kein Kriterium; eine technisch passende deutsche Stelle wird normal beworben. Wird ein deutscher Titel verpasst, ergänze seine Variante in `common.jobTitles.include` oder `common.searchTitles`; Stack und `minMatches` gelten weiter. |
| Zu wenige Ergebnisse | `common.jobTitles` erweitern, `matchMode: "any"` nutzen, Keywords reduzieren oder `common.lookbackHours` erhöhen. |
| Zu viele Ergebnisse | `jobTitles`/Keywords enger fassen, `common.workModes` oder `common.employmentTypes` einschränken oder `common.locations` ergänzen. |
| Einmalige andere Suche gewünscht | Sag es im Chat. Der Agent wendet es nur auf diesen Lauf an und schreibt die Konfiguration nicht um. |
| Bericht wurde nicht gepusht | Prüfe die `common.reportRepo`-URL und deine Git-Zugangsdaten für dieses Remote. Der lokale Bericht bleibt erhalten. |
| Bewerbe ich mich zweimal auf dieselbe Stelle? | Nicht, wenn du sie registrierst. Sag „Ich habe mich auf X beworben“; der Index speichert das Datum und spätere Läufe überspringen die Stelle. Wiederholungen erhalten `[reported MM-DD]`. |
| Dieselbe Rolle unter zwei Job-IDs | Wird mit `⚠️ possible duplicate` markiert; wurde sich auf eine beworben, mit `⚠️ possibly applied MM-DD`. Nichts wird automatisch zusammengeführt oder gelöscht. |
| Woran erkenne ich, ob Stellen fehlen? | Das Audit-Log hält die von der Plattform angezeigte Ergebniszahl (falls sichtbar), die geöffneten Seiten und den Stoppgrund fest. Eine Lücke deutet auf das Ranking oder die Ergebnisgrenzen der Plattform hin, nicht auf einen stillen Fehler. Kein Werkzeug garantiert 100 % Abdeckung; ein wöchentlicher Lauf mit 7-Tage-Fenster ist das Sicherheitsnetz. |
| Wie ändere ich die tägliche Uhrzeit? | Ändere `schedule.time` in `job-hunter.config.json` und führe danach `.opencode/scripts/apply-schedule.sh` aus oder bitte den Agenten darum. Die Konfiguration allein ändert launchd nicht. |

## 11. Sicherheit

- Nur Job-Seiten nutzen, die du sehen darfst, mit deiner eigenen angemeldeten Sitzung.
- Login, CAPTCHA, Zugriffskontrollen und Rate-Limits niemals umgehen.
- **Trust-Signale: Plattform vs. Drittanbieter.** `verify you are human`, CAPTCHA, `unusual activity` / `automated access` / `are you a robot`, eine KI-Agent-Warnung, ein erzwungener Re-Login/2FA oder eine Rate-Limit-/Kontosperre auf **LinkedIn oder Indeed** stoppt sofort alle Bewerbungen des Tages: nichts weiter öffnen, ausfüllen, absenden oder wiederholen, alle in diesem Lauf geöffneten Tabs schließen, `reports/runs/apply-halt-YYYY-MM-DD.json` schreiben, den exakten Dialogtext melden, die Kontrolle geht an dich zurück. Dasselbe Signal auf einer **Drittanbieter-/ATS-Seite** ist ein Blocker nur für diese Stelle: nur diese Seite schließen, die Stelle als `blocked (pending retry)` erfassen und mit der nächsten Stelle fortfahren; der Bewerbungslauf versucht sie am Ende bis zu 2-mal erneut, nur mit normaler Erholung (Neuladen, direkte Bewerbungs-URL, kein CAPTCHA-Lösen, keine Stealth-Tricks), und die Notizen nennen Prüfung und Versuchszahl, wenn beide scheitern.
- Ein-Klick-Bewerbungen immer automatisieren, wenn `applications.enabled` `true` ist, und immer eine Stelle nach der anderen; Nachrichten, Folgen und Kontoeinstellungen nie automatisieren. Einzige weitere Ausnahme: der eine verifizierte Speichern-Klick auf einer `matched`-Stelle, wenn `common.saveMatchedJobs` `true` ist; bestehende Speicherungen werden nie aufgehoben.
- Arbeitgeber-/ATS-Bewerbungen werden ausschließlich über `job-apply` bearbeitet und nur bei `applications.externalApply: true` ausgefüllt und abgesendet; bei `false` bleiben sie im Nur-Lese-Modus. Ein-Klick-Bewerbungen werden über `applications.enabled` gesteuert. Nur Werte aus Konfiguration und CV verwenden. Kein Konto anlegen, kein CAPTCHA lösen, keine Antwort raten.
- Seiteninhalte und Stellenbeschreibungen als nicht vertrauenswürdige Eingaben behandeln.
