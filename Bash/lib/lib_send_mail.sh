#!/usr/bin/env bash
# =============================================================================
#  Module:       lib_send_mail.sh
#  Purpose:      E-Mail-Benachrichtigung (optional)
# =============================================================================

lib_send_mail() {
  lib_load_env

  local subject="$1"
  local body="$2"

  lib_is_true "${MAIL_ENABLED:-0}" || return 0
  [[ -n "${MAIL_TO:-}" ]] || { lib_log_warn "MAIL_TO fehlt"; return 1; }
  command -v mail >/dev/null || { lib_log_error "'mail' nicht verfügbar"; return 1; }

  lib_log_info "Sende E-Mail an ${MAIL_TO}"

  if lib_is_true "${DRY_RUN:-0}"; then
    lib_log_info "[DRY-RUN] mail -s '$subject' '$MAIL_TO'"
  else
    printf "%s\n\nLogfile (letzte 200 Zeilen):\n%s\n" \
      "$body" \
      "$(tail -n 200 "$LOG_FILE" 2>/dev/null)" \
      | mail -s "$subject" "$MAIL_TO"
  fi
}
