# Command: init

> **🤖 Agent Directive**: If you are reading this file, the command `/acp-init` has been invoked. Follow the steps below to execute this command.

**Namespace**: acp  
**Version**: 1.3.0  
**Created**: 2026-02-16  
**Last Updated**: 2026-12-26  
**Status**: Active  
**Scripts**: acp.setup-check.sh, acp.insights.sh, acp.records.sh, acp.records.py, acp.python-compat.sh  

---

**Purpose**: Initialize agent context by loading all documentation, reviewing source code, and preparing for work  
**Category**: Workflow  
**Frequency**: Once Per Session  

---

## Arguments

| Argument | Aliases | Description |
|---|---|---|
| `--quick` | `-q` | Fast init: skips version checks, source file review, and documentation sync. Equivalent to `--skip checks,files,sync` |
| `--skip <items>` | | Comma-separated list of steps to skip. Valid items: `checks`, `sessions`, `docs`, `projects`, `global`, `patterns`, `keys`, `files`, `sync`, `progress`, `insights` |

### Skip Items Reference

| Item | Steps Skipped | Description |
|---|---|---|
| `checks` | Step 1 | ACP version update check |
| `sessions` | Step 1.5 | Session registration and sibling display |
| `docs` | Step 2 | Reading agent documentation (progress, designs, milestones, tasks, patterns) |
| `projects` | Step 2.3 | ACP project listing |
| `global` | Step 2.5 | Global package discovery |
| `patterns` | Step 2.75 | Pattern document loading |
| `keys` | Step 2.8 | Key file index reading |
| `files` | Steps 3-4 | Source file identification and review |
| `sync` | Steps 5-6 | Documentation drift detection and stale doc updates |
| `progress` | Step 7 | Progress tracking updates |
| `insights` | Step 10 | One-time question about usage insights |

### Argument Parsing

Arguments are parsed from the user's invocation using natural language matching:
- `/acp-init --quick` or `/acp-init -q`
- `/acp-init --skip checks,sync`
- `/acp-init --quick --skip sessions` (quick mode plus additional skips)
- `/acp-init --skip checks,files,sync,progress` (granular control)

When `--quick` is combined with `--skip`, the skip sets are merged (union).

---

## What This Command Does

This command performs a comprehensive initialization of the agent's context for working on an ACP-structured project. It checks for ACP updates, reads all documentation in the `agent/` directory, reviews key source files to understand the current implementation, updates any stale documentation, and refreshes progress tracking.

Use this command at the start of each work session to ensure you have complete project context. It's the most thorough way to get up to speed on a project, understanding both what's documented and what's actually implemented in the code.

Unlike `/acp-status` which only reads progress.yaml, or `/acp-proceed` which focuses on a single task, `/acp-init` provides comprehensive context loading across all project documentation and source code. It's designed to answer: "What is this project? Where does it stand? What needs to be done?"

---

## Prerequisites

- [ ] ACP installed in project (AGENT.md and agent/ directory exist)
- [ ] Project has source code to review
- [ ] Git repository initialized (optional, for update checking)

---

## Steps

### 0. Display Command Header

Display the following informational header, then continue immediately:

```
⚡ /acp-init
  Initialize agent context by loading documentation, reviewing source code, and preparing for work

  Usage:
    /acp-init                                      Full initialization
    /acp-init --quick                              Skip version checks, files, sync
    /acp-init --skip <items>                       Skip specific steps

  Related:
    /acp-proceed                     Start working on current task
    /acp-status                      Quick status check without full init
    /acp-version-check-for-updates   Part of init process
```

### 0.5. Top commands for this phase (D-002-01)

After the header, print a short phase-aware shortlist (max 5) so operators are not lost in 70+ commands. Pick from `agent/core/routing.yml → command_suggestions` and `agent/progress.yaml`:

| Project phase (from progress) | Suggest these first |
|-------------------------------|---------------------|
| New / unknown milestone | `/acp-status`, `/acp-plan`, `/acp-proceed`, `/acp-validate`, `/acp-commit` |
| Active coding task | `/acp-proceed`, `/acp-status`, `/acp-validate`, `/acp-commit`, `/git-commit` |
| Pre-push / release | `/acp-ci`, `/acp-pr`, `/acp-validate`, `/acp-integrity --fast`, `/acp-commit` |
| Audit / review week | `/acp-review`, `/acp-integrity --self`, `/acp-audit`, `/acp-carryover-query`, `/acp-commit` |
| Empty index (`agent/index/` missing) | Also mention `/acp-index init` (D-002-06) |

