#!/usr/bin/env bash
# =============================================================================
#  Module:       lib_load_env.sh
#  Purpose:      Lädt skript-spezifische Env-Overrides und setzt Pflicht-Defaults
#
#  Konzept (Priorität von hoch nach niedrig):
#    0. Optional kann `lib_load_env <env-name>` einen alternativen Env-Datei-
#       Suffix erzwingen und damit den Standard `.env.<scriptname>` ersetzen.
#    1. Skript-spezifische Overrides aus .env.<scriptname> im selben Verzeichnis
#       wie das aufrufende Skript haben höchste Priorität und überschreiben
#       vorherige Definitionen gezielt.
#    2. Globale Pflicht-Vars werden typischerweise via direnv (~/.env) nach dem
#       Login gesetzt und gelten, wenn kein skript-spezifischer Override greift.
#    3. Pflicht-Defaults (:=) greifen als technisches Sicherheitsnetz, falls
#       Variablen weder global noch skript-spezifisch gesetzt sind.
#
#  Pflicht-Variablen mit ihren Defaults:
#    DEBUG=0            Aktiviert Debug-Ausgaben (0/1)
#    DRY_RUN=0          Keine realen Änderungen durchführen (0/1)
#    QUIET=0            Unterdrückt Terminal-Ausgabe (0/1)
#    MAIL_ENABLED=0     E-Mail-Benachrichtigungen aktivieren (0/1)
#    MAIL_TO=           Empfänger-Adresse (leer = keine Mail)
#    MAIL_ON_SUCCESS=0  Mail auch bei Erfolg senden (0/1)
#    LOG_DIR=../logs    Log-Verzeichnis relativ zum Skriptverzeichnis
#    LOG_RETENTION_DAYS=14  Log-Aufbewahrungsdauer in Tagen
# =============================================================================

lib_load_env() {
  # Einmalig ausführen (Idempotenz bei mehrfachem Aufruf aus verschiedenen libs)
  [[ -n "${_LIB_LOAD_ENV_DONE_:-}" ]] && return 0

  local script_name script_dir env_file script_path env_name

  # Robuste Auflösung des aufrufenden Skripts, auch bei PATH-Aufruf ohne '/'.
  if [[ "$0" == */* ]]; then
    script_path="$0"
  else
    script_path="$(command -v -- "$0" 2>/dev/null || true)"
  fi

  if [[ -n "$script_path" ]]; then
    script_path="$(realpath "$script_path" 2>/dev/null || true)"
  fi

  if [[ -z "$script_path" ]]; then
    script_path="$(realpath "$PWD/$0" 2>/dev/null || printf '%s' "$PWD/$0")"
  fi

  script_name=$(basename "$script_path" .sh)
  script_dir=$(dirname "$script_path")
  env_name="${1:-$script_name}"

  # Skript-spezifische Klartext-Overrides laden (wenn vorhanden)
  env_file="${script_dir}/.env.${env_name}"
  if [[ -f "$env_file" ]]; then
    set -a
    # shellcheck source=/dev/null
    source "$env_file"
    set +a
  fi

  # Pflicht-Defaults – greifen nur wenn Variable ungesetzt ODER leer (:=)
  : "${DEBUG:=0}"
  : "${DRY_RUN:=0}"
  : "${QUIET:=0}"
  : "${MAIL_ENABLED:=0}"
  : "${MAIL_TO:=}"
  : "${MAIL_ON_SUCCESS:=0}"
  : "${LOG_DIR:=$(realpath "$script_dir/../logs" 2>/dev/null || printf '%s' "$script_dir/../logs")}"
  : "${LOG_RETENTION_DAYS:=14}"

  # Abgeleitete technische Variablen (intern, nicht überschreibbar von außen)
  : "${_SCRIPT_BASE_:=${script_name}}"
  : "${_LOG_SOURCE_:=${_SCRIPT_BASE_}}"
  : "${LOG_FILE:=${LOG_DIR}/${_SCRIPT_BASE_}.log}"

  mkdir -p "$LOG_DIR" 2>/dev/null || true

  _LIB_LOAD_ENV_DONE_=1
}
