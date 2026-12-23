---
description: "List available ACP commands by category, or summarize a single command"
---

# ACP Command: /acp-help

Execute ACP Enhanced command `/acp-help`.

1. Read and follow **every step** in `agent/commands/acp.help.md`.
2. Treat text after the command in the user's message as command arguments ($ARGUMENTS).
3. Run the command header from the source file, then continue unless the source explicitly waits for input.

**Canonical source**: `agent/commands/acp.help.md`
**Equivalent invocations**: `/acp-help`, `@acp-help`, `@agent/commands/acp.help.md`
