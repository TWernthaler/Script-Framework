#!/usr/bin/env bash
# =============================================================================
#  Module:       lib_heartbeat.sh
#  Purpose:      Heartbeat-Pings an Healthchecks (Totmannschalter für geplante
#                Jobs): Start, Erfolg, Fehler, Exit-Code und Befehls-Wrapper.
#
#  Usage:        sf_load heartbeat
#                lib_heartbeat_start
#                lib_heartbeat_success "Archiv xyz erstellt"
#                lib_heartbeat_fail "Repository nicht erreichbar"
#                lib_heartbeat_exit "$rc" "Body"
#                lib_heartbeat_run mein-job.sh --arg      # Start + Exit-Code-Ping
#                lib_heartbeat <start|success|fail|log|exit RC> [body]
#
#  Konfiguration (Umgebung):
#    HEARTBEAT_URL          Ping-URL eines Checks, z. B. https://hc.example/ping/<uuid>
#    oder HEARTBEAT_BASE_URL + HEARTBEAT_PING_KEY + HEARTBEAT_SLUG
#                           -> <base>/<ping-key>/<slug>
#    HEARTBEAT_TIMEOUT      Sekunden pro Versuch (Standard 10)
#    HEARTBEAT_RETRIES      Wiederholungen (Standard 3)
#    HEARTBEAT_BODY_LIMIT   max. Zeichen im Body (Standard 20000)
#    HEARTBEAT_LOG_FILE     Logdatei, deren letzte Zeilen an Fehler-Pings angehängt
#                           werden (Standard: LOG_FILE des Frameworks, sonst keine)
#    HEARTBEAT_LOG_LINES    Anzahl dieser Zeilen (Standard 40)
#    HEARTBEAT_ALLOW_INSECURE  1 = http:// auch außerhalb von localhost erlauben
#    DRY_RUN                1 = nichts senden, nur melden
#
#  Verhalten:
#    - Ohne Konfiguration passiert nichts (Rückgabe 0).
#    - Ping-Fehler werden nur als Warnung gemeldet; Rückgabe ist immer 0,
#      außer bei lib_heartbeat_run (liefert den Exit-Code des Befehls).
#    - Eine Run-ID (rid) verbindet Start und Ende, damit Healthchecks die
#      Laufzeit misst.
#    - Der Body wird über stdin übergeben (nie als curl-Argument), die
#      Check-UUID erscheint in Meldungen nur maskiert.
#    - Allein ladbar; nutzt lib_log_* und lib_is_true, wenn vorhanden.
#
#  License:      MIT
# =============================================================================

HEARTBEAT_RUN_ID="${HEARTBEAT_RUN_ID:-}"

_lib_heartbeat_true() {
    if declare -F lib_is_true >/dev/null 2>&1; then
        lib_is_true "${1:-}"
    else
        [[ "${1:-}" =~ ^(1|true|yes|on)$ ]]
    fi
}

_lib_heartbeat_msg() {
    local level="$1"; shift
    case "$level" in
        warn)
            if declare -F lib_log_warn >/dev/null 2>&1; then lib_log_warn "$*"; else printf '[heartbeat] WARN: %s\n' "$*" >&2; fi ;;
        info)
            if declare -F lib_log_info >/dev/null 2>&1; then lib_log_info "$*"; else printf '[heartbeat] %s\n' "$*" >&2; fi ;;
    esac
    return 0
}

# Ziel-URL ohne Suffix; leer, wenn nichts konfiguriert ist.
_lib_heartbeat_base() {
    if [[ -n "${HEARTBEAT_URL:-}" ]]; then
        printf '%s' "${HEARTBEAT_URL%/}"
    elif [[ -n "${HEARTBEAT_BASE_URL:-}" && -n "${HEARTBEAT_PING_KEY:-}" && -n "${HEARTBEAT_SLUG:-}" ]]; then
        printf '%s/%s/%s' "${HEARTBEAT_BASE_URL%/}" "$HEARTBEAT_PING_KEY" "$HEARTBEAT_SLUG"
    fi
}

# Maskiert UUIDs und Ping-Keys für Meldungen.
lib_heartbeat_masked_url() {
    local url="${1:-$(_lib_heartbeat_base)}"
    printf '%s' "${url%/ping/*}/ping/<redacted>"
}

_lib_heartbeat_allowed() {
    local url="$1"
    case "$url" in
        https://*) return 0 ;;
        http://localhost[:/]*|http://127.0.0.1[:/]*|http://\[::1\][:/]*) return 0 ;;
        http://*) _lib_heartbeat_true "${HEARTBEAT_ALLOW_INSECURE:-0}" && return 0 ;;
    esac
    return 1
}

_lib_heartbeat_excerpt() {
    local file="${HEARTBEAT_LOG_FILE:-${LOG_FILE:-}}" lines="${HEARTBEAT_LOG_LINES:-40}"
    [[ "$lines" =~ ^[0-9]+$ ]] || lines=40
    if [[ -n "$file" && -r "$file" && "$lines" -gt 0 ]]; then
        printf '\n--- last %s log lines (%s) ---\n' "$lines" "$file"
        tail -n "$lines" "$file" 2>/dev/null
    fi
    return 0
}

