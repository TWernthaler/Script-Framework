#!/usr/bin/env bash
# =============================================================================
#  Module:       lib_rotate_logs.sh
#  Purpose:      Log-Rotation nach Tagen
# =============================================================================

lib_rotate_logs() {
  lib_load_env

  lib_log_debug "Starte Log-Rotation (Behalte: ${LOG_RETENTION_DAYS} Tage)"

  find "$LOG_DIR" -type f -name "${_SCRIPT_BASE_}_*.log" -mtime +"$LOG_RETENTION_DAYS" -print0 \
    | while IFS= read -r -d '' file; do
        lib_log_info "Lösche altes Logfile: $file"
        if lib_is_true "${DRY_RUN:-0}"; then
          lib_log_info "[DRY-RUN] rm -f $file"
        else
          rm -f "$file" || {
            lib_log_error "Konnte Logfile nicht löschen: $file"
            return 1
          }
        fi
      done

  return 0
}
