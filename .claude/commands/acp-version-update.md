---
description: "Update ACP files (AGENTS.md, commands, templates, scripts) to the latest version"
---

# ACP Command: /acp-version-update

Execute ACP Enhanced command `/acp-version-update`.

1. Read and follow **every step** in `agent/commands/acp.version-update.md`.
2. Treat text after the command in the user's message as command arguments ($ARGUMENTS).
3. Run the command header from the source file, then continue unless the source explicitly waits for input.

**Canonical source**: `agent/commands/acp.version-update.md`
**Equivalent invocations**: `/acp-version-update`, `@acp-version-update`, `@agent/commands/acp.version-update.md`
