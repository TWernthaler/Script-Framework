#!/usr/bin/env bash
# =============================================================================
#  Test:          test_bootstrap.sh
#  Purpose:       Tests für bootstrap/sf-bootstrap.sh, sf-load.sh und bin/sf
#                 (Installation, Prüfsumme, Archivprüfung, Pins, Versionen)
#
#  Author:        Thomas Wernthaler
#  Created:       2026-12-03
# =============================================================================

set -uo pipefail

_SCRIPT_DIR_="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
_FRAMEWORK_ROOT_="$(realpath "$_SCRIPT_DIR_/..")"

echo "Starte Test für bootstrap/sf-bootstrap.sh, sf-load.sh und bin/sf"

tmp="$(mktemp -d)"
trap 'chmod -R u+w "$tmp" 2>/dev/null; rm -rf "$tmp"' EXIT
failures=0

pass() { echo "✔ $*"; }
fail() { echo "✘ $*"; failures=$((failures + 1)); }
expect_ok() { local d="$1"; shift; if "$@" >"$tmp/out" 2>&1; then pass "$d"; else fail "$d"; sed 's/^/    /' "$tmp/out"; fi; }
expect_fail() { local d="$1"; shift; if "$@" >"$tmp/out" 2>&1; then fail "$d (unexpected success)"; else pass "$d"; fi; }

# --- Fake-Release 9.9.9 bauen -------------------------------------------------
release="$tmp/release"
mkdir -p "$release" "$tmp/build/script-framework-9.9.9/Bash/lib"
printf '9.9.9\n' > "$tmp/build/script-framework-9.9.9/VERSION"
cp "$_FRAMEWORK_ROOT_/sf-load.sh" "$tmp/build/script-framework-9.9.9/Bash/sf-load.sh"
printf 'lib_dummy() { echo dummy-ok; }\n' > "$tmp/build/script-framework-9.9.9/Bash/lib/lib_dummy.sh"
tar -czf "$release/script-framework-9.9.9.tar.gz" -C "$tmp/build" script-framework-9.9.9
(cd "$release" && sha256sum script-framework-9.9.9.tar.gz > script-framework-9.9.9.tar.gz.sha256)
good_sha="$(cut -d' ' -f1 "$release/script-framework-9.9.9.tar.gz.sha256")"

export SF_PREFIX="$tmp/prefix" SF_SOURCE="$release" SF_NO_SUDO=1
project="$tmp/project"
mkdir -p "$project"
printf 'SCRIPT_FRAMEWORK_VERSION=9.9.9\nSCRIPT_FRAMEWORK_SHA256=%s\n' "$good_sha" > "$project/.script-framework"

run_bootstrap() {
    # shellcheck source=../bootstrap/sf-bootstrap.sh
    source "$_FRAMEWORK_ROOT_/bootstrap/sf-bootstrap.sh"
    sf_bootstrap "$1" || return 1
    # shellcheck source=../sf-load.sh
    source "$SF_HOME/Bash/sf-load.sh"
    sf_load dummy || return 1
    [[ "$(lib_dummy)" == "dummy-ok" && "$SF_VERSION" == "9.9.9" ]]
}

# 1. Erstinstallation aus lokaler Quelle, Modul laden
expect_ok "Bootstrap installiert die gepinnte Version und lädt Module" bash -c "$(declare -f run_bootstrap); _FRAMEWORK_ROOT_='$_FRAMEWORK_ROOT_'; run_bootstrap '$project'"
if [[ -f "$SF_PREFIX/9.9.9/.sf-install" ]] && grep -qx "sha256=$good_sha" "$SF_PREFIX/9.9.9/.sf-install"; then pass "Installationsmarker mit Prüfsumme vorhanden"; else fail "Installationsmarker fehlt"; fi
if [[ -z "$(find "$SF_PREFIX/9.9.9" -perm /022 -print -quit)" ]]; then pass "Installation ist für Gruppe/andere schreibgeschützt"; else fail "Installation ist fremd beschreibbar"; fi

# 2. Bereits installiert: keine Quelle nötig
expect_ok "Zweiter Lauf braucht keinen Download" env SF_SOURCE="$tmp/does-not-exist" bash -c "$(declare -f run_bootstrap); _FRAMEWORK_ROOT_='$_FRAMEWORK_ROOT_'; run_bootstrap '$project'"

