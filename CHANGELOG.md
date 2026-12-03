# Changelog

Alle relevanten Änderungen. Versionen folgen [SemVer](https://semver.org/lang/de/).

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
- CI: eigener Checkout-Schritt für das SHA-256-Repository (`actions/checkout` unterstützt
  nur SHA-1).
- CI: Wächter-Workflow `probe-checkout-sha256.yml` prüft monatlich, ob `actions/checkout`
  SHA-256 unterstützt, und legt dann ein Issue an.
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
