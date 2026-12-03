# Changelog

Alle relevanten Änderungen. Versionen folgen [SemVer](https://semver.org/lang/de/).

## Unreleased

### Geändert
- Doku an den tatsächlichen Stand angepasst: `CI_CD.md` neu (nur GitHub Actions, Release-Workflow,
  Supply-Chain-Regeln, SHA-256), `Bash/ReadMe.md` Struktur aktualisiert, `DEVELOPMENT_GUIDE.md` mit
  Modulregel „allein ladbar“ und Release-Schritt, tote Links auf nicht veröffentlichte Dateien entfernt,
  Evidence als privat gekennzeichnet.
- `make release` prüft VERSION, CHANGELOG und alle Prüfstufen und nennt die Release-Schritte
  (erzeugt keinen Changelog aus dem Git-Log mehr).

## 1.1.0 – 2026-12-03

### Neu
- Modul `lib_heartbeat.sh`: Healthchecks-Pings `lib_heartbeat_start`, `_success`, `_fail`,
  `_log`, `_exit <rc>` und Befehls-Wrapper `lib_heartbeat_run`; Konfiguration per
  `HEARTBEAT_URL` oder Ping-Key + Slug; Run-ID für Laufzeitmessung, Body-Limit,
  Logauszug bei Fehlern, `DRY_RUN`. Ping-Fehler sind nie fatal. Allein ladbar.
- Sicherheit: Body über stdin (kein `@datei`-Upload), UUID in Meldungen maskiert,
  `http://` nur für localhost oder mit `HEARTBEAT_ALLOW_INSECURE=1`.
- Test `test_heartbeat.sh` (23 Prüfungen) gegen lokalen HTTP-Test-Server; Gegenproben
  bestätigen, dass Datei-Upload, unmaskierte UUID und wechselnde Run-ID erkannt werden.

## 1.0.0 – 2026-12-03

### Neu
- Verteilung über versionierte Releases: Release-Workflow (Tag `vX.Y.Z` → Prüfungen →
  `script-framework-X.Y.Z.tar.gz` + `.sha256`), reproduzierbares `make dist`, `make verify-version`.
- `Bash/bootstrap/sf-bootstrap.sh` (Bootstrap v1): installiert die in `.script-framework`
  gepinnte Version nach `/usr/local/lib/kns/script-framework/<version>/`; HTTPS-only,
  SHA-256-Prüfung, Archivprüfung (keine Links/`..`), root-eigene Installation, sudo nur
  für die Installation, Offline-Quelle über `SF_SOURCE`.
- `Bash/sf-load.sh`: `sf_load <modul>|all`, `sf_require_version`, `sf_version_compare`;
  verweigert das Laden als root aus unsicheren Pfaden.
- `Bash/bin/sf`: `install`, `pin`, `list`, `check`, `remove`, `version`.
- Test `Bash/tests/test_bootstrap.sh` (27 Prüfungen inkl. manipulierter Archive).
- `docs/DISTRIBUTION.md`: Release-Ablauf, Nutzung in Projekten, Modulregeln.

### Geändert
- CI: `actions/checkout` v7.0.1 (gepinnt); v4.2.2 unterstützte das SHA-256-Repository nicht,
  v7 per Prüf-Workflow nachgewiesen. Dependabot hält gepinnte Actions aktuell.
- CI: ShellCheck und yamllint auf feste Versionen gepinnt (0.11.0.1 / 1.38.0); begründete
  Ausnahme in `test_send_mail.sh` um den neuen ShellCheck-Code SC2329 ergänzt.
- CI läuft auf `main` (vorher `master`, griff im neuen Repo nie); Actions auf Commit-SHAs
  gepinnt, `upload-artifact` v4, `setup-python` v5 ohne pip-Cache.
- `make lint`: ShellCheck-Befunde in `lib/`, `bin/`, `tests/` werden nicht mehr durch die
  Hook-Prüfung überdeckt; neue Dateien werden mitgeprüft.
- ReadMe: widersprüchlichen Lizenzhinweis „Interne Nutzung“ entfernt, Struktur aktualisiert.

## Ausgangsstand – 2026-12-03

- Öffentlicher Ausgangsstand (Bash-Module, Tests, Makefile, GitHub-Actions-CI), Lizenz MIT.
- Ordner `BASH`/`BATCH` in `Bash`/`Batch` umbenannt.
- Die vorherige, nicht öffentliche Historie (bis `af8cd1c`, 2026-04-01) ist privat archiviert.
