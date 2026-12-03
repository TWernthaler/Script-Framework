# CI/CD

**Stand:** 2026-12-03 (v1.1.0)

## Überblick

Das öffentliche Repository nutzt ausschließlich **GitHub Actions**. Die frühere Strategie
„drei Plattformen mit Parität“ (Azure Pipelines, GitHub Actions, GitLab CI) ist für dieses
Repository abgelöst; die Azure- und GitLab-Definitionen liegen in der privat archivierten
Vorgängerhistorie und können bei Bedarf nach demselben Muster wieder ergänzt werden.

| Workflow | Auslöser | Zweck |
|:--|:--|:--|
| `.github/workflows/bash-framework.yml` | Push/PR auf `main` | Syntax, Lint, Tests, Probe-Build des Release-Archivs, Changelog-Artefakt |
| `.github/workflows/release.yml` | Tag `vX.Y.Z` | Tag gegen `VERSION` prüfen, alle Prüfungen, Archiv + SHA-256 als GitHub-Release |
| `.github/dependabot.yml` | wöchentlich | Pull-Requests für Updates der gepinnten Actions |

## Prüfstufen

```text
Syntax (bash -n)  →  Lint (ShellCheck + yamllint)  →  Testdateien generieren  →  Tests  →  make dist (Probe)
```

| Stufe | Befehl lokal | Schlägt fehl, wenn |
|:--|:--|:--|
| Syntax | `make -C Bash syntax` | ein Skript (lib, bin, tests, bootstrap, sf-load, Hooks) Syntaxfehler hat |
| Lint | `make -C Bash lint` | ShellCheck- oder yamllint-Befunde vorliegen (alle Befunde, nicht nur die Hooks) |
| Tests | `make -C Bash test` | ein `tests/test_*.sh` mit Exit-Code ≠ 0 endet |
| Release-Archiv | `make -C Bash verify-version dist` | `VERSION` ungültig ist oder das Archiv nicht gebaut werden kann |

Ausnahmen von ShellCheck-Regeln werden im Code begründet (`# shellcheck disable=SCxxxx  # Begründung`).

## Supply-Chain-Regeln

- **Actions auf Commit-SHA gepinnt** (Kommentar mit Versionsnummer); Dependabot schlägt Updates vor.
- **Lint-Werkzeuge mit festen Versionen** (`shellcheck-py==0.11.0.1`, `yamllint==1.38.0`), damit neue
  Releases die CI nicht unangekündigt brechen. Lokal mit denselben Versionen prüfen:

  ```sh
  python3 -m venv /tmp/ci-lint && /tmp/ci-lint/bin/pip install shellcheck-py==0.11.0.1 yamllint==1.38.0
  PATH="/tmp/ci-lint/bin:$PATH" make -C Bash lint
  ```

- **Minimale Rechte:** Workflows laufen mit `contents: read`; nur der Release-Job hat `contents: write`.

## Release-Ablauf

Siehe [DISTRIBUTION.md](../DISTRIBUTION.md#release-erstellen). Kurz: `VERSION` und `CHANGELOG.md`
anpassen → auf `main` pushen (CI grün) → `git tag -a vX.Y.Z` → `git push origin vX.Y.Z`.
Danach das veröffentlichte Archiv mit `make -C Bash dist REF=vX.Y.Z` lokal nachbauen und die
SHA-256 vergleichen (reproduzierbar).

## SHA-256-Repository und `actions/checkout`

Dieses Repository verwendet das Git-Objektformat **SHA-256** (nicht zu verwechseln mit
Commit-Signaturen). Zum Klonen ist Git ≥ 2.29 nötig; verteilt wird das Framework über
Release-Archive, Hosts brauchen dafür kein Git.

- `actions/checkout` **v4.2.2** legt lokal SHA-1 an und scheitert mit
  `fatal: mismatched algorithms: client sha1; server sha256`.
- `actions/checkout` **v7.0.1** erkennt das Format und initialisiert mit
  `git init --object-format=sha256`; nachgewiesen per Prüf-Workflow am 2026-12-03.
- Alle Workflows nutzen daher `actions/checkout` ≥ v7, auf Commit-SHA gepinnt.
  **Nicht auf ältere Hauptversionen zurückgehen.**

## Fehlersuche

| Symptom | Ursache / Lösung |
|:--|:--|
| Lint lokal grün, in der CI rot | andere ShellCheck-Version; lokal mit den gepinnten Versionen prüfen (siehe oben) |
| `mismatched algorithms` beim Checkout | `actions/checkout` < v7 verwendet |
| `Tag vX passt nicht zu VERSION` | `VERSION` vor dem Taggen anheben und committen |
| `Keine gültige VERSION in <ref>` bei `make dist` | `VERSION` ist im gewählten Stand nicht committet |
