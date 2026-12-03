#!/usr/bin/env bash
# =============================================================================
#  Module:       lib_json_log.sh
#  Purpose:      JSON-Logging für SIEM-Systeme
#
#  Notes:
#    - Ergänzt das klassische Logging um strukturierte JSON-Ausgaben
#    - Ideal für zentrale Logserver, ELK, Splunk, Graylog, SIEM
# =============================================================================

lib_json_log() {
  local level="$1"
  shift
  local message="$*"

  printf '{"timestamp":"%s","level":"%s","source":"%s","message":"%s"}\n' \
    "$(date -Iseconds)" \
    "$level" \
    "$_LOG_SOURCE_" \
    "$message"
}
