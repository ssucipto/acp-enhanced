#!/bin/bash
# =============================================================================
# ACP Enhanced Bootstrap Script
# Run from your project root: bash scripts/acp-bootstrap.sh
# Or: curl -fsSL https://raw.githubusercontent.com/ssucipto/acp-enhanced/mainline/scripts/acp-bootstrap.sh | bash
# =============================================================================
# ⚠️  Safety: Before the curl pipe, cd to your target project directory first.
#    This script will create files in $(pwd) and cannot be undone automatically.
# =============================================================================

set -euo pipefail

# ── Argument Parsing (must be before pre-flight checks) ─────────
TEAM_SIZE="small"
GENERATE_PROMPTS="false"
GENERATE_OPENCODE="true"
SKIP_WARNING=false

while [[ $# -gt 0 ]]; do
    case $1 in
        --team-size)
            if [[ -z "${2-}" || "${2-}" == -* ]]; then
                echo "[acp-bootstrap] ERROR: --team-size requires a value" >&2
                exit 2
            fi
            TEAM_SIZE="$2"
            shift 2
            ;;
        --generate-prompts)
            GENERATE_PROMPTS="true"
            shift
            ;;
        --no-opencode)
            GENERATE_OPENCODE="false"
            shift
            ;;
        --yes|-y)
            SKIP_WARNING=true
            shift
            ;;
        *)
            shift
            ;;
    esac
done

# A failed run leaves what it created in place: running bootstrap again completes it.
trap 'echo "Bootstrap failed at line $LINENO — check output above for details, then run it again to finish." >&2; exit 1' ERR

# ── Pre-flight Safety Checks ───────────────────────────────────
# curl-pipe-bash mode: stdin is consumed by curl, so interactive prompts don't
# work. Instead, we validate the environment and abort with a clear message.

