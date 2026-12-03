#!/usr/bin/env bash
# =============================================================================
#  Test:          test_log.sh
#  Purpose:       Test für Modul lib_log.sh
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

echo "Starte Test für Modul lib_log.sh"

tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT

# Pflicht-Env-Vars als export: werden von gesourcten lib-Funktionen ausgelesen
export LOG_FILE="$tmp_dir/test_log.log"
export _LOG_SOURCE_="test_log"

# -----------------------------------------------------------------------------
#  Test:          test_log.sh
# -----------------------------------------------------------------------------
if declare -F lib_log >/dev/null; then
  echo "✔ Funktion 'lib_log()' existiert."
else
  echo "✘ Funktion 'lib_log()' fehlt!"
  exit 1
fi

# ----------------------------------------------------------------------------
#  Test:          test_log.sh
# ----------------------------------------------------------------------------
export QUIET=1
export DEBUG=0
lib_log_info "hello from test"

if ! grep -q "hello from test" "$LOG_FILE"; then
  echo "✘ lib_log_info hat keinen Eintrag ins Logfile geschrieben"
  exit 1
fi
echo "✔ lib_log_info schreibt ins Logfile"

# ----------------------------------------------------------------------------
#  Test:          test_log.sh
# ----------------------------------------------------------------------------
: > "$LOG_FILE"
export DEBUG=0
lib_log_debug "debug-off"

if grep -q "debug-off" "$LOG_FILE"; then
  echo "✘ lib_log_debug hat trotz DEBUG=0 geloggt"
  exit 1
fi
echo "✔ lib_log_debug bleibt bei DEBUG=0 stumm"

export DEBUG=1
lib_log_debug "debug-on"
if ! grep -q "debug-on" "$LOG_FILE"; then
  echo "✘ lib_log_debug hat bei DEBUG=1 nicht geloggt"
  exit 1
fi
echo "✔ lib_log_debug loggt bei DEBUG=1"

exit 0
