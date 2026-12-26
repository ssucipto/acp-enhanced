#!/bin/bash

# Agent Context Protocol (ACP) Installation Script
# This script sets up the ACP directory structure and template files in a project

set -euo pipefail
trap 'echo "[acp.install] Error on line $LINENO" >&2; exit 1' ERR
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

# Repository details
REPO_URL="https://github.com/ssucipto/acp-enhanced.git"
BRANCH="mainline"

echo "${GREEN}Agent Context Protocol (ACP) Installer${NC}"
echo "========================================"
echo ""

# Options
TARGET_DIR="$(pwd)"
INSTALL_EXPERIMENTAL=false
GENERATE_PROMPTS=false
GENERATE_OPENCODE=true
GENERATE_CLINE=false
while [ $# -gt 0 ]; do
    case "$1" in
        --target)
            [ $# -ge 2 ] || { echo "--target needs a directory" >&2; exit 1; }
            mkdir -p "$2"
            TARGET_DIR="$(cd "$2" && pwd)"
            shift
            ;;
        --experimental) INSTALL_EXPERIMENTAL=true ;;
        --generate-prompts) GENERATE_PROMPTS=true ;;
        --no-opencode) GENERATE_OPENCODE=false ;;
        --cline) GENERATE_CLINE=true ;;
        -y|--yes) ;;
        -h|--help)
            echo "Usage: acp.install.sh [--target DIR] [--experimental] [--generate-prompts] [--no-opencode] [--cline] [--yes]"
            { ACP_DONE=true; exit 0; }
            ;;
        *)
            echo "Unknown option: $1" >&2
            exit 1
            ;;
    esac
    shift
done

echo "Installing ACP to: $TARGET_DIR"
echo ""

# Backup + overwrite warning
echo "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo "${BLUE}  Tier C — framework files refreshed:${NC}"
echo "    • AGENTS.md, CLAUDE.md, copilot-instructions.md (your 'Who You Are' section is kept)"
echo "    • agent/commands/acp.*.md, agent/commands/git.*.md, agent/scripts/*.sh"
echo ""
echo "${BLUE}  Tier B — preserved if customized:${NC}"
echo "    • agent/core/*.yml, agent/wiki/*, agent/routing/taxonomy.yml"
echo "    • agent/skills/local.*.md, agent/configurables/{ci,pr,smoke}.yml"
echo ""
echo "${BLUE}  Tier A — never overwritten:${NC}"
echo "    • agent/memory/*, agent/design/*, agent/milestones/*, agent/progress.yaml"
echo "    • agent/preferences/acp.default.yaml"
echo ""
echo "  Framework files you changed yourself are kept too; shared helper scripts are backed up first."
echo "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""

# Check if agent directory already exists
if [ -d "$TARGET_DIR/agent" ]; then
    echo "${YELLOW}Note: agent/ directory already exists${NC}"
    echo "All ACP files will be updated to latest versions."
    echo ""
fi

# Upstream source: local directory (offline) or git clone
if [ -n "${ACP_UPSTREAM_ROOT:-}" ]; then
    TEMP_DIR="$(cd "$ACP_UPSTREAM_ROOT" && pwd)"
    echo "Using offline upstream: ${TEMP_DIR}"
else
    TEMP_DIR=$(mktemp -d)
    # Bash 3.2 hands status 0 to an EXIT trap after an unbound-variable abort.
    ACP_DONE=false
    trap '_rc=$?; rm -rf "$TEMP_DIR"; [ "$ACP_DONE" = true ] || [ "$_rc" -ne 0 ] || { echo "ERROR: acp.install.sh stopped before finishing" >&2; _rc=1; }; exit "$_rc"' EXIT
    echo "Cloning ACP repository..."
    # The history (without old file contents) shows which files a project changed itself.
    if ! git clone -c core.autocrlf=false -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=60 --filter=blob:none --single-branch --branch "$BRANCH" "$REPO_URL" "$TEMP_DIR" &>/dev/null \
        && ! { rm -rf "$TEMP_DIR"; git clone -c core.autocrlf=false -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=60 --depth 1 --branch "$BRANCH" "$REPO_URL" "$TEMP_DIR" &>/dev/null; }; then
        echo "${RED}Error: Failed to clone repository${NC}"
        echo "Please check your internet connection and try again."
        exit 1
    fi
    echo "${GREEN}✓${NC} Repository cloned"
fi
echo ""

