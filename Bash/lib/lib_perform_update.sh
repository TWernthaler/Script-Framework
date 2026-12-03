#!/usr/bin/env bash
# =============================================================================
#  Module:       lib_perform_update.sh
#  Purpose:      Plattformneutrale Update-Engine (apt, dnf, pacman, zypper)
# =============================================================================

lib_perform_update() {
  if command -v apt >/dev/null 2>&1; then
    lib_log_info "Debian/Ubuntu erkannt (apt)"
    lib_run_cmd "sudo apt update -y"      || return 3
    lib_run_cmd "sudo apt upgrade -y"     || return 3
    lib_run_cmd "sudo apt autoremove -y"  || return 3
    lib_log_success "apt-Update abgeschlossen"
    return 0

  elif command -v dnf >/dev/null 2>&1; then
    lib_log_info "Fedora/RHEL/CentOS erkannt (dnf)"
    lib_run_cmd "sudo dnf upgrade --refresh -y" || return 3
    lib_run_cmd "sudo dnf autoremove -y"        || return 3
    lib_log_success "dnf-Update abgeschlossen"
    return 0

  elif command -v pacman >/dev/null 2>&1; then
    lib_log_info "Arch Linux erkannt (pacman)"
    lib_run_cmd "sudo pacman -Syu --noconfirm" || return 3
    lib_log_success "pacman-Update abgeschlossen"
    return 0

  elif command -v zypper >/dev/null 2>&1; then
    lib_log_info "openSUSE erkannt (zypper)"
    lib_run_cmd "sudo zypper refresh"     || return 3
    lib_run_cmd "sudo zypper update -y"   || return 3
    lib_log_success "zypper-Update abgeschlossen"
    return 0

  else
    lib_log_error "Unbekannte Distribution – kein apt, dnf, pacman oder zypper gefunden."
    return 1
  fi
}
