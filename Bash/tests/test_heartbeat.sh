#!/usr/bin/env bash
# shellcheck disable=SC2016  # Begründung: Testcode wird bewusst in einfachen Anführungszeichen an eine frische bash -c übergeben und soll erst dort expandieren.
# =============================================================================
#  Test:          test_heartbeat.sh
#  Purpose:       Tests für Modul lib_heartbeat.sh gegen einen lokalen
#                 HTTP-Test-Server (keine echte Healthchecks-Instanz)
#
#  Author:        Thomas Wernthaler
#  Created:       2026-12-03
# =============================================================================

set -uo pipefail

_SCRIPT_DIR_="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
_FRAMEWORK_ROOT_="$(realpath "$_SCRIPT_DIR_/..")"
MODULE="$_FRAMEWORK_ROOT_/lib/lib_heartbeat.sh"

echo "Starte Test für Modul lib_heartbeat.sh"

tmp="$(mktemp -d)"
server_pid=""
cleanup() {
    [[ -n "$server_pid" ]] && kill "$server_pid" 2>/dev/null
    rm -rf "$tmp"
}
trap cleanup EXIT
failures=0
pass() { echo "✔ $*"; }
fail() { echo "✘ $*"; failures=$((failures + 1)); }
check() { local d="$1"; shift; if "$@"; then pass "$d"; else fail "$d"; fi; }

# --- Lokaler Test-Server: protokolliert jeden Request als JSON-Zeile ----------
cat > "$tmp/server.py" <<'PY'
import json, sys, urllib.parse
from http.server import BaseHTTPRequestHandler, HTTPServer
log_path, port_path = sys.argv[1], sys.argv[2]
class H(BaseHTTPRequestHandler):
    def do_POST(self):
        n = int(self.headers.get("Content-Length") or 0)
        body = self.rfile.read(n).decode("utf-8", "replace")
        u = urllib.parse.urlsplit(self.path)
        with open(log_path, "a") as f:
            f.write(json.dumps({"path": u.path, "rid": urllib.parse.parse_qs(u.query).get("rid", [""])[0], "body": body}) + "\n")
        code = 500 if "server-error" in u.path else 200
        self.send_response(code); self.end_headers(); self.wfile.write(b"OK")
    do_GET = do_POST
    def log_message(self, *a): pass
srv = HTTPServer(("127.0.0.1", 0), H)
open(port_path, "w").write(str(srv.server_address[1]))
srv.serve_forever()
PY
python3 "$tmp/server.py" "$tmp/requests.log" "$tmp/port" &
server_pid=$!
for _ in $(seq 1 50); do [[ -s "$tmp/port" ]] && break; sleep 0.1; done
port="$(cat "$tmp/port")"
base="http://127.0.0.1:$port"
: > "$tmp/requests.log"

reqs() { wc -l < "$tmp/requests.log" | tr -d ' '; }
field() { python3 -c 'import json,sys; print(json.loads(open(sys.argv[1]).read().splitlines()[int(sys.argv[2])])[sys.argv[3]])' "$tmp/requests.log" "$1" "$2"; }
reset_log() { : > "$tmp/requests.log"; }
# Führt Code in einer frischen Shell aus, in der NUR lib_heartbeat geladen ist.
hb() { env -i PATH="$PATH" HOME="$HOME" "$@" bash -c "set -euo pipefail; source '$MODULE'; $HB_CODE"; }

# 1. Konvention und Eigenständigkeit
check "Hauptfunktion lib_heartbeat() existiert" bash -c "source '$MODULE'; declare -F lib_heartbeat >/dev/null"

# 2. Start / Erfolg / Fehler mit gemeinsamer Run-ID
reset_log
HB_CODE='lib_heartbeat_start; lib_heartbeat_success "alles ok"; lib_heartbeat_fail "kaputt"'
hb HEARTBEAT_URL="$base/ping/abc-uuid"
check "Drei Pings gesendet" [ "$(reqs)" = 3 ]
check "Pfade start, Erfolg, fail" [ "$(field 0 path) $(field 1 path) $(field 2 path)" = "/ping/abc-uuid/start /ping/abc-uuid /ping/abc-uuid/fail" ]
check "Gleiche Run-ID für alle Pings" bash -c '[[ -n "$1" && "$1" == "$2" && "$1" == "$3" ]]' _ "$(field 0 rid)" "$(field 1 rid)" "$(field 2 rid)"
check "Body wird übertragen" [ "$(field 1 body)" = "alles ok" ]

# 3. Exit-Codes
reset_log
HB_CODE='lib_heartbeat_exit 0 "fein"; lib_heartbeat_exit 3 "drei"; lib_heartbeat exit 0'
hb HEARTBEAT_URL="$base/ping/abc-uuid"
check "Exit-Code-Pfade /0, /3, /0" [ "$(field 0 path) $(field 1 path) $(field 2 path)" = "/ping/abc-uuid/0 /ping/abc-uuid/3 /ping/abc-uuid/0" ]

# 4. Slug-Modus
reset_log
HB_CODE='lib_heartbeat_success'
hb HEARTBEAT_BASE_URL="$base/ping/" HEARTBEAT_PING_KEY="pk123" HEARTBEAT_SLUG="borg-k700183"
check "Slug-Modus: /ping/<key>/<slug>" [ "$(field 0 path)" = "/ping/pk123/borg-k700183" ]

