#!/usr/bin/env bash
# M96 task-407: counter traps, global manifest path, AGENTS.md-only projects.

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
. "${PROJECT_ROOT}/tests/common.sh"

SCRIPTS="${PROJECT_ROOT}/agent/scripts"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

print_test_header "no post-increment statements (exit 1 under set -e when the counter is 0)"
assert_equals "" "$(grep -rnE '\(\([A-Za-z0-9_]+(\+\+|--)\)\)' "$SCRIPTS" || true)" "no offenders"

print_test_header "no grep patterns that differ between macOS and Linux"
cd "$PROJECT_ROOT" || exit 1
assert_equals "" "$(git grep -nE 'grep -[a-zA-Z]*E[a-zA-Z]* [^|]*[\\]d' -- '*.sh' ':!tests/acp.m96-pipefail.test.sh' || true)" "no \\d in grep -E (GNU grep does not support it)"
assert_equals "" "$(git grep -nE '[$][(][^#]*grep -[a-zA-Z]*c[a-zA-Z]* [^|]*[|][|] *echo' -- '*.sh' ':!tests/acp.m96-pipefail.test.sh' || true)" "no grep -c with an echo fallback (prints 0 twice)"

print_test_header "acp_in_list matches exactly and accepts an empty list"
in_list() { /bin/bash -uc '. "$1/acp.common.sh"; shift; list=("${@:2}"); acp_in_list "$1" ${list[@]+"${list[@]}"}' _ "$SCRIPTS" "$@"; }
in_list "files/a.md" "files/b.md" "files/a.md"; assert_equals "0" "$?" "listed item found"
in_list "files/a.md" "files/a.md.bak"; assert_equals "1" "$?" "longer name is not a match"
in_list "files/a.md"; assert_equals "1" "$?" "empty list is not an error"

print_test_header "legacy global manifest is migrated once"
mkdir -p "$WORK/home/.acp"
echo "packages: {}" > "$WORK/home/.acp/manifest.yaml"
path_out="$(HOME="$WORK/home" bash -c '. "$1/acp.common.sh"; acp_resolve_global_manifest 2>/dev/null' _ "$SCRIPTS")"
assert_equals "$WORK/home/.acp/agent/manifest.yaml" "$path_out" "canonical path returned"
assert_file_exists "$path_out" "legacy content migrated"

print_test_header "AGENTS.md-only project"
mkdir -p "$WORK/proj"
printf '# P\n\n> v9.8.7 — test\n\n## Context Loading Protocol\n' > "$WORK/proj/AGENTS.md"
check_out="$(cd "$WORK/proj" && bash "$SCRIPTS/acp.version-check.sh" 2>&1; echo "EXIT:$?")"
assert_contains "$check_out" "9.8.7" "version read from AGENTS.md"
assert_contains "$check_out" "ACP is installed" "installed message kept"
assert_contains "$check_out" "EXIT:0" "exit 0"

print_test_header "uninstall removes ACP files and wrappers, keeps user files"
mkdir -p "$WORK/proj/agent/commands" "$WORK/proj/.claude/commands"
touch "$WORK/proj/agent/commands/acp.init.md" "$WORK/proj/.claude/commands/acp-init.md" "$WORK/proj/.claude/commands/mine.md"
cp "$WORK/proj/AGENTS.md" "$WORK/proj/CLAUDE.md"
(cd "$WORK/proj" && bash "$SCRIPTS/acp.uninstall.sh" -y >/dev/null 2>&1)
assert_true "uninstall exits 0" "$?"
assert_file_not_exists "$WORK/proj/AGENTS.md" "AGENTS.md removed"
assert_file_not_exists "$WORK/proj/CLAUDE.md" "identical copy removed"
assert_file_not_exists "$WORK/proj/.claude/commands/acp-init.md" "wrapper removed"
assert_file_exists "$WORK/proj/.claude/commands/mine.md" "user command kept"

echo ""
echo "Tests run: ${TESTS_RUN}  passed: ${TESTS_PASSED}  failed: ${TESTS_FAILED}"
[ "$TESTS_FAILED" -eq 0 ]
