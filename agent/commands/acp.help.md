# Command: help

> **🤖 Agent Directive**: If you are reading this file, the command `/acp-help` has been invoked. Follow the steps below to execute this command.

**Namespace**: acp
**Version**: 1.1.0
**Created**: 2026-12-23
**Last Updated**: 2026-12-27
**Status**: Active
**Scripts**: None

---

**Purpose**: List available ACP commands by category, or summarize a single command
**Category**: Workflow
**Frequency**: As Needed

---

## Arguments

| Argument | Effect |
|---|---|
| (none) | Show the full catalog below |
| `<category>` | Show one category, by the slug in its heading (e.g. `workflow`) |
| `<command-name>` | Summarize one command (e.g. `init`, `acp-init`, or `git-commit`) |

---

## Steps

### 1. Classify the Argument

A category slug from the Catalog headings selects that category. Otherwise treat the argument as a command name.

**Expected Outcome**: Full catalog, one category, or one command selected

### 2. Show the Catalog or Category

Print the matching table(s) from the Catalog. Leave out a command whose file is not in `agent/commands/`.
If you left some out, add one line: "Optional commands, not installed: …. Add them with `/acp-version-update --experimental`."
Run no other command.

**Expected Outcome**: The user sees each command with a one-line description

### 3. Summarize One Command

Strip a leading `/`, `acp-`, or `acp.`, then read `agent/commands/acp.<name>.md`. For `git-<name>`, read `agent/commands/git.<name>.md`.
Report its purpose, arguments, and main steps without executing it.
If the file does not exist but the Catalog lists the command, say it is optional and how to add it (step 2). Otherwise say so and list the closest names from the Catalog.

**Expected Outcome**: A short summary of that command, or a not-found message

### 4. Close With Quick Start

```
Quick start: /acp-init → /acp-proceed → /acp-commit
Details on one command: /acp-help <command-name>
```

With no argument, start with "The core commands" and add one line: the other commands are for special cases, by category.

---

## Catalog

77 commands (75 `acp.*` + 2 `git.*`).

### The core commands (`core`)

Twelve commands cover almost all daily work. Learn these first.

| When | Command |
|---|---|
| Start of a session | `/acp-init` |
| Plan a milestone and its tasks | `/acp-plan` |
| Build the next task | `/acp-proceed` |
| See where you are | `/acp-status` |
| Check the quality of a change | `/acp-review --diff` |
| Run the scans and your own tests | `/acp-ci` |
| Open a pull request | `/acp-pr` |
| Investigate a problem in depth | `/acp-audit` |
| Record an important decision | `/acp-decide` |
| End of a session | `/acp-commit` |
| Pass work on, and take it over | `/acp-handoff`, `/acp-receive` |

### Workflow (`workflow`)

| Command | What it does |
|---|---|
| `/acp-init` | Initialize agent context |
| `/acp-resume` | Resume work on project |
| `/acp-status` | Display project status |
| `/acp-proceed` | Proceed with current task |
| `/acp-plan` | Create project plans |
| `/acp-update` | Update progress tracking |
| `/acp-report` | Generate session reports |
| `/acp-stakeholder-report` | Generate weekly/monthly stakeholder progress summary with RAG health |
| `/acp-handoff` | Generate cross-context task handoff reports (v2 dual mode — executor + cross-repo) |
| `/acp-receive` | Load and verify incoming handoff before starting work (git drift, session gap, assignment checklist) |
| `/acp-sessions` | Manage and view active agent sessions |
| `/acp-sync` | Sync documentation with code |
| `/acp-validate` | Validate ACP structure |
| `/acp-insights` | Show how commands are used here and suggest better workflows (asks permission first) |
| `/acp-help` | List commands by category, or summarize one command |

### Creation (`creation`)

| Command | What it does |
|---|---|
| `/acp-command-create` | Create new commands |
| `/acp-design-create` | Create design documents |
| `/acp-pattern-create` | Create pattern documents |
| `/acp-task-create` | Create task documents |
| `/acp-task` | Create routing task files |
| `/acp-spec` | Generate a specification document from a clarification, design, draft, requirements doc, or interactive input |

### Documentation & Artifacts (`docs`)

| Command | What it does |
|---|---|
| `/acp-design-reference` | Generate design reference documents from existing designs |
| `/acp-design-spec` | Generate Application Interface & Data-Flow Design Specifications |
| `/acp-artifact-glossary` | Create and maintain project glossaries through auto-extraction |
| `/acp-artifact-reference` | Create reference guides for passive information (command-first principle check) |
| `/acp-artifact-research` | Create long-lived research artifacts via systematic investigation |
| `/acp-visualize` | Launch ACP Enhanced Visualizer dashboard |

