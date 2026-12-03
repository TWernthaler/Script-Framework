#!/usr/bin/env bash
# =============================================================================
#  Test:          test_load_env.sh
#  Purpose:       Verhaltens-Tests fuer Modul lib_load_env.sh
#
#  Created:       2026-03-30
# =============================================================================

_SCRIPT_DIR_="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
_FRAMEWORK_ROOT_="$(realpath "$_SCRIPT_DIR_/..")"

# shellcheck source=/dev/null
source "$_FRAMEWORK_ROOT_/lib/lib_load_env.sh"

echo "Starte Test fuer Modul lib_load_env.sh"

tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT

bin_dir="$tmp_dir/bin"
mkdir -p "$bin_dir"

assert_eq() {
  local expected="$1"
  local actual="$2"
  local description="$3"

  if [[ "$expected" != "$actual" ]]; then
    echo "✘ ${description} (erwartet='${expected}', ist='${actual}')"
    exit 1
  fi
  echo "✔ ${description}"
}

create_case_script() {
  local case_name="$1"
  local script_path="$bin_dir/${case_name}.sh"

  cat > "$script_path" <<EOF
#!/usr/bin/env bash
set -e
source "$_FRAMEWORK_ROOT_/lib/lib_load_env.sh"
unset _LIB_LOAD_ENV_DONE_ _SCRIPT_BASE_ _LOG_SOURCE_ LOG_FILE
lib_load_env
printf "%s|%s|%s|%s|%s|%s|%s|%s" \
  "\$DEBUG" "\$DRY_RUN" "\$QUIET" "\$MAIL_ENABLED" "\$MAIL_TO" "\$MAIL_ON_SUCCESS" "\$LOG_DIR" "\$LOG_RETENTION_DAYS"
EOF

  chmod +x "$script_path"
  printf '%s' "$script_path"
}

create_case_script_with_env_arg() {
  local case_name="$1"
  local env_name="$2"
  local script_path="$bin_dir/${case_name}.sh"

  cat > "$script_path" <<EOF
#!/usr/bin/env bash
set -e
source "$_FRAMEWORK_ROOT_/lib/lib_load_env.sh"
unset _LIB_LOAD_ENV_DONE_ _SCRIPT_BASE_ _LOG_SOURCE_ LOG_FILE
lib_load_env "$env_name"
printf "%s|%s|%s|%s|%s|%s|%s|%s" \
  "\$DEBUG" "\$DRY_RUN" "\$QUIET" "\$MAIL_ENABLED" "\$MAIL_TO" "\$MAIL_ON_SUCCESS" "\$LOG_DIR" "\$LOG_RETENTION_DAYS"
EOF

  chmod +x "$script_path"
  printf '%s' "$script_path"
}

# -----------------------------------------------------------------------------
#  Test: Existiert die Hauptfunktion?
# -----------------------------------------------------------------------------
if declare -F lib_load_env >/dev/null; then
  echo "✔ Funktion 'lib_load_env()' existiert."
else
  echo "✘ Funktion 'lib_load_env()' fehlt!"
  exit 1
fi

# -----------------------------------------------------------------------------
#  Test: Ohne globale und ohne .env.<scriptname> greifen Defaults
# -----------------------------------------------------------------------------
default_script="$(create_case_script "default_case")"
default_out="$(env -u DEBUG -u DRY_RUN -u QUIET -u MAIL_ENABLED -u MAIL_TO -u MAIL_ON_SUCCESS -u LOG_DIR -u LOG_RETENTION_DAYS "$default_script")"

IFS='|' read -r d_debug d_dry d_quiet d_mail_en d_mail_to d_mail_ok d_log_dir d_ret <<< "$default_out"

assert_eq "0" "$d_debug" "Default DEBUG=0"
assert_eq "0" "$d_dry" "Default DRY_RUN=0"
assert_eq "0" "$d_quiet" "Default QUIET=0"
assert_eq "0" "$d_mail_en" "Default MAIL_ENABLED=0"
assert_eq "" "$d_mail_to" "Default MAIL_TO leer"
assert_eq "0" "$d_mail_ok" "Default MAIL_ON_SUCCESS=0"
assert_eq "$tmp_dir/logs" "$d_log_dir" "Default LOG_DIR relativ zum Skript"
assert_eq "14" "$d_ret" "Default LOG_RETENTION_DAYS=14"

# -----------------------------------------------------------------------------
#  Test: Globale Variablen bleiben aktiv, wenn kein Script-Override existiert
# -----------------------------------------------------------------------------
global_script="$(create_case_script "global_case")"
global_out="$(env DEBUG=1 DRY_RUN=1 QUIET=1 MAIL_ENABLED=1 MAIL_TO=global@example.com MAIL_ON_SUCCESS=1 LOG_DIR="$tmp_dir/global_logs" LOG_RETENTION_DAYS=30 "$global_script")"

IFS='|' read -r g_debug g_dry g_quiet g_mail_en g_mail_to g_mail_ok g_log_dir g_ret <<< "$global_out"