# 5. Body mit führendem @ wird wörtlich gesendet (kein Datei-Upload)
reset_log
printf 'GEHEIM' > "$tmp/secret.txt"
HB_CODE="lib_heartbeat_success '@$tmp/secret.txt'"
hb HEARTBEAT_URL="$base/ping/abc-uuid"
check "Body '@datei' wird wörtlich übertragen, nicht die Datei" [ "$(field 0 body)" = "@$tmp/secret.txt" ]

# 6. Body-Limit
reset_log
HB_CODE='lib_heartbeat_success "$(printf "x%.0s" $(seq 1 500))"'
hb HEARTBEAT_URL="$base/ping/abc-uuid" HEARTBEAT_BODY_LIMIT=100
check "Body auf HEARTBEAT_BODY_LIMIT gekürzt" [ "$(field 0 body | tr -d '\n' | wc -c)" = 100 ]

# 7. Fehler-Ping mit Logauszug
reset_log
printf 'zeile1\nzeile2\nletzte-zeile\n' > "$tmp/job.log"
HB_CODE='lib_heartbeat_fail "Fehler X"'
hb HEARTBEAT_URL="$base/ping/abc-uuid" HEARTBEAT_LOG_FILE="$tmp/job.log" HEARTBEAT_LOG_LINES=2
body="$(field 0 body)"
check "Fehler-Ping enthält Meldung und letzte Logzeilen" bash -c '[[ "$1" == "Fehler X"* && "$1" == *zeile2* && "$1" == *letzte-zeile* && "$1" != *zeile1* ]]' _ "$body"

# 8. DRY_RUN und fehlende Konfiguration senden nichts
reset_log
HB_CODE='lib_heartbeat_start; lib_heartbeat_fail x'
hb HEARTBEAT_URL="$base/ping/abc-uuid" DRY_RUN=1 2>/dev/null
check "DRY_RUN=1 sendet nichts" [ "$(reqs)" = 0 ]
hb 2>/dev/null
check "Ohne Konfiguration: nichts gesendet, kein Abbruch" [ "$(reqs)" = 0 ]

# 9. Server nicht erreichbar / Serverfehler: Warnung, Rückgabe 0, set -e bricht nicht ab
HB_CODE='lib_heartbeat_success x; echo weiter'
out="$(hb HEARTBEAT_URL="http://127.0.0.1:9/ping/geheime-uuid" HEARTBEAT_RETRIES=0 HEARTBEAT_TIMEOUT=2 2>&1)"
check "Unerreichbarer Server: Skript läuft weiter" bash -c '[[ "$1" == *weiter* ]]' _ "$out"
check "Warnung enthält die UUID nicht" bash -c '[[ "$1" == *"<redacted>"* && "$1" != *geheime-uuid* ]]' _ "$out"
out="$(hb HEARTBEAT_URL="$base/ping/server-error" HEARTBEAT_RETRIES=0 2>&1)"
check "HTTP 500: Warnung, Skript läuft weiter" bash -c '[[ "$1" == *weiter* && "$1" == *failed* ]]' _ "$out"

# 10. http:// außerhalb von localhost nur mit Freigabe
reset_log
HB_CODE='lib_heartbeat_success x; echo weiter'
out="$(hb HEARTBEAT_URL="http://example.invalid/ping/uuid" 2>&1)"
check "Unsicheres http:// wird abgelehnt (kein Request, Hinweis)" bash -c '[[ "$1" == *insecure* && "$1" == *weiter* ]]' _ "$out"

# 11. Befehls-Wrapper
reset_log
HB_CODE='lib_heartbeat_run bash -c "echo hallo-out; echo hallo-err >&2; exit 0"'
check "lib_heartbeat_run: Erfolg liefert 0" hb HEARTBEAT_URL="$base/ping/abc-uuid"
check "lib_heartbeat_run: Pfade start und /0" [ "$(field 0 path) $(field 1 path)" = "/ping/abc-uuid/start /ping/abc-uuid/0" ]
check "lib_heartbeat_run: Ausgabe (stdout+stderr) im Body" bash -c '[[ "$1" == *hallo-out* && "$1" == *hallo-err* ]]' _ "$(field 1 body)"
reset_log
HB_CODE='rc=0; lib_heartbeat_run bash -c "echo boom; exit 7" || rc=$?; echo "rc=$rc"'
out="$(hb HEARTBEAT_URL="$base/ping/abc-uuid")"
check "lib_heartbeat_run: Fehler liefert Exit-Code 7 (auch unter set -e)" bash -c '[[ "$1" == *rc=7* ]]' _ "$out"
check "lib_heartbeat_run: Exit-Code-Ping /7" [ "$(field 1 path)" = "/ping/abc-uuid/7" ]

# 12. Integration mit geladenem Framework (lib_log_*/lib_is_true vorhanden)
reset_log
check "Läuft auch mit allen Framework-Modulen geladen" bash -c "
    for m in '$_FRAMEWORK_ROOT_'/lib/lib_*.sh; do source \"\$m\"; done
    export QUIET=1 LOG_FILE='$tmp/fw.log' HEARTBEAT_URL='$base/ping/fw'
    lib_heartbeat success 'via framework'"
check "Framework-Variante hat gepingt" [ "$(field 0 path)" = "/ping/fw" ]

if (( failures > 0 )); then
    echo "✘ $failures Prüfung(en) fehlgeschlagen"
    exit 1
fi
echo "✔ Alle Heartbeat-Prüfungen bestanden"
