#!/usr/bin/env bash
# =============================================================================
#  Module:       lib_health_check.sh
#  Purpose:      System-Health-Checks (CPU, RAM, Disk, Netzwerk, DNS, Packages)
#
#  Notes:
#    - Nutzt lib_run_cmd() und lib_log_*() aus lib_utils.sh und lib_log.sh
#    - Keine externen Abhängigkeiten außer Standard-Linux-Tools
# =============================================================================

lib_health_check() {
  lib_log_info "Starte System-Health-Checks…"

  # CPU Load
  if [[ -r /proc/loadavg ]]; then
    local load
    load=$(awk '{print $1}' /proc/loadavg)
    lib_log_info "CPU Load (1min): $load"
  else
    lib_log_warn "/proc/loadavg nicht lesbar – CPU-Load nicht verfügbar"
  fi

  # RAM
  if command -v free >/dev/null 2>&1; then
    local used total
    used=$(free -m | awk '/Mem:/ {print $3}')
    total=$(free -m | awk '/Mem:/ {print $2}')
    lib_log_info "RAM: ${used}MB / ${total}MB"
  else
    lib_log_warn "'free' nicht verfügbar – RAM-Info nicht verfügbar"
  fi

  # Disk
  if command -v df >/dev/null 2>&1; then
    lib_log_info "Disk-Auslastung (/): $(df -h / | awk 'NR==2 {print $5}')"
  else
    lib_log_warn "'df' nicht verfügbar – Disk-Info nicht verfügbar"
  fi

  # Netzwerk
  if command -v ping >/dev/null 2>&1; then
    if ping -c1 -W1 1.1.1.1 >/dev/null 2>&1; then
      lib_log_info "Netzwerk: OK (Internet erreichbar)"
    else
      lib_log_warn "Netzwerk: Kein Internet – Updates könnten fehlschlagen"
    fi
  else
    lib_log_warn "'ping' nicht verfügbar – Netzwerktest übersprungen"
  fi

  # DNS
  if command -v getent >/dev/null 2>&1; then
    if getent hosts google.com >/dev/null 2>&1; then
      lib_log_info "DNS: OK"
    else
      lib_log_warn "DNS: Auflösung fehlgeschlagen"
    fi
  else
    lib_log_warn "'getent' nicht verfügbar – DNS-Test übersprungen"
  fi

  # Paketmanager-Integrität
  if command -v apt >/dev/null 2>&1; then
    lib_run_cmd "sudo apt -f install" || lib_log_warn "apt: Paketfehler vorhanden"
  elif command -v pacman >/dev/null 2>&1; then
    lib_run_cmd "sudo pacman -Qk" || lib_log_warn "pacman: Integritätsfehler"
  elif command -v dnf >/dev/null 2>&1; then
    lib_run_cmd "sudo dnf check" || lib_log_warn "dnf: Paketfehler"
  elif command -v zypper >/dev/null 2>&1; then
    lib_run_cmd "sudo zypper verify" || lib_log_warn "zypper: Paketfehler"
  fi

  lib_log_success "Health-Checks abgeschlossen"
}
