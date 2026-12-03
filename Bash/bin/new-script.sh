#!/usr/bin/env bash
# =============================================================================
#  Script:        new-script.sh
#  Purpose:       Generator für neue Bash-Skripte im Script-Framework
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
#    1.0.0 (2026-03-30)  Initiale Version des Skript-Generators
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
_BIN_DIR_="$_FRAMEWORK_ROOT_/bin"
_REPO_ROOT_="$(realpath "$_FRAMEWORK_ROOT_/..")"
_TEMPLATE_HEADER_="$_REPO_ROOT_/Templates/SCRIPT_HEADER_TISAX.txt"

if [[ "${STRICT_MODE:-0}" =~ ^(1|true|yes|on)$ ]]; then
  set -euo pipefail
fi

# -----------------------------------------------------------------------------
#  Hilfsfunktion: Fehler ausgeben und abbrechen
# -----------------------------------------------------------------------------
fail() {
  echo "Fehler: $*" >&2
  exit 1
}

normalize_script_name() {
  local raw_name="$1"
  local normalized_name="$raw_name"

  normalized_name="${normalized_name%.sh}"

  while [[ "$normalized_name" == lib_* ]]; do
    echo "Hinweis: Prefix 'lib_' wurde entfernt. Verwende kuenftig fuer Skripte nur den Namen ohne Prefix." >&2
    normalized_name="${normalized_name#lib_}"
  done

  [[ -n "$normalized_name" ]] || fail "Ungueltiger Skriptname: '$raw_name'"
  [[ "$normalized_name" =~ ^[a-zA-Z0-9_]+$ ]] || fail "Ungueltiger Skriptname: '$raw_name' (erlaubt: a-z, A-Z, 0-9, _)"

  printf '%s\n' "$normalized_name"
}

# -----------------------------------------------------------------------------
#  Template für neue Skripte
# -----------------------------------------------------------------------------
generate_template() {
  local script_name="$1"
  local target_file="$_BIN_DIR_/${script_name}.sh"
  local header

  [[ -f "$target_file" ]] && fail "Skript existiert bereits: $target_file"

  if [[ "${DRY_RUN:-0}" == "1" ]] || [[ "${DRY_RUN:-0}" == "true" ]]; then
    echo "[DRY-RUN] Skript generieren: $target_file"
    return
  fi

  if [[ -f "$_TEMPLATE_HEADER_" ]]; then
    header="$(cat "$_TEMPLATE_HEADER_")"
    header="${header//<scriptname>.sh/${script_name}.sh}"
    header="${header//<kurze Beschreibung>/<Beschreibung einfuegen>}"
    header="${header//<Name>/Thomas Wernthaler}"
    header="${header//<automatisch über get_version()>/\$(lib_get_version)}"
    header="${header//<automatisch über get_commit()>/\$(lib_get_commit)}"
    header="${header//<Stable|Testing|Deprecated>/Stable}"
    header="${header//<YYYY-MM-DD>/$(date +%Y-%m-%d)}"
    header="${header//<Version> (<Datum>)  <Beschreibung>/1.0.0 ($(date +%Y-%m-%d))  Initiale Version}"
  else
    header=$(cat <<EOF
#!/usr/bin/env bash
# =============================================================================
#  Script:        ${script_name}.sh
#  Purpose:       <Beschreibung einfügen>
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
#    1.0.0 ($(date +%Y-%m-%d))  Initiale Version
#
#  Compliance:
#    - TISAX-konforme Dokumentation
#    - Versionierung über Git-Tags
#    - Änderungsnachweise über Git-Log
#    - Klare Trennung von Funktionen und Runtime (main()-Pattern)
#    - Nutzung des modularen Bash-Frameworks
# =============================================================================
EOF
)
  fi

  cat > "$target_file" <<EOF
$header

_SCRIPT_DIR_="\$(cd "\$(dirname "\$(readlink -f "\${BASH_SOURCE[0]}")")" && pwd)"

# -----------------------------------------------------------------------------
#  Module Loader
# -----------------------------------------------------------------------------
load_modules() {
  for module in "\$_SCRIPT_DIR_/../lib/"lib_*.sh; do
    # shellcheck source=/dev/null
    source "\$module"
  done
}

# -----------------------------------------------------------------------------
#  MAIN
# -----------------------------------------------------------------------------
main() {
  lib_cli_parse "\$@"

  lib_log_info "Version: \$(lib_get_version)"
  lib_log_info "Commit:  \$(lib_get_commit)"

  # TODO: Skriptlogik hier einfügen
  lib_log_info "Skript \${script_name}.sh erfolgreich gestartet."

  exit 0
}

# -----------------------------------------------------------------------------
#  @main — Einstiegspunkt
# -----------------------------------------------------------------------------
if [[ "\${BASH_SOURCE[0]}" == "\$0" ]]; then
  load_modules
  main "\$@"
fi
EOF

  chmod +x "$target_file"
  echo "Neues Skript erzeugt: $target_file"
}

# -----------------------------------------------------------------------------
#  MAIN des Generators
# -----------------------------------------------------------------------------
main() {
  local name="$1"

  [[ -z "$name" ]] && fail "Bitte einen Skriptnamen angeben. Beispiel: ./new-script.sh backup"

  name="$(normalize_script_name "$name")"

  generate_template "$name"
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  main "$@"
fi
