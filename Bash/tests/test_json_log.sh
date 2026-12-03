#!/usr/bin/env bash
# =============================================================================
#  Test:          test_json_log.sh
#  Purpose:       Test für Modul lib_json_log.sh
#
#  Author:        Thomas Wernthaler
#  Maintainer:    Thomas Wernthaler
#
#  Created:       2026-03-30
# =============================================================================

_SCRIPT_DIR_="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
_FRAMEWORK_ROOT_="$(realpath "$_SCRIPT_DIR_/..")"

# Module laden
for module in "$_FRAMEWORK_ROOT_/lib/"lib_*.sh; do
  # shellcheck source=/dev/null
  source "$module"
done

echo "Starte Test für Modul lib_json_log.sh"

# -----------------------------------------------------------------------------
#  Test:          test_json_log.sh
# -----------------------------------------------------------------------------
if declare -F lib_json_log >/dev/null; then
  echo "✔ Funktion 'lib_json_log()' existiert."
else
  echo "✘ Funktion 'lib_json_log()' fehlt!"
  exit 1
fi

# TODO: Weitere Tests hinzufügen

exit 0
