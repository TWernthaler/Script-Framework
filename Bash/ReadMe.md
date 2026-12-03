# Script-Framework – Bash

Dieses Verzeichnis enthält das Bash-Framework.

---

## Module

Alle Module liegen unter `lib/` und sind alphabetisch sortiert:

| Modul               | Hauptfunktion           | Zweck                                          |
|---------------------|-------------------------|------------------------------------------------|
| lib_load_env.sh     | `lib_load_env()`        | Skript-spezifische .env.<name> laden + Pflicht-Defaults setzen |
| lib_cli_parse.sh    | `lib_cli_parse()`       | CLI‑Parser (--help, --version, --dry-run, …)   |
| lib_health_check.sh | `lib_health_check()`    | CPU, RAM, Disk, Netzwerk, DNS, Paketintegrität |
| lib_heartbeat.sh    | `lib_heartbeat()` u. a. | Healthchecks-Pings (Start, Erfolg, Fehler, Exit-Code, Befehls-Wrapper) |
| lib_json_log.sh     | `lib_json_log()`        | JSON‑Logging für SIEM                          |
| lib_log.sh          | `lib_log_info()` u. a.  | Terminal‑Logging + Logfile‑Logging             |
| lib_send_mail.sh    | `lib_send_mail()`       | E‑Mail‑Benachrichtigung                        |
| lib_rotate_logs.sh  | `lib_rotate_logs()`     | Log‑Rotation                                   |
| lib_self_update.sh  | `lib_self_update()`     | Self‑Update aus Git                            |
| lib_sysinfo.sh      | `lib_sysinfo()`         | Systeminformationen                            |
| lib_perform_update.sh | `lib_perform_update()` | Plattformneutrale Update‑Engine               |
| lib_utils.sh        | `lib_is_true()` u. a.   | Hilfsfunktionen (lib_is_true, lib_run_cmd)     |
| lib_version.sh      | `lib_get_version()` u. a. | Git‑Versionierung                            |

---

## Heartbeat (Healthchecks)

`lib_heartbeat.sh` meldet geplante Jobs an eine Healthchecks-Instanz (Totmannschalter).
Allein ladbar (`sf_load heartbeat`); Ping-Fehler brechen den Job nie ab.

```bash
export HEARTBEAT_URL="https://healthchecks.example.com/ping/<uuid>"   # oder BASE_URL + PING_KEY + SLUG
lib_heartbeat_start
if mein_job; then lib_heartbeat_success "fertig"; else lib_heartbeat_fail "Job fehlgeschlagen"; fi

lib_heartbeat_run mein-job.sh --arg      # Kurzform: Start, Ausführung, Exit-Code-Ping, gibt rc zurück
```

| Variable | Bedeutung |
|:--|:--|
| `HEARTBEAT_URL` | Ping-URL eines Checks |
| `HEARTBEAT_BASE_URL`, `HEARTBEAT_PING_KEY`, `HEARTBEAT_SLUG` | Alternative per Projekt-Ping-Key und Slug |
| `HEARTBEAT_TIMEOUT`, `HEARTBEAT_RETRIES` | je Versuch Sekunden (10) und Wiederholungen (3) |
| `HEARTBEAT_BODY_LIMIT` | max. Zeichen im Body (20000) |
| `HEARTBEAT_LOG_FILE`, `HEARTBEAT_LOG_LINES` | Logauszug für Fehler-Pings (Standard `LOG_FILE`, 40 Zeilen) |
| `HEARTBEAT_ALLOW_INSECURE` | `1` erlaubt `http://` außerhalb von localhost |
| `DRY_RUN` | `1` sendet nichts |

Sicherheit: Der Body wird über stdin an curl übergeben (ein Body wie `@/etc/shadow` wird
nicht als Datei hochgeladen); die Check-UUID erscheint in Meldungen nur als `<redacted>`.

## Env-Konzept (Pflicht-Variablen)

Pflicht-Variablen:

```text
DEBUG
DRY_RUN
QUIET
MAIL_ENABLED
MAIL_TO
MAIL_ON_SUCCESS
LOG_DIR
LOG_RETENTION_DAYS
```

Priorität (hoch nach niedrig):

1. Skript-spezifische Datei `.env.<scriptname>` im selben Verzeichnis wie das Skript
2. Global gesetzte Variablen (z. B. via direnv `~/.env`)
3. Fallback-Defaults im Modul `lib_load_env.sh`

