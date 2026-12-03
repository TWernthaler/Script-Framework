#!/usr/bin/env bash
# =============================================================================
#  Test:          test_utils.sh
#  Purpose:       Test für Modul lib_utils.sh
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

echo "Starte Test für Modul lib_utils.sh"

tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT

# Pflicht-Env-Vars als export: werden von gesourcten lib-Funktionen ausgelesen
export LOG_FILE="$tmp_dir/test_utils.log"
export _LOG_SOURCE_="test_utils"
export QUIET=1
export DEBUG=0

assert_ok() {
  local description="$1"
  shift
  "$@" || {
    echo "✘ ${description}"
    exit 1
  }
  echo "✔ ${description}"
}

# -----------------------------------------------------------------------------
#  Test: Existiert die Hauptfunktion?
# -----------------------------------------------------------------------------
if declare -F lib_is_true >/dev/null; then
  echo "✔ Funktion 'lib_is_true()' existiert."
else
  echo "✘ Funktion 'lib_is_true()' fehlt!"
  exit 1
fi

if declare -F lib_run_cmd >/dev/null; then
  echo "✔ Funktion 'lib_run_cmd()' existiert."
else
  echo "✘ Funktion 'lib_run_cmd()' fehlt!"
  exit 1
fi

# ----------------------------------------------------------------------------
#  Test: lib_is_true Positive/Negative Cases
# ----------------------------------------------------------------------------
for value in 1 true yes on; do
  assert_ok "lib_is_true akzeptiert '$value'" lib_is_true "$value"
done

for value in 0 false no off; do
  if lib_is_true "$value"; then
    echo "✘ lib_is_true darf '$value' nicht als true werten"
    exit 1
  fi
  echo "✔ lib_is_true wertet '$value' korrekt als false"
done

# ----------------------------------------------------------------------------
#  Test: lib_run_cmd respektiert DRY_RUN
# ----------------------------------------------------------------------------
dry_run_target="$tmp_dir/dry_run_target"
export DRY_RUN=1
assert_ok "lib_run_cmd mit DRY_RUN liefert Exit 0" lib_run_cmd "touch \"$dry_run_target\""

if [[ -e "$dry_run_target" ]]; then
  echo "✘ DRY_RUN hat unerwartet die Datei angelegt"
  exit 1
fi
echo "✔ DRY_RUN fuehrt den Befehl nicht aus"

# ----------------------------------------------------------------------------
#  Test: lib_run_cmd fuehrt Befehle ohne DRY_RUN aus
# ----------------------------------------------------------------------------
real_target="$tmp_dir/real_target"
export DRY_RUN=0
assert_ok "lib_run_cmd ohne DRY_RUN liefert Exit 0" lib_run_cmd "touch \"$real_target\""

if [[ ! -e "$real_target" ]]; then
  echo "✘ lib_run_cmd hat den Befehl ohne DRY_RUN nicht ausgefuehrt"
  exit 1
fi
echo "✔ lib_run_cmd fuehrt den Befehl ohne DRY_RUN aus"

if lib_run_cmd "false"; then
  echo "✘ lib_run_cmd muss bei Fehlerkommando fehlschlagen"
  exit 1
fi
echo "✔ lib_run_cmd liefert bei Fehlerkommando korrekt Exit != 0"

exit 0
