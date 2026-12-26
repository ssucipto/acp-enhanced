# The hook that ACP installed up to v6.45.0, as text. Used by e2e/acp.agents-hook.test.sh.
ACP_HOOK_BLOCK='#!/bin/bash
# ACP: auto-sync AGENTS.md → CLAUDE.md + .github/copilot-instructions.md
if git diff --cached --name-only | grep -q "^AGENTS\.md$"; then
  cp AGENTS.md CLAUDE.md
  cp AGENTS.md .github/copilot-instructions.md
  git add CLAUDE.md .github/copilot-instructions.md
  echo "[ACP] CLAUDE.md and copilot-instructions.md synced from AGENTS.md"
fi'
