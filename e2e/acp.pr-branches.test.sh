#!/usr/bin/env bash
# E2E: /acp-pr picks a branch that exists, and pushes only what was tested (M104 tasks 468, 469)

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
source "${PROJECT_ROOT}/tests/common.sh"

print_suite_header "/acp-pr — branches and tested commits (M104)"

WORK="$(mktemp -d)"
trap 'rm -rf "${WORK}"' EXIT
export HOME="${WORK}/home" GIT_CONFIG_NOSYSTEM=1
mkdir -p "${HOME}"
git config --global user.name test
git config --global user.email test@example.com
git config --global init.defaultBranch main
# No GitHub here: a gh that always fails, so nothing depends on the machine's own login.
mkdir -p "${WORK}/bin"
printf '#!/bin/sh\nexit 1\n' > "${WORK}/bin/gh"
chmod +x "${WORK}/bin/gh"
export PATH="${WORK}/bin:${PATH}"

# new_project NAME DEFAULT_BRANCH [identity git_workflow lines]
new_project() {
  local dir="${WORK}/$1"
  mkdir -p "${dir}/agent/scripts" "${dir}/agent/configurables" "${dir}/agent/core"
  cp "${PROJECT_ROOT}"/agent/scripts/acp.{pr,ci,ci-steps,yaml-parser,common,python-compat}.sh "${dir}/agent/scripts/"
  cp "${PROJECT_ROOT}/agent/configurables/pr.yml" "${dir}/agent/configurables/"
  printf 'tiers:\n  static:\n  fast:\n  full:\n    - own\nsteps:\n' > "${dir}/agent/configurables/ci.yml"
  printf 'project: demo\n%s' "${3:-}" > "${dir}/agent/core/identity.yml"
  printf 'tiers:\n  fast:\n    - own\nsteps:\n  own:\n    run: "test ! -f broken.txt && if [ -f touch-me ]; then echo x >> tracked.txt; fi"\n' \
    > "${dir}/agent/configurables/ci.local.yml"
  echo one > "${dir}/tracked.txt"
  git init -q --bare "${dir}.git"
  git -C "${dir}.git" symbolic-ref HEAD "refs/heads/$2"
  cd "${dir}" || exit 1
  git init -q && git checkout -q -b "$2" && git add -A && git commit -q -m init
  git remote add origin "${dir}.git" && git push -q origin "$2" 2>/dev/null
}
pr() { OUT="$(bash agent/scripts/acp.pr.sh "$@" 2>&1)"; RC=$?; }
remote_has() { git ls-remote --exit-code --heads origin "$1" >/dev/null 2>&1; }

print_test_header "1: a project with one branch and no git_workflow"
new_project single main
pr --dry-run --skip-local
assert_equals 1 "${RC}" "refuses to work on the only branch"
assert_contains "${OUT}" "git switch -c feature/" "says how to make a feature branch"
git switch -q -c feature/a; echo two > tracked.txt; git commit -qam two
pr --dry-run --skip-local --title t
assert_equals 0 "${RC}" "works on a feature branch"
assert_contains "${OUT}" "gh pr create --base main" "the pull request goes into the branch that exists"
assert_contains "${OUT}" "ahead_of_base:  1" "counts the commits against that branch"
pr --dry-run
assert_contains "${OUT}" "acp.ci.sh --fast" "everyday pull requests run the fast checks"

print_test_header "2: another name for the main branch"
new_project trunk trunk
git switch -q -c feature/b
pr --dry-run --skip-local --title t
assert_contains "${OUT}" "gh pr create --base trunk" "reads the default branch from the remote"

print_test_header "3: the project's own settings win"
new_project two main $'git_workflow:\n  default_working_branch: develop\n  production_branch: main\n'
git push -q origin main:develop 2>/dev/null; git fetch -q; git switch -q -c feature/c
pr --dry-run --skip-local --title t
assert_contains "${OUT}" "gh pr create --base develop" "uses the working branch"
pr --dry-run --base main
assert_contains "${OUT}" "acp.ci.sh --full" "a pull request into production runs all checks"

