#!/usr/bin/env bash
# E2E: after an update a project is told what to decide, and nothing is changed (M104)

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
source "${PROJECT_ROOT}/tests/common.sh"

print_suite_header "acp.setup-check.sh (M104)"
WORK="$(mktemp -d)"; trap 'rm -rf "${WORK}"' EXIT
export HOME="${WORK}/home" GIT_CONFIG_NOSYSTEM=1; mkdir -p "${HOME}"
git config --global user.name test; git config --global user.email test@example.com; git config --global init.defaultBranch main

mkdir -p "${WORK}/p" && cd "${WORK}/p" && git init -q
OUT="$(ACP_UPSTREAM_ROOT="${PROJECT_ROOT}" bash "${PROJECT_ROOT}/scripts/acp-bootstrap.sh" </dev/null 2>&1)"
assert_file_exists agent/scripts/acp.setup-check.sh "installed with ACP"
assert_contains "${OUT}" "For you to decide" "the installer shows the list"
git add -A; git commit -qm one; git init -q --bare "${WORK}/p.git"; git remote add origin "${WORK}/p.git"
git push -q origin main 2>/dev/null; git push -q origin main:develop 2>/dev/null; git fetch -q
check() { OUT="$(bash agent/scripts/acp.setup-check.sh "$@" 2>&1)"; RC=$?; }

print_test_header "A new project"
check
assert_equals 0 "${RC}" "never fails a session"
assert_contains "${OUT}" "default_working_branch: develop" "suggests the branches that exist"
assert_contains "${OUT}" "production_branch: main" "and the default branch"
assert_contains "${OUT}" "project's name" "asks for the name"
assert_contains "${OUT}" "Who You Are" "asks for the description"
assert_equals "" "$(git status --porcelain)" "changed nothing"

print_test_header "Filled in by the project"
printf 'project: demo\ngit_workflow:\n  default_working_branch: develop  # daily work\n  production_branch: "main"\n' > agent/core/identity.yml
awk '{ print } /^self-improving correction layer/ { print "\nA demo." }' AGENTS.md > a && mv a AGENTS.md
check
assert_equals "Nothing to decide." "${OUT}" "says so"
check --quiet
assert_equals "" "${OUT}" "--quiet prints nothing"

print_test_header "A branch that does not exist, and waiting versions"
sed 's/"main"/mainline/' agent/core/identity.yml > a && mv a agent/core/identity.yml
echo x > agent/commands/acp.ci.md.acp-new
check
assert_contains "${OUT}" "names the branch 'mainline', but the remote has no such branch" "names the wrong branch"
assert_not_contains "${OUT}" "branch 'develop'" "not the right one"
assert_contains "${OUT}" "1 ACP file(s)" "counts the versions to compare"
git add -A; git commit -qm offers; rm agent/commands/acp.ci.md.acp-new; check
assert_not_contains "${OUT}" "ACP file(s)" "a deleted one no longer counts"
git remote remove origin
check
assert_not_contains "${OUT}" "no such branch" "without a remote it does not guess"

print_test_header "ACP's own repository"
assert_equals "Nothing to decide." "$(bash "${PROJECT_ROOT}/agent/scripts/acp.setup-check.sh" 2>&1)" "has nothing to fill in"
print_suite_summary
