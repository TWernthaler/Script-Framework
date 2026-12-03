#!/usr/bin/env bash
# =============================================================================
#  Script:        generate-changelog.sh
#  Purpose:       Automatische Generierung des CHANGELOG.md aus Git-Historie
#
#  Author:        Thomas <CHANGE_ME>
#  Maintainer:    Thomas <CHANGE_ME>
#
#  Version:       <automatisch über get_version()>
#  Commit:        <automatisch über get_commit()>
#  Status:        Stable
#
#  Created:       2026-03-30
#
#  Change Log:
#    1.0.0 (2026-03-30)  Initiale Version des Changelog-Generators
#
#  Compliance:
#    - TISAX-konforme Dokumentation
#    - Versionierung über Git-Tags
#    - Änderungsnachweise über Git-Log
#    - Klare Trennung von Funktionen und Runtime (main()-Pattern)
# =============================================================================

_SCRIPT_DIR_="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
_FRAMEWORK_ROOT_="$(realpath "$_SCRIPT_DIR_/..")"

is_true() {
  [[ "${1:-}" =~ ^(1|true|yes|on)$ ]]
}

enable_strict_mode() {
  if is_true "${STRICT_MODE:-0}"; then
    # Optionaler Härtungsmodus für produktionsnahe Ausführung.
    set -euo pipefail
  fi
}

generate_changelog() {
  local dry_run_flag="${DRY_RUN:-0}"
  echo "Erzeuge CHANGELOG.md …"

  if [[ "$dry_run_flag" == "1" ]] || [[ "$dry_run_flag" == "true" ]]; then
    echo "[DRY-RUN] git -C \"$_FRAMEWORK_ROOT_\" log > CHANGELOG.md"
  else
    git -C "$_FRAMEWORK_ROOT_" log \
      --pretty=format:"## %h - %ad%n- %s%n" \
      --date=short > "$_FRAMEWORK_ROOT_/CHANGELOG.md"
    echo "CHANGELOG.md aktualisiert."
  fi
}

main() {
  generate_changelog
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  enable_strict_mode
  main "$@"
fi