print_test_header "4: a branch that does not exist"
new_project gone main $'git_workflow:\n  default_working_branch: develop\n  production_branch: main\n'
git switch -q -c feature/d
pr --skip-local
assert_equals 1 "${RC}" "stops"
assert_contains "${OUT}" "'develop' does not exist" "names the missing branch"
assert_false "nothing was pushed" "$(remote_has feature/d && echo 0 || echo 1)"

print_test_header "5: uncommitted files"
new_project dirty main
git switch -q -c feature/e; echo broken > broken.txt; git add -A; git commit -qm broken; rm broken.txt
pr
assert_equals 1 "${RC}" "stops: the tests would pass, the pushed commit is broken"
assert_contains "${OUT}" "broken.txt" "names the file"
assert_false "nothing was pushed" "$(remote_has feature/e && echo 0 || echo 1)"
pr --skip-push
assert_contains "${OUT}" "uncommitted" "tests only: says that uncommitted files were included"
pr --dry-run
assert_equals 0 "${RC}" "a dry run only warns"
assert_contains "${OUT}" "uncommitted" "and names the problem"
pr --allow-dirty
assert_equals 0 "${RC}" "--allow-dirty goes on"
assert_true "and pushes" "$(remote_has feature/e && echo 0 || echo 1)"

print_test_header "6: checks that change files, and another branch"
new_project format main
git switch -q -c feature/f; touch touch-me; git add -A; git commit -qm f
pr
assert_equals 1 "${RC}" "stops when a check changed a file"
assert_contains "${OUT}" "changed files" "says why"
git checkout -q -- tracked.txt; git switch -q main; git switch -q -c feature/bad; echo x > broken.txt; git add -A; git commit -qm bad
git switch -q -c feature/good main
pr --branch feature/bad
assert_equals 1 "${RC}" "checks the branch it pushes, not the one you were on"
assert_false "the broken branch was not pushed" "$(remote_has feature/bad && echo 0 || echo 1)"

print_test_header "7: /acp-ci says what it checked"
new_project says main
OUT="$(bash agent/scripts/acp.ci.sh --fast 2>&1)"
assert_contains "${OUT}" "checked commit: $(git rev-parse --short HEAD)" "names the commit"
assert_contains "$(cat "$(git rev-parse --git-path acp-ci-passed)" 2>/dev/null)" "$(git rev-parse HEAD) fast" "remembers it"
echo more >> tracked.txt
OUT="$(bash agent/scripts/acp.ci.sh --fast 2>&1)"
assert_contains "${OUT}" "1 uncommitted file" "says that uncommitted files were included"
if [[ "${OUT}" == *"safe to /acp-pr"* ]]; then R=1; else R=0; fi
assert_true "and does not call it safe to push" "${R}"

print_test_header "8: the project's own guard"
new_project guarded main
cp "${PROJECT_ROOT}"/agent/scripts/acp.guard.{sh,py} agent/scripts/; mkdir pay
printf 'mode: block\nareas:\n  - id: payments\n    paths: ["pay/**"]\n    test: "true"\n' > agent/configurables/guards.local.yml
git add -A; git commit -qm guards; git push -q origin main 2>/dev/null
git switch -q -c feature/pay; echo x > pay/a.sh; git add -A; git commit -qm "feat: pay"
pr
assert_equals 1 "${RC}" "a change in a high-risk area without a test stops"
assert_contains "${OUT}" "no test was added" "says why"
assert_false "and is not pushed" "$(remote_has feature/pay && echo 0 || echo 1)"
echo true > pay/a.test.sh; git add -A; git commit -qm "test: pay"
pr
assert_equals 0 "${RC}" "with a test it goes on"
assert_true "and is pushed" "$(remote_has feature/pay && echo 0 || echo 1)"

print_suite_summary