# 3. Falsche Prüfsumme im Pin -> Abbruch, nichts installiert
mkdir -p "$tmp/p-badsha"
printf 'SCRIPT_FRAMEWORK_VERSION=9.9.8\nSCRIPT_FRAMEWORK_SHA256=%064d\n' 0 > "$tmp/p-badsha/.script-framework"
cp "$release/script-framework-9.9.9.tar.gz" "$release/script-framework-9.9.8.tar.gz"
expect_fail "Prüfsummenfehler bricht ab" bash -c "source '$_FRAMEWORK_ROOT_/bootstrap/sf-bootstrap.sh'; sf_bootstrap '$tmp/p-badsha'"
if [[ ! -e "$SF_PREFIX/9.9.8" ]]; then pass "Bei Prüfsummenfehler wird nichts installiert"; else fail "Teilinstallation nach Prüfsummenfehler"; fi

# 4. Vorhandene Version mit anderer Prüfsumme -> Abbruch
printf 'SCRIPT_FRAMEWORK_VERSION=9.9.9\nSCRIPT_FRAMEWORK_SHA256=%064d\n' 1 > "$tmp/p-badsha/.script-framework"
expect_fail "Installierte Version mit abweichender Prüfsumme wird abgelehnt" bash -c "source '$_FRAMEWORK_ROOT_/bootstrap/sf-bootstrap.sh'; sf_bootstrap '$tmp/p-badsha'"

# 5. Bösartige Archive: '..'-Pfad, Symlink, falsches Präfix
make_evil() {
    python3 - "$1" "$2" <<'PY'
import io, sys, tarfile
path, kind = sys.argv[1], sys.argv[2]
with tarfile.open(path, "w:gz") as t:
    def add(name, data=b"x"):
        info = tarfile.TarInfo(name); info.size = len(data); t.addfile(info, io.BytesIO(data))
    add("script-framework-7.7.7/VERSION", b"7.7.7\n")
    if kind == "dotdot":
        add("script-framework-7.7.7/../../evil.sh")
    elif kind == "symlink":
        info = tarfile.TarInfo("script-framework-7.7.7/link"); info.type = tarfile.SYMTYPE; info.linkname = "/etc/passwd"; t.addfile(info)
    elif kind == "prefix":
        add("other-dir/evil.sh")
PY
}
for kind in dotdot symlink prefix; do
    mkdir -p "$tmp/evil-$kind"
    make_evil "$tmp/evil-$kind/script-framework-7.7.7.tar.gz" "$kind"
    sha="$(sha256sum "$tmp/evil-$kind/script-framework-7.7.7.tar.gz" | cut -d' ' -f1)"
    printf 'SCRIPT_FRAMEWORK_VERSION=7.7.7\nSCRIPT_FRAMEWORK_SHA256=%s\n' "$sha" > "$tmp/evil-$kind/.script-framework"
    expect_fail "Archiv mit $kind wird trotz passender Prüfsumme abgelehnt" \
        env SF_SOURCE="$tmp/evil-$kind" bash -c "source '$_FRAMEWORK_ROOT_/bootstrap/sf-bootstrap.sh'; sf_bootstrap '$tmp/evil-$kind'"
done
if [[ ! -e "$SF_PREFIX/7.7.7" && ! -e "$tmp/evil.sh" ]]; then pass "Keine Dateien aus bösartigen Archiven installiert"; else fail "Bösartiges Archiv hinterließ Dateien"; fi

