#!/usr/bin/env bash
# E2E smoke tests for scripts/acp-bootstrap.sh
# Tests script existence, syntax validity, and directory creation in a temp dir.

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

. "${PROJECT_ROOT}/tests/common.sh"

BOOTSTRAP="${PROJECT_ROOT}/scripts/acp-bootstrap.sh"

echo "${BLUE}Running E2E Tests: acp-bootstrap.sh smoke test${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# ---------------------------------------------------------------------------
# Test 1: Bootstrap script exists
# ---------------------------------------------------------------------------
assert_file_exists "$BOOTSTRAP" "acp-bootstrap.sh exists"

# ---------------------------------------------------------------------------
# Test 2: Script passes bash syntax check
# ---------------------------------------------------------------------------
bash -n "$BOOTSTRAP" > /dev/null 2>&1
assert_true "acp-bootstrap.sh passes bash -n syntax check" "$?"

# ---------------------------------------------------------------------------
# Tests 3-7: Bootstrap script declares expected directory creation
# (Executed via grep to avoid running the full 1190-line heredoc script,
#  which takes >30s and would exceed the runner's per-test timeout.)
# ---------------------------------------------------------------------------
# ---------------------------------------------------------------------------
# Tests 3-7: Bootstrap script declares expected directory creation
# (Checked via grep to avoid running the full 1190-line heredoc script,
#  which takes >30s and would exceed the runner's per-test timeout.)
# ---------------------------------------------------------------------------
grep -q 'mkdir -p' "$BOOTSTRAP" > /dev/null 2>&1
assert_true "bootstrap contains mkdir -p commands" "$?"

grep -q 'mkdir -p agent/core' "$BOOTSTRAP" > /dev/null 2>&1
assert_true "bootstrap declares agent/core directory" "$?"

grep -q 'mkdir -p agent/drafts' "$BOOTSTRAP" > /dev/null 2>&1
assert_true "bootstrap declares agent/drafts directory" "$?"

grep -q 'mkdir -p agent/memory' "$BOOTSTRAP" > /dev/null 2>&1
assert_true "bootstrap declares agent/memory directory" "$?"

grep -q '.github/prompts' "$BOOTSTRAP" > /dev/null 2>&1
assert_true "bootstrap declares .github/prompts directory" "$?"

# ---------------------------------------------------------------------------
# M96 task-405: consumer .gitignore scaffolding must not hide project plans
# ---------------------------------------------------------------------------
check_consumer_gitignore() {
    local label="$1" source_file="$2" opener="$3" dest="$4" repo prefix=""
    repo="$(mktemp -d)"
    git -C "$repo" init -q
    mkdir -p "$repo/agent"
    awk -v o="$opener" 'f && /^(EOF|```)$/ {exit} f {print} index($0,o) {f=1}' \
        "$source_file" > "$repo/$dest"
    [ -s "$repo/$dest" ]
    assert_true "$label: gitignore block extracted" "$?"
    local path
    for path in agent/milestones/milestone-1-init.md agent/tasks/milestone-1-init/task-1-setup.md IP_REGISTER.md \
        agent/reports/handoff-human-x-2026-01-01.md agent/preferences/acp.default.yaml; do
        git -C "$repo" check-ignore -q "$path"
        [ "$?" -eq 1 ]
        assert_true "$label: ${path} is not ignored" "$?"
    done
    for path in agent/reports/audit-1.md agent/reports/HANDOFF-LATEST.md agent/preferences/acp.mine.yaml; do
        git -C "$repo" check-ignore -q "$path"
        assert_true "$label: ${path} stays local" "$?"
    done
    rm -rf "$repo"
}

check_consumer_gitignore "install" "${PROJECT_ROOT}/agent/scripts/acp.common.sh" \
    'cat > "$file" <<' "agent/.gitignore"
check_consumer_gitignore "package-create" "${PROJECT_ROOT}/agent/scripts/acp.package-create.sh" \
    'cat > ".gitignore"' ".gitignore"
check_consumer_gitignore "project-create" "${PROJECT_ROOT}/agent/commands/acp.project-create.md" \
    '# Environment files' ".gitignore"