Beispiel:

```text
bin/update.sh -> bin/.env.update
```

Hinweise:

- Unverschluesselte `.env.*`-Dateien sind im `.gitignore` ausgeschlossen.
- Nicht jede Pflicht-Variable ist in jedem Modul fachlich relevant; sie wird nur dort ausgewertet, wo sinnvoll.
- `STRICT_MODE` ist bewusst keine Pflicht-Variable, sondern ein optionaler projektinterner Runtime-Schalter.

Optionaler Härtungsmodus für kritische Skripte:

```bash
STRICT_MODE=1 ./bin/update.sh --dry-run
```

Wenn aktiviert, verwenden die Skripte `set -euo pipefail`.

---

## TISAX-Compliance (Bash)

### Verbindliche Mindestanforderungen

1. Skriptqualität
    - Jede Änderung durchläuft Syntax-Check, Linting und Tests.
    - Pflichtlauf lokal vor Push: `make syntax`, `make lint`, `make test`.

2. Änderungsnachweis
    - Jede fachliche Änderung wird als separater RestorePoint (Git-Commit) dokumentiert.
    - Commit-Meldungen müssen Zweck und Umfang der Änderung klar beschreiben.

3. Konfigurationssicherheit
    - Pflicht-Env-Variablen sind definiert und robust behandelt.
    - Skript-spezifische Overrides sind zulässig; unsichere Klartext-`.env.*` bleiben ausgeschlossen.

4. Operational Hardening
    - Optionaler Härtungsmodus via `STRICT_MODE=1` für kritische Ausführungspfade.
    - Fehlerbehandlung, Logging und DRY_RUN sind konsistent implementiert.

5. Automatisierte Eintrittskontrolle
    - `.githooks/pre-commit` blockiert fehlerhafte oder unsichere Commits.
    - `.githooks/pre-push` blockiert Pushes bei fehlgeschlagenem Lint/Test.

### Audit-Checkliste (kurz)

- `make -C Bash install-hooks` wurde im Clone ausgeführt.
- `make -C Bash lint` ist grün.
- `make -C Bash test` ist grün.
- CI-Lauf für Branch/Pull Request ist grün.
- Keine unverschlüsselte `.env.*`-Datei im Repository.

---

## Bash-Skript

Unter `bin/*.sh` findest du alle Skripte, die das Framework nutzen.

| Skript                | Zweck                                             |
|-----------------------|---------------------------------------------------|
| update.sh             | Plattformneutrales System-Update (Bash-Framework) |
| generate-changelog.sh | Automatische Changelog‑Erstellung                 |
| generate-all-tests.sh | Automatische Test-Erstellung für alle Module      |
| new-module.sh         | Generator für neue Module                         |
| new-script.sh         | Generator für neue Skripte                        |
| new-test.sh           | Generator für neue Tests                          |

Alle Skripte sind mit TISAX‑Header und main()‑Pattern.

---

## Versionierung

Versionen werden über Git-Tags gesteuert:

`git tag -a v1.0.0 -m "Release"`

Zugriff im Code via:

```bash
lib_get_version   # liefert SemVer aus Git-Tags
lib_get_commit    # liefert den Commit-Hash
```

---

## Generatoren

Die Generator-Skripte erwarten den fachlichen Namen ohne `lib_`-Prefix und ohne `.sh`-Suffix.

Beispiele:

```bash
./bin/new-module.sh read_env
./bin/new-script.sh backup
./bin/new-test.sh read_env
```

Ergebnis:

```text
lib/lib_read_env.sh
bin/backup.sh
tests/test_read_env.sh
Funktion: lib_read_env()
```

Wenn versehentlich ein Name mit Prefix oder Suffix uebergeben wird, zum Beispiel `lib_read_env`, `lib_read_env.sh` oder `backup.sh`, normalisieren die Generatoren den Namen automatisch.

---

## Changelog

Automatisch generierbar:

`make changelog`

---

## Framework-Infrastruktur

### Makefile

#### `make version`
Zeigt die aktuelle Git‑Version (Tag oder Commit).

#### `make changelog`
Erzeugt automatisch die Datei `CHANGELOG.md`.

#### `make release`
Bereitet ein Release vor und erinnert an das Tagging.

#### `make syntax`
Prüft alle Bash‑Skripte auf Syntaxfehler.

#### `make test`
Führt alle Modul‑Tests über den Test‑Runner aus.

