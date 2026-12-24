#!/usr/bin/env bash
# E2E: regressions found by the M99 maintenance review (audit-160).
# Offline. Everything runs in a private HOME.

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
. "${PROJECT_ROOT}/tests/common.sh"

S="${PROJECT_ROOT}/agent/scripts"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
export HOME="$WORK/home"
REG="$HOME/.acp/projects.yaml"
mkdir -p "$HOME/.acp" "$WORK/run"
cd "$WORK/run" || exit 1

field() { sed -n "s/^ *$1: *//p" "${2:-$REG}" | head -1; }
write_registry() {  # name, path, extra lines
    printf 'current_project: other\nprojects:\n  %s:\n    type: app\n    path: %s\n    status: active\n    description: d\n%blast_updated: x\n' \
        "$1" "$2" "${3:-}" > "$REG"
}

print_test_header "YAML values keep characters that sed treats specially"
write_registry demo "$WORK/p" '    git_origin: old\n    tags:\n      - web\n      - api\n'
bash "$S/acp.project-update.sh" demo --git-origin 'git@example.com:me/x.git' --description 'R&D | a\b 50%' > /dev/null 2>&1
assert_equals "git@example.com:me/x.git" "$(field git_origin)" "an address with @ is saved"
assert_equals 'R&D | a\b 50%' "$(field description)" "&, |, \\ and % are saved"

bash "$S/acp.project-update.sh" demo --status active > /dev/null 2>&1
assert_equals 'R&D | a\b 50%' "$(field description)" "and survive a second save"

print_test_header "Project lists: add and remove"
out="$(bash "$S/acp.project-update.sh" demo --status paused --add-tag we --remove-tag web 2>&1)"
assert_equals "paused" "$(field status)" "a change made together with a tag is kept"
assert_contains "$out" "Added tag: we" "a tag that is part of another tag can be added"
assert_equals "0" "$(grep -c -- '-  *web$' "$REG")" "the tag is removed"
assert_equals "1" "$(grep -c -- '-  *api$' "$REG")" "the other tag stays"
bash "$S/acp.project-update.sh" demo --remove-tag we --remove-tag api --add-related lib > /dev/null 2>&1
assert_equals "[]" "$(field tags)" "the last tag can be removed"
assert_equals "1" "$(grep -c -- '-  *lib$' "$REG")" "a first related project can be added"

print_test_header "project-remove never deletes the home folder or its parents"
touch "$HOME/keep.txt"
# shellcheck disable=SC2088  # the registry stores a literal tilde
for bad in '~' "$HOME" "$WORK" "$WORK/run/../home" "$WORK/run"; do
    write_registry demo "$bad"
    bash "$S/acp.project-remove.sh" demo --delete-files -y > /dev/null 2>&1
    rc=$?
    assert_true "refused, registry kept: ${bad#"$WORK"}" "$([ "$rc" -ne 0 ] && [ -f "$HOME/keep.txt" ] && [ -d "$WORK/run" ] && grep -q '^  demo:' "$REG"; echo $?)"
done
mkdir -p "$WORK/projects/demo/agent"
write_registry demo "$WORK/projects/demo"
bash "$S/acp.project-remove.sh" demo --delete-files -y > /dev/null 2>&1
assert_true "an ordinary project folder is deleted" "$([ ! -d "$WORK/projects/demo" ] && [ -d "$WORK/projects" ]; echo $?)"

print_test_header "projects-restore handles every valid name and reports errors"
git init -q "$WORK/origin"
git -C "$WORK/origin" -c user.name=t -c user.email=t@example.com commit -q --allow-empty -m "chore: first"
write_registry My_App "$WORK/restored" "    git_origin: $WORK/origin\n"
bash "$S/acp.projects-restore.sh" > /dev/null 2>&1
assert_true "a name with capitals and underscores is restored" "$([ -d "$WORK/restored/.git" ]; echo $?)"
write_registry gone "$WORK/gone" "    git_origin: $WORK/no-such-origin\n"
out="$(bash "$S/acp.projects-restore.sh" 2>&1)"; rc=$?
assert_equals "1" "$rc" "a failed clone gives exit 1"
assert_contains "$out" "no-such-origin" "git's own error is shown"

