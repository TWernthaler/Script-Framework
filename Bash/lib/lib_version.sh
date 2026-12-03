#!/usr/bin/env bash
# =============================================================================
#  Module:       lib_version.sh
#  Purpose:      Automatische Versionierung über Git-Tags
#
#  Notes:
#    - get_version(): liefert SemVer aus Git
#    - get_commit(): liefert Commit-Hash
# =============================================================================

# Liefert die Version basierend auf Git-Tags
lib_get_version() {
  git -C "$_SCRIPT_DIR_/.." describe --tags --always 2>/dev/null || echo "0.0.0"
}

# Liefert den Commit-Hash
lib_get_commit() {
  git -C "$_SCRIPT_DIR_/.." rev-parse --short HEAD 2>/dev/null || echo "unknown"
}
