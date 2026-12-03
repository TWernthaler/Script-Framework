#!/usr/bin/env bash
# =============================================================================
#  Module:       lib_self_update.sh
#  Purpose:      Aktualisiert das Framework aus einem Git-Repository
#
#  Notes:
#    - SELFUPDATE_REPO (default: origin)
#    - SELFUPDATE_BRANCH (default: main)
# =============================================================================

lib_self_update() {
  local repo="${SELFUPDATE_REPO:-origin}"
  local branch="${SELFUPDATE_BRANCH:-main}"

  lib_log_info "Self-Update: Hole Updates von $repo/$branch"

  if ! git -C "$_SCRIPT_DIR_/.." pull "$repo" "$branch"; then
    lib_log_error "Self-Update fehlgeschlagen"
    return 1
  fi

  lib_log_success "Self-Update abgeschlossen"
}