print_test_header "Sessions: parallel registration and free text"
for i in 1 2 3 4 5; do
    bash "$S/acp.sessions.sh" register --project "p$i" --pid $$ > "$WORK/reg$i" 2>&1 || echo "p$i failed after ${SECONDS}s: $(cat "$WORK/reg$i")" &
done
wait
assert_equals "5" "$(grep -c '^ *- id: sess_' "$HOME/.acp/sessions.yaml")" "five registrations at once are all kept"
assert_true "the lock is released" "$([ ! -d "$HOME/.acp/sessions.yaml.lock" ]; echo $?)"
rm -f "$HOME/.acp/sessions.yaml"
bash "$S/acp.sessions.sh" register --project text --pid $$ --description $'Fix #12: login\n    pid: 1' > /dev/null 2>&1
out="$(bash "$S/acp.sessions.sh" list 2>&1)"
assert_contains "$out" "Fix #12: login     pid: 1" "a description with # and a line break is stored whole"
assert_equals "$$" "$(field pid "$HOME/.acp/sessions.yaml")" "a description cannot add fields"
if ps -o args= -p $$ > /dev/null 2>&1; then
    rm -f "$HOME/.acp/sessions.yaml"
    bash -c "bash '$S/acp.sessions.sh' register --project auto; true" > /dev/null 2>&1
    out="$(bash "$S/acp.sessions.sh" list 2>&1)"
    assert_contains "$out" "auto" "without --pid the session outlives the shell that ran the command"
fi

print_test_header "package-publish: version from commits, branch and result"
PKG="$WORK/pkg"
mkdir -p "$PKG/agent/scripts" "$WORK/bin"
cp "$S/acp.package-publish.sh" "$S/acp.common.sh" "$S/acp.yaml-parser.sh" "$PKG/agent/scripts/"
printf '#!/bin/bash\nexit 0\n' > "$PKG/agent/scripts/acp.package-validate.sh"
printf '#!/bin/bash\nexit 1\n' > "$PKG/agent/scripts/acp.package-install.sh"
printf '#!/bin/bash\nexit 0\n' > "$WORK/bin/sleep"
chmod +x "$PKG/agent/scripts/"*.sh "$WORK/bin/sleep"
printf 'name: demo\nversion: 1.0.0\nrepository: https://example.com/x.git\nrelease:\n  branch: main\n' > "$PKG/package.yaml"
echo "# Changelog" > "$PKG/CHANGELOG.md"
git init -q --bare "$WORK/remote.git"
g() { git -C "$PKG" -c user.name=t -c user.email=t@example.com "$@"; }
publish() { (cd "$PKG" && printf "$1" | PATH="$WORK/bin:$PATH" GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@example.com \
    GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@example.com bash agent/scripts/acp.package-publish.sh 2>&1); }
g init -q; g checkout -q -b main; g add -A; g commit -q -m "chore: start"; g remote add origin "$WORK/remote.git"
out="$(publish 'n\n')"
assert_contains "$out" "chore: start" "a first release lists its commits"
g tag -a v1.0.0 -m v1.0.0
g commit -q --allow-empty -m "fix: a"; g commit -q --allow-empty -m "feat(ui): b"
assert_contains "$(publish 'n\n')" "1.1.0 (minor)" "a feature gives a minor version"
g commit -q --allow-empty -m "refactor(api)!: c"
assert_contains "$(publish 'n\n')" "2.0.0 (major)" "a ! gives a major version"
g reset -q --hard HEAD~1; g commit -q --allow-empty -m "fix: d" -m "BREAKING CHANGE: old names are gone"
assert_contains "$(publish 'n\n')" "2.0.0 (major)" "a BREAKING CHANGE footer gives a major version"
g checkout -q --detach
out="$(publish 'n\n')"; rc=$?
assert_equals "1" "$rc" "a detached HEAD is refused"
g checkout -q main
out="$(publish '3.0.0\n\n')"; rc=$?
assert_equals "version: 3.0.0" "$(grep '^version:' "$PKG/package.yaml")" "a version typed at the prompt is used"
assert_equals "1" "$rc" "a failed test installation gives exit 1"
assert_contains "$out" "Test Installation: FAILED" "and is reported as failed"

