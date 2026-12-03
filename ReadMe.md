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
- Heartbeat-Pings an Healthchecks (Totmannschalter für geplante Jobs)
- Verteilung über versionierte Releases mit SHA-256-Pin und Bootstrap (`docs/DISTRIBUTION.md`)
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
	- Strukturierte Nachweisablage in einem separaten, nicht öffentlichen Repository

5. Abweichungsmanagement
	- Temporäre Ausnahmen (z. B. Linter-Disable) müssen im Code begründet sein.
	- Ausnahmen sind bei nächster Änderung zu prüfen und zurückzubauen.

## Makefile-Targets (Bash)

| Target              | Beschreibung                                    |
|---------------------|-------------------------------------------------|
| `make version`      | Zeigt aktuelle Git-Version                      |
| `make changelog`    | Erzeugt `CHANGELOG.md` aus Git-Historie         |
| `make release`      | Prüft VERSION, CHANGELOG und alle Gates; nennt die Release-Schritte |
| `make syntax`       | Syntaxprüfung aller Bash-Skripte                |
| `make lint`         | ShellCheck + yamllint (prophylaktisch)          |
| `make install-hooks`| Aktiviert Repo-Git-Hooks (`.githooks/`)         |
| `make test`         | Alle Modul-Tests ausführen                      |
| `make generate-tests` | Testdateien für alle Module generieren        |
| `make dist`         | Release-Archiv + SHA-256 bauen (reproduzierbar) |
| `make verify-version` | VERSION prüfen (optional gegen `TAG=vX.Y.Z`)  |

## Verteilung

Projekte kopieren keine Module, sondern pinnen eine Release-Version samt SHA-256 in
`.script-framework`. Ein kleiner Bootstrap in `init.sh` installiert genau diese Version
nach `/usr/local/lib/kns/script-framework/<version>/` (root-eigen, Prüfsumme geprüft);
mehrere Versionen laufen nebeneinander. Verwaltung mit `Bash/bin/sf`
(`install`, `pin`, `list`, `check`, `remove`).

Details, Release-Ablauf und Modulregeln: [docs/DISTRIBUTION.md](./docs/DISTRIBUTION.md).

```bash
source "$SCRIPT_DIR/lib/sf-bootstrap.sh" && sf_bootstrap "$PROJECT_ROOT"
source "$SF_HOME/Bash/sf-load.sh" && sf_load heartbeat
```

## Struktur

```text
Script-Framework/
 ├── VERSION                 aktuelle Version (SemVer)
 ├── Bash/
 │    ├── lib/               Module lib_<name>.sh
 │    ├── bootstrap/         sf-bootstrap.sh (wird in Projekte kopiert)
 │    ├── sf-load.sh         Modul-Loader und Versionsprüfung
 │    ├── bin/               sf, Generatoren, update.sh
 │    └── tests/             Modul- und Bootstrap-Tests
 ├── Templates/              Kopfzeilen-Vorlage
 └── docs/                   Entwicklung, CI/CD, Verteilung
```

PowerShell- und Batch-Module folgen nach demselben Muster.

## Lizenz

MIT – siehe [LICENSE](./LICENSE).
