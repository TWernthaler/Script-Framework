#!/usr/bin/env bash
# =============================================================================
#  Module:       lib_sysinfo.sh
#  Purpose:      Systeminformationen (OS, Kernel, CPU, RAM, Uptime)
# =============================================================================

lib_sysinfo() {
  lib_log_info "Systeminformationen:"
  lib_log_info "Hostname: $(hostname)"
  lib_log_info "Kernel:   $(uname -r)"

  if [[ -f /etc/os-release ]]; then
    lib_log_info "OS:       $(grep PRETTY_NAME /etc/os-release | cut -d= -f2- | tr -d '"')"
  fi

  if command -v lscpu >/dev/null 2>&1; then
    lib_log_info "CPU:      $(lscpu | awk -F: '/Model name/ {print $2}' | xargs)"
  fi

  if command -v free >/dev/null 2>&1; then
    lib_log_info "RAM:      $(free -h | awk '/Mem:/ {print $2}')"
  fi

  lib_log_info "Uptime:   $(uptime -p)"
}
