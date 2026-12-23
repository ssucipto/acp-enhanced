#!/bin/bash

# ACP Version Check Script
# Displays the installed ACP version (agent/manifest.yaml, AGENTS.md or AGENT.md)
#
# Exit codes: 0 success | 1 no version found | 2 reserved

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

. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/acp.common.sh"

VERSION="$(acp_local_version)"
if [ -z "$VERSION" ]; then
    echo "Error: no ACP version found in agent/manifest.yaml, AGENTS.md or AGENT.md"
    echo "This script should be run from your project root."
    exit 1
fi
CREATED=""
STATUS=""
if [ -f AGENT.md ]; then
    CREATED=$(grep -m 1 "^\*\*Created\*\*:" AGENT.md | sed 's/.*: //' || true)
    STATUS=$(grep -m 1 "^\*\*Status\*\*:" AGENT.md | sed 's/.*: //' || true)
fi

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
