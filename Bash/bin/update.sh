#!/usr/bin/env bash
# =============================================================================
#  Script:        update.sh
#  Purpose:       Plattformneutrales System-Update (Bash-Framework)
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
#    1.0.0 (2026-03-30)  Initiale Version des Update-Skripts
#
#  Compliance:
#    - TISAX-konforme Dokumentation
#    - Versionierung über Git-Tags
#    - Änderungsnachweise über Git-Log
#    - Klare Trennung von Funktionen und Runtime (main()-Pattern)
#    - Nutzung des modularen Bash-Frameworks
# =============================================================================

# -----------------------------------------------------------------------------
#  Script Directory
# -----------------------------------------------------------------------------
_SCRIPT_DIR_="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"

# -----------------------------------------------------------------------------
#  Module Loader
# -----------------------------------------------------------------------------
load_modules() {
  for module in "$_SCRIPT_DIR_/../lib/"lib_*.sh; do
    # shellcheck source=/dev/null
    source "$module"
  done
}

is_true() {
  [[ "${1:-}" =~ ^(1|true|yes|on)$ ]]
}

enable_strict_mode() {
  if is_true "${STRICT_MODE:-0}"; then
    # Optionaler Härtungsmodus für produktionsnahe Ausführung.
    set -euo pipefail
  fi
}

# -----------------------------------------------------------------------------
#  MAIN
# -----------------------------------------------------------------------------
main() {
  lib_cli_parse "$@"

  lib_log_info "Version: $(lib_get_version)"
  lib_log_info "Commit:  $(lib_get_commit)"

  lib_rotate_logs
  lib_health_check

  if ! lib_perform_update; then
    lib_send_mail "Update-Fehler auf $(hostname)" \
              "Das Update-Skript meldet einen Fehler. Details im Log."
    exit 1
  fi

  lib_log_success "Update erfolgreich abgeschlossen"

  if lib_is_true "${MAIL_ON_SUCCESS:-0}"; then
    lib_send_mail "Update erfolgreich auf $(hostname)" \
              "Das Update-Skript wurde erfolgreich abgeschlossen."
  fi

  exit 0
}

# -----------------------------------------------------------------------------
#  @main — Einstiegspunkt
# -----------------------------------------------------------------------------
# Wird nur ausgeführt, wenn das Skript direkt gestartet wurde.
# Beim Sourcen werden nur die Funktionen geladen.
# -----------------------------------------------------------------------------
if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  enable_strict_mode
  load_modules
  main "$@"
fi
