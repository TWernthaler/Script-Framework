#!/usr/bin/env bash
# =============================================================================
#  Script:        new-module.sh
#  Purpose:       Generator für neue Bash-Module im Script-Framework
#
#  Author:        Thomas Wernthaler
#  Maintainer:    Thomas Wernthaler
#
#  Version:       <automatisch über get_version()>
#  Commit:        <automatisch über get_commit()>
#  Status:        Stable
#
#  Created:       2026-03-30
#
#  Change Log:
#    1.0.0 (2026-03-30)  Initiale Version des Modul-Generators
#
#  Compliance:
#    - TISAX-konforme Dokumentation
#    - Versionierung über Git-Tags
#    - Änderungsnachweise über Git-Log
#    - Klare Trennung von Funktionen und Runtime (main()-Pattern)
#    - Nutzung des modularen Bash-Frameworks
# =============================================================================

_SCRIPT_DIR_="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
_FRAMEWORK_ROOT_="$(realpath "$_SCRIPT_DIR_/..")"
_LIB_DIR_="$_FRAMEWORK_ROOT_/lib"
_REPO_ROOT_="$(realpath "$_FRAMEWORK_ROOT_/..")"
_TEMPLATE_HEADER_="$_REPO_ROOT_/Templates/SCRIPT_HEADER_TISAX.txt"

if [[ "${STRICT_MODE:-0}" =~ ^(1|true|yes|on)$ ]]; then
  set -euo pipefail
fi

fail() {
  echo "Fehler: $*" >&2
  exit 1
}

normalize_module_name() {
  local raw_name="$1"
  local normalized_name="$raw_name"

  normalized_name="${normalized_name%.sh}"

  while [[ "$normalized_name" == lib_* ]]; do
    echo "Hinweis: Prefix 'lib_' wurde entfernt. Verwende kuenftig nur den Modulnamen ohne Prefix." >&2
    normalized_name="${normalized_name#lib_}"
  done

  [[ -n "$normalized_name" ]] || fail "Ungueltiger Modulname: '$raw_name'"
  [[ "$normalized_name" =~ ^[a-zA-Z0-9_]+$ ]] || fail "Ungueltiger Modulname: '$raw_name' (erlaubt: a-z, A-Z, 0-9, _)"

  printf '%s\n' "$normalized_name"
}

generate_module() {
  local name="$1"
  local module_file="$_LIB_DIR_/lib_${name}.sh"
  local header

  [[ -f "$module_file" ]] && fail "Modul existiert bereits: $module_file"

  if [[ "${DRY_RUN:-0}" == "1" ]] || [[ "${DRY_RUN:-0}" == "true" ]]; then
    echo "[DRY-RUN] Modul generieren: $module_file"
    return
  fi

  if [[ -f "$_TEMPLATE_HEADER_" ]]; then
    header="$(cat "$_TEMPLATE_HEADER_")"
    header="${header//<scriptname>.sh/lib_${name}.sh}"
    header="${header//<kurze Beschreibung>/<Beschreibung des Moduls>}"
    header="${header//<Name>/Thomas Wernthaler}"
    header="${header//<automatisch über get_version()>/\$(lib_get_version)}"
    header="${header//<automatisch über get_commit()>/\$(lib_get_commit)}"
    header="${header//<Stable|Testing|Deprecated>/Stable}"
    header="${header//<YYYY-MM-DD>/$(date +%Y-%m-%d)}"
    header="${header//<Version> (<Datum>)  <Beschreibung>/1.0.0 ($(date +%Y-%m-%d))  Initiale Version des Moduls}"
  else
    header=$(cat <<EOF
#!/usr/bin/env bash
# =============================================================================
#  Module:       lib_${name}.sh
#  Purpose:      <Beschreibung des Moduls>
#
#  Author:        Thomas Wernthaler
#  Maintainer:    Thomas Wernthaler
#
#  Version:       \$(lib_get_version)
#  Commit:        \$(lib_get_commit)
#  Status:        Stable
#
#  Created:       $(date +%Y-%m-%d)
#
#  Change Log:
#    1.0.0 ($(date +%Y-%m-%d))  Initiale Version des Moduls
#
#  Compliance:
#    - TISAX-konforme Dokumentation
#    - Versionierung über Git-Tags
#    - Änderungsnachweise über Git-Log
#    - Nutzung des modularen Bash-Frameworks
# =============================================================================
EOF
)
  fi

  cat > "$module_file" <<EOF
$header

# -----------------------------------------------------------------------------
#  Funktionen des Moduls
# -----------------------------------------------------------------------------

lib_${name}() {
  lib_log_info "Modul lib_${name}.sh: Funktion 'lib_${name}()' wurde aufgerufen."
  # TODO: Modul-Logik hier einfügen
}

EOF

  chmod +x "$module_file"
  echo "Neues Modul erzeugt: $module_file"
}

main() {
  local name="$1"

  [[ -z "$name" ]] && fail "Bitte einen Modulnamen angeben. Beispiel: ./new-module.sh firewall"

  name="$(normalize_module_name "$name")"

  generate_module "$name"
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  main "$@"
fi
