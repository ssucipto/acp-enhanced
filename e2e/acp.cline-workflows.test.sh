#!/usr/bin/env bash
# E2E: Cline workflows, only on request (M104 task 477)

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
source "${PROJECT_ROOT}/tests/common.sh"

print_suite_header "Cline workflows (M104)"
WORK="$(mktemp -d)"; trap 'rm -rf "${WORK}"' EXIT
export HOME="${WORK}/home" GIT_CONFIG_NOSYSTEM=1; mkdir -p "${HOME}" "${WORK}/p"
cd "${WORK}/p" && git init -q
install() { ACP_UPSTREAM_ROOT="${PROJECT_ROOT}" bash "${PROJECT_ROOT}/agent/scripts/acp.install.sh" --yes "$@" </dev/null >/dev/null 2>&1; }
W=.clinerules/workflows

install; assert_true "a normal installation" "$?"
assert_equals "" "$(ls -d .clinerules 2>/dev/null)" "creates nothing for Cline"
mkdir -p "$W"; echo "my own" > "$W/git-commit.md"; echo rule > .clinerules/rule.md
install --cline; assert_true "--cline" "$?"
assert_contains "$(cat "$W/acp-init.md")" "agent/commands/acp.init.md" "creates a workflow for each command"
assert_equals "$(find agent/commands -name 'acp.*.md' ! -name '*template*' | wc -l | tr -d ' ')" "$(find "$W" -name 'acp-*.md' ! -name '*template*' | wc -l | tr -d ' ')" "for all of them"
assert_equals "my own" "$(cat "$W/git-commit.md")" "a workflow of the project stays"
rm "$W/acp-plan.md"; bash agent/scripts/acp.cline-workflows-sync.sh >/dev/null; assert_file_exists "$W/acp-plan.md" "the sync script works by itself"
rm "$W/acp-plan.md"; install; assert_file_exists "$W/acp-plan.md" "a later update refreshes them"
bash agent/scripts/acp.uninstall.sh -y >/dev/null 2>&1
assert_equals "git-commit.md" "$(ls "$W")" "uninstall removes only ACP's"
assert_file_exists .clinerules/rule.md "and keeps the project's rules"
mkdir -p "${WORK}/q" && cd "${WORK}/q" && git init -q && echo rules > .clinerules
install --cline; assert_true "a project with a .clinerules file still installs" "$?"
assert_equals "rules" "$(cat .clinerules)" "and keeps the file"
print_suite_summary