# Sendet einen Ping. $1 = Suffix ("" | start | fail | log | <exitcode>), $2 = Body.
_lib_heartbeat_send() {
    local suffix="$1" body="${2:-}" base url limit timeout retries
    base="$(_lib_heartbeat_base)"
    [[ -n "$base" ]] || return 0

    if ! _lib_heartbeat_allowed "$base"; then
        _lib_heartbeat_msg warn "heartbeat not sent: insecure URL $(lib_heartbeat_masked_url "$base") (use https or HEARTBEAT_ALLOW_INSECURE=1)"
        return 0
    fi
    if _lib_heartbeat_true "${DRY_RUN:-0}"; then
        _lib_heartbeat_msg info "[DRY-RUN] heartbeat '${suffix:-success}' to $(lib_heartbeat_masked_url "$base")"
        return 0
    fi
    if ! command -v curl >/dev/null 2>&1; then
        _lib_heartbeat_msg warn "heartbeat not sent: curl not available"
        return 0
    fi
    if [[ -z "$HEARTBEAT_RUN_ID" ]]; then
        HEARTBEAT_RUN_ID="$(cat /proc/sys/kernel/random/uuid 2>/dev/null || true)"
    fi

    limit="${HEARTBEAT_BODY_LIMIT:-20000}";  [[ "$limit" =~ ^[0-9]+$ ]] || limit=20000
    timeout="${HEARTBEAT_TIMEOUT:-10}";      [[ "$timeout" =~ ^[0-9]+$ ]] || timeout=10
    retries="${HEARTBEAT_RETRIES:-3}";       [[ "$retries" =~ ^[0-9]+$ ]] || retries=3

    url="$base${suffix:+/$suffix}${HEARTBEAT_RUN_ID:+?rid=$HEARTBEAT_RUN_ID}"
    if ! printf '%s' "${body:0:$limit}" | curl -fsS -m "$timeout" --retry "$retries" --retry-connrefused \
            -o /dev/null --data-binary @- "$url" 2>/dev/null; then
        _lib_heartbeat_msg warn "heartbeat '${suffix:-success}' to $(lib_heartbeat_masked_url "$base") failed (job continues)"
    fi
    return 0
}

lib_heartbeat_start()   { _lib_heartbeat_send "start" "${1:-}"; }
lib_heartbeat_success() { _lib_heartbeat_send "" "${1:-}"; }
lib_heartbeat_log()     { _lib_heartbeat_send "log" "${1:-}"; }

lib_heartbeat_fail() {
    _lib_heartbeat_send "fail" "${1:-}$(_lib_heartbeat_excerpt)"
}

lib_heartbeat_exit() {
    local rc="${1:-}" body="${2:-}"
    if ! [[ "$rc" =~ ^[0-9]+$ ]] || (( rc > 255 )); then
        _lib_heartbeat_msg warn "lib_heartbeat_exit: invalid exit code '$rc'"
        return 0
    fi
    if (( rc == 0 )); then
        _lib_heartbeat_send "0" "$body"
    else
        _lib_heartbeat_send "$rc" "$body$(_lib_heartbeat_excerpt)"
    fi
}

# Führt einen Befehl aus, meldet Start und Exit-Code samt Ausgabeauszug und
# liefert den Exit-Code des Befehls zurück. Die Ausgabe bleibt sichtbar;
# stderr wird dabei mit stdout zusammengeführt.
lib_heartbeat_run() {
    local tmp rcfile rc lines="${HEARTBEAT_LOG_LINES:-40}"
    [[ $# -gt 0 ]] || { _lib_heartbeat_msg warn "lib_heartbeat_run: no command given"; return 2; }
    [[ "$lines" =~ ^[0-9]+$ ]] || lines=40
    tmp="$(mktemp)"
    rcfile="$(mktemp)"
    lib_heartbeat_start "command: $*"
    # Die Pipeline endet erst, wenn tee fertig ist (kein Wettlauf beim Auszug).
    # Der Exit-Code läuft über eine Datei, damit er auch unter set -e/pipefail ankommt.
    { local_rc=0; "$@" 2>&1 || local_rc=$?; printf '%s' "$local_rc" > "$rcfile"; } | tee "$tmp" || true
    rc="$(cat "$rcfile" 2>/dev/null)"
    [[ "$rc" =~ ^[0-9]+$ ]] || rc=1
    lib_heartbeat_exit "$rc" "$(printf 'command: %s\nexit code: %s\n--- last %s output lines ---\n' "$*" "$rc" "$lines"; tail -n "$lines" "$tmp")"
    rm -f "$tmp" "$rcfile"
    return "$rc"
}

# Hauptfunktion (Framework-Konvention lib_<modul>):
#   lib_heartbeat start|success|fail|log [body] | lib_heartbeat exit <rc> [body]
lib_heartbeat() {
    local action="${1:-}"
    shift || true
    case "$action" in
        start) lib_heartbeat_start "$@" ;;
        success|ok) lib_heartbeat_success "$@" ;;
        fail) lib_heartbeat_fail "$@" ;;
        log) lib_heartbeat_log "$@" ;;
        exit) lib_heartbeat_exit "$@" ;;
        *) _lib_heartbeat_msg warn "lib_heartbeat: unknown action '$action'"; return 0 ;;
    esac
}
