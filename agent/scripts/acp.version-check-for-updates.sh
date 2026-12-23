#!/bin/bash

# Agent Context Protocol (ACP) Update Checker
# Compares the installed version with the latest ACP Enhanced release (mainline).
#
# Exit codes: 0 up to date | 1 update available | 2 not installed or cannot check

set -euo pipefail
trap 'echo "[acp.version-check-for-updates] Error on line $LINENO" >&2; exit 1' ERR

# Colors for output using tput (more reliable than ANSI codes)
if command -v tput >/dev/null 2>&1 && [ -t 1 ]; then
    RED=$(tput setaf 1)
    GREEN=$(tput setaf 2)
    YELLOW=$(tput setaf 3)
    BLUE=$(tput setaf 4)
    BOLD=$(tput bold)
    NC=$(tput sgr0)
else
    RED=''
    GREEN=''
    YELLOW=''
    BLUE=''
    BOLD=''
    NC=''
fi

. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/acp.common.sh"

REPO_URL="https://raw.githubusercontent.com/ssucipto/acp-enhanced/mainline"

SILENT=false
if [ "${1:-}" = "--silent" ] || [ "${1:-}" = "-s" ]; then
    SILENT=true
fi
say() { [ "$SILENT" = true ] || echo "$@"; }
fail() { [ "$SILENT" = true ] || printf '%s\n' "${RED}Error: $1${NC}" "${2:-}" >&2; exit 2; }

LOCAL_VERSION="$(acp_local_version)"
[ -n "$LOCAL_VERSION" ] || fail "no ACP version found (agent/manifest.yaml, AGENTS.md or AGENT.md)" \
    "Run this script from your project root."

WORK_DIR="$(mktemp -d)"
# Bash 3.2 hands status 0 to an EXIT trap after an unbound-variable abort.
ACP_DONE=false
trap '_rc=$?; rm -rf "$WORK_DIR"; [ "$ACP_DONE" = true ] || [ "$_rc" -ne 0 ] || { echo "ERROR: acp.version-check-for-updates.sh stopped before finishing" >&2; _rc=2; }; exit "$_rc"' EXIT

# Copy one upstream file to $WORK_DIR. ACP_UPSTREAM_ROOT reads a local checkout instead.
fetch() {
    local out="$WORK_DIR/$1"
    if [ -n "${ACP_UPSTREAM_ROOT:-}" ]; then
        cp "$ACP_UPSTREAM_ROOT/$1" "$out" 2>/dev/null
    elif command -v curl >/dev/null 2>&1; then
        curl -fsSL --max-time 30 "$REPO_URL/$1" -o "$out" 2>/dev/null
    elif command -v wget >/dev/null 2>&1; then
        wget -q -T 30 "$REPO_URL/$1" -O "$out" 2>/dev/null
    else
        return 1
    fi
}

say "${BLUE}Checking for updates...${NC}"
REMOTE_VERSION=""
if fetch package.yaml; then
    REMOTE_VERSION="$(_acp_semver_after 'version: *"?' < "$WORK_DIR/package.yaml")"
fi
if [ -z "$REMOTE_VERSION" ] && fetch AGENTS.md; then
    REMOTE_VERSION="$(_acp_semver_after '> v' < "$WORK_DIR/AGENTS.md")"
fi
[ -n "$REMOTE_VERSION" ] || fail "could not read the latest ACP version" \
    "Check your internet connection and that curl or wget is installed."

if [ "$(compare_versions "$LOCAL_VERSION" "$REMOTE_VERSION")" != "newer" ]; then
    say "${GREEN}✓${NC} ACP is up to date (installed v${LOCAL_VERSION}, latest v${REMOTE_VERSION})"
    { ACP_DONE=true; exit 0; }
fi

say "${YELLOW}⚠${NC}  Update available: v${LOCAL_VERSION} → v${REMOTE_VERSION}"
if [ "$SILENT" = false ]; then
    echo ""
    if fetch CHANGELOG.md; then
        echo "Recent changes:"
        echo "---------------"
        head -n 50 "$WORK_DIR/CHANGELOG.md"
        echo ""
    fi
    echo "To update, run: ./agent/scripts/acp.version-update.sh"
fi
exit 1
