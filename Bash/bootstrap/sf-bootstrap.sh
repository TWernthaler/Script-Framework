#!/usr/bin/env bash
# shellcheck shell=bash
# =============================================================================
#  File:         sf-bootstrap.sh
#  Purpose:      Stellt sicher, dass die im Projekt festgelegte Version des
#                Script-Frameworks auf dem Host installiert ist:
#                Pin lesen -> installiert? -> Release laden -> SHA-256 prüfen
#                -> Archiv prüfen -> nach $SF_PREFIX/<version>/ installieren.
#
#  Bootstrap:    Version 1. Diese Datei ist die EINZIGE, die Projekte kopieren
#                (z. B. nach scripts/lib/sf-bootstrap.sh). Alles Weitere kommt
#                aus dem installierten Framework. `sf check` meldet veraltete
#                Kopien.
#
#  Usage:        source "$PROJECT_ROOT/scripts/lib/sf-bootstrap.sh"
#                sf_bootstrap "$PROJECT_ROOT"       # setzt SF_HOME, SF_VERSION
#                source "$SF_HOME/Bash/sf-load.sh"
#                sf_load heartbeat
#
#  Pin-Datei:    <projekt>/.script-framework
#                  SCRIPT_FRAMEWORK_VERSION=1.0.0
#                  SCRIPT_FRAMEWORK_SHA256=<sha256 des Release-Archivs>
#
#  Umgebung:     SF_PREFIX   Installationsbasis (Standard: /usr/local/lib/kns/script-framework)
#                SF_SOURCE   Release-Quelle: https-URL (Standard: GitHub-Releases)
#                            oder lokales Verzeichnis mit den Archiven (offline)
#                SF_NO_SUDO  1 = niemals sudo verwenden (Abbruch mit Anleitung)
#
#  Sicherheit:   - Nur festgelegte Versionen, Download nur per HTTPS.
#                - Abbruch, wenn die SHA-256 nicht dem Pin entspricht.
#                - Archiv darf nur Dateien/Verzeichnisse unterhalb des
#                  erwarteten Präfixes enthalten (keine Links, kein "..").
#                - Installation gehört root und ist für andere schreibgeschützt;
#                  bei Ausführung als root wird das vor Nutzung geprüft.
#
#  License:      MIT
# =============================================================================

SF_BOOTSTRAP_VERSION=1
: "${SF_PREFIX:=/usr/local/lib/kns/script-framework}"
: "${SF_SOURCE:=https://github.com/TWernthaler/Script-Framework/releases/download}"

_sf_msg() { printf '[sf-bootstrap] %s\n' "$*" >&2; }
_sf_die() { _sf_msg "ERROR: $*"; return 1; }

# Liest die Pin-Datei strikt (wird NICHT gesourct). Setzt SF_PIN_VERSION/SF_PIN_SHA256.
sf_read_pin() {
    local file="$1" line key value
    SF_PIN_VERSION=""
    SF_PIN_SHA256=""
    [[ -f "$file" ]] || { _sf_die "pin file not found: $file"; return 1; }
    while IFS= read -r line || [[ -n "$line" ]]; do
        line="${line%%#*}"
        line="${line//[[:space:]]/}"
        [[ -n "$line" ]] || continue
        key="${line%%=*}"
        value="${line#*=}"
        value="${value%\"}"; value="${value#\"}"
        case "$key" in
            SCRIPT_FRAMEWORK_VERSION) SF_PIN_VERSION="$value" ;;
            SCRIPT_FRAMEWORK_SHA256) SF_PIN_SHA256="${value,,}" ;;
        esac
    done < "$file"
    [[ "$SF_PIN_VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] \
        || { _sf_die "invalid SCRIPT_FRAMEWORK_VERSION in $file"; return 1; }
    [[ "$SF_PIN_SHA256" =~ ^[0-9a-f]{64}$ ]] \
        || { _sf_die "invalid SCRIPT_FRAMEWORK_SHA256 in $file"; return 1; }
}

# Prüft, dass ein Pfad und alle Elternverzeichnisse root gehören und für
# Gruppe/andere nicht beschreibbar sind (Schutz vor fremdem Code bei root).
_sf_secure_path() {
    local path="$1" dir
    if [[ -n "$(find "$path" \( ! -uid 0 -o -perm /022 \) -print -quit 2>/dev/null)" ]]; then
        _sf_die "insecure installation (not root-owned or group/world-writable): $path"
        return 1
    fi
    dir="$(dirname "$path")"
    while [[ "$dir" != "/" ]]; do
        if [[ "$(stat -c '%u' "$dir")" != "0" ]] || [[ -n "$(find "$dir" -maxdepth 0 -perm /022 2>/dev/null)" ]]; then
            _sf_die "insecure parent directory (not root-owned or group/world-writable): $dir"
            return 1
        fi
        dir="$(dirname "$dir")"
    done
}

# Führt einen Befehl im Installationsbereich aus, bei Bedarf mit sudo.
_sf_priv() {
    local probe="$SF_PREFIX"
    while [[ ! -e "$probe" ]]; do probe="$(dirname "$probe")"; done
    if [[ "$(id -u)" -eq 0 || -w "$probe" ]]; then
        "$@"
    elif [[ "${SF_NO_SUDO:-0}" != "1" ]] && command -v sudo >/dev/null 2>&1; then
        sudo "$@"
    else
        _sf_die "no write access to $SF_PREFIX; run as root or allow sudo"
        return 1
    fi
}

_sf_uses_root() {
    local probe="$SF_PREFIX"
    while [[ ! -e "$probe" ]]; do probe="$(dirname "$probe")"; done
    [[ "$(id -u)" -eq 0 || ! -w "$probe" ]]
}

# Installiert und passt zum Pin?
sf_installed_ok() {
    local version="$1" sha="$2" marker="$SF_PREFIX/$1/.sf-install"
    [[ -f "$marker" ]] && grep -qx "sha256=$sha" "$marker" && grep -qx "version=$version" "$marker"
}

_sf_fetch() {
    local version="$1" target="$2" name="script-framework-$1.tar.gz" src="$SF_SOURCE"
    case "$src" in
        https://*)
            command -v curl >/dev/null 2>&1 || { _sf_die "curl is required for downloads"; return 1; }
            _sf_msg "Downloading $src/v$version/$name"
            curl -fsSL --proto '=https' --tlsv1.2 --retry 3 --max-time 120 \
                -o "$target" "$src/v$version/$name" \
                || { _sf_die "download failed: $src/v$version/$name"; return 1; }
            ;;
        http://*|ftp://*)
            _sf_die "insecure SF_SOURCE (only https:// or a local directory is allowed): $src"
            return 1
            ;;
        *)
            src="${src#file://}"
            if [[ -f "$src/$name" ]]; then
                cp "$src/$name" "$target"
            elif [[ -f "$src/v$version/$name" ]]; then
                cp "$src/v$version/$name" "$target"
            else
                _sf_die "release archive not found in local source: $src/$name"
                return 1
            fi
            ;;
    esac
}

