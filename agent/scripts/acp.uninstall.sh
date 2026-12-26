#!/bin/bash

# Agent Context Protocol (ACP) Uninstall Script
# This script removes all ACP files from a project
# Usage: ./agent/scripts/acp.uninstall.sh [-y]

set -euo pipefail
trap 'echo "ERROR: $(basename "$0") failed at line $LINENO -- check output above for details." >&2; exit 1' ERR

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

# Check for -y flag
AUTO_CONFIRM=false
if [ "${1:-}" = "-y" ]; then
    AUTO_CONFIRM=true
fi

echo "${YELLOW}Agent Context Protocol (ACP) Uninstall${NC}"
echo "======================================"
echo ""

# Check if agent directory exists
if [ ! -d "agent" ] && [ ! -f "AGENTS.md" ] && [ ! -f "AGENT.md" ]; then
    echo "${YELLOW}No ACP files found in current directory${NC}"
    exit 0
fi

# If not auto-confirmed, show instructions for agents
if [ "$AUTO_CONFIRM" = false ]; then
    echo "${BLUE}Note for AI Agents:${NC}"
    echo "This script requires user confirmation to prevent accidental deletion."
    echo "Please ask the user: 'Do you want to uninstall ACP from this project?'"
    echo "If yes, rerun this script with: ./agent/scripts/acp.uninstall.sh -y"
    echo ""
    echo "${RED}WARNING: This will permanently delete:${NC}"
    echo "  - agent/ directory (all contents)"
    echo "  - AGENT.md, and AGENTS.md when ACP generated it (plus identical CLAUDE.md / Copilot copies)"
    echo "  - acp-* and git-* IDE command wrappers"
    echo ""
    echo "Make sure you have committed any important changes to git."
    echo ""
    
    read -p "Are you sure you want to remove all ACP files? (y/N) " -n 1 -r
    echo
    
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo "Uninstall cancelled. No files were deleted."
        exit 0
    fi
fi

echo ""
echo "Removing ACP files..."

# Wrappers first: names come from the command docs about to be removed.
for doc in agent/commands/acp.*.md agent/commands/git.*.md; do
    [ -f "$doc" ] || continue
    name=$(basename "$doc" .md)
    name=${name/./-}
    rm -f ".cursor/commands/${name}.md" ".claude/commands/${name}.md" \
        ".opencode/commands/${name}.md" ".github/prompts/${name}.prompt.md"
    if grep -qsF "**Canonical source**: \`${doc}\`" ".clinerules/workflows/${name}.md"; then rm -f ".clinerules/workflows/${name}.md"; fi
done
echo "${GREEN}✓${NC} Removed ACP command wrappers"

# AGENTS.md only when it is ACP's; copies only while identical to it
if [ -f "AGENTS.md" ] && grep -q '^## Context Loading Protocol' AGENTS.md; then
    for copy in CLAUDE.md .github/copilot-instructions.md; do
        if [ -f "$copy" ] && cmp -s AGENTS.md "$copy"; then
            rm -f "$copy"
            echo "${GREEN}✓${NC} Removed ${copy}"
        fi
    done
    rm -f AGENTS.md
    echo "${GREEN}✓${NC} Removed AGENTS.md"
fi

# Remove agent directory
if [ -d "agent" ]; then
    rm -rf agent
    echo "${GREEN}✓${NC} Removed agent/ directory"
fi

# Remove AGENT.md
if [ -f "AGENT.md" ]; then
    rm -f AGENT.md
    echo "${GREEN}✓${NC} Removed AGENT.md"
fi

echo ""
echo "${GREEN}Uninstall complete!${NC}"
echo ""
echo "All ACP files have been removed from this project."
echo "Use 'git status' to see what was deleted."
echo ""
