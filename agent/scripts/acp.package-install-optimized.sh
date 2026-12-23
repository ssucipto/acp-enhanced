#!/usr/bin/env bash
# acp.package-install-optimized.sh — compatibility entry point.
# The batched variant needed Bash 4 (associative arrays, namerefs) and could not
# run on macOS. It now delegates to acp.package-install.sh with the same arguments.
# Usage: ./agent/scripts/acp.package-install-optimized.sh [package-install options]

set -euo pipefail
trap 'echo "[acp.package-install-optimized] Error on line $LINENO" >&2; exit 1' ERR

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
exec bash "${SCRIPT_DIR}/acp.package-install.sh" "$@"