export TEMP_DIR
. "$TEMP_DIR/agent/scripts/acp.common.sh"
if ! command -v acp_sync_skills >/dev/null 2>&1; then
    # The upstream helpers predate this installer: use the ones beside it.
    . "$(dirname "${BASH_SOURCE[0]:-$0}")/acp.common.sh"
fi
init_colors
export ACP_DIFF_ONLY=false ACP_FORCE=false ACP_PRESERVE_PROJECT_CORE=false ACP_YES=true

# Which ACP files did this project change? They are kept.
_start_dir="$PWD"
cd "$TARGET_DIR"
acp_detect_customised
cd "$_start_dir"

# ── Legacy .agent/ migration ──────────────────────────────────────────────────
# Detect ACP < 6.x layout and auto-merge user-state files into agent/ before
# the install proceeds. Static files (.agent/core, skills, wiki) are dropped —
# they will be refreshed by the install anyway.
if [ -d "$TARGET_DIR/.agent" ]; then
    echo "${YELLOW}Found legacy .agent/ directory — auto-migrating to agent/ layout...${NC}"

    # User-state memory files (create-if-absent: never overwrite)
    if [ -d "$TARGET_DIR/.agent/memory" ]; then
        mkdir -p "$TARGET_DIR/agent/memory"
        for _f in sessions.md lessons.md decisions.md patterns.md; do
            if [ -f "$TARGET_DIR/.agent/memory/$_f" ] && [ ! -f "$TARGET_DIR/agent/memory/$_f" ]; then
                mv "$TARGET_DIR/.agent/memory/$_f" "$TARGET_DIR/agent/memory/$_f"
                echo "  ✓ Migrated memory/$_f"
            fi
        done
    fi

    # Routing task files (route-NNN.md — user-created, never overwrite)
    if [ -d "$TARGET_DIR/.agent/tasks" ]; then
        mkdir -p "$TARGET_DIR/agent/routing/tasks"
        for _f in "$TARGET_DIR/.agent/tasks/task-"*.md; do
            [ -f "$_f" ] || continue
            _dest="$TARGET_DIR/agent/routing/tasks/$(basename "$_f")"
            if [ ! -f "$_dest" ]; then
                mv "$_f" "$_dest"
                echo "  ✓ Migrated routing/tasks/$(basename "$_f")"
            fi
        done
    fi

    # Routing ledger (user-state — never overwrite)
    if [ -f "$TARGET_DIR/.agent/routing/ledger.md" ] && [ ! -f "$TARGET_DIR/agent/routing/ledger.md" ]; then
        mkdir -p "$TARGET_DIR/agent/routing"
        mv "$TARGET_DIR/.agent/routing/ledger.md" "$TARGET_DIR/agent/routing/ledger.md"
        echo "  ✓ Migrated routing/ledger.md"
    fi

    acp_retire_legacy_agent_dir "$TARGET_DIR"
    echo ""
fi

# Create directory structure
echo "Creating directory structure..."
mkdir -p "$TARGET_DIR/agent/design"
mkdir -p "$TARGET_DIR/agent/milestones"
mkdir -p "$TARGET_DIR/agent/patterns"
mkdir -p "$TARGET_DIR/agent/tasks"
mkdir -p "$TARGET_DIR/agent/commands"
mkdir -p "$TARGET_DIR/agent/scripts"
mkdir -p "$TARGET_DIR/agent/schemas"
mkdir -p "$TARGET_DIR/agent/reports"
mkdir -p "$TARGET_DIR/agent/drafts"
mkdir -p "$TARGET_DIR/agent/clarifications"
mkdir -p "$TARGET_DIR/agent/feedback"
mkdir -p "$TARGET_DIR/agent/preferences"
mkdir -p "$TARGET_DIR/agent/index"
mkdir -p "$TARGET_DIR/agent/specs"
mkdir -p "$TARGET_DIR/agent/artifacts"
mkdir -p "$TARGET_DIR/agent/configurables"
mkdir -p "$TARGET_DIR/agent/benchmarks/runner"
mkdir -p "$TARGET_DIR/agent/benchmarks/suite"

# Create .gitkeep files
touch "$TARGET_DIR/agent/design/.gitkeep"
touch "$TARGET_DIR/agent/milestones/.gitkeep"
touch "$TARGET_DIR/agent/patterns/.gitkeep"
touch "$TARGET_DIR/agent/tasks/.gitkeep"
touch "$TARGET_DIR/agent/clarifications/.gitkeep"
touch "$TARGET_DIR/agent/drafts/.gitkeep"
touch "$TARGET_DIR/agent/index/.gitkeep"
touch "$TARGET_DIR/agent/specs/.gitkeep"
touch "$TARGET_DIR/agent/artifacts/.gitkeep"

