# Script-Framework

Ein modulares, TISAX-konformes Framework für Bash-, PowerShell- und Batch-Skripte.

## Features

- Alphabetisch sortierte Module (1:1 Datei ↔ Funktion)
- Einheitlicher `lib_*`-Funktions-Namespace
- Automatische Versionierung über Git
- Automatische Changelog-Generierung
- Self-Update-Funktion
- JSON-Logging für SIEM
- Health-Checks
- Log-Rotation
- E-Mail-Benachrichtigung
- CLI-Parser
- DRY-RUN-Unterstützung in allen Modulen
- TISAX-konforme Dokumentationsvorlage

## Quick Start (Nach Clone)

1. Hooks aktivieren (einmalig pro Clone):
	`make -C Bash install-hooks`
2. Qualitätsprüfung lokal:
	`make -C Bash lint && make -C Bash test`
3. Optional: Strict Mode für kritische Skripte aktivieren:
	`STRICT_MODE=1 ./Bash/bin/update.sh --dry-run`

## TISAX-Definition (Projektweit)

Dieses Repository definiert TISAX-konforme Mindestanforderungen für alle
Skriptsprachen im Framework (Bash, PowerShell, Batch):

1. Nachvollziehbarkeit
	- Änderungen erfolgen ausschließlich über Git mit Commit-Historie.
	- Versionsstand ist über Commit-Hash und Tags reproduzierbar.

2. Qualitätssicherung vor Integration
	- Lokale Mindestprüfungen: Syntax, Linting, Tests.
	- Automatische Blocker über versionierte Git-Hooks (`.githooks`).

3. Sichere Konfiguration
	- Unverschlüsselte `.env.*`-Dateien werden nicht versioniert.
	- Pflicht-Umgebungsvariablen werden mit sicheren Defaults abgefangen.

4. Betriebsnachweise (Evidence)
	- CI-Protokolle (Syntax, Lint, Tests)
	- Git-Historie und CHANGELOG
	- Dokumentierte Prozess- und Rollenbeschreibung in den ReadMe-Dateien
	- Strukturierter Nachweisablagepfad unter `Evidence/`

5. Abweichungsmanagement
	- Temporäre Ausnahmen (z. B. Linter-Disable) müssen im Code begründet sein.
	- Ausnahmen sind bei nächster Änderung zu prüfen und zurückzubauen.

## Makefile-Targets (Bash)

| Target              | Beschreibung                                    |
|---------------------|-------------------------------------------------|
| `make version`      | Zeigt aktuelle Git-Version                      |
| `make changelog`    | Erzeugt `CHANGELOG.md` aus Git-Historie         |
| `make release`      | Release vorbereiten + Tagging-Hinweis           |
| `make syntax`       | Syntaxprüfung aller Bash-Skripte                |
| `make lint`         | ShellCheck + yamllint (prophylaktisch)          |
| `make install-hooks`| Aktiviert Repo-Git-Hooks (`.githooks/`)         |
| `make test`         | Alle Modul-Tests ausführen                      |
| `make generate-tests` | Testdateien für alle Module generieren        |

## Struktur
Script-Framework/
 ├── Bash/
 ├── Evidence/
 ├── PowerShell/
 ├── BATCH/
 └── Templates/

## Lizenz

Interne Nutzung.

## Lizenz

MIT – siehe [LICENSE](./LICENSE).