print_test_header "package-create: literal paths, no tags, working bootstrap"
# The dollar sign must reach the script unexpanded
# shellcheck disable=SC2016
bash "$S/acp.package-create.sh" --name demo --description d --author a --repository https://example.com/x \
    --target-dir "$WORK/new"'/$(touch PWNED)' < /dev/null > /dev/null 2>&1
assert_true "text in a path is never run" "$([ ! -e "$WORK/run/PWNED" ]; echo $?)"
assert_contains "$(cat "$S/acp.package-create.sh")" 'acp.package-install.sh --repo ${REPO_URL} -y' "the generated bootstrap passes --repo and -y"

print_test_header "Smaller fixes"
printf '#!/bin/bash\nfor u; do :; done\necho "$u" >> "%s/urls"\necho "{\\"total_count\\": 0}"\n' "$WORK" > "$WORK/bin/curl"
chmod +x "$WORK/bin/curl"
PATH="$WORK/bin:$PATH" bash "$S/acp.package-search.sh" code "review & test" > /dev/null 2>&1
assert_contains "$(cat "$WORK/urls" 2>/dev/null)" "q=code+review+%26+test+topic:acp-package" "search words are encoded"

mkdir -p "$WORK/rec/agent/scripts"
cp "$S/acp.recurring-complete.sh" "$S/acp.python-compat.sh" "$WORK/rec/agent/scripts/"
printf '# top comment\nrecurring_tasks:\n  - id: a\n    frequency: weekly   # every week\n    last_run: null\n  - id: b\n    frequency: monthly\n# end comment\nother: 1\n' > "$WORK/rec/agent/progress.yaml"
bash "$WORK/rec/agent/scripts/acp.recurring-complete.sh" --id a --date 2026-01-01 --findings-count 4 > /dev/null 2>&1
printf "# top comment\nrecurring_tasks:\n  - id: a\n    frequency: weekly   # every week\n    last_run: '2026-01-01'\n    next_due: '2026-01-08'\n    status: current\n    last_findings_count: 4\n  - id: b\n    frequency: monthly\n# end comment\nother: 1\n" > "$WORK/expected.yaml"
assert_equals "$(cat "$WORK/expected.yaml")" "$(cat "$WORK/rec/agent/progress.yaml")" "completing a recurring task changes only that task"

env -u ACP_SMOKE_RUNNER ACP_EXEC_HOST=nowhere bash "$S/acp.smoke.sh" --dry-run > /dev/null 2>&1
assert_true "a failed smoke dry-run is not reported as success" "$([ $? -ne 0 ]; echo $?)"
mkdir -p "$WORK/tmp" "$WORK/exec/agent/scripts"
cp "$S/acp.exec-host-ssh.sh" "$WORK/exec/agent/scripts/"
git init -q "$WORK/exec"
git -C "$WORK/exec" -c user.name=t -c user.email=t@example.com commit -q --allow-empty -m "chore: first"
TMPDIR="$WORK/tmp" bash "$WORK/exec/agent/scripts/acp.exec-host-ssh.sh" --host github --prepare > /dev/null 2>&1
assert_true "the history bundle is not at a predictable path" "$([ ! -e "$WORK/tmp/acp-exec-host.bundle" ]; echo $?)"

print_suite_summary "acp.m99-maintenance"
