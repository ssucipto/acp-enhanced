#!/usr/bin/env bash
# E2E: the pre-commit hook that keeps CLAUDE.md and copilot-instructions.md equal to AGENTS.md (M104 task 470)

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
source "${PROJECT_ROOT}/tests/common.sh"

print_suite_header "AGENTS.md pre-commit hook (M104)"
WORK="$(mktemp -d)"; trap 'rm -rf "${WORK}"' EXIT
export HOME="${WORK}/home" GIT_CONFIG_NOSYSTEM=1; mkdir -p "${HOME}"
git config --global user.name test; git config --global user.email test@example.com; git config --global init.defaultBranch main

project() { # NAME : a small project with the three files
  mkdir -p "${WORK}/$1/.github" && cd "${WORK}/$1" || exit 1
  git init -q; echo one > AGENTS.md; cp AGENTS.md CLAUDE.md; cp AGENTS.md .github/copilot-instructions.md
  git add -A; git commit -qm one --no-verify
}
hook() { OUT="$( . "${PROJECT_ROOT}/agent/scripts/acp.common.sh"; acp_install_agents_hook "$@" 2>&1)"; }
same() { [ "$(git rev-parse "HEAD:AGENTS.md")" = "$(git rev-parse "HEAD:$1" 2>/dev/null)" ]; }

print_test_header "1: copies what is committed, not what is on disk"
project part; hook
echo staged >> AGENTS.md; git add AGENTS.md; echo "not staged" >> AGENTS.md
git commit -qm two; assert_true "commit works" "$?"
same CLAUDE.md; assert_true "CLAUDE.md equals the committed AGENTS.md" "$?"
same .github/copilot-instructions.md; assert_true "so does copilot-instructions.md" "$?"
assert_contains "$(cat AGENTS.md)" "not staged" "your unfinished edit stays"
git checkout -q AGENTS.md; assert_equals "" "$(git status --porcelain)" "nothing else is left changed"

print_test_header "2: your own unfinished edit in CLAUDE.md is not lost"
echo mine >> CLAUDE.md; echo three >> AGENTS.md; git add AGENTS.md; git commit -qm three
same CLAUDE.md; assert_true "the commit is right" "$?"
assert_contains "$(cat CLAUDE.md)" "mine" "the edit is still in the file"

print_test_header "3: no .github folder"
project nogh; hook; git rm -rq .github; git commit -qm gone
echo two >> AGENTS.md; git add AGENTS.md; OUT="$(git commit -m two 2>&1)"
assert_not_contains "${OUT}" "No such file" "no error"
same CLAUDE.md; assert_true "CLAUDE.md is still kept equal" "$?"
assert_true "and the folder is not created" "$(if [ -e .github ]; then echo 1; else echo 0; fi)"

print_test_header "4: a hook the project already has"
project own; printf '#!/bin/sh\necho own-hook\nexit 0\n' > .git/hooks/pre-commit; chmod +x .git/hooks/pre-commit; hook
echo two >> AGENTS.md; git add AGENTS.md; OUT="$(git commit -m two 2>&1)"
assert_contains "${OUT}" "own-hook" "still runs"
same CLAUDE.md; assert_true "ACP's part runs too, although the hook ends with exit" "$?"
before="$(cat .git/hooks/pre-commit)"; hook; assert_equals "${before}" "$(cat .git/hooks/pre-commit)" "a second run changes nothing"
project py; printf '#!/usr/bin/env python3\nprint("x")\n' > .git/hooks/pre-commit; before="$(cat .git/hooks/pre-commit)"; hook
assert_equals "${before}" "$(cat .git/hooks/pre-commit)" "a hook in another language is left alone"
assert_contains "${OUT}" "not installed" "and that is said"