# Commands whose wrapper is there but whose document is gone, and scripts that an
# installed command names but that are gone.
_acp_missing_files() {
    local f name
    for f in .claude/commands/*.md .cursor/commands/*.md .opencode/commands/*.md; do
        grep -q 'Canonical source.*agent/commands/' "$f" 2>/dev/null || continue
        name="$(basename "$f" .md)"
        f="agent/commands/${name%%-*}.${name#*-}.md"
        [ -f "$f" ] || echo "$f"
    done
    { grep -hE '^\*\*Scripts\*\*:' agent/commands/acp.*.md 2>/dev/null || true; } \
        | { grep -oE '(^|[^/a-z])acp\.[a-z0-9-]+\.(sh|py)' || true; } | sed 's/^[^a]//' | while read -r name; do
        [ -f "agent/scripts/$name" ] || echo "agent/scripts/$name"
    done
}
REPAIR=false

# Check 1: Already installed?
if [ -f "agent/core/identity.yml" ] && [ -f "AGENTS.md" ]; then
    CMD_COUNT=$(find agent/commands -maxdepth 1 -name "acp.*.md" 2>/dev/null | wc -l | tr -d ' ')
    SCRIPT_COUNT=$(find agent/scripts -maxdepth 1 -name "*.sh" 2>/dev/null | wc -l | tr -d ' ')
    
    MISSING="$(_acp_missing_files | sort -u)"
    if [ "$CMD_COUNT" -ge 40 ] && [ "$SCRIPT_COUNT" -ge 18 ] && [ -n "$MISSING" ]; then
        REPAIR=true
        echo "ACP Enhanced is installed, but these files are missing:"
        printf '%s\n' "$MISSING" | sed 's/^/  /'
        echo "Installing the current version to restore them. Your plan, memory and settings are kept."
    elif [ "$CMD_COUNT" -ge 40 ] && [ "$SCRIPT_COUNT" -ge 18 ]; then
        echo "ACP Enhanced is already installed ($CMD_COUNT commands, $SCRIPT_COUNT scripts)."
        echo "To reinstall, remove AGENTS.md and agent/ first."
        echo "To update, use:"
        echo "  ./agent/scripts/acp.version-update.sh"
        echo "  # or: /acp-version-update in Copilot chat"
        exit 0
    else
        echo "⚠️  Partial install detected ($CMD_COUNT commands, $SCRIPT_COUNT scripts)."
        echo "   Completing installation..."
        # Fall through to complete remaining steps
    fi
fi

# Check for partial installation (one exists but not the other)
if [ "$REPAIR" = false ] && { [ -f "agent/core/identity.yml" ] || [ -f "AGENTS.md" ]; }; then
    echo ""
    echo "⚠️  Partial ACP installation detected in: $(pwd)"
    echo "   Some ACP files exist but installation is incomplete."
    echo "   This bootstrap will attempt to complete the installation."
    echo "   If you encounter issues, remove agent/ and AGENTS.md manually,"
    echo "   then re-run this script."
    echo ""
fi

# Check 2: Is this a project directory? Look for common indicators.
HAS_GIT=""
HAS_PROJECT_FILE=""
if [ -d ".git" ]; then HAS_GIT="yes"; fi
for _pf in package.json Cargo.toml go.mod pyproject.toml requirements.txt \
           Makefile CMakeLists.txt pom.xml build.gradle *.sln *.csproj \
           Gemfile Dockerfile docker-compose.yml; do
    # shellcheck disable=SC2086
    [ -f "$_pf" ] 2>/dev/null && HAS_PROJECT_FILE="yes" && break
done
if [ "$HAS_GIT" != "yes" ] && [ -z "$HAS_PROJECT_FILE" ]; then
    echo ""
    echo "⚠️  WARNING: No project files detected in $(pwd)"
    echo "   This script sets up ACP Enhanced in the CURRENT directory."
    echo "   It creates files in: $(pwd)"
    echo ""
    echo "   If you intended to install in a different project:"
    echo "     1. Press Ctrl+C now"
    echo "     2. cd /path/to/your/project"
    echo "     3. Run the curl command again"
    echo ""
    if [ "$SKIP_WARNING" != "true" ]; then
        echo "   If this IS your target directory, wait 5 seconds or pass --yes"
        echo "   Continuing in 5 seconds..."
        sleep 5
    else
        echo "   --yes passed, skipping delay."
    fi
fi

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}=== ACP Enhanced Bootstrap ===${NC}"
echo "Setting up Agent Context Protocol Enhanced in: $(pwd)"
echo ""

# ── Scaffold Configuration ─────────────────────────────────────
# Added v6.8.2 (audit-022 R3+R4, M44 route-059). Controls what gets
# generated. Also reads agent/manifest.yaml → scaffold block if present.

# Read manifest overrides if present (args already parsed above)
if [ -f "agent/manifest.yaml" ]; then
    MANIFEST_TEAM=$(grep -A5 "^scaffold:" agent/manifest.yaml 2>/dev/null | tr -d '\r' | grep "team_size:" | awk '{print $2}' || echo "")
    MANIFEST_PROMPTS=$(grep -A5 "^scaffold:" agent/manifest.yaml 2>/dev/null | tr -d '\r' | grep "generate_prompts:" | awk '{print $2}' || echo "")
    MANIFEST_OPENCODE=$(grep -A5 "^scaffold:" agent/manifest.yaml 2>/dev/null | tr -d '\r' | grep "generate_opencode:" | awk '{print $2}' || echo "")
    [ -n "$MANIFEST_TEAM" ] && TEAM_SIZE="$MANIFEST_TEAM"
    [ -n "$MANIFEST_PROMPTS" ] && GENERATE_PROMPTS="$MANIFEST_PROMPTS"
    [ -n "$MANIFEST_OPENCODE" ] && GENERATE_OPENCODE="$MANIFEST_OPENCODE"
fi

echo -e "${BLUE}Scaffold: team_size=${TEAM_SIZE} prompts=${GENERATE_PROMPTS} opencode=${GENERATE_OPENCODE}${NC}"
echo ""

# ── Directory Creation ─────────────────────────────────────────
# solo: core + memory + wiki + routing + 10 essential commands
# small: + skills + scripts + milestones + design + index + schemas
# team: all 20+ directories

echo -e "${YELLOW}[1/8] Creating directory structure (${TEAM_SIZE})...${NC}"
mkdir -p agent/core
mkdir -p agent/memory
mkdir -p agent/wiki
mkdir -p agent/routing
mkdir -p agent/routing/tasks
mkdir -p agent/tasks

if [ "$TEAM_SIZE" != "solo" ]; then
    mkdir -p agent/skills
    mkdir -p agent/design
    mkdir -p agent/milestones
    mkdir -p agent/index
    mkdir -p agent/schemas
fi

if [ "$TEAM_SIZE" = "team" ]; then
    mkdir -p agent/artifacts
    mkdir -p agent/clarifications
    mkdir -p agent/drafts
    mkdir -p agent/feedback
    mkdir -p agent/preferences
    mkdir -p agent/configurables
    mkdir -p agent/patterns
    mkdir -p agent/specs
    mkdir -p agent/reports
    mkdir -p agent/benchmarks/runner
    mkdir -p agent/benchmarks/suite
fi

mkdir -p agent/commands
mkdir -p agent/scripts
mkdir -p .github
mkdir -p scripts
echo -e "${GREEN}✓ Directories created${NC}"

# --- 2. Create AGENTS.md from template ---
echo -e "${YELLOW}[2/8] Creating AGENTS.md context loading protocol...${NC}"
if [ ! -f AGENTS.md ]; then
  # Try to copy from ACP Enhanced scripts/ if available alongside this script
  SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  if [ -f "${SCRIPT_DIR}/AGENTS.md" ]; then
    cp "${SCRIPT_DIR}/AGENTS.md" AGENTS.md
    echo -e "${GREEN}✓ AGENTS.md copied from ACP Enhanced template${NC}"
  else
    # Fallback: create minimal template for user to populate
    cat > AGENTS.md << 'MD'
# ACP Enhanced — Agent Context Protocol

> This file is auto-loaded by GitHub Copilot, Cursor, and Claude Code.
> Do NOT add project content here. This file contains ONLY the context
> loading protocol. All content lives in agent/ subdirectories.

---

## Who You Are

You are an AI coding assistant working on this project under the
Agent Context Protocol (ACP) Enhanced framework. You have structured
access to persistent project memory, a task routing system, and a
self-improving correction layer.

<!-- TODO: Add 2-3 sentences here describing what this project is -->

---

## Context Loading Protocol

**Run this protocol at the START of every session, before any task.**

### Step 1 — Load Core (always, every session)
Read these files in order. They are small and always relevant:
1. `agent/core/identity.yml` — project identity and stack
2. `agent/core/constraints.yml` — hard rules and context budget
3. `agent/core/routing.yml` — which executor you are this session

### Step 2 — Identify Task Domain
From the developer's request, determine the task_type by reading:
`agent/routing/taxonomy.yml`

Match the request to the closest task_type entry.
If uncertain between two types, choose the one with the higher-risk executor.

### Step 3 — Load Skill (one file only)
Based on task_type, load EXACTLY ONE skill file from `agent/skills/`.
Create one skill file per domain relevant to your project (e.g. `backend.md`, `ui.md`, `deploy.md`).
Map task types → skill files in `agent/routing/taxonomy.yml`.

Do NOT load multiple skill files unless the task explicitly spans two domains.

### Step 4 — Load Working Memory (filtered)
1. Read last 3 entries from `agent/memory/sessions.md` only
2. Read `agent/memory/lessons.md` — filter to entries where
   `trigger` matches current task_type OR `priority: high`
   Load maximum 5 lesson entries.

### Step 5 — Load Reference (section only, if needed)
Only if the task requires it:
- Domain model / entity definitions → load relevant section of `agent/wiki/domain.yml`
- Architecture or integration details → load relevant section of `agent/wiki/architecture.md`
- Architecture decisions → load specific ADR from `agent/memory/decisions.md` by ID

Add your own wiki files under `agent/wiki/` as the project grows.

**Never load an entire wiki file. Load one section at a time.**

### Step 6 — Confirm and Proceed
Before starting the task, output one line:
`[ACP] Loaded: [files loaded] | est. [N] tokens | executor: [executor value]`
Then proceed with the task.

---

## Context Budget Hard Limits

Enforce these limits. If exceeded, drop lower-tier content first:
- Layer 1 (core): max 500 tokens
- Layer 2 (skills): max 1,000 tokens
- Layer 3 (memory + wiki): max 3,500 tokens
- Total session context: max 5,000 tokens (before task content)

---

## Correction Protocol

When the developer corrects your output, IMMEDIATELY:
1. Append to `agent/memory/lessons.md`:
```yaml
- date: [today]
  task_type: [current task type]
  mistake: [what went wrong in one sentence]
  correction: [correct behaviour]
  priority: [high if critical, normal otherwise]
```
2. Acknowledge: "[ACP] Correction logged to lessons.md"

---

## Session Commit Protocol (/acp-commit)

When developer runs /acp-commit:
1. Write session summary to `agent/memory/sessions.md` in YAML format:
```yaml
- date: [today]
  executor: [executor used]
  tasks: [list of task IDs]
  done: [kebab-case list of completed items]
  deferred: [item → task-ID for each deferred item]
  key_fact: [single most important thing learned, if any]
```
2. Check: did this session produce a reusable code pattern? If yes, append to
   `agent/memory/patterns.md`
3. Check: did you make an architectural decision? If yes, prompt:
   "An architectural decision was made: [decision]. Create ADR? (y/n)"
4. Count entries in sessions.md. If > 15, auto-compact oldest 10 entries:
   - Extract all key_facts → check if any belong in patterns.md
   - Replace the 10 entries with a single weekly summary block
5. Confirm: "[ACP] Session committed. [N] entries in sessions.md."
MD
    echo -e "${GREEN}✓ AGENTS.md created from embedded template${NC}"
  fi
fi

# Wire AGENTS.md to other IDEs
# Use cp (not symlinks) — symlinks break on Windows and WSL cross-drive setups
if [ "$GENERATE_PROMPTS" = "true" ]; then
  mkdir -p .github/prompts
fi
if [ ! -f CLAUDE.md ]; then
  cp AGENTS.md CLAUDE.md
  echo -e "${GREEN}✓ CLAUDE.md created (Claude Code auto-load)${NC}"
fi
if [ ! -f .github/copilot-instructions.md ]; then
  cp AGENTS.md .github/copilot-instructions.md
  echo -e "${GREEN}✓ .github/copilot-instructions.md created (Copilot priority 1)${NC}"
fi
echo -e "${YELLOW}  Note: CLAUDE.md and copilot-instructions.md are copies of AGENTS.md.${NC}"
echo -e "${YELLOW}  When you update AGENTS.md, re-run: cp AGENTS.md CLAUDE.md && cp AGENTS.md .github/copilot-instructions.md${NC}"

# --- 3. Core Layer Files ---
echo -e "${YELLOW}[3/8] Creating core layer files...${NC}"

[ -f agent/core/identity.yml ] || cat > agent/core/identity.yml << 'YAML'
# DO NOT add dynamic content to this file (no dates, no task IDs)
# This file is prompt-cached by the LLM API after first call
# TODO: Fill in your project details below

project: YOUR_PROJECT_NAME
type: YOUR_PROJECT_TYPE      # e.g. web-app, mobile-app, api, cli-tool, library
description: >
  One or two sentences describing what this project does.

stack:
  - primary: YOUR_MAIN_LANGUAGE  # e.g. TypeScript, Python, Go
  - framework: YOUR_FRAMEWORK    # e.g. React, FastAPI, gin
  - backend: YOUR_BACKEND        # e.g. PostgreSQL, Firebase, None
  - deployment: YOUR_DEPLOY      # e.g. Vercel, AWS Lambda, Docker

team: solo-developer   # or: small-team, open-source
priorities:
  - code-quality
  - correctness
  - maintainability

repo: github.com/YOUR_USERNAME/YOUR_REPO

# Branch protection: remove the "# " to make the agent refuse work on the production branch
# git_workflow:
#   default_working_branch: develop
#   production_branch: main
#   branch_model: gitflow-lite
YAML

[ -f agent/core/constraints.yml ] || cat > agent/core/constraints.yml << 'YAML'
# Hard rules — never violate these
# DO NOT add dynamic content to this file
# TODO: Add project-specific code rules below

rules:
  - never_load_all_wiki_files: load one section at a time
  - never_load_full_sessions: last 3 entries only
  - never_load_all_lessons: filter by task_type first
  - never_skip_acp_commit: required at end of every session
  - never_reopen_closed_adrs: respect DO NOT re-open flags

context_budget:
  layer1_max_tokens: 500
  layer2_max_tokens: 1000
  layer3_max_tokens: 3500
  total_max_tokens: 5000
  warning_threshold: 0.80

# Add project-specific coding rules here, for example:
# code_rules:
#   - prefer_immutable_data: true
#   - require_error_handling: true
YAML

[ -f agent/core/routing.yml ] || cat > agent/core/routing.yml << 'YAML'
# Updated per session by dispatch script or manually
# DO NOT mix static and dynamic content in the same file

session:
  executor: unset        # updated by acp-dispatch.ts at runtime
  model: unset           # updated by acp-dispatch.ts at runtime
  persona: unset         # A (copilot-only), B (deepseek-only), C (mixed)
YAML

echo -e "${GREEN}✓ Core layer files created${NC}"

# --- 3b. Skill Files (copy from ACP Enhanced if available) ---
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ACP_SKILLS_SRC="${SCRIPT_DIR}/../agent/skills"
mkdir -p agent/skills
if [ -d "${ACP_SKILLS_SRC}" ]; then
  for _skill in "${ACP_SKILLS_SRC}"/*.md; do
    # Never replace a project's own local.* skills
    # and never ship the coding rules of ACP Enhanced itself
    case "$(basename "$_skill")" in
      local.*|commands.md|crosscut.md|schemas.md|scripts.md|testing.md|typescript.md|upstream-sync.md) continue ;;
    esac
    cp "$_skill" agent/skills/
  done
  [ -f agent/skills/project.md ] || cp "${ACP_SKILLS_SRC}/project.template.md" agent/skills/project.md
  echo -e "${GREEN}✓ Skill files copied from ACP Enhanced (agent/skills/)${NC}"
else
  # Fallback: create a minimal stub so AGENTS.md Step 3 doesn't fail silently
  cat > agent/skills/project.md << 'SKILL'
<skill name="project">
<rules>
- TODO: Add project-specific coding rules here (error handling, naming, patterns)
- Each rule should be one line, actionable, and specific to your stack
</rules>
<patterns>
TODO: Add reusable code snippets / templates specific to your framework
</patterns>
<anti_patterns>
TODO: Add things the agent should NEVER do in this codebase
</anti_patterns>
</skill>
SKILL
  echo -e "${YELLOW}✓ Skill stub created (agent/skills/project.md) — populate with your project rules${NC}"
fi

# Copy drafts template (idempotent — only if absent)
ACP_DRAFTS_SRC="${SCRIPT_DIR}/../agent/drafts/draft.template.md"
if [ -f "${ACP_DRAFTS_SRC}" ] && [ ! -f "agent/drafts/draft.template.md" ]; then
  mkdir -p agent/drafts
  cp "${ACP_DRAFTS_SRC}" "agent/drafts/draft.template.md"
  echo -e "${GREEN}✓ draft.template.md copied to agent/drafts/${NC}"
fi

# --- 4. Memory + Wiki Stubs ---
echo -e "${YELLOW}[4/8] Creating memory and wiki stubs...${NC}"

[ -f agent/memory/sessions.md ] || cat > agent/memory/sessions.md << 'MD'
# Session Memory
# Format: YAML blocks, last 3 loaded per session, auto-compacted at 15 entries
# DO NOT edit manually — updated by /acp-commit

MD

[ -f agent/memory/decisions.md ] || cat > agent/memory/decisions.md << 'MD'
# Architecture Decision Records (ADR Log)
# Loaded by section (ADR ID) only — never fully loaded
# Add entries via /acp-decide command

MD

[ -f agent/memory/patterns.md ] || cat > agent/memory/patterns.md << 'MD'
# Reusable Code Patterns
# Populated automatically by /acp-commit when patterns are identified
# Format: date-stamped YAML entries, max 60 days active

MD

[ -f agent/memory/lessons.md ] || cat > agent/memory/lessons.md << 'MD'
# Correction Log — Filtered by task_type before loading
# Populated automatically when developer says "log it" or "wrong, log this"
# Max 5 entries loaded per session, filtered to current task_type + priority:high

MD

[ -f agent/wiki/domain.yml ] || cat > agent/wiki/domain.yml << 'YAML'
# Domain Entity Model
# TODO: Describe the core entities your project works with
# Run /acp-init to auto-populate from your source code

entities: []     # Core domain objects (User, Order, Product, etc.)
operations: []   # Key operations grouped by category
modules: []      # Main modules or packages
YAML

[ -f agent/wiki/integrations.md ] || cat > agent/wiki/integrations.md << 'MD'
# Service Integrations — XML-tagged sections, load one section at a time
# TODO: Replace with your actual external service config. Delete unused sections.

<database>
  type: YOUR_DB_TYPE  # e.g. PostgreSQL, MongoDB, Firebase
  host: YOUR_HOST
  schemas: []        # list main schemas/collections
</database>

<auth>
  provider: YOUR_AUTH_PROVIDER  # e.g. Auth0, Firebase Auth, custom JWT
  flows: []                      # e.g. email-password, oauth-google
</auth>

<external_apis>
  # List any third-party APIs your project calls
  # - name: Stripe
  #   base_url: https://api.stripe.com
  #   env_var: STRIPE_SECRET_KEY
</external_apis>
MD

[ -f agent/wiki/architecture.md ] || cat > agent/wiki/architecture.md << 'MD'
# System Architecture
# Update monthly or when service boundaries change
# last_verified: YYYY-MM-DD (update this date when you verify)

last_verified: $(date +%Y-%m-%d 2>/dev/null || echo 'YYYY-MM-DD')

## System Map
[Describe your high-level architecture here — major components and how they connect]

## Service Boundaries
[What does each service/module own? What are the contracts between them?]

## Key Data Flows
[Describe the critical paths through the system, e.g. user request → DB → response]

## External Dependencies
[List services this project depends on and why]
MD

echo -e "${GREEN}✓ Memory and wiki stubs created${NC}"

# --- 5. Routing Layer ---
echo -e "${YELLOW}[5/8] Creating routing layer...${NC}"

[ -f agent/routing/config.yml ] || cat > agent/routing/config.yml << 'YAML'
version: "1.0"
default_model: claude-sonnet

models:
  claude-sonnet:
    provider: anthropic
    model_id: anthropic/claude-sonnet-4-5
    cost_input_per_1m: 3.00
    cost_output_per_1m: 15.00
    use_for: [architecture, security, complex-business-logic, multi-service]

  deepseek-v4-flash:
    provider: deepseek
    model_id: deepseek/deepseek-v4-flash
    cost_input_per_1m: 0.14
    cost_output_per_1m: 0.28
    use_for: [crud, boilerplate, ui-component, types, simple-bugfix]

  deepseek-v4-pro:
    provider: deepseek
    model_id: deepseek/deepseek-v4-pro
    cost_input_per_1m: 0.435
    cost_output_per_1m: 0.87
    use_for: [reasoning, complex-algorithm, security-review]

  gemini-flash:
    provider: google
    model_id: google/gemini-2.0-flash-exp
    cost_input_per_1m: 0.075
    cost_output_per_1m: 0.30
    use_for: [gcp-native, google-cloud, data-analysis]

  local-script:
    provider: local
    cost_input_per_1m: 0.00
    cost_output_per_1m: 0.00
    use_for: [test-run, lint, build, format, git-operations]

complexity_thresholds:
  low:    { max_files: 3,  tokens_est: 6000  }
  medium: { max_files: 6,  tokens_est: 12000 }
  high:   { max_files: 99, tokens_est: 25000 }
YAML

[ -f agent/routing/taxonomy.yml ] || cat > agent/routing/taxonomy.yml << 'YAML'
# Project Task Taxonomy
# Maps task types to executor + required context
# TODO: Add task types specific to your project's domains

task_types:

  # ── FEATURES ──────────────────────────────────────────────
  feature-small:
    executor: fast-model
    complexity: low
    context_required: [memory/sessions.md]
    tokens_est: 4000
    skill: backend  # TODO: change to your relevant skill file

  feature-large:
    executor: smart-model
    complexity: high
    context_required: [wiki/architecture.md, wiki/domain.yml, memory/decisions.md]
    tokens_est: 20000
    skill: backend

  # ── BUG FIXES ─────────────────────────────────────────────
  bug-fix-simple:
    executor: fast-model
    complexity: low
    context_required: [memory/sessions.md]
    tokens_est: 3000
    skill: backend

  bug-fix-architectural:
    executor: smart-model
    complexity: high
    context_required: [wiki/architecture.md, memory/decisions.md, memory/sessions.md]
    tokens_est: 15000
    skill: backend

  # ── TESTS ─────────────────────────────────────────────────
  test-write:
    executor: fast-model
    complexity: low
    context_required: [active-task-only]
    tokens_est: 4000
    skill: backend

  # ── ARCHITECTURE ──────────────────────────────────────────
  architecture-design:
    executor: smart-model
    complexity: high
    context_required: [wiki/architecture.md, wiki/domain.yml, memory/decisions.md]
    risk: high
    tokens_est: 20000
    skill: backend

  # ── DEPLOYMENT / CI ───────────────────────────────────────
  deploy-config:
    executor: fast-model
    complexity: low
    context_required: [wiki/integrations.md]
    tokens_est: 4000
    skill: backend

  ci-pipeline:
    executor: smart-model
    complexity: medium
    context_required: [wiki/integrations.md, memory/decisions.md]
    tokens_est: 10000
    skill: backend

  # ── DATA SCHEMA ───────────────────────────────────────────
  data-schema:
    executor: smart-model
    complexity: medium
    context_required: [wiki/domain.yml, memory/decisions.md]
    risk: high
    tokens_est: 8000
    skill: backend

  # ── DOCS / CROSS-CUTTING ──────────────────────────────────
  documentation:
    executor: fast-model
    complexity: low
    context_required: [memory/sessions.md]
    tokens_est: 3000
    skill: backend
YAML

[ -f agent/routing/rules.md ] || cat > agent/routing/rules.md << 'MD'
# Routing Rules — Human-readable version of taxonomy.yml
# AI reads this when taxonomy.yml match is ambiguous
# TODO: Customize these rules for your project's executors and risk levels

## Priority Order (when task spans multiple domains)
1. Security concern present → always smart-model regardless of other factors
2. Task touches core data schema or auth → smart-model
3. Task touches ≤ 3 files AND no business logic → fast-model
4. Tests only → fast-model or local-script
5. Default → smart-model

## Override Triggers
- Developer adds `override_executor: [model]` to task frontmatter → use that model
- Task has `risk: critical` → escalate to smart-model regardless of other rules
- Task is in lessons.md with routing correction → follow lessons.md correction

## Ambiguity Resolution
When uncertain between two executors:
- Prefer cheaper option for output quality risk < medium
- Prefer more capable option for output quality risk ≥ medium
MD

# Initialise ledger with header
[ -f agent/routing/ledger.md ] || cat > agent/routing/ledger.md << 'MD'
# ACP Cost Ledger
# Auto-appended by scripts/acp-dispatch.ts after every task
# Never edit manually

| Date | Task ID | Task Type | Executor | Input Tokens | Output Tokens | Cost USD | Notes |
|------|---------|-----------|----------|-------------|---------------|----------|-------|
MD

echo -e "${GREEN}✓ Routing layer created${NC}"

# --- 6. IDE wrapper directories ---
# The installer generates the wrappers from agent/commands/. The directories are
# created here so they exist even when step 7 cannot download (BUG-045-02).
echo -e "${YELLOW}[6/8] Creating IDE wrapper directories...${NC}"
if [ "$GENERATE_PROMPTS" = "true" ]; then
  mkdir -p .github/prompts
fi
if [ "$GENERATE_OPENCODE" = "true" ]; then
  mkdir -p .opencode/commands
fi

# --- 7. Install agent/ commands, scripts and schemas ---
echo -e "${YELLOW}[7/8] Installing ACP commands, scripts and schemas (agent/ directory)...${NC}"

_CMD_COUNT=$(find agent/commands -maxdepth 1 -name "acp.*.md" 2>/dev/null | wc -l | tr -d ' ')
_SCRIPT_COUNT=$(find agent/scripts -maxdepth 1 -name "*.sh" 2>/dev/null | wc -l | tr -d ' ')
if [ "$REPAIR" = false ] && [ "$_CMD_COUNT" -ge 40 ] && [ "$_SCRIPT_COUNT" -ge 18 ]; then
  echo -e "${GREEN}✓ agent/commands + agent/scripts already present (${_CMD_COUNT} commands, ${_SCRIPT_COUNT} scripts) — skipping download${NC}"
  (. agent/scripts/acp.common.sh && acp_sync_enabled_wrappers "$(pwd)" "$GENERATE_PROMPTS"; ACP_UPSTREAM_ROOT="$(pwd)" acp_create_progress .)
else
  if [ "$_CMD_COUNT" -gt 0 ] || [ "$_SCRIPT_COUNT" -gt 0 ]; then
    echo -e "${YELLOW}⚠️  Partial install detected (${_CMD_COUNT} commands, ${_SCRIPT_COUNT} scripts) — downloading full set${NC}"
  fi
  INSTALL_ARGS=(--yes)
  [ "$GENERATE_PROMPTS" != "true" ] || INSTALL_ARGS+=(--generate-prompts)
  [ "$GENERATE_OPENCODE" = "true" ] || INSTALL_ARGS+=(--no-opencode)
  INSTALL_URL="https://raw.githubusercontent.com/ssucipto/acp-enhanced/mainline/agent/scripts/acp.install.sh"
  INSTALL_TMP=""
  if [ -n "${ACP_UPSTREAM_ROOT:-}" ]; then
    echo "Using offline upstream: ${ACP_UPSTREAM_ROOT}"
    export ACP_UPSTREAM_ROOT
    INSTALLER="${ACP_UPSTREAM_ROOT}/agent/scripts/acp.install.sh"
  else
    echo "Downloading ACP installer..."
    INSTALL_TMP=$(mktemp)
    INSTALLER="$INSTALL_TMP"
    if command -v curl >/dev/null 2>&1; then
      curl -fsSL -o "$INSTALL_TMP" "$INSTALL_URL" || { echo "ERROR: Failed to download installer (curl)"; rm -f "$INSTALL_TMP"; exit 1; }
    elif command -v wget >/dev/null 2>&1; then
      wget -q -O "$INSTALL_TMP" "$INSTALL_URL" || { echo "ERROR: Failed to download installer (wget)"; rm -f "$INSTALL_TMP"; exit 1; }
    else
      echo -e "${RED}ERROR: Neither curl nor wget available. Cannot download installer.${NC}"
      echo "Install from a local ACP Enhanced clone instead:"
      echo "  ACP_UPSTREAM_ROOT=/path/to/acp-enhanced bash /path/to/acp-enhanced/scripts/acp-bootstrap.sh"
      exit 1
    fi
  fi
  bash "$INSTALLER" "${INSTALL_ARGS[@]}" || { echo "ERROR: Installer failed"; rm -f "$INSTALL_TMP"; exit 1; }
  [ -z "$INSTALL_TMP" ] || rm -f "$INSTALL_TMP"
fi
echo ""

# --- 8. Install pre-commit hook for AGENTS.md sync ---
echo -e "${YELLOW}[8/8] Installing AGENTS.md sync pre-commit hook...${NC}"

ACP_HOOK_MARKER="# ACP: auto-sync AGENTS.md"
HOOK_FILE=".git/hooks/pre-commit"

ACP_HOOK_BLOCK='#!/bin/bash
# ACP: auto-sync AGENTS.md → CLAUDE.md + .github/copilot-instructions.md
if git diff --cached --name-only | grep -q "^AGENTS\.md$"; then
  cp AGENTS.md CLAUDE.md
  cp AGENTS.md .github/copilot-instructions.md
  git add CLAUDE.md .github/copilot-instructions.md
  echo "[ACP] CLAUDE.md and copilot-instructions.md synced from AGENTS.md"
fi'

if [ -d ".git" ]; then
  if [ -f "$HOOK_FILE" ]; then
    # Hook exists — check if ACP block already present
    if grep -q "$ACP_HOOK_MARKER" "$HOOK_FILE" 2>/dev/null; then
      echo -e "${GREEN}✓ pre-commit hook already has ACP sync block — skipped${NC}"
    else
      # Append ACP block to existing hook
      printf '\n%s\n' "$ACP_HOOK_BLOCK" >> "$HOOK_FILE"
      chmod +x "$HOOK_FILE"
      echo -e "${GREEN}✓ ACP sync block appended to existing pre-commit hook${NC}"
    fi
  else
    # No hook yet — create new
    printf '%s\n' "$ACP_HOOK_BLOCK" > "$HOOK_FILE"
    chmod +x "$HOOK_FILE"
    echo -e "${GREEN}✓ pre-commit hook installed (.git/hooks/pre-commit)${NC}"
  fi
  echo -e "${YELLOW}  Hook auto-syncs CLAUDE.md + copilot-instructions.md whenever AGENTS.md is committed${NC}"
else
  echo -e "${YELLOW}  No .git directory found — pre-commit hook not installed (run after git init)${NC}"
fi
echo ""

# --- Summary ---
echo ""
echo -e "${BLUE}=== Bootstrap Complete ===${NC}"
echo ""
echo "Next steps:"
echo "  1. agent/core/identity.yml: fill in your project's name, type and tools"
echo "     Optional: remove the # from the git_workflow block to protect your production branch"
echo "  2. AGENTS.md: describe your project under 'Who You Are'"
echo "  3. Save everything in Git"
echo "  4. Open your AI tool in this folder and type /acp-init, then /acp-plan"
echo ""
echo "Your plan is kept in agent/progress.yaml."
echo "Quick start: https://github.com/ssucipto/acp-enhanced/blob/mainline/docs/QUICK-START.md"
echo ""
echo "Slash commands (/acp-init, /acp-plan, /acp-proceed, ...) were created for:"
for _tool in "Claude Code:.claude/commands" "Cursor:.cursor/commands" "opencode:.opencode/commands" "GitHub Copilot:.github/prompts"; do
  if [ -n "$(find "${_tool#*:}" -maxdepth 1 -name 'acp*.md' 2>/dev/null | head -1)" ]; then echo "  ${_tool%%:*}"; fi
done
if [ -z "$(find .github/prompts -maxdepth 1 -name 'acp*.md' 2>/dev/null | head -1)" ]; then
  echo "For GitHub Copilot, run: bash agent/scripts/acp.install.sh --yes --generate-prompts"
fi
echo ""

# Post-install verification
_CMD_COUNT=$(find agent/commands -maxdepth 1 -name "acp.*.md" 2>/dev/null | wc -l | tr -d ' ')
_SCRIPT_COUNT=$(find agent/scripts -maxdepth 1 -name "*.sh" 2>/dev/null | wc -l | tr -d ' ')
echo ""
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${BLUE}  Post-Install Verification${NC}"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
if [ "$_CMD_COUNT" -ge 40 ]; then
  echo -e "  ${GREEN}✅ agent/commands/: $_CMD_COUNT files${NC}"
else
  echo -e "  ${RED}❌ agent/commands/: $_CMD_COUNT files (expected 40+)${NC}"
fi
if [ "$_SCRIPT_COUNT" -ge 18 ]; then
  echo -e "  ${GREEN}✅ agent/scripts/: $_SCRIPT_COUNT files${NC}"
else
  echo -e "  ${RED}❌ agent/scripts/: $_SCRIPT_COUNT files (expected 18+)${NC}"
fi
[ -d ".opencode/commands" ] && echo -e "  ${GREEN}✅ .opencode/commands/: present${NC}" || echo -e "  ${YELLOW}⚠️ .opencode/commands/: missing${NC}"
_CURSOR_COUNT=$(find .cursor/commands -maxdepth 1 -name "*.md" 2>/dev/null | wc -l | tr -d ' ') || true
_CMD_SOURCE_COUNT=$(find agent/commands -maxdepth 1 -name "acp.*.md" 2>/dev/null | wc -l | tr -d ' ') || true
if [ "$_CURSOR_COUNT" -ge "$_CMD_SOURCE_COUNT" ] 2>/dev/null; then
  echo -e "  ${GREEN}✅ .cursor/commands/: ${_CURSOR_COUNT} files${NC}"
else
  echo -e "  ${YELLOW}⚠️ .cursor/commands/: ${_CURSOR_COUNT} files (expected ≥${_CMD_SOURCE_COUNT})${NC}"
fi
_CLAUDE_COUNT=$(find .claude/commands -maxdepth 1 -name "*.md" 2>/dev/null | wc -l | tr -d ' ') || true
if [ "$_CLAUDE_COUNT" -ge "$_CMD_SOURCE_COUNT" ] 2>/dev/null; then
  echo -e "  ${GREEN}✅ .claude/commands/: ${_CLAUDE_COUNT} files${NC}"
else
  echo -e "  ${YELLOW}⚠️ .claude/commands/: ${_CLAUDE_COUNT} files (expected ≥${_CMD_SOURCE_COUNT})${NC}"
fi
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"

# Exit non-zero if verification failed — prevents silent broken installs
_VERIFY_FAILED=false
[ "$_CMD_COUNT" -lt 40 ] && _VERIFY_FAILED=true
[ "$_SCRIPT_COUNT" -lt 18 ] && _VERIFY_FAILED=true

if [ "$_VERIFY_FAILED" = "true" ]; then
  echo ""
  echo -e "${RED}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
  echo -e "${RED}  ⚠️  INSTALL INCOMPLETE${NC}"
  echo -e "${RED}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
  echo ""
  echo "  The bootstrap completed but agent/ files are missing."
  echo "  This is a known issue (audit-045). To complete the install:"
  echo ""
  echo "    curl -fsSL https://raw.githubusercontent.com/ssucipto/acp-enhanced/mainline/agent/scripts/acp.install.sh | bash"
  echo ""
  exit 1
fi

echo -e "${GREEN}Done. ACP Enhanced is ready.${NC}"