if command -v acp_create_agent_gitignore >/dev/null 2>&1; then
    acp_create_agent_gitignore "$TARGET_DIR"
elif [ ! -f "$TARGET_DIR/agent/.gitignore" ]; then
    # The upstream helpers predate this installer: keep everything private.
    printf '%s\n' reports/ clarifications/ feedback/ drafts/ sessions/ 'preferences/*' team.local.yml progress.local.yaml > "$TARGET_DIR/agent/.gitignore"
fi

echo "${GREEN}✓${NC} Directory structure created"
echo ""

# ACP Enhanced — context loading layer
echo "Installing ACP Enhanced context layer..."
mkdir -p "$TARGET_DIR/agent/core"
mkdir -p "$TARGET_DIR/agent/memory"
mkdir -p "$TARGET_DIR/agent/routing/tasks"
mkdir -p "$TARGET_DIR/agent/skills"
mkdir -p "$TARGET_DIR/agent/wiki"

# Copy static config files (tier-aware — preserve customized Tier B on reinstall)
(
    cd "$TARGET_DIR"
    acp_sync_consumer_core
    if command -v acp_create_progress >/dev/null 2>&1; then acp_create_progress .; fi
    for _f in constraints.yml routing.yml; do
        acp_copy_framework_file "agent/core/${_f}" B
    done
    acp_sync_framework_assets
    acp_sync_skills
    if [ -d "$TEMP_DIR/agent/routing" ]; then
        for _rf in taxonomy.yml rules.md config.yml; do
            acp_copy_framework_file "agent/routing/${_rf}" B
        done
        acp_copy_framework_file "agent/routing/tasks/route-template.md" C
    fi
)
# Create user-state files only if absent (never overwrite existing state)
_create_if_absent() {
    local file="$1"; local content="$2"
    [ -f "$file" ] || printf '%b\n' "$content" > "$file"
}
_create_if_absent "$TARGET_DIR/agent/memory/sessions.md" \
    "# Session Memory\n# Created by acp.install.sh — do not delete"
_create_if_absent "$TARGET_DIR/agent/memory/lessons.md" \
    "# Lessons Log\n# Created by acp.install.sh — do not delete"
_create_if_absent "$TARGET_DIR/agent/memory/decisions.md" \
    "# Architecture Decision Records (ADR Log)\n# Add entries via /acp-decide command"
_create_if_absent "$TARGET_DIR/agent/memory/patterns.md" \
    "# Reusable Patterns\n# Created by acp.install.sh — do not delete"
_create_if_absent "$TARGET_DIR/agent/routing/ledger.md" \
    "# Routing Cost Ledger\n# Appended by acp-dispatch.ts on each task run"

echo "${GREEN}✓${NC} ACP Enhanced context layer installed"
echo ""

# Copy files
echo "Installing ACP files..."

# Copy benchmark runner scripts
if [ -d "$TEMP_DIR/agent/benchmarks/runner" ]; then
    for _f in "$TEMP_DIR"/agent/benchmarks/runner/*; do
        [ -f "$_f" ] || continue
        acp_is_kept "agent/benchmarks/runner/${_f##*/}" || cp "$_f" "$TARGET_DIR/agent/benchmarks/runner/"
    done
    chmod +x "$TARGET_DIR/agent/benchmarks/runner/"*.sh 2>/dev/null || true
fi