Output one line: `Top for this phase: /acp-… · /acp-… · …`

### 1. Check for ACP Updates

**Skip item**: `checks` | **Skipped by**: `--quick`  

Check if newer version of ACP is available.

**Actions**:
- Run `./agent/scripts/acp.version-check-for-updates.sh` if it exists
- Report if updates are available
- Show what changed via CHANGELOG
- Ask if user wants to update (don't auto-update)

**Expected Outcome**: User informed of ACP version status  

### 1.5. Register Session and Show Siblings (Optional)

**Skip item**: `sessions`  

Register this agent session and display any active sibling sessions.

**Actions**:
- If `./agent/scripts/acp.sessions.sh` exists, run `./agent/scripts/acp.sessions.sh register --project <current-project> --pid <agent-pid>`
- If `./agent/scripts/acp.sessions.sh` exists, run `./agent/scripts/acp.sessions.sh list` and display active sibling sessions

**Display format** (compact, one line per sibling):
```
Active Sessions: 2 others
  remember-core — task-12 (Implement Auth) — 20m ago
  agentbase.me — task-5 (Fix API Routes) — 8m ago
```

**Expected Outcome**: Session registered, sibling sessions displayed  

**Overlap Check** (run immediately after registration):
After registering the session and before loading key files, check for concurrent sessions targeting the same milestone or task:
- Read `~/.acp/sessions.yaml`
- Filter sessions where ALL of these are true:
  - Session ID is NOT the current session
  - `status: active` OR `last_updated` within the past 2 hours (recently active heuristic)
- If the current agent has declared a `current_milestone` target (from arguments or progress.yaml):
  - For each qualifying foreign session, compare `current_milestone`:
    - **Task match** → emit strong conflict warning:
      ```
      ⚠️  CONFLICT: Same Task Active in Another Session
      Session: <session-id> (started <time-ago>)
      Working on: task-<N> — <task title>

      Both sessions are targeting the same task. This will likely cause file conflicts.
      Recommended: coordinate before continuing.
        - Stop one session, or
        - Assign this session to a different task

      This is advisory only — /acp-init will continue.
      ```
    - **Milestone match only** → emit moderate warning:
      ```
      ⚠️  Concurrent Session Detected
      Session: <session-id> (started <time-ago>)
      Working on: M<N> — <milestone name>

      Both sessions are targeting the same milestone. Coordinate to avoid conflicts:
        - Assign different tasks to each session, or
        - Stop one session before continuing

      This is advisory only — /acp-init will continue.
      ```
    - **No match** → proceed silently
- Skip this check silently if `~/.acp/sessions.yaml` does not exist

**Note**: If `./agent/scripts/acp.sessions.sh` does not exist, skip this step silently.  

### 2. Read All Agent Documentation

**Skip item**: `docs`  

Load what the current work needs, and know what else there is. This follows the context limits in `AGENTS.md`.

**Actions**:
- Run `bash agent/scripts/acp.records.sh current`. It prints the current milestone, its open tasks and the latest work from `agent/progress.yaml`. Do not read the whole file: it can be hundreds of kilobytes
  - Without that script, read only the `project:` part and the current milestone
  - If `agent/progress.yaml` does not exist, create it: `cp agent/progress.template.yaml agent/progress.yaml`, then set the project name and today's date
- Read `agent/design/requirements.md` for project goals, if it exists
- Read the document of the current milestone, and those of its unfinished tasks. With more than five unfinished tasks, read the next five and list the others
- Read a design document only when one of those tasks refers to it
- List the names of the other design documents and milestones, without reading them
- Note any missing or incomplete documentation
- If `agent/scripts/acp.setup-check.sh` exists, run `bash agent/scripts/acp.setup-check.sh --quiet` and show its list to the user as it is. Do not make those changes unless the user asks: they are the project's decisions

**Expected Outcome**: Current milestone and tasks loaded, other documents known by name  

### 2.3. List ACP Projects (Optional)

**Skip item**: `projects`  

List all registered ACP projects from the global `~/.acp` directory.

**Actions**:
- Check if `~/.acp` directory exists
- If it does not exist, skip this step silently
- If it exists, read `~/.acp/projects.yaml`
- List all projects with their name, type, description, and status

**Display format**:
```
📁 ACP Projects...
  ✓ Read ~/.acp/projects.yaml

  Found 5 projects:
    • agent-context-protocol (active)
      Path: ~/.acp/projects/agent-context-protocol
      Type: unknown
    • core-sdk (active) — package
      Path: ~/.acp/projects/core-sdk
    • agentbase.me (active) — AI Integration Registry with OAuth endpoints and MCP server catalog
      Path: ~/.acp/projects/agentbase.me
    • dmx-mcp (active) — mcp-server
      Path: ~/.acp/projects/dmx-mcp
    • gcloud-mcp (active) — mcp-server — Google Cloud MCP server for Cloud Build and Cloud Run log tools
      Path: ~/.acp/projects/gcloud-mcp
```

**Expected Outcome**: User sees all registered ACP projects at a glance  

**Note**: If `~/.acp` does not exist or `~/.acp/projects.yaml` is missing, skip this step silently.  

### 2.5. Discover Global Packages (Optional)

**Skip item**: `global`  

Check for globally installed ACP packages.

**Actions**:
- Check if `~/.acp/manifest.yaml` exists
- If exists, read global manifest
- List globally installed packages with versions
- Report available commands and patterns from global packages
- Note that local packages take precedence over global packages

**Expected Outcome**: Global packages discovered and reported (if any)  

**Example Output**:
```
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

🌐 Global Packages Discovered...
  ✓ Read ~/.acp/manifest.yaml
  
  Found 2 global packages:
    • @prmichaelsen/acp-git (v1.0.0)
      Location: ~/.acp/packages/@prmichaelsen/acp-git
      2 commands: git.commit, git.init
    
    • @prmichaelsen/acp-firebase (v1.2.0)
      Location: ~/.acp/packages/@prmichaelsen/acp-firebase
      3 patterns, 2 commands
  
  ℹ️  Local packages take precedence over global packages
```

**Note**: This step is optional and graceful - if no global packages exist or manifest is not found, continue without error.  

### 2.75. Review Project Patterns

**Skip item**: `patterns`  

Load architectural patterns and coding standards before reviewing source files.

**Actions**:
- Check if `agent/patterns/` directory exists
- If it exists, list all files in `agent/patterns/`
- Read patterns relevant to the current project type:
  - Always read `bootstrap.md` or any `*.bootstrap.md` if present
  - Read language-specific patterns matching the project stack
  - Read up to 3-5 of the most relevant patterns (do NOT read all)
- Note key architectural decisions and coding conventions

**Display format**:
```
📐 Reviewing Project Patterns...
  ✓ agent/patterns/bootstrap.template.md
  ✓ agent/design/acp-commands-design.md
  ○ agent/wiki/architecture.md (skipped — not relevant)

  2 patterns read
```

**Note**: If `agent/patterns/` does not exist, skip silently. Do NOT spend excessive time here.  

**The project's own standards**:
- Read `agent/skills/project.md`, if it exists
- If it still contains `TODO` lines and the project has source code, offer once to propose rules: "Your coding standards in `agent/skills/project.md` are not filled in. Shall I propose some from your code?" Write only what the user approves. Do not guess rules the code does not show

### 2.8. Read Key Files from Index

**Skip item**: `keys`  

Load critical project files from the key file index.

**Actions**:
- Check if `agent/index/` directory exists
- If exists, scan for all `*.yaml` files (excluding `*.template.yaml`)
- Parse each index file's entries
- Merge entries across namespaces (`local.*` takes precedence over package indices)
- Filter entries with weight >= 0.8 (high-importance files for init)
- Sort by weight descending
- Read each qualifying file
- Produce visible output showing what was read/skipped

**Display format**:
```
📑 Reading Key Files & Context...
  ✓ agent/design/acp-commands-design.md (weight: 0.9, design)
  ✓ agent/patterns/bootstrap.template.md (weight: 0.8, pattern)
  📝 "Migration files MUST be numbered sequentia..." (weight: 1.0, note)
  ⚡ "Never modify files in src/legacy/ without..." (weight: 0.9, directive)
  ○ agent/wiki/architecture.md (weight: 0.7, skipped — below threshold)

  2 index files scanned, 2 files read, 2 inline entries loaded, 1 skipped
```

**Inline entries** (`path: null`): For entries with `kind: note` or `kind: directive`, the `description` field IS the content. Display the first ~40 characters of the description in quotes. Use 📝 for notes, ⚡ for directives.

**Expected Outcome**: High-importance key files loaded into context  

**Note**: If `agent/index/` does not exist, skip this step silently. The index is optional but recommended.  

### 3. Identify Key Source Files

**Skip item**: `files` | **Skipped by**: `--quick`  

Determine which source files are most important to review.

**Actions**:
- Check project type (package.json, requirements.txt, go.mod, etc.)
- Identify main entry points (src/index.ts, main.py, cmd/main.go, etc.)
- Note key configuration files (tsconfig.json, .env.example, etc.)
- Identify core business logic files
- List test files

**Expected Outcome**: Key source files identified for review  

### 4. Review Key Source Files

**Skip item**: `files` | **Skipped by**: `--quick`  

Read important source files to understand current implementation.

**Actions**:
- Read main entry point files
- Review core business logic
- Check configuration files
- Note any TODOs or FIXMEs
- Understand current architecture
- Compare implementation with design documents

**Expected Outcome**: Current implementation understood  

### 5. Identify Documentation Drift

**Skip item**: `sync` | **Skipped by**: `--quick`  

Compare documentation with actual implementation.

**Actions**:
- Check if design documents match implementation
- Note any undocumented features in code
- Identify outdated documentation
- Flag missing documentation
- List discrepancies

**Expected Outcome**: Documentation gaps identified  

### 6. Update Stale Documentation

**Skip item**: `sync` | **Skipped by**: `--quick`  

Refresh outdated documentation to match current state.

**Actions**:
- Update design documents if implementation differs
- Update task documents if steps have changed
- Add notes about discovered issues
- Update progress.yaml with current understanding
- Document any new patterns found in code

**Expected Outcome**: Documentation synchronized with code  

### 7. Update Progress Tracking

**Skip item**: `progress`  

Refresh progress.yaml with latest status.

**Actions**:
- Verify current milestone is correct
- Confirm current task is accurate
- Update progress percentages if needed
- Add recent work entry for initialization
- Update next steps based on current state
- Note any new blockers discovered

**Expected Outcome**: Progress tracking is current and accurate  

### 8. Report Status and Next Steps

Provide comprehensive status report.

**Actions**:
- Summarize project status
- Show current milestone and progress
- Identify current task
- List recent accomplishments
- Highlight next steps
- Note any blockers or concerns
- Provide recommendations

**Expected Outcome**: User has complete context and knows what to do next  

### 9. Display Usage Tip

Show a helpful tip about init flags when no flags were used.

**Actions**:
- If the user invoked `/acp-init` **without** `--quick` or `--skip`, display the following tip at the end of the output:
  ```
  Tip: Use `/acp-init --quick` to skip version checks, source file review, and doc sync for faster startup. Use `--skip <items>` to skip individual steps (e.g. `--skip checks,files`).
  ```
- If the user already used `--quick` or `--skip`, do **not** display the tip (they already know about it).

**Expected Outcome**: Users discover the faster init modes naturally  

### 10. Ask About Usage Insights (Once)

**Skip item**: `insights`

Ask one time whether `/acp-insights` may count command use. Skip this step in an unattended run, or if `agent/scripts/acp.insights.sh` does not exist.

**Actions**:
- Run `bash agent/scripts/acp.insights.sh --consent status`
- If it prints anything other than `none`, stop here and say nothing
- If it prints `none`:
  1. Run `bash agent/scripts/acp.insights.sh --consent question` and show the text in full, as the last thing in your reply
  2. Run `bash agent/scripts/acp.insights.sh --consent asked`, so that the question is not repeated in every session
  3. When the user answers, run `--consent yes` or `--consent no`. Record only an answer the user gave. No answer means no permission

**Expected Outcome**: The user is asked once, and nothing is read without a "yes"

### Handling Skipped Steps

When a step is skipped (via `--quick` or `--skip`), the agent should:
1. **Not execute** any actions for that step
2. **Not display** the step's section header or output block
3. Simply omit the step silently — no "skipped" messages needed unless the agent chooses to show a compact summary of what was skipped at the top of the output

---

## Verification

- [ ] ACP update check completed
- [ ] All agent/ files read successfully
- [ ] Key source files identified and reviewed
- [ ] Documentation drift identified (if any)
- [ ] Stale documentation updated
- [ ] progress.yaml updated with current status
- [ ] Comprehensive status report provided
- [ ] Next steps clearly identified
- [ ] No errors encountered during initialization

---

## Expected Output

### Files Modified
- `agent/progress.yaml` - Updated with current status, recent work entry added
- Design/task documents - Updated if stale (as needed)

### Console Output
```
🚀 Initializing Agent Context

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

✓ Checking for ACP updates...
  Current version: 1.0.3
  Status: Up to date

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

📚 Reading Agent Documentation...
  ✓ Read agent/progress.yaml
  ✓ Read agent/design/requirements.md
  ✓ Read agent/design/acp-commands-design.md
  ✓ Read agent/milestones/milestone-1-acp-commands.md
  ✓ Read agent/milestones/milestone-2-acp-commands-advanced.md
  ✓ Read agent/tasks/task-1-commands-infrastructure.md
  ✓ Read agent/tasks/task-2-workflow-commands.md
  ✓ Read agent/tasks/task-3-version-commands.md
  ✓ Read agent/tasks/task-4-update-documentation.md
  
  Total: 9 agent files read

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

📂 Reviewing Source Files...
  ✓ Read AGENT.md (1,055 lines)
  ✓ Read README.md (200 lines)
  ✓ Read CHANGELOG.md (50 lines)
  ✓ Read scripts/acp.install.sh
  ✓ Read scripts/acp.version-update.sh
  ✓ Read agent/commands/command.template.md
  ✓ Read agent/commands/acp.status.md
  ✓ Read agent/commands/acp.proceed.md
  
  Total: 8 source files reviewed

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

🔍 Documentation Analysis...
  ✓ Design documents match implementation
  ✓ Task documents are current
  ⚠️  Task-2 document references old nested structure (acp/init.md)
  ✓ Progress tracking is accurate

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

📝 Updating Documentation...
  ✓ Updated progress.yaml with initialization entry
  ℹ️  No other updates needed

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

📊 Project Status

Project: agent-context-protocol (v1.0.3)
Status: in_progress
Started: 2026-02-16

Current Milestone: M1 - ACP Commands Infrastructure
Progress: 33% (1/4 tasks completed)
Status: in_progress

Current Task: task-2 - Implement Core Workflow Commands
Status: in_progress (2/3 commands complete)
File: agent/tasks/task-2-workflow-commands.md

Recent Work (2026-02-16):
  - ✅ Created comprehensive design document
  - ✅ Implemented /acp-status command
  - ✅ Implemented /acp-proceed command
  - 📋 Next: Complete workflow commands (init)

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

🎯 Next Steps:
  1. Complete task-2: Implement acp.init.md command
  2. Start task-3: Implement version commands
  3. Complete milestone-1: All 6 core commands

⚠️  Current Blockers: None

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

✅ Initialization Complete!
Ready to proceed with task-2 completion.
```

### Status Update
- Recent work entry added to progress.yaml
- Context fully loaded
- Ready to work

---

## Examples

### Example 1: Starting Fresh Session

**Context**: Beginning work on a project for the first time today  

**Invocation**: `/acp-init`  

**Result**: Checks for updates, reads all 15 agent files, reviews 10 source files, updates progress tracking, reports you're on milestone 2 task 5, ready to continue  

### Example 2: Returning After Break

**Context**: Haven't worked on project in a week  

**Invocation**: `/acp-init`  

**Result**: Full context reload, discovers 3 new commits since last session, updates documentation to reflect changes, shows current status (milestone 3, 80% complete), identifies next task  

### Example 3: New Agent Session

**Context**: Different AI agent picking up the project  

**Invocation**: `/acp-init`  

**Result**: Complete onboarding - reads all documentation, understands architecture from source code, gets current status, ready to contribute immediately  

### Example 4: Quick Init

**Context**: Returning to a familiar project, just need docs and status  

**Invocation**: `/acp-init --quick`  

**Result**: Skips version checks, source file review, and doc sync. Reads agent documentation, key files, reports status — fast startup in ~10 seconds  

### Example 5: Selective Skip

**Context**: Want everything except version checks and session registration  

**Invocation**: `/acp-init --skip checks,sessions`  

**Result**: Full init minus the two skipped steps. All docs read, files reviewed, sync performed, status reported  

---

## Related Commands

- [`/acp-proceed`](acp.proceed.md) - Use after init to start working on current task
- [`/acp-status`](acp.status.md) - Use for quick status check without full initialization
- [`/acp-sync`](acp.sync.md) - Use to sync documentation after code changes
- [`/acp-version-check-for-updates`](acp.version-check-for-updates.md) - Part of init process

---

## Troubleshooting

### Issue 1: No agent/ directory found

**Symptom**: Error message "agent/ directory not found"  

**Cause**: ACP not installed in this project  

**Solution**: Install ACP first using the installation script from the ACP repository  

### Issue 2: Update check script not found

**Symptom**: Warning "acp.version-check-for-updates.sh not found"  

**Cause**: Older ACP installation without update scripts  

**Solution**: This is non-critical, continue with initialization. Consider updating ACP to latest version.  

### Issue 3: No source files found

**Symptom**: Warning "No source files to review"  

**Cause**: Project is new or source code is in unexpected location  

**Solution**: This is fine for new projects. Specify source file locations if they're in non-standard directories.  

### Issue 4: progress.yaml doesn't exist

**Symptom**: Error "Cannot read progress.yaml"  

**Cause**: Progress tracking not initialized yet  

**Solution**: Setup creates it since v6.44.0. In an older project, create it from the template: `cp agent/progress.template.yaml agent/progress.yaml`, then run `/acp-init` again  

---

## Security Considerations

### File Access
- **Reads**: All files in `agent/` directory, key source files throughout project, AGENT.md, README.md, CHANGELOG.md
- **Writes**: `agent/progress.yaml` (updates status), design/task documents (if stale)
- **Executes**: `./agent/scripts/acp.version-check-for-updates.sh` (if exists)

### Network Access
- **APIs**: None directly (update check script may access GitHub)
- **Repositories**: Update check script accesses GitHub repository

### Sensitive Data
- **Secrets**: Never reads .env files or credential files
- **Credentials**: Does not access any credentials

---

## Notes

- This is the most comprehensive ACP command - expect 30-60 seconds for large projects
- Reads many files to build complete context
- Updates documentation if drift is detected
- Safe to run multiple times (idempotent)
- Replaces the old "AGENT.md: Initialize" prompt
- Consider running at start of each session for best results
- Can be run mid-session if you need to refresh context

---

## Commands for Your Current Phase (v6.9.0+)

After completing the init steps, display a contextual command guide based on the
project's current state. This helps users discover relevant commands — 77 are
available but only ~8 are commonly used.

**Phase detection** (based on `agent/progress.yaml → current_milestone` status):

| Phase | Detection | Recommended Commands |
|-------|-----------|---------------------|
| **New project** | No milestones completed | `/acp-plan`, `/acp-design-create`, `/acp-task-create`, `/acp-audit`, `/acp-init` |
| **Active milestone** | `in_progress` milestone | `/acp-proceed`, `/acp-update`, `/acp-commit`, `/acp-audit`, `/acp-validate --memory` |
| **Post-milestone** | Just completed | `/acp-commit`, `/acp-audit`, `/acp-plan`, `/acp-update`, `/acp-sync` |
| **Maintenance** | No active milestone | `/acp-validate --memory`, `/acp-audit`, `/acp-sync`, `/acp-pattern-sync`, `/acp-status` |

**Display format**:
```
💡 Commands for your current phase ({phase}):

  /acp-proceed   Start implementing next task
  /acp-update    Sync progress.yaml after completing work
  /acp-commit    Save session memory (with auto-sync)
  /acp-audit     Run pre-impl audit before starting new work
  /acp-validate  Check consistency (add --memory for YAML lint)

📋 77 commands available. Run /acp-help for the full list.
```

---

**Namespace**: acp  
**Command**: init  
**Version**: 1.3.0  
**Created**: 2026-02-16  
**Last Updated**: 2026-12-26  
**Status**: Active  
**Compatibility**: ACP 1.0.3+  
**Author**: ACP Project  