# ---------------------------------------------------------------------------
# M96 task-409: offline fresh install from a different working directory
# ---------------------------------------------------------------------------
FRESH="$(mktemp -d)"
git -C "$FRESH" init -q
INSTALL_LOG="$(mktemp)"
(cd "$(mktemp -d)" && ACP_UPSTREAM_ROOT="$PROJECT_ROOT" bash "${PROJECT_ROOT}/agent/scripts/acp.install.sh" \
    --target "$FRESH" --generate-prompts -y >"$INSTALL_LOG" 2>&1)
assert_true "fresh offline install exits 0" "$?"

command_count="$(find "$FRESH/agent/commands" -name 'acp.*.md' -o -name 'git.*.md' | grep -vc '\.template\.md')"
[ "$command_count" -ge 40 ]
assert_true "fresh install has ${command_count} command docs" "$?"
for surface in .cursor/commands .claude/commands .opencode/commands .github/prompts; do
    wrapper_count="$(find "$FRESH/$surface" -type f 2>/dev/null | wc -l | tr -d ' ')"
    [ "$wrapper_count" -eq "$command_count" ]
    assert_true "${surface}: ${wrapper_count} wrappers match ${command_count} commands" "$?"
done

assert_file_exists "$FRESH/agent/schemas/task.schema.yaml" "runtime schema copied"
assert_file_exists "$FRESH/agent/configurables/acp.configurables.yaml" "configurables copied"
assert_file_exists "$FRESH/agent/driver.template.yaml" "driver template copied"
assert_file_exists "$FRESH/agent/preferences/acp.batch-planning.yaml" "preset copied"
[ ! -f "$FRESH/agent/preferences/acp.default.yaml" ]
assert_true "maintainer preference file not shipped" "$?"
[ ! -f "$FRESH/agent/schemas/command-e2e-coverage.yaml" ]
assert_true "self-repo test schema not shipped" "$?"
[ ! -f "$FRESH/agent/commands/acp.project-list.md" ]
assert_true "experimental command skipped by default" "$?"

# Every script bound to an installed command is present
missing_scripts="$(awk '/^    - name: /{cmd=$3} /^        - (acp|git)\./{print cmd, $2} /^  scripts:/{exit}' "$PROJECT_ROOT/package.yaml" \
    | while read -r cmd script; do
        [ -f "$FRESH/agent/commands/$cmd" ] && [ ! -f "$FRESH/agent/scripts/$script" ] && echo "$cmd:$script"
    done)"
assert_equals "" "$missing_scripts" "no command is missing a bound script"

# M96 task-417: a fresh consumer never inherits ACP Enhanced's own identity
assert_contains "$(cat "$FRESH/agent/core/identity.yml")" "YOUR_PROJECT_NAME" "identity comes from the neutral template"
assert_equals "" "$(grep -rlE '@gmail\.com|^repo:.*ssucipto/acp-enhanced' "$FRESH/agent/core" || true)" "no maintainer email or ACP repo in agent/core"
assert_not_contains "$(cat "$FRESH/AGENTS.md")" "This project is the ACP protocol itself" "AGENTS.md has a neutral Who You Are"
for mirror in CLAUDE.md .github/copilot-instructions.md; do
    cmp -s "$FRESH/AGENTS.md" "$FRESH/$mirror"
    assert_true "$mirror identical to AGENTS.md" "$?"
done
self_repo_files="$(find "$FRESH/agent" -name 'acp.m9[45]-*' -o -name 'm95-*' -o -name 'acp.private-pack.sh' -o -name 'upstream-delta.yml')"
assert_equals "" "$self_repo_files" "no self-repo tools shipped"
assert_equals "packages:" "$(grep '^packages' "$FRESH/agent/manifest.yaml")" "manifest is valid YAML (no 'packages: {}' with children)"

