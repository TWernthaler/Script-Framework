#!/usr/bin/env bash
# =============================================================================
#  Module:       lib_cli_parse.sh
#  Purpose:      CLI-Argument-Parser für Bash-Skripte
#
#  Notes:
#    - Setzt globale Variablen wie SHOW_HELP, SHOW_VERSION, DRY_RUN, DEBUG, QUIET
#    - Wird von main() aufgerufen
# =============================================================================

lib_cli_parse() {
  # shellcheck disable=SC2034
  # Variablen sind globale Env-Vars fuer den Aufrufer (by design, kein Refactoring noetig)
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --help|-h)
        SHOW_HELP=1
        shift
        ;;
      --version|-v)
        SHOW_VERSION=1
        shift
        ;;
      --dry-run)
        DRY_RUN=1
        shift
        ;;
      --quiet)
        QUIET=1
        shift
        ;;
      --debug)
        DEBUG=1
        shift
        ;;
      *)
        lib_log_warn "Unbekannte Option: $1"
        shift
        ;;
    esac
  done
}