print_test_header "5: ACP's old hook is replaced"
project old
awk "/^ACP_HOOK_BLOCK='/ { on = 1; sub(/^ACP_HOOK_BLOCK='/, \"\") } on { end = sub(/'\$/, \"\"); print; if (end) exit }" "${PROJECT_ROOT}/tests/fixtures/agents-hook-v1.sh" > .git/hooks/pre-commit
echo 'echo after' >> .git/hooks/pre-commit; chmod +x .git/hooks/pre-commit; hook --refresh
assert_not_contains "$(cat .git/hooks/pre-commit)" "cp AGENTS.md" "the old copy commands are gone"
assert_contains "$(cat .git/hooks/pre-commit)" "echo after" "the project's own lines stay"
project none; hook --refresh; assert_true "an update adds no hook where there was none" "$(if [ -e .git/hooks/pre-commit ]; then echo 1; else echo 0; fi)"

print_test_header "6: another hooks folder"
project husky; mkdir -p .husky/_; git config core.hooksPath .husky/_; hook
assert_file_exists .husky/pre-commit "husky: uses the project's file"
sh -e .husky/pre-commit; assert_true "which works the way husky runs it" "$?"
project custom; git config core.hooksPath hooks; hook
echo two >> AGENTS.md; git add AGENTS.md; git commit -qm two; same CLAUDE.md; assert_true "a folder in the project works" "$?"
project shared; mkdir -p "${WORK}/all"; git config core.hooksPath "${WORK}/all"; hook
assert_equals "" "$(ls "${WORK}/all")" "a folder shared with other projects is left alone"
assert_contains "${OUT}" "not installed" "and that is said"

print_test_header "7: a linked worktree"
project main; git worktree add -q ../linked 2>/dev/null; cd ../linked || exit 1; hook
echo two >> AGENTS.md; git add AGENTS.md; git commit -qm two; same CLAUDE.md; assert_true "works there too" "$?"

print_test_header "7b: symbolic links, ignored copies and committing one file"
project one; hook; echo other > other.txt; git add other.txt; echo two >> AGENTS.md; git commit -qm two AGENTS.md
same CLAUDE.md; assert_true "git commit AGENTS.md: the commit is right" "$?"
assert_equals "A  other.txt" "$(git status --porcelain)" "and nothing unexpected is left staged"
project ignored; git rm -q CLAUDE.md; echo CLAUDE.md > .gitignore; git add -A; git commit -qm ignore; hook; echo two >> AGENTS.md; git commit -qam two
assert_equals "" "$(git ls-files CLAUDE.md)" "an ignored CLAUDE.md is not added"
project link; rm CLAUDE.md; if ln -s AGENTS.md CLAUDE.md 2>/dev/null && [ -L CLAUDE.md ]; then
  git add -A; git commit -qm link; hook; echo two >> AGENTS.md; git commit -qam two
  assert_equals "AGENTS.md" "$(readlink CLAUDE.md)" "a symbolic link stays a link"
  assert_equals "120000" "$(git ls-files -s CLAUDE.md | cut -d' ' -f1)" "also in Git"
fi

print_test_header "8: setup and update use it"
mkdir -p "${WORK}/new" && cd "${WORK}/new" && git init -q
ACP_UPSTREAM_ROOT="${PROJECT_ROOT}" bash "${PROJECT_ROOT}/scripts/acp-bootstrap.sh" </dev/null >/dev/null 2>&1
assert_contains "$(cat .git/hooks/pre-commit)" "auto-sync AGENTS.md (begin)" "setup installs it"
sed -n '/^ACP_HOOK_BLOCK=/,/^fi/p' "${PROJECT_ROOT}/tests/fixtures/agents-hook-v1.sh" | sed "s/^ACP_HOOK_BLOCK='//; s/^fi'/fi/" > .git/hooks/pre-commit
ACP_UPSTREAM_ROOT="${PROJECT_ROOT}" bash "${PROJECT_ROOT}/agent/scripts/acp.install.sh" --yes </dev/null >/dev/null 2>&1
assert_not_contains "$(cat .git/hooks/pre-commit)" "cp AGENTS.md" "the installer replaces the old one"
print_suite_summary
