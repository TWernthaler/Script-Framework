#!/usr/bin/env bash
# =============================================================================
#  Module:       lib_log.sh
#  Purpose:      Zentrales Logging (Farben, Logfile, Quiet-Mode)
# =============================================================================

lib_log() {
  lib_load_env

  local level="$1"
  local color="$2"
  shift 2

  local message="$*"
  local timestamp level_padded color_code="" reset=""

  printf -v timestamp '%(%Y-%m-%d %H:%M:%S)T' -1
  printf -v level_padded '%-7s' "$level"

  if [[ -t 2 && -z "${NO_COLOR:-}" ]] && ! lib_is_true "${LOG_PLAIN:-0}"; then
    reset="\e[0m"
    case "$color" in
      WHITE)  color_code="\e[97m" ;;
      YELLOW) color_code="\e[33m" ;;
      RED)    color_code="\e[31m" ;;
      GREEN)  color_code="\e[32m" ;;
      BLUE)   color_code="\e[34m" ;;
    esac
  fi

  if ! lib_is_true "${QUIET:-0}"; then
    printf '%b[%s] [%s] [%s] - %s%b\n' \
      "$color_code" "$timestamp" "$_LOG_SOURCE_" "$level_padded" "$message" "$reset" >&2
  fi

  printf '[%s] [%s] [%s] - %s\n' \
    "$timestamp" "$_LOG_SOURCE_" "$level_padded" "$message" >> "$LOG_FILE"
}

lib_log_info()    { lib_log "Info"    "WHITE"  "$@"; }
lib_log_warn()    { lib_log "Warning" "YELLOW" "$@"; }
lib_log_error()   { lib_log "Error"   "RED"    "$@"; }
lib_log_success() { lib_log "Success" "GREEN"  "$@"; }
lib_log_debug()   { lib_is_true "${DEBUG:-0}" && lib_log "Debug" "BLUE" "$@"; }
