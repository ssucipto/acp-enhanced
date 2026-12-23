#!/bin/bash

# Agent Context Protocol (ACP) Update Checker
# This script checks if updates are available for AGENT.md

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

# Repository URL
REPO_URL="https://raw.githubusercontent.com/ssucipto/acp-enhanced/mainline"
CHANGELOG_URL="$REPO_URL/CHANGELOG.md"

# Silent mode (no output, just exit codes)
SILENT=false
if [ "${1:-}" = "--silent" ] || [ "${1:-}" = "-s" ]; then
    SILENT=true
fi

# Prefer AGENTS.md; fall back to legacy AGENT.md
if [ -f "AGENTS.md" ]; then
    ENTRY="AGENTS.md"
elif [ -f "AGENT.md" ]; then
    ENTRY="AGENT.md"
else
    if [ "$SILENT" = false ]; then
        echo "${RED}Error: AGENTS.md or AGENT.md not found in current directory${NC}" >&2
        echo "This script should be run from your project root." >&2
    fi
    exit 2
fi

LATEST="$(mktemp)"
trap 'rm -f "$LATEST"' EXIT

if [ "$SILENT" = false ]; then
    echo "${BLUE}Checking for updates...${NC}"
fi

fetch_latest() {
    if command -v curl >/dev/null 2>&1; then
        curl -fsSL "$REPO_URL/$ENTRY" -o "$LATEST" 2>/dev/null
    elif command -v wget >/dev/null 2>&1; then
        wget -q "$REPO_URL/$ENTRY" -O "$LATEST" 2>/dev/null
    else
        return 1
    fi
}

if ! fetch_latest; then
    if [ "$SILENT" = false ]; then
        echo "${RED}Error: Failed to download latest ${ENTRY}${NC}" >&2
        echo "Check your internet connection and that curl or wget is installed." >&2
    fi
    exit 2
fi

# Compare files
if cmp -s "$ENTRY" "$LATEST"; then
    # Files are identical - no updates
    if [ "$SILENT" = false ]; then
        echo "${GREEN}✓${NC} Your ${ENTRY} is up to date!"
    fi
    exit 0
else
    # Files differ - updates available
    if [ "$SILENT" = false ]; then
        echo "${YELLOW}⚠${NC}  Updates are available for ${ENTRY}"
        echo ""
        
        # Download and display changelog
        echo "Recent changes:"
        echo "---------------"
        if command -v curl &> /dev/null; then
            curl -fsSL "$CHANGELOG_URL" 2>/dev/null | head -n 50
        elif command -v wget &> /dev/null; then
            wget -q "$CHANGELOG_URL" -O - 2>/dev/null | head -n 50
        fi
        echo ""
        echo "To update, run: ./agent/scripts/acp.version-update.sh"
        echo "Or: curl -fsSL https://raw.githubusercontent.com/ssucipto/acp-enhanced/mainline/agent/scripts/acp.version-update.sh | bash"
    fi
    exit 1
fi