# 6. Ungültige Pins und unsichere Quellen
printf 'SCRIPT_FRAMEWORK_VERSION=latest\nSCRIPT_FRAMEWORK_SHA256=%s\n' "$good_sha" > "$tmp/pin-latest"
expect_fail "Pin 'latest' wird abgelehnt" bash -c "source '$_FRAMEWORK_ROOT_/bootstrap/sf-bootstrap.sh'; sf_read_pin '$tmp/pin-latest'"
printf 'SCRIPT_FRAMEWORK_VERSION=1.0.0\n' > "$tmp/pin-nosha"
expect_fail "Pin ohne Prüfsumme wird abgelehnt" bash -c "source '$_FRAMEWORK_ROOT_/bootstrap/sf-bootstrap.sh'; sf_read_pin '$tmp/pin-nosha'"
printf 'SCRIPT_FRAMEWORK_VERSION=6.6.6\nSCRIPT_FRAMEWORK_SHA256=%s\n' "$good_sha" > "$tmp/p-http.pin"
expect_fail "http:// als Quelle wird abgelehnt" env SF_SOURCE="http://example.invalid" bash -c "source '$_FRAMEWORK_ROOT_/bootstrap/sf-bootstrap.sh'; sf_read_pin '$tmp/p-http.pin' && sf_install 6.6.6 '$good_sha'"

# 7. Sicherheitsprüfung für root-Nutzung erkennt nicht-root-eigene Pfade
expect_fail "Nicht root-eigene Installation gilt als unsicher" bash -c "source '$_FRAMEWORK_ROOT_/bootstrap/sf-bootstrap.sh'; _sf_secure_path '$SF_PREFIX/9.9.9'"

# 8. Versionsanforderungen
check_versions() {
    # shellcheck source=../sf-load.sh
    SF_HOME="$SF_PREFIX/9.9.9" source "$_FRAMEWORK_ROOT_/sf-load.sh"
    sf_require_version ">=9.0.0" "<10.0.0" && sf_require_version "=9.9.9" \
        && ! sf_require_version ">=10.0.0" 2>/dev/null && ! sf_require_version "<9.9.9" 2>/dev/null \
        && [[ "$(sf_version_compare 1.10.0 1.9.9)" == "1" && "$(sf_version_compare 2.0.0 2.0.0)" == "0" ]]
}
expect_ok "sf_require_version und sf_version_compare" bash -c "$(declare -f check_versions); _FRAMEWORK_ROOT_='$_FRAMEWORK_ROOT_'; SF_PREFIX='$SF_PREFIX'; check_versions"
expect_fail "Unbekanntes Modul wird gemeldet" bash -c "SF_HOME='$SF_PREFIX/9.9.9'; source '$_FRAMEWORK_ROOT_/sf-load.sh'; sf_load gibtesnicht"
expect_fail "Ungültiger Modulname wird abgelehnt" bash -c "SF_HOME='$SF_PREFIX/9.9.9'; source '$_FRAMEWORK_ROOT_/sf-load.sh'; sf_load '../x'"

# 9. CLI: pin, check, list, remove
sf="$_FRAMEWORK_ROOT_/bin/sf"
mkdir -p "$tmp/cli-project/scripts/lib"
expect_ok "sf pin schreibt .script-framework mit veröffentlichter Prüfsumme" "$sf" pin 9.9.9 "$tmp/cli-project"
if grep -qx "SCRIPT_FRAMEWORK_SHA256=$good_sha" "$tmp/cli-project/.script-framework"; then pass "Pin enthält korrekte Prüfsumme"; else fail "Pin-Prüfsumme falsch"; fi
expect_ok "sf check meldet installierte Version" "$sf" check --offline "$tmp/cli-project"
if grep -q "installed" "$tmp/out"; then pass "sf check: Status 'installed'"; else fail "sf check: Status fehlt"; fi
printf 'SF_BOOTSTRAP_VERSION=0\n' > "$tmp/cli-project/scripts/lib/sf-bootstrap.sh"
expect_fail "sf check erkennt veraltete Bootstrap-Kopie" "$sf" check --offline "$tmp/cli-project"
expect_ok "sf list zeigt Installation" "$sf" list
if grep -q "^9.9.9" "$tmp/out"; then pass "sf list enthält 9.9.9"; else fail "sf list ohne 9.9.9"; fi
expect_ok "sf remove entfernt Version" "$sf" remove 9.9.9
if [[ ! -e "$SF_PREFIX/9.9.9" ]]; then pass "Version entfernt"; else fail "Version noch vorhanden"; fi

if (( failures > 0 )); then
    echo "✘ $failures Prüfung(en) fehlgeschlagen"
    exit 1
fi
echo "✔ Alle Bootstrap-Prüfungen bestanden"