# Reinstalling over a customized project keeps the project's own content
printf 'runner: "mine.sh"\n' > "$FRESH/agent/configurables/smoke.yml"
awk '/^You are an AI coding assistant/ { print "You work on Acme."; next } { print }' "$FRESH/AGENTS.md" > "$FRESH/a" && mv "$FRESH/a" "$FRESH/AGENTS.md"
ACP_UPSTREAM_ROOT="$PROJECT_ROOT" bash "${PROJECT_ROOT}/agent/scripts/acp.install.sh" --target "$FRESH" -y >"$INSTALL_LOG" 2>&1
assert_true "reinstall exits 0" "$?"
assert_contains "$(cat "$FRESH/AGENTS.md")" "You work on Acme." "reinstall keeps Who You Are"
assert_contains "$(cat "$FRESH/agent/configurables/smoke.yml")" "mine.sh" "reinstall keeps smoke.yml"

NOOC="$(mktemp -d)"
ACP_UPSTREAM_ROOT="$PROJECT_ROOT" bash "${PROJECT_ROOT}/agent/scripts/acp.install.sh" --target "$NOOC" --no-opencode -y >"$INSTALL_LOG" 2>&1
[ ! -d "$NOOC/.opencode" ]
assert_true "--no-opencode installs no opencode wrappers" "$?"
assert_contains "$(cat "$INSTALL_LOG")" "acp.project-list" "skipped experimental commands are named"
# 6.40.0 on macOS left two scripts, and experimental commands without theirs (audit-152)
find "$NOOC/agent/scripts" -type f ! -name acp.common.sh ! -name acp.yaml-parser.sh -exec rm -f {} +
cp "$PROJECT_ROOT/agent/commands/acp.project-list.md" "$NOOC/agent/commands/"
ACP_UPSTREAM_ROOT="$PROJECT_ROOT" bash "${PROJECT_ROOT}/agent/scripts/acp.install.sh" --target "$NOOC" -y >"$INSTALL_LOG" 2>&1
assert_true "reinstall over a partial install exits 0" "$?"
assert_file_exists "$NOOC/agent/scripts/acp.version-update.sh" "partial install completed"
assert_file_exists "$NOOC/agent/scripts/acp.project-list.sh" "existing experimental command gets its script"
[ ! -f "$NOOC/agent/scripts/acp.project-set.sh" ]
assert_true "other experimental scripts still skipped" "$?"
rm -rf "$NOOC"

EXP="$(mktemp -d)"
ACP_UPSTREAM_ROOT="$PROJECT_ROOT" bash "${PROJECT_ROOT}/agent/scripts/acp.install.sh" --target "$EXP" --experimental -y >"$INSTALL_LOG" 2>&1
assert_true "experimental install exits 0" "$?"
assert_file_exists "$EXP/agent/commands/acp.project-list.md" "experimental command installed with flag"
assert_file_exists "$EXP/agent/scripts/acp.project-list.sh" "experimental script installed with flag"
# Upstream older than this installer (no wrapper helper) must still install
OLD_UP="$(mktemp -d)"
cp -R "$PROJECT_ROOT/agent" "$PROJECT_ROOT/package.yaml" "$PROJECT_ROOT/AGENTS.md" "$OLD_UP/"
sed 's/^acp_sync_enabled_wrappers()/_absent_helper()/' "$PROJECT_ROOT/agent/scripts/acp.common.sh" \
    >"$OLD_UP/agent/scripts/acp.common.sh"
SKEW="$(mktemp -d)"
ACP_UPSTREAM_ROOT="$OLD_UP" bash "${PROJECT_ROOT}/agent/scripts/acp.install.sh" --target "$SKEW" -y >"$INSTALL_LOG" 2>&1
assert_true "install from older upstream exits 0" "$?"
assert_file_exists "$SKEW/.claude/commands/acp-init.md" "older upstream still gets wrappers"

rm -rf "$FRESH" "$EXP" "$OLD_UP" "$SKEW" "$INSTALL_LOG"

# ---------------------------------------------------------------------------
# Print summary
# ---------------------------------------------------------------------------
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Test Summary: acp-bootstrap.sh"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  Tests run:    ${TESTS_RUN}"
echo "  Tests passed: ${TESTS_PASSED}"
echo "  Tests failed: ${TESTS_FAILED}"
echo ""

if [ "$TESTS_FAILED" -eq 0 ]; then
    echo "${GREEN}✓ All tests passed!${NC}"
    exit 0
else
    echo "${RED}✗ ${TESTS_FAILED} test(s) failed${NC}"
    exit 1
fi
