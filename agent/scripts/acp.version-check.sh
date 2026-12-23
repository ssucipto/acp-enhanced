#!/bin/bash

# ACP Version Check Script
# Extracts and displays the current ACP version from AGENT.md
#
# Exit codes: 0 success | 1 missing AGENT.md or parse error | 2 reserved

set -euo pipefail
trap 'echo "[acp.version-check] Error on line $LINENO" >&2; exit 1' ERR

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

# Prefer AGENTS.md; fall back to legacy AGENT.md
if [ -f "AGENTS.md" ]; then
    ENTRY="AGENTS.md"
    VERSION=$(sed -nE 's/^> v([0-9]+\.[0-9]+\.[0-9]+).*/\1/p' AGENTS.md | head -n1)
elif [ -f "AGENT.md" ]; then
    ENTRY="AGENT.md"
    VERSION=""
else
    echo "Error: AGENTS.md or AGENT.md not found in current directory"
    echo "This script should be run from your project root."
    exit 1
fi

if [ -z "$VERSION" ] && [ -f "AGENT.md" ]; then
    ENTRY="AGENT.md"
    VERSION=$(grep -m 1 "^\*\*Version\*\*:" AGENT.md | sed 's/.*: //' || true)
fi
if [ -z "$VERSION" ]; then
    echo "Error: could not read a version from ${ENTRY}"
    exit 1
fi
CREATED=$(grep -m 1 "^\*\*Created\*\*:" "$ENTRY" | sed 's/.*: //' || true)
STATUS=$(grep -m 1 "^\*\*Status\*\*:" "$ENTRY" | sed 's/.*: //' || true)

# Display version information
echo "${BLUE}📦 ACP Version Information${NC}"
echo ""
echo "Version: $VERSION"
[ -z "$CREATED" ] || echo "Created: $CREATED"
[ -z "$STATUS" ] || echo "Status: $STATUS"
echo ""
echo "${GREEN}✓${NC} ACP is installed"
echo ""
echo "To check for updates: ./agent/scripts/acp.version-check-for-updates.sh"
echo "To update ACP: ./agent/scripts/acp.version-update.sh"