# Copy benchmark suite scenarios
if [ -d "$TEMP_DIR/agent/benchmarks/suite" ]; then
    case "$ACP_KEEP" in
        *agent/benchmarks/suite/*)
            (cd "$TEMP_DIR" && find agent/benchmarks/suite -type f) | while IFS= read -r _f; do
                if acp_is_kept "$_f"; then continue; fi
                mkdir -p "$TARGET_DIR/${_f%/*}"
                cp "$TEMP_DIR/$_f" "$TARGET_DIR/$_f"
            done ;;
        *) cp -r "$TEMP_DIR/agent/benchmarks/suite/"* "$TARGET_DIR/agent/benchmarks/suite/" 2>/dev/null || true ;;
    esac
fi

# Copy command template
acp_is_kept agent/commands/command.template.md || cp "$TEMP_DIR/agent/commands/command.template.md" "$TARGET_DIR/agent/commands/"

# Tier C: framework commands only — preserve third-party namespaces (P-081-01)
if [ -d "$TEMP_DIR/agent/commands" ]; then
    _skipped_experimental=""
    _cmds=()
    for _cmd in "$TEMP_DIR/agent/commands"/acp.*.md "$TEMP_DIR/agent/commands"/git.*.md; do
        [ -e "$_cmd" ] || continue
        if acp_is_kept "agent/commands/${_cmd##*/}"; then continue; fi
        # An experimental command the project already has is refreshed, not dropped
        if [ "$INSTALL_EXPERIMENTAL" != true ] && [ ! -f "$TARGET_DIR/agent/commands/${_cmd##*/}" ] \
            && acp_is_experimental_command "$TEMP_DIR/package.yaml" "${_cmd##*/}"; then
            _cmd="${_cmd##*/}"
            _skipped_experimental="$_skipped_experimental ${_cmd%.md}"
            continue
        fi
        _cmds+=("$_cmd")
    done
    [ ${#_cmds[@]} -eq 0 ] || cp "${_cmds[@]}" "$TARGET_DIR/agent/commands/"
    [ -z "$_skipped_experimental" ] \
        || echo "${YELLOW}Note:${NC} experimental commands not installed:${_skipped_experimental} (add --experimental to include them)"
fi

# Create initial manifest.yaml if it doesn't exist
if [ ! -f "$TARGET_DIR/agent/manifest.yaml" ]; then
    cat > "$TARGET_DIR/agent/manifest.yaml" << 'EOF'
# ACP Package Manifest
# Tracks installed packages and their versions

packages: {}

manifest_version: 1.0.0
last_updated: null
EOF
    # Recorded so that later updates keep the choice
    [ "$GENERATE_OPENCODE" = true ] || printf '\nscaffold:\n  generate_opencode: false\n' >> "$TARGET_DIR/agent/manifest.yaml"
fi

# Entry docs — prefer AGENTS.md; keep AGENT.md for legacy consumers
acp_sync_consumer_agents_md "$TEMP_DIR" "$TARGET_DIR" true
if [ -f "$TEMP_DIR/AGENT.md" ] && ! acp_is_kept AGENT.md; then
    cp "$TEMP_DIR/AGENT.md" "$TARGET_DIR/"
fi

# Copy scripts - selective installation based on command dependencies
if [ -d "$TEMP_DIR/agent/scripts" ]; then
    # Check if this is ACP core (has package.yaml) or direct install
    if [ -f "$TEMP_DIR/package.yaml" ]; then
        # ACP core with package.yaml - selective script installation
        echo "Resolving script dependencies from package.yaml..."
        
        # Copy YAML parser first (needed for parsing)
        if [ -f "$TEMP_DIR/agent/scripts/acp.yaml-parser.sh" ]; then
            cp "$TEMP_DIR/agent/scripts/acp.yaml-parser.sh" "$TARGET_DIR/agent/scripts/"
            chmod +x "$TARGET_DIR/agent/scripts/acp.yaml-parser.sh"
        fi
        
        # Copy common utilities first (needed for parsing)
        if [ -f "$TEMP_DIR/agent/scripts/acp.common.sh" ]; then
            cp "$TEMP_DIR/agent/scripts/acp.common.sh" "$TARGET_DIR/agent/scripts/"
            chmod +x "$TARGET_DIR/agent/scripts/acp.common.sh"
        fi
        
        # One awk pass over package.yaml: the scripts bound to selected commands,
        # minus experimental ones unless --experimental was given or the project
        # already has the command.
        REQUIRED_SCRIPTS=()
        while IFS= read -r script; do
            REQUIRED_SCRIPTS+=("$script")
        done < <(awk -v with_exp="$INSTALL_EXPERIMENTAL" -v dir="$TARGET_DIR/agent/commands/" '
            /^  commands:/ { section = "c"; next }
            /^  scripts:/  { section = "s"; next }
            /^  [a-z_]+:/  { section = ""; next }
            /^[a-z]/       { section = "" }
            $1 == "-" && $2 == "name:" { item = $3; if (section == "c") cmds[++nc] = item; in_list = 0; next }
            section != "" && $1 == "experimental:" && $2 == "true" { experimental[item] = 1; next }
            section == "c" && $1 == "scripts:" { in_list = 1; next }
            section == "c" && in_list && $1 == "-" { bound[item] = bound[item] " " $2; next }
            section == "c" && NF && $1 !~ /^#/ { in_list = 0 }
            END {
                for (i = 1; i <= nc; i++) {
                    allowed = (with_exp == "true")
                    if (experimental[cmds[i]] && !allowed) {
                        if ((getline line < (dir cmds[i])) <= 0) continue
                        close(dir cmds[i])
                        allowed = 1
                    }
                    n = split(bound[cmds[i]], list, " ")
                    for (j = 1; j <= n; j++) {
                        if (experimental[list[j]] && !allowed) continue
                        if (seen[list[j]]++) continue
                        print list[j]
                    }
                }
            }
        ' "$TEMP_DIR/package.yaml")

        FALLBACK_COPY_ALL=false
        MISSING_SCRIPTS=""
        _copy=(); _run=()
        if [ ${#REQUIRED_SCRIPTS[@]} -eq 0 ]; then
            echo "WARN: no script bindings read from package.yaml — copying all scripts" >&2
            FALLBACK_COPY_ALL=true
        fi

        for script in ${REQUIRED_SCRIPTS[@]+"${REQUIRED_SCRIPTS[@]}"}; do
            case "$script" in acp.common.sh|acp.yaml-parser.sh) continue ;; esac  # already copied
            if acp_is_kept "agent/scripts/$script"; then continue; fi
            if [ ! -f "$TEMP_DIR/agent/scripts/$script" ]; then
                MISSING_SCRIPTS="$MISSING_SCRIPTS $script"
                continue
            fi
            _copy+=("$TEMP_DIR/agent/scripts/$script")
            case "$script" in *.sh|*.py) _run+=("$TARGET_DIR/agent/scripts/$script") ;; esac
        done
        # Older versions installed more scripts. Those present are refreshed, never left behind.
        for _f in "$TEMP_DIR"/agent/scripts/*.{sh,py,ps1}; do
            script="${_f##*/}"
            [ -f "$_f" ] && [ -f "$TARGET_DIR/agent/scripts/$script" ] || continue
            case " ${REQUIRED_SCRIPTS[*]-} " in *" $script "*) continue ;; esac
            if acp_is_self_repo_artifact "$_f" || acp_is_kept "agent/scripts/$script"; then continue; fi
            _copy+=("$_f")
        done
        [ ${#_copy[@]} -eq 0 ] || cp "${_copy[@]}" "$TARGET_DIR/agent/scripts/"
        [ ${#_run[@]} -eq 0 ] || chmod +x "${_run[@]}"

        if [ "$FALLBACK_COPY_ALL" = true ]; then
            acp_copy_all_scripts "$TARGET_DIR"
            chmod +x "$TARGET_DIR/agent/scripts"/*.sh 2>/dev/null || true
            echo "${GREEN}✓${NC} Installed all scripts (fallback)"
        else
            echo "${GREEN}✓${NC} Installed ${#REQUIRED_SCRIPTS[@]} required script(s)"
        fi
    else
        # Direct install mode (no package.yaml) - copy all scripts
        acp_copy_all_scripts "$TARGET_DIR"
        chmod +x "$TARGET_DIR/agent/scripts"/*.sh 2>/dev/null || true
        echo "${GREEN}✓${NC} Installed all scripts"
    fi
fi

# Clean up deprecated scripts (from versions < 2.0.0)
init_colors
(cd "$TARGET_DIR" && cleanup_deprecated_scripts)

echo "${GREEN}✓${NC} All files installed"
echo ""

# Create manifest (tier D merge — preserve third-party packages)
echo "Creating manifest..."
_ver_file="AGENTS.md"
[ -f "$TARGET_DIR/AGENTS.md" ] || _ver_file="AGENT.md"
ACP_VERSION=$(grep -m1 "^\*\*Version\*\*:" "$TARGET_DIR/$_ver_file" 2>/dev/null | sed 's/.*: *//' | tr -d '\r' || true)
if [ -z "$ACP_VERSION" ]; then
    ACP_VERSION=$(grep -m1 '^> v' "$TARGET_DIR/$_ver_file" 2>/dev/null | sed 's/^> v//' | cut -d' ' -f1 | tr -d '\r' || true)
fi
[ -n "$ACP_VERSION" ] || ACP_VERSION="unknown"
acp_install_manifest_acp_core "$TARGET_DIR" "$ACP_VERSION"

echo "Generating IDE command wrappers..."
if command -v acp_sync_enabled_wrappers >/dev/null 2>&1; then
    acp_sync_enabled_wrappers "$TARGET_DIR" "$GENERATE_PROMPTS" false "$GENERATE_CLINE"
else
    # The upstream helpers predate this installer: run the sync scripts it shipped.
    for _sync in cursor-commands claude-commands; do
        [ -f "$TARGET_DIR/agent/scripts/acp.${_sync}-sync.sh" ] || continue
        (cd "$TARGET_DIR" && bash "agent/scripts/acp.${_sync}-sync.sh") || echo "Warning: ${_sync} sync failed" >&2
    done
fi

echo "${GREEN}✓${NC} Updated manifest.yaml (tracking acp-core v${ACP_VERSION})"
echo ""
echo "${GREEN}Installation complete! (ACP Enhanced v${ACP_VERSION})${NC}"
echo ""
echo "${GREEN}What was installed:${NC}"
echo "  ✓ ACP command docs, scripts, schemas"
echo "  ✓ ACP Enhanced context layer (agent/core/, agent/skills/, agent/wiki/, agent/routing/)"
echo ""
(cd "$TARGET_DIR" && acp_report_customised)
if [ -f "$TARGET_DIR/agent/upstream-delta.yml" ] && [ -f "$TARGET_DIR/agent/scripts/acp.upgrade-guard.sh" ]; then
    if ! _guard="$(cd "$TARGET_DIR" && bash agent/scripts/acp.upgrade-guard.sh 2>&1)"; then
        echo ""
        echo "${YELLOW}⚠ Some of your changes listed in agent/upstream-delta.yml are no longer there:${NC}"
        printf '%s\n' "$_guard" | grep -E 'REVERTED|MISSING' || printf '%s\n' "$_guard" | tail -5
        echo "  Look for your versions in agent/.acp-backup/ or in Git, then run: bash agent/scripts/acp.upgrade-guard.sh"
    fi
fi
(cd "$TARGET_DIR" && acp_install_agents_hook --refresh) || true
if [ -f "$TARGET_DIR/agent/scripts/acp.setup-check.sh" ]; then
    echo ""
    bash "$TARGET_DIR/agent/scripts/acp.setup-check.sh" --quiet || true
    echo ""
fi
echo "${GREEN}Next steps:${NC}"
echo "1. Describe your project in agent/core/identity.yml and in AGENTS.md ('Who You Are')"
echo "2. Type /acp-init in your AI tool"
echo "3. Plan the first milestone with /acp-plan"
echo ""
echo "Quick start: https://github.com/ssucipto/acp-enhanced/blob/mainline/docs/QUICK-START.md"
echo ""
display_available_commands
echo ""
echo "${BLUE}For AI agents:${NC}"
echo "Type '${GREEN}/acp-init${NC}' to get started."
echo ""

# Post-install verification
_CMD_COUNT=$(find "$TARGET_DIR/agent/commands" -maxdepth 1 -name "acp.*.md" 2>/dev/null | wc -l | tr -d ' ')
_SCRIPT_COUNT=$(find "$TARGET_DIR/agent/scripts" -maxdepth 1 -name "*.sh" 2>/dev/null | wc -l | tr -d ' ')
echo "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo "${BLUE}  Post-Install Verification${NC}"
echo "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
_INCOMPLETE=false
if [ "$_CMD_COUNT" -ge 40 ]; then
    echo "${GREEN}✅ agent/commands/: $_CMD_COUNT files${NC}"
else
    echo "${RED}❌ agent/commands/: $_CMD_COUNT files (expected 40+)${NC}"; _INCOMPLETE=true
fi
if [ "$_SCRIPT_COUNT" -ge 20 ]; then
    echo "${GREEN}✅ agent/scripts/: $_SCRIPT_COUNT files${NC}"
else
    echo "${RED}❌ agent/scripts/: $_SCRIPT_COUNT files (expected 20+)${NC}"; _INCOMPLETE=true
fi
if [ -n "${MISSING_SCRIPTS:-}" ]; then
    echo "${RED}❌ missing from the release:${MISSING_SCRIPTS}${NC}"; _INCOMPLETE=true
fi
echo "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
if [ "$_INCOMPLETE" = true ]; then
    echo "${RED}Error: the installation is incomplete.${NC}" >&2
    exit 1
fi
ACP_DONE=true
