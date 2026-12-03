#!/usr/bin/env bash
# =============================================================================
#  Test:          test_cli_parse.sh
#  Purpose:       Test für Modul lib_cli_parse.sh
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

echo "Starte Test für Modul lib_cli_parse.sh"

tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT

LOG_FILE="$tmp_dir/test_cli.log"
_LOG_SOURCE_="test_cli"
QUIET=1
DEBUG=0

# -----------------------------------------------------------------------------
#  Test:          test_cli_parse.sh
# -----------------------------------------------------------------------------
if declare -F lib_cli_parse >/dev/null; then
  echo "✔ Funktion 'lib_cli_parse()' existiert."
else
  echo "✘ Funktion 'lib_cli_parse()' fehlt!"
  exit 1
fi

# ----------------------------------------------------------------------------
#  Test:          test_cli_parse.sh
# ----------------------------------------------------------------------------
unset SHOW_HELP SHOW_VERSION DRY_RUN QUIET DEBUG
lib_cli_parse --help --version --dry-run --quiet --debug

[[ "${SHOW_HELP:-0}" == "1" ]] || { echo "✘ SHOW_HELP wurde nicht gesetzt"; exit 1; }
[[ "${SHOW_VERSION:-0}" == "1" ]] || { echo "✘ SHOW_VERSION wurde nicht gesetzt"; exit 1; }
[[ "${DRY_RUN:-0}" == "1" ]] || { echo "✘ DRY_RUN wurde nicht gesetzt"; exit 1; }
[[ "${QUIET:-0}" == "1" ]] || { echo "✘ QUIET wurde nicht gesetzt"; exit 1; }
[[ "${DEBUG:-0}" == "1" ]] || { echo "✘ DEBUG wurde nicht gesetzt"; exit 1; }
echo "✔ Alle erwarteten CLI-Flags wurden gesetzt"

# ----------------------------------------------------------------------------
#  Test:          test_cli_parse.sh
# ----------------------------------------------------------------------------
unset SHOW_HELP SHOW_VERSION DRY_RUN QUIET DEBUG
lib_cli_parse --unknown-option

if ! grep -q "Unbekannte Option: --unknown-option" "$LOG_FILE"; then
  echo "✘ Unbekannte Option wurde nicht geloggt"
  exit 1
fi
echo "✔ Unbekannte Option wird korrekt geloggt"

exit 0