### Clarification (`clarification`)

| Command | What it does |
|---|---|
| `/acp-clarification-create` | Create structured clarification documents for ambiguous requirements |
| `/acp-clarification-address` | Address clarification responses with research, tradeoffs, and recommendations (supports --deep and --shallow modes) |
| `/acp-clarification-capture` | Capture and record clarification responses from stakeholders |

### Index (`index`)

| Command | What it does |
|---|---|
| `/acp-index` | Manage the key file index |

### Preferences (`preferences`)

| Command | What it does |
|---|---|
| `/acp-preferences-create` | Create a preference file at user/workspace/project level |
| `/acp-preferences-get` | Resolve and generate the effective preference set for a namespace |
| `/acp-preferences-set` | Set a preference value at a specified level with validation |
| `/acp-preferences-show` | Display effective preferences with source attribution |
| `/acp-preferences-validate` | Validate all preference files against configurables schemas |

### Governance & Security (`governance`)

| Command | What it does |
|---|---|
| `/acp-audit` | Deep-dive investigation of a subject with structured report output |
| `/acp-review` | Standards enforcement for code quality, security, and consistency — OWASP, TypeScript, API convention rules |
| `/acp-integrity` | AI code integrity & trustworthiness — hidden Unicode, exfiltration, supply chain, CI injection detection |
| `/acp-rule-file-audit` | Fast pre-commit integrity scan alias for ACP rule files |
| `/acp-carryover-query` | Search audit carryovers registry |
| `/acp-feedback` | Capture and process user feedback |
| `/acp-decide` | Create architecture decision records |

### CI / PR / Smoke (`ci`)

| Command | What it does |
|---|---|
| `/acp-ci` | Local CI parity predictor (tiers static/fast/full) |
| `/acp-pr` | Feature PR prep with gates delegated to /acp-ci |
| `/acp-smoke` | Optional device preflight; unconfigured exits 2 |

### Routing & Cost (`routing`)

| Command | What it does |
|---|---|
| `/acp-route` | Classify tasks and create routing files |
| `/acp-dispatch` | Dispatch routed tasks to OpenRouter models |
| `/acp-cost-report` | Weekly AI token spend and routing report |

### Memory & Knowledge (`memory`)

| Command | What it does |
|---|---|
| `/acp-commit` | End-of-session memory commit and route stamping |
| `/acp-memory-sync` | Compact and sync memory registries to documents |
| `/acp-session-sync` | Sync sessions registry to session documents |
| `/acp-pattern-sync` | Sync patterns registry to pattern documents |
| `/acp-wiki-update` | Update wiki reference files by section |

### Package Management (`package`)

| Command | What it does |
|---|---|
| `/acp-package-create` | Create new ACP packages |
| `/acp-package-info` | Display package information |
| `/acp-package-install` | Install packages from repositories |
| `/acp-package-list` | List installed packages |
| `/acp-package-publish` | Publish packages to repositories |
| `/acp-package-remove` | Remove installed packages |
| `/acp-package-search` | Search for packages on GitHub |
| `/acp-package-update` | Update installed packages |
| `/acp-package-validate` | Validate package structure |

### Project Management (`project`)

| Command | What it does |
|---|---|
| `/acp-project-create` | Create new ACP projects |
| `/acp-project-info` | Display project details |
| `/acp-project-list` | List registered projects |
| `/acp-project-remove` | Remove a project from the registry |
| `/acp-project-set` | Switch to a project |
| `/acp-project-update` | Update project metadata in the registry |
| `/acp-projects-restore` | Restore project registry from backup |
| `/acp-projects-sync` | Sync project registry across machines |

### Version (`version`)

| Command | What it does |
|---|---|
| `/acp-install` | Install ACP commands and scripts into a project |
| `/acp-version-check` | Display current ACP version |
| `/acp-version-check-for-updates` | Check for ACP updates |
| `/acp-version-update` | Update ACP to latest version |

### Git Utilities (`git`)

| Command | What it does |
|---|---|
| `/git-commit` | Intelligent version-aware commits |
| `/git-init` | Initialize git repository |

---

## Verification

- [ ] The catalog, category, or command summary matches the argument
- [ ] No command other than `/acp-help` was executed
- [ ] Unknown names are reported as not found