#### `make lint`
Führt ShellCheck für alle Bash-Skripte und yamllint für alle YAML-Dateien aus.
Nutzung vor jedem Commit empfohlen (wird auch automatisch vom pre-commit Hook ausgeführt).

#### `make install-hooks`
Aktiviert versionierte Git-Hooks aus `.githooks/` über `core.hooksPath`.

#### `make generate-tests`
Erzeugt fehlende Testdateien für alle Module über `bin/generate-all-tests.sh`.

### Git-Hooks

Git-Hooks werden aus dem Repo-Verzeichnis `.githooks/` genutzt.
Aktivierung einmalig pro Clone:

```bash
make -C Bash install-hooks
```

`.githooks/pre-commit` – wird bei jedem `git commit` automatisch ausgeführt:
1. Bash-Syntax aller geänderten `.sh`-Dateien
2. ShellCheck aller geänderten `.sh`-Dateien (wenn shellcheck installiert)
3. yamllint aller geänderten `.yml`-Dateien (wenn yamllint installiert)
4. Sicherheitsschutz: blockiert unverschlüsselte `.env.*`-Dateien im Commit

`.githooks/pre-push` – führt `make lint` und `make test` aus, bevor gepusht wird.

`.githooks/post-commit` – aktualisiert `CHANGELOG.md` nach jedem Commit.

### TISAX-Header-Template

`Templates/SCRIPT_HEADER_TISAX.txt`

### ReadMe.md (Root)

Framework-Übersicht

### ReadMe.md (Bash)

Dokumentation der Bash-Sektion

### Evidence (privat)

Auditierbare Nachweisablage (TISAX) mit standardisierter Struktur. Sie wird in einem
separaten, nicht öffentlichen Repository geführt und ist nicht Teil dieses Repositories:

- `Evidence/01-quality-gates/`
- `Evidence/02-change-traceability/`
- `Evidence/03-config-security/`
- `Evidence/04-ci-runs/`
- `Evidence/05-deviations/`

---

## Vollständige Bash-Framework-Struktur

```text
Script-Framework/
 ├── VERSION                       aktuelle Version (SemVer)
 ├── CHANGELOG.md                  gepflegter Changelog (Release-Notizen)
 ├── LICENSE                       MIT
 ├── ReadMe.md
 ├── docs/
 │   ├── DISTRIBUTION.md           Release-Ablauf, Nutzung in Projekten, Modulregeln
 │   └── development/              DEVELOPMENT_GUIDE.md, CI_CD.md
 ├── Templates/
 │   └── SCRIPT_HEADER_TISAX.txt
 ├── .github/
 │   ├── workflows/                bash-framework.yml (CI), release.yml (Release)
 │   └── dependabot.yml
 └── Bash/
     ├── Makefile                  syntax, lint, test, dist, verify-version, …
     ├── ReadMe.md
     ├── sf-load.sh                Modul-Loader, sf_require_version
     ├── bootstrap/
     │   └── sf-bootstrap.sh       wird in Projekte kopiert (Bootstrap v1)
     ├── bin/
     │   ├── sf                    install, pin, list, check, remove
     │   ├── update.sh
     │   ├── generate-changelog.sh
     │   ├── generate-all-tests.sh
     │   ├── new-module.sh
     │   ├── new-script.sh
     │   └── new-test.sh
     ├── lib/                      lib_cli_parse, lib_health_check, lib_heartbeat, lib_json_log,
     │                             lib_load_env, lib_log, lib_perform_update, lib_rotate_logs,
     │                             lib_self_update, lib_send_mail, lib_sysinfo, lib_utils, lib_version
     └── tests/                    test_<modul>.sh, test_bootstrap.sh, test-runner.sh
```

PowerShell- und Batch-Module sind geplant und folgen demselben Aufbau. Die frühere
interne Struktur mit `Evidence/` ist nicht Teil des öffentlichen Repositories.

---

## Fazit

Das Framework ist jetzt:
- vollständig modular
- vollständig dokumentiert
- vollständig versioniert
- vollständig TISAX‑konform
- vollständig einsatzbereit

Das Framework ermöglicht ab sofort:
- neue Skripte auf Basis des Frameworks erstellen
- Module wiederverwenden
- Releases taggen
- Changelogs generieren
- Updates automatisieren
- Logs zentralisieren (auch JSON für SIEM)
- das Framework selbst aktualisieren (Self‑Update)

---