# Archiv darf nur reguläre Dateien und Verzeichnisse unter "<prefix>/" enthalten.
_sf_check_archive() {
    local archive="$1" prefix="$2" name type
    while IFS= read -r name; do
        case "$name" in
            "$prefix"/*|"$prefix"/) ;;
            *) _sf_die "unexpected archive member: $name"; return 1 ;;
        esac
        case "/$name/" in
            */../*) _sf_die "unsafe archive member: $name"; return 1 ;;
        esac
    done < <(tar -tzf "$archive")
    while IFS= read -r type; do
        [[ "$type" == "-" || "$type" == "d" ]] \
            || { _sf_die "unsupported archive member type '$type' (links are not allowed)"; return 1; }
    done < <(tar -tvzf "$archive" | cut -c1)
}

sf_install() {
    local version="$1" sha="$2"
    local dest="$SF_PREFIX/$version" name="script-framework-$version.tar.gz" tmp actual rc=0

    if sf_installed_ok "$version" "$sha"; then
        return 0
    fi
    if [[ -e "$dest" ]]; then
        _sf_die "$dest exists but does not match the pinned checksum ($sha); inspect or remove it"
        return 1
    fi

    tmp="$(mktemp -d)"
    {
        _sf_fetch "$version" "$tmp/$name" &&
        actual="$(sha256sum "$tmp/$name" | cut -d' ' -f1)" &&
        { [[ "$actual" == "$sha" ]] || _sf_die "checksum mismatch for $name: expected $sha, got $actual"; } &&
        _sf_check_archive "$tmp/$name" "script-framework-$version" &&
        mkdir "$tmp/x" &&
        tar -xzf "$tmp/$name" -C "$tmp/x" --no-same-owner --no-same-permissions &&
        printf 'version=%s\nsha256=%s\ninstalled_at=%s\nsource=%s\nbootstrap=%s\n' \
            "$version" "$sha" "$(date -u '+%Y-%m-%dT%H:%M:%SZ')" "$SF_SOURCE" "$SF_BOOTSTRAP_VERSION" \
            > "$tmp/x/script-framework-$version/.sf-install" &&
        _sf_priv mkdir -p "$SF_PREFIX" &&
        _sf_priv cp -R "$tmp/x/script-framework-$version" "$dest.partial.$$" &&
        { ! _sf_uses_root || _sf_priv chown -R 0:0 "$dest.partial.$$"; } &&
        _sf_priv chmod -R u=rwX,go=rX "$dest.partial.$$" &&
        _sf_priv mv "$dest.partial.$$" "$dest"
    } || rc=1
    if (( rc != 0 )) && [[ -e "$dest.partial.$$" ]]; then
        _sf_priv rm -rf "$dest.partial.$$" || true
    fi
    rm -rf "$tmp"
    (( rc == 0 )) && _sf_msg "Installed Script-Framework $version to $dest"
    return "$rc"
}

# Hauptfunktion für init.sh: Pin lesen, sicherstellen, SF_HOME/SF_VERSION setzen.
sf_bootstrap() {
    local root="${1:-.}" pin="${2:-}"
    pin="${pin:-$root/.script-framework}"
    sf_read_pin "$pin" || return 1
    sf_install "$SF_PIN_VERSION" "$SF_PIN_SHA256" || return 1
    SF_VERSION="$SF_PIN_VERSION"
    SF_HOME="$SF_PREFIX/$SF_VERSION"
    export SF_VERSION SF_HOME
    if [[ "$(id -u)" -eq 0 ]]; then
        _sf_secure_path "$SF_HOME" || return 1
    fi
}
