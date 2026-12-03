#!/usr/bin/env bash
# =============================================================================
#  Module:       lib_utils.sh
#  Purpose:      Hilfsfunktionen (Boolean-Parser, run_cmd, etc.)
#
#  Notes:
#    - Wird von allen Modulen genutzt
#    - Keine externen Abhängigkeiten
# =============================================================================

lib_is_true() {
  [[ "${1:-}" =~ ^(1|true|yes|on)$ ]]
}

lib_run_cmd() {
  lib_load_env

  if lib_is_true "${DRY_RUN:-0}"; then
    lib_log_info "[DRY-RUN] $*"
    return 0
  fi

  lib_log_debug "Running: $*"
  # shellcheck disable=SC2294
  # eval ist hier bewusst eingesetzt: lib_run_cmd erwartet einen Befehlsstring
  eval "$@" || {
    lib_log_error "Befehl fehlgeschlagen: $*"
    return 1
  }
}
