---
description: "End-of-session memory commit — write session summary, stamp completed tasks, archive old entries if needed, auto-sync session and pattern documents"
---

# ACP Command: /acp-commit

Execute ACP Enhanced command `/acp-commit`.

1. Read and follow **every step** in `agent/commands/acp.commit.md`.
2. Treat text after the command in the user's message as command arguments ($ARGUMENTS).
3. Run the command header from the source file, then continue unless the source explicitly waits for input.

**Canonical source**: `agent/commands/acp.commit.md`
**Equivalent invocations**: `/acp-commit`, `@acp-commit`, `@agent/commands/acp.commit.md`
