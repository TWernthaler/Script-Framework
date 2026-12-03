#!/usr/bin/env bash
# =============================================================================
#  Test:          test_send_mail.sh
#  Purpose:       Test für Modul lib_send_mail.sh
#
#  Author:        Thomas Wernthaler
#  Maintainer:    Thomas Wernthaler
#
#  Created:       2026-03-30
# =============================================================================

_SCRIPT_DIR_="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
_FRAMEWORK_ROOT_="$(realpath "$_SCRIPT_DIR_/..")"

# Module laden
for module in "$_FRAMEWORK_ROOT_/lib/"lib_*.sh; do
  # shellcheck source=/dev/null
  source "$module"
done

echo "Starte Test für Modul lib_send_mail.sh"

tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT

# Pflicht-Env-Vars als export: werden von gesourcten lib-Funktionen ausgelesen
export LOG_FILE="$tmp_dir/test_mail.log"
export _LOG_SOURCE_="test_mail"
export QUIET=1

MAIL_CALL_FILE="$tmp_dir/mail_calls.log"
touch "$MAIL_CALL_FILE"

# shellcheck disable=SC2317,SC2329
# Test-Stub: mail() wird indirekt durch lib_send_mail aufgerufen
mail() {
  echo "mail called" >> "$MAIL_CALL_FILE"
  cat >/dev/null
}

# -----------------------------------------------------------------------------
#  Test:          test_send_mail.sh
# -----------------------------------------------------------------------------
if declare -F lib_send_mail >/dev/null; then
  echo "✔ Funktion 'lib_send_mail()' existiert."
else
  echo "✘ Funktion 'lib_send_mail()' fehlt!"
  exit 1
fi

# ----------------------------------------------------------------------------
#  Test:          test_send_mail.sh
# ----------------------------------------------------------------------------
export MAIL_ENABLED=0
export MAIL_TO=""
export DRY_RUN=0
if ! lib_send_mail "subject" "body"; then
  echo "✘ lib_send_mail muss bei MAIL_ENABLED=0 erfolgreich no-op sein"
  exit 1
fi
echo "✔ MAIL_ENABLED=0 wird korrekt als no-op behandelt"

# ----------------------------------------------------------------------------
#  Test:          test_send_mail.sh
# ----------------------------------------------------------------------------
export MAIL_ENABLED=1
export MAIL_TO=""
if lib_send_mail "subject" "body"; then
  echo "✘ lib_send_mail muss ohne MAIL_TO fehlschlagen"
  exit 1
fi
echo "✔ Fehlender MAIL_TO wird korrekt als Fehler erkannt"

# ----------------------------------------------------------------------------
#  Test:          test_send_mail.sh
# ----------------------------------------------------------------------------
export MAIL_ENABLED=1
export MAIL_TO="test@example.com"
export DRY_RUN=1
: > "$MAIL_CALL_FILE"
if ! lib_send_mail "subject" "body"; then
  echo "✘ lib_send_mail muss im DRY_RUN erfolgreich sein"
  exit 1
fi
if [[ -s "$MAIL_CALL_FILE" ]]; then
  echo "✘ Im DRY_RUN wurde unerwartet mail aufgerufen"
  exit 1
fi
echo "✔ DRY_RUN unterdrueckt den Mailversand"

# ----------------------------------------------------------------------------
#  Test:          test_send_mail.sh
# ----------------------------------------------------------------------------
export DRY_RUN=0
: > "$MAIL_CALL_FILE"
if ! lib_send_mail "subject" "body"; then
  echo "✘ lib_send_mail sollte ohne DRY_RUN erfolgreich sein"
  exit 1
fi
mail_calls_count="$(wc -l < "$MAIL_CALL_FILE" | tr -d ' ')"
if [[ "$mail_calls_count" -ne 1 ]]; then
  echo "✘ Ohne DRY_RUN wurde mail nicht genau einmal aufgerufen"
  exit 1
fi
echo "✔ Ohne DRY_RUN wird mail genau einmal aufgerufen"

exit 0