assert_eq "1" "$g_debug" "Global DEBUG bleibt erhalten"
assert_eq "1" "$g_dry" "Global DRY_RUN bleibt erhalten"
assert_eq "1" "$g_quiet" "Global QUIET bleibt erhalten"
assert_eq "1" "$g_mail_en" "Global MAIL_ENABLED bleibt erhalten"
assert_eq "global@example.com" "$g_mail_to" "Global MAIL_TO bleibt erhalten"
assert_eq "1" "$g_mail_ok" "Global MAIL_ON_SUCCESS bleibt erhalten"
assert_eq "$tmp_dir/global_logs" "$g_log_dir" "Global LOG_DIR bleibt erhalten"
assert_eq "30" "$g_ret" "Global LOG_RETENTION_DAYS bleibt erhalten"

# -----------------------------------------------------------------------------
#  Test: .env.<scriptname> hat Vorrang vor globalen Werten
# -----------------------------------------------------------------------------
cat > "$bin_dir/.env.override_case" <<'EOF'
DEBUG=0
DRY_RUN=0
QUIET=0
MAIL_ENABLED=0
MAIL_TO=override@example.com
MAIL_ON_SUCCESS=0
LOG_DIR=/tmp/override_logs
LOG_RETENTION_DAYS=99
EOF

override_script="$(create_case_script "override_case")"
override_out="$(env DEBUG=1 DRY_RUN=1 QUIET=1 MAIL_ENABLED=1 MAIL_TO=global@example.com MAIL_ON_SUCCESS=1 LOG_DIR="$tmp_dir/global_logs2" LOG_RETENTION_DAYS=30 "$override_script")"

IFS='|' read -r o_debug o_dry o_quiet o_mail_en o_mail_to o_mail_ok o_log_dir o_ret <<< "$override_out"

assert_eq "0" "$o_debug" "Script-Override DEBUG hat Vorrang"
assert_eq "0" "$o_dry" "Script-Override DRY_RUN hat Vorrang"
assert_eq "0" "$o_quiet" "Script-Override QUIET hat Vorrang"
assert_eq "0" "$o_mail_en" "Script-Override MAIL_ENABLED hat Vorrang"
assert_eq "override@example.com" "$o_mail_to" "Script-Override MAIL_TO hat Vorrang"
assert_eq "0" "$o_mail_ok" "Script-Override MAIL_ON_SUCCESS hat Vorrang"
assert_eq "/tmp/override_logs" "$o_log_dir" "Script-Override LOG_DIR hat Vorrang"
assert_eq "99" "$o_ret" "Script-Override LOG_RETENTION_DAYS hat Vorrang"

# -----------------------------------------------------------------------------
#  Test: Optionaler Parameter überschreibt die Standarddatei .env.<scriptname>
# -----------------------------------------------------------------------------
cat > "$bin_dir/.env.custom_profile" <<'EOF'
DEBUG=0
DRY_RUN=0
QUIET=0
MAIL_ENABLED=0
MAIL_TO=custom@example.com
MAIL_ON_SUCCESS=0
LOG_DIR=/tmp/custom_logs
LOG_RETENTION_DAYS=77
EOF

custom_script="$(create_case_script_with_env_arg "override_with_arg_case" "custom_profile")"
custom_out="$(env DEBUG=1 DRY_RUN=1 QUIET=1 MAIL_ENABLED=1 MAIL_TO=global@example.com MAIL_ON_SUCCESS=1 LOG_DIR="$tmp_dir/global_logs3" LOG_RETENTION_DAYS=30 "$custom_script")"

IFS='|' read -r c_debug c_dry c_quiet c_mail_en c_mail_to c_mail_ok c_log_dir c_ret <<< "$custom_out"

assert_eq "0" "$c_debug" "Custom-Override DEBUG hat Vorrang"
assert_eq "0" "$c_dry" "Custom-Override DRY_RUN hat Vorrang"
assert_eq "0" "$c_quiet" "Custom-Override QUIET hat Vorrang"
assert_eq "0" "$c_mail_en" "Custom-Override MAIL_ENABLED hat Vorrang"
assert_eq "custom@example.com" "$c_mail_to" "Custom-Override MAIL_TO hat Vorrang"
assert_eq "0" "$c_mail_ok" "Custom-Override MAIL_ON_SUCCESS hat Vorrang"
assert_eq "/tmp/custom_logs" "$c_log_dir" "Custom-Override LOG_DIR hat Vorrang"
assert_eq "77" "$c_ret" "Custom-Override LOG_RETENTION_DAYS hat Vorrang"

# -----------------------------------------------------------------------------
#  Test: Idempotenz - zweiter Aufruf laedt keine spaetere Override-Datei nach
# -----------------------------------------------------------------------------
cat > "$bin_dir/.env.idem_case" <<'EOF'
DEBUG=0
EOF

idempotence_script="$bin_dir/idem_case.sh"
cat > "$idempotence_script" <<EOF
#!/usr/bin/env bash
set -e
source "$_FRAMEWORK_ROOT_/lib/lib_load_env.sh"
unset _LIB_LOAD_ENV_DONE_ _SCRIPT_BASE_ _LOG_SOURCE_ LOG_FILE
lib_load_env
printf "%s|" "\$DEBUG"
printf "DEBUG=1\n" > "$bin_dir/.env.idem_case"
lib_load_env
printf "%s" "\$DEBUG"
EOF
chmod +x "$idempotence_script"

idempotence_out="$(env DEBUG=1 "$idempotence_script")"

IFS='|' read -r i_first i_second <<< "$idempotence_out"
assert_eq "0" "$i_first" "Idempotenz: erster Aufruf laedt Override"
assert_eq "0" "$i_second" "Idempotenz: zweiter Aufruf bleibt unveraendert"

exit 0
