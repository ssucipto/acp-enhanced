---
description: "Show how ACP commands are used in this project and suggest better workflows, with the user's permission"
---

# ACP Command: /acp-insights

Execute ACP Enhanced command `/acp-insights`.

1. Read and follow **every step** in `agent/commands/acp.insights.md`.
2. Treat text after the command in the user's message as command arguments ($ARGUMENTS).
3. Run the command header from the source file, then continue unless the source explicitly waits for input.

**Canonical source**: `agent/commands/acp.insights.md`
**Equivalent invocations**: `/acp-insights`, `@acp-insights`, `@agent/commands/acp.insights.md`
