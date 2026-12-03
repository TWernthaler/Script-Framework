#!/usr/bin/env bash
# =============================================================================
#  Script:        new-test.sh
#  Purpose:       Generator für neue Modul-Testskripte
#
#  Author:        Thomas Wernthaler
#  Maintainer:    Thomas Wernthaler
#
#  Version:       <automatisch über get_version()>
#  Commit:        <automatisch über get_commit()>
#  Status:        Stable
#
#  Created:       2026-03-30
#
#  Change Log:
#    1.0.0 (2026-03-30)  Initiale Version des Test-Generators
#
#  Compliance:
#    - TISAX-konforme Dokumentation
#    - Versionierung über Git-Tags
#    - Änderungsnachweise über Git-Log
# =============================================================================

_SCRIPT_DIR_="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
_FRAMEWORK_ROOT_="$(realpath "$_SCRIPT_DIR_/..")"
_TEST_DIR_="$_FRAMEWORK_ROOT_/tests"
_REPO_ROOT_="$(realpath "$_FRAMEWORK_ROOT_/..")"
_TEMPLATE_HEADER_="$_REPO_ROOT_/Templates/SCRIPT_HEADER_TISAX.txt"

if [[ "${STRICT_MODE:-0}" =~ ^(1|true|yes|on)$ ]]; then
  set -euo pipefail
fi

fail() {
  echo "Fehler: $*" >&2
  exit 1
}

normalize_test_name() {
  local raw_name="$1"
  local normalized_name="$raw_name"

  normalized_name="${normalized_name%.sh}"

  while [[ "$normalized_name" == lib_* ]]; do
    echo "Hinweis: Prefix 'lib_' wurde entfernt. Verwende kuenftig nur den Modulnamen ohne Prefix." >&2
    normalized_name="${normalized_name#lib_}"
  done

  [[ -n "$normalized_name" ]] || fail "Ungueltiger Modulname: '$raw_name'"
  [[ "$normalized_name" =~ ^[a-zA-Z0-9_]+$ ]] || fail "Ungueltiger Modulname: '$raw_name' (erlaubt: a-z, A-Z, 0-9, _)"

  printf '%s\n' "$normalized_name"
}

generate_test() {
  local name="$1"
  local test_file="$_TEST_DIR_/test_${name}.sh"
  local header

  [[ -f "$test_file" ]] && fail "Test existiert bereits: $test_file"

  if [[ "${DRY_RUN:-0}" == "1" ]] || [[ "${DRY_RUN:-0}" == "true" ]]; then
    echo "[DRY-RUN] Test generieren: $test_file"
    return
  fi

  if [[ -f "$_TEMPLATE_HEADER_" ]]; then
    header="$(cat "$_TEMPLATE_HEADER_")"
    header="${header//<scriptname>.sh/test_${name}.sh}"
    header="${header//<kurze Beschreibung>/Test fuer Modul lib_${name}.sh}"
    header="${header//<Name>/Thomas Wernthaler}"
    header="${header//<automatisch über get_version()>/N\/A (Testskript)}"
    header="${header//<automatisch über get_commit()>/N\/A (Testskript)}"
    header="${header//<Stable|Testing|Deprecated>/Testing}"
    header="${header//<YYYY-MM-DD>/$(date +%Y-%m-%d)}"
    header="${header//<Version> (<Datum>)  <Beschreibung>/1.0.0 ($(date +%Y-%m-%d))  Initialer Test}"
  else
    header=$(cat <<EOF
#!/usr/bin/env bash
# =============================================================================
#  Test:          test_${name}.sh
#  Purpose:       Test für Modul lib_${name}.sh
#
#  Author:        Thomas Wernthaler
#  Maintainer:    Thomas Wernthaler
#
#  Created:       $(date +%Y-%m-%d)
# =============================================================================
EOF
)
  fi

  cat > "$test_file" <<EOF
$header

_SCRIPT_DIR_="\$(cd "\$(dirname "\$(readlink -f "\${BASH_SOURCE[0]}")")" && pwd)"
_FRAMEWORK_ROOT_="\$(realpath "\$_SCRIPT_DIR_/..")"

# Module laden
for module in "\$_FRAMEWORK_ROOT_/lib/"lib_*.sh; do
  # shellcheck source=/dev/null
  source "\$module"
done

# -----------------------------------------------------------------------------
#  Beispiel-Test
# -----------------------------------------------------------------------------

echo "Starte Test für Modul lib_${name}.sh"

# Beispiel: Funktion existiert?
if declare -F lib_${name} >/dev/null; then
  echo "Funktion 'lib_${name}()' existiert."
else
  echo "Funktion 'lib_${name}()' fehlt!"
  exit 1
fi

# TODO: Weitere Tests hinzufügen

exit 0
EOF

  chmod +x "$test_file"
  echo "Neuer Test erzeugt: $test_file"
}

main() {
  local name="$1"
  [[ -z "$name" ]] && fail "Bitte einen Modulnamen angeben. Beispiel: ./new-test.sh firewall"

  name="$(normalize_test_name "$name")"

  generate_test "$name"
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  main "$@"
fi
