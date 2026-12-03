#!/usr/bin/env bash
# shellcheck shell=bash
# =============================================================================
#  File:         sf-load.sh
#  Purpose:      Lädt Module aus einer installierten Script-Framework-Version
#                und prüft Versionsanforderungen.
#
#  Usage:        source "$SF_HOME/Bash/sf-load.sh"
#                sf_load heartbeat log         # einzelne Module
#                sf_load all                   # alle Module
#                sf_require_version ">=1.0.0" "<2.0.0"
#
#  Sicherheit:   Läuft der Aufrufer als root, werden nur Module aus einer
#                root-eigenen, für andere schreibgeschützten Installation geladen.
#
#  License:      MIT
# =============================================================================

if [[ -z "${SF_HOME:-}" ]]; then
    SF_HOME="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fi
SF_VERSION="${SF_VERSION:-$(tr -d '[:space:]' < "$SF_HOME/VERSION" 2>/dev/null)}"
export SF_HOME SF_VERSION

_sf_load_insecure() {
    [[ "$(id -u)" -eq 0 ]] || return 1
    [[ -n "$(find "$SF_HOME" \( ! -uid 0 -o -perm /022 \) -print -quit 2>/dev/null)" ]]
}

sf_load() {
    local module file
    if _sf_load_insecure; then
        printf '[sf-load] ERROR: refusing to load modules as root from insecure path %s\n' "$SF_HOME" >&2
        return 1
    fi
    [[ $# -gt 0 ]] || set -- all
    for module in "$@"; do
        if [[ "$module" == "all" ]]; then
            for file in "$SF_HOME"/Bash/lib/lib_*.sh; do
                # shellcheck source=/dev/null
                source "$file"
            done
            continue
        fi
        [[ "$module" =~ ^[a-z0-9_]+$ ]] || { printf '[sf-load] ERROR: invalid module name: %s\n' "$module" >&2; return 1; }
        file="$SF_HOME/Bash/lib/lib_${module}.sh"
        [[ -f "$file" ]] || { printf '[sf-load] ERROR: module not found in %s: %s\n' "$SF_VERSION" "$module" >&2; return 1; }
        # shellcheck source=/dev/null
        source "$file"
    done
}

# Vergleicht zwei SemVer-Versionen (MAJOR.MINOR.PATCH). Ausgabe: -1, 0 oder 1.
sf_version_compare() {
    local a="$1" b="$2" i x y
    local -a av bv
    IFS=. read -r -a av <<< "$a"
    IFS=. read -r -a bv <<< "$b"
    for i in 0 1 2; do
        x="${av[i]:-0}"; y="${bv[i]:-0}"
        if (( 10#$x > 10#$y )); then echo 1; return 0; fi
        if (( 10#$x < 10#$y )); then echo -1; return 0; fi
    done
    echo 0
}

# Prüft SF_VERSION gegen Bedingungen wie ">=1.2.0" "<2.0.0" "=1.4.1".
sf_require_version() {
    local constraint op ver cmp ok
    for constraint in "$@"; do
        if [[ "$constraint" =~ ^(>=|<=|>|<|=)([0-9]+\.[0-9]+\.[0-9]+)$ ]]; then
            op="${BASH_REMATCH[1]}"; ver="${BASH_REMATCH[2]}"
        else
            printf '[sf-load] ERROR: invalid version constraint: %s\n' "$constraint" >&2
            return 2
        fi
        cmp="$(sf_version_compare "$SF_VERSION" "$ver")"
        case "$op" in
            ">=") [[ "$cmp" -ge 0 ]] && ok=1 || ok=0 ;;
            "<=") [[ "$cmp" -le 0 ]] && ok=1 || ok=0 ;;
            ">")  [[ "$cmp" -gt 0 ]] && ok=1 || ok=0 ;;
            "<")  [[ "$cmp" -lt 0 ]] && ok=1 || ok=0 ;;
            "=")  [[ "$cmp" -eq 0 ]] && ok=1 || ok=0 ;;
        esac
        if [[ "$ok" -ne 1 ]]; then
            printf '[sf-load] ERROR: Script-Framework %s does not satisfy %s\n' "$SF_VERSION" "$constraint" >&2
            return 1
        fi
    done
}
