# Verteilung und Versionierung

Das Script-Framework wird an **einer** Stelle gepflegt, getestet und als Release
veröffentlicht. Projekte kopieren keine Module mehr, sondern legen fest, welche
Version sie brauchen; diese Version wird auf dem Host installiert.

## Überblick

```text
Fix/Feature ──► CI (Syntax, Lint, Tests) ──► Tag vX.Y.Z ──► Release-Workflow
                                                          ├─ script-framework-X.Y.Z.tar.gz
                                                          └─ script-framework-X.Y.Z.tar.gz.sha256
Projekt: .script-framework (Version + SHA-256) ──► init.sh ──► sf-bootstrap.sh
      ──► /usr/local/lib/kns/script-framework/X.Y.Z/ (root, 644/755) ──► sf_load <modul>
```

## Versionierung

- [SemVer](https://semver.org/lang/de/): `MAJOR.MINOR.PATCH`. Inkompatible API-Änderungen
  nur mit neuer Hauptversion; alte Funktionsnamen bleiben bis dahin als Aliase.
- Die Datei `VERSION` enthält die aktuelle Version; der Release-Tag `vX.Y.Z` muss
  dazu passen (`make -C Bash verify-version TAG=vX.Y.Z`).
- Nur getaggte Releases werden verteilt, nie ein Branch oder „latest“.

## Release erstellen

1. `VERSION` und `CHANGELOG.md` anpassen, committen, auf `main` pushen (CI muss grün sein).
2. Tag setzen und pushen:

   ```sh
   git tag -a v1.2.0 -m "Release 1.2.0"
   git push origin v1.2.0
   ```

3. Der Workflow `.github/workflows/release.yml` prüft Tag und VERSION, führt alle
   Prüfungen aus, baut das Archiv (`make -C Bash dist`) und veröffentlicht es mit
   SHA-256-Datei. Die Release-Notizen enthalten den fertigen Pin.

`make dist` ist reproduzierbar: Derselbe Commit ergibt dasselbe Archiv und dieselbe
Prüfsumme (`git archive` + `gzip -n`). Damit lässt sich ein veröffentlichtes Release
lokal nachprüfen: `make -C Bash dist REF=v1.2.0`.

## Nutzung in einem Projekt

### 1. Pin anlegen

```sh
sf pin 1.2.0 /pfad/zum/projekt     # schreibt <projekt>/.script-framework
```

```sh
# .script-framework (versioniert im Projekt)
SCRIPT_FRAMEWORK_VERSION=1.2.0
SCRIPT_FRAMEWORK_SHA256=<64 Hex-Zeichen>
```

Die Prüfsumme ist der Vertrauensanker: Sie wird beim Pinnen aus dem Release übernommen
und per Commit/Review im Projekt bestätigt. Danach wird jedes heruntergeladene Archiv
dagegen geprüft. Ein verschobener Tag oder ein manipuliertes Release führt zum Abbruch.

### 2. Bootstrap ins Projekt kopieren

`Bash/bootstrap/sf-bootstrap.sh` nach `scripts/lib/sf-bootstrap.sh` kopieren. Das ist die
**einzige** kopierte Datei; sie ist klein, hat eine eigene Versionsnummer
(`SF_BOOTSTRAP_VERSION`) und ändert sich selten. `sf check` meldet veraltete Kopien.

### 3. In `init.sh` verwenden

```bash
# shellcheck source=lib/sf-bootstrap.sh
source "$SCRIPT_DIR/lib/sf-bootstrap.sh"
sf_bootstrap "$PROJECT_ROOT"            # installiert bei Bedarf, setzt SF_HOME/SF_VERSION
# shellcheck source=/dev/null
source "$SF_HOME/Bash/sf-load.sh"
sf_load heartbeat                       # oder: sf_load all
```

### Host-Skripte ohne `init.sh` (z. B. Cron, systemd)

Version per Ansible oder `sf install` bereitstellen und direkt laden:

```bash
SF_HOME=/usr/local/lib/kns/script-framework/1.2.0
source "$SF_HOME/Bash/sf-load.sh" && sf_require_version ">=1.2.0" "<2.0.0" && sf_load heartbeat
```

## Installation auf dem Host

| Aspekt | Verhalten |
|:--|:--|
| Ziel | `$SF_PREFIX/<version>/`, Standard `/usr/local/lib/kns/script-framework/<version>/` |
| Mehrere Versionen | nebeneinander; jedes Projekt lädt seine gepinnte Version |
| Rechte | Besitzer root, für Gruppe/andere nicht beschreibbar |
| sudo | nur für den Installationsschritt; ohne sudo Abbruch mit Hinweis (`SF_NO_SUDO=1` erzwingt das) |
| Quelle | `SF_SOURCE`: GitHub-Releases (nur HTTPS) oder ein lokales Verzeichnis/Spiegel für Hosts ohne Internet |
| Prüfungen | SHA-256 gegen den Pin; Archiv darf nur Dateien/Verzeichnisse unter `script-framework-<version>/` enthalten (keine Links, kein `..`) |
| Ausführung als root | `sf_bootstrap` und `sf_load` laden nur aus root-eigenen, schreibgeschützten Pfaden |
| Marker | `<version>/.sf-install` mit Version, SHA-256, Zeitpunkt, Quelle |

## Werkzeug `sf`

| Befehl | Zweck |
|:--|:--|
| `sf install <version> <sha256>` / `sf install --pin <datei>` | Version installieren |
| `sf pin <version> [projekt...]` | Pin mit veröffentlichter Prüfsumme schreiben (Update über viele Repos) |
| `sf list` | installierte Versionen |
| `sf check [--offline] [projekt...]` | Pin vorhanden? installiert? Prüfsumme passt? Update verfügbar? Bootstrap-Kopie aktuell? |
| `sf remove <version>` | Version entfernen |

## Sicherheitslücke beheben

1. Fix im Framework, Test ergänzen, PATCH-Release taggen (z. B. `v1.2.1`).
2. In allen Projekten: `sf pin 1.2.1 <repo...>`, committen; `init.sh` installiert beim nächsten Lauf.
3. Hosts ohne Projekt-`init.sh`: per Ansible `sf install` ausrollen.
4. `sf check` auf Hosts und in Repos zeigt, wo noch alte Stände verwendet werden.

## Modulregeln

- Ein Modul pro Datei `Bash/lib/lib_<name>.sh`, Funktionen mit Präfix `lib_`.
- Jedes neue Modul muss **allein ladbar** sein (`sf_load <name>`): Framework-Funktionen wie
  `lib_log_*` oder `lib_load_env` werden genutzt, wenn vorhanden, sind aber keine Voraussetzung.
- Jedes Modul hat einen Test unter `Bash/tests/test_<name>.sh`.
- Keine Netzwerkzugriffe oder Schreibzugriffe außerhalb der übergebenen Pfade ohne
  ausdrücklichen Aufruf; `DRY_RUN` wird respektiert.
