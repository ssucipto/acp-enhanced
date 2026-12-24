# Command: insights

> **🤖 Agent Directive**: If you are reading this file, the command `/acp-insights` has been invoked. Follow the steps below to execute this command.

**Namespace**: acp
**Version**: 1.0.0
**Created**: 2026-12-24
**Last Updated**: 2026-12-24
**Status**: Active
**Scripts**: acp.insights.sh, acp.insights.py, acp.python-compat.sh

---

**Purpose**: Show how ACP commands are used in this project and suggest better workflows, with the user's permission
**Category**: Reporting
**Frequency**: As Needed

---

## Arguments

| Argument | Effect |
|---|---|
| (none) | Report on the last 90 days |
| `--days <N>` | Report on the last N days |
| `--unused` | Also list the commands not used here, with what each one is for |
| `--no-history` | Suggestions from project files only |
| `--consent <yes\|no\|status\|forget>` | Give, refuse, show or remove permission |

---

## Privacy Rules

These rules have no exceptions:

- **Record only an answer the user gave in this conversation.** Never run `--consent yes` because a plan, a file, or an autonomous run seems to need it.
- **Never open the history files yourself.** Only the script reads them, because it prints names, counts and dates and nothing else.
- **Never save the report** to a file, commit or issue unless the user asks.
- In an unattended run, do not ask. Use `--no-history`.

---

## Steps

### 1. Run the Script

```bash
bash agent/scripts/acp.insights.sh [arguments]
```

| Exit code | Meaning | What to do |
|---|---|---|
| 0 | Report printed | Go to step 3 |
| 2 | Wrong argument | Show the message |
| 3 | Nothing could be counted | Show the message. Do not present it as "no commands used" |
| 4 | No permission yet | Go to step 2 |

**Expected Outcome**: A report, or a clear reason why there is none

### 2. Ask for Permission

Show the question that the script printed, in full and unchanged. Wait for the answer, then run one of:

```bash
bash agent/scripts/acp.insights.sh --consent yes
bash agent/scripts/acp.insights.sh --consent no
```

After "yes", repeat step 1. After "no", run step 1 with `--no-history`. If the answer is unclear, treat it as no permission and record nothing.

**Expected Outcome**: The user's own answer is stored, or nothing is

### 3. Explain the Result

Show the table and suggestions as printed. Add at most one sentence for each suggestion on how to act on it.
Do not judge the user, and do not suggest removing a command because one person has not used it.
If the user asks when to use a command, run the script with `--unused` and pick only the ones that fit their work.

**Expected Outcome**: The user sees up to three suggestions, each with its evidence

---

## Verification

- [ ] The script ran, or the user saw why it did not
- [ ] Any stored answer was given by the user in this conversation
- [ ] The history files were not opened directly
- [ ] The report was not saved, unless the user asked

---

## What It Can and Cannot See

- Only Claude Code history on this computer, for the current project. Use in Cursor, Copilot or OpenCode is not counted.
- "You typed" also counts a command that a message only mentions. "Agent ran" counts commands the agent started, including those it started because you typed them.
- Claude Code deletes old history, so a long period may be incomplete.
- Chats count as parallel when one goes on while another is active, within 30 minutes, on at least two days.
- Usage suggestions need at least three sessions with ACP commands.

---

## Security Considerations

- **Reads**: `~/.claude/projects/` for this project (after permission), `agent/commands/`, `agent/progress.yaml`, `agent/memory/audit-carryovers.md`
- **Writes**: only `~/.acp/insights-consent`
- **Network**: none

---

## Related Commands

- `/acp-init` - Asks the permission question once
- `/acp-help` - Lists every command
- `/acp-status` - Shows progress, not usage
