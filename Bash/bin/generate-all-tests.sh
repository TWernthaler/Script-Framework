#!/usr/bin/env bash
# =============================================================================
#  Script:        generate-all-tests.sh
#  Purpose:       Automatische Test-Erstellung für alle Bash-Module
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
#    - Nutzung des modularen Bash-Frameworks
# =============================================================================

_SCRIPT_DIR_="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
_FRAMEWORK_ROOT_="$(realpath "$_SCRIPT_DIR_/..")"
_LIB_DIR_="$_FRAMEWORK_ROOT_/lib"
_TEST_DIR_="$_FRAMEWORK_ROOT_/tests"

# shellcheck source=/dev/null
source "$_LIB_DIR_/lib_utils.sh"

enable_strict_mode() {
  if lib_is_true "${STRICT_MODE:-0}"; then
    # Optionaler Härtungsmodus für produktionsnahe Ausführung.
    set -euo pipefail
  fi
}

mkdir -p "$_TEST_DIR_"

fail() {
  echo "Fehler: $*" >&2
  exit 1
}

generate_test_for_module() {
  local module_file="$1"
  local module_name
  module_name="$(basename "$module_file" .sh | sed 's/^lib_//')"
  local test_file="$_TEST_DIR_/test_${module_name}.sh"

  if [[ -f "$test_file" ]]; then
    echo "Überspringe: Test existiert bereits → $(basename "$test_file")"
    return
  fi

  if [[ "${DRY_RUN:-0}" == "1" ]] || [[ "${DRY_RUN:-0}" == "true" ]]; then
    echo "[DRY-RUN] Test generieren: $(basename "$test_file")"
    return
  fi

  cat > "$test_file" <<EOF
#!/usr/bin/env bash
# =============================================================================
#  Test:          test_${module_name}.sh
#  Purpose:       Test für Modul lib_${module_name}.sh
#
#  Author:        Thomas Wernthaler
#  Maintainer:    Thomas Wernthaler
#
#  Created:       $(date +%Y-%m-%d)
# =============================================================================

_SCRIPT_DIR_="\$(cd "\$(dirname "\$(readlink -f "\${BASH_SOURCE[0]}")")" && pwd)"
_FRAMEWORK_ROOT_="\$(realpath "\$_SCRIPT_DIR_/..")"

# Module laden
for module in "\$_FRAMEWORK_ROOT_/lib/"lib_*.sh; do
  # shellcheck source=/dev/null
  source "\$module"
done

echo "Starte Test für Modul lib_${module_name}.sh"

# -----------------------------------------------------------------------------
#  Test: Existiert die Hauptfunktion?
# -----------------------------------------------------------------------------
if declare -F lib_${module_name} >/dev/null; then
  echo "✔ Funktion 'lib_${module_name}()' existiert."
else
  echo "✘ Funktion 'lib_${module_name}()' fehlt!"
  exit 1
fi

# TODO: Weitere Tests hinzufügen

exit 0
EOF

  chmod +x "$test_file"
  echo "Test erzeugt: $(basename "$test_file")"
}

main() {
  echo "Erzeuge Tests für alle Module…"

  for module in "$_LIB_DIR_"/lib_*.sh; do
    generate_test_for_module "$module"
  done

  echo "Alle Tests wurden verarbeitet."
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  enable_strict_mode
  main "$@"
fi
