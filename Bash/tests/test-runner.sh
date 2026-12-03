#!/usr/bin/env bash
# =============================================================================
#  Script:        test-runner.sh
#  Purpose:       Führt alle Modul-Tests des Bash-Frameworks aus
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
#    1.0.0 (2026-03-30)  Initiale Version des Test-Runners
#
#  Compliance:
#    - TISAX-konforme Dokumentation
#    - Versionierung über Git-Tags
#    - Änderungsnachweise über Git-Log
#    - Nutzung des modularen Bash-Frameworks
# =============================================================================

_SCRIPT_DIR_="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
_FRAMEWORK_ROOT_="$(realpath "$_SCRIPT_DIR_/..")"

# Module laden
for module in "$_FRAMEWORK_ROOT_/lib/"lib_*.sh; do
  # shellcheck source=/dev/null
  source "$module"
done

run_tests() {
  local test_dir="$_FRAMEWORK_ROOT_/tests"
  local failed=0

  echo "Starte Modul-Tests…"

  for testfile in "$test_dir"/test_*.sh; do
    echo "→ Test: $(basename "$testfile")"

    if bash "$testfile"; then
      echo "   ✔ OK"
    else
      echo "   ✘ FEHLER"
      failed=1
    fi
  done

  return $failed
}

main() {
  run_tests
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  main "$@"
fi
