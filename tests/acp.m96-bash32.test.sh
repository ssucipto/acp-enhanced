#!/usr/bin/env bash
# M96 task-406: scripts must run on macOS /bin/bash 3.2 with BSD userland.

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
. "${PROJECT_ROOT}/tests/common.sh"

SCRIPTS="${PROJECT_ROOT}/agent/scripts"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

print_test_header "no GNU-only flags or Bash 4 constructs outside comments"
offenders="$(grep -rnE 'grep -[a-zA-Z]*P|xargs -[a-zA-Z]*r|declare -[An]' "$SCRIPTS" | grep -vE ':[0-9]+:[[:space:]]*#' || true)"
assert_equals "" "$offenders" "no offenders"

print_test_header "dependency version checks"
(
    cd "$WORK" || exit 1
    printf 'requests==2.31.0\n' > pyproject.toml
    printf 'serde = "1.0.190"\n' > Cargo.toml
    printf 'require example.com/lib v1.4.2\n' > go.mod
    /bin/bash -c '. "$1/acp.common.sh"
        check_pip_dependency requests 2.0.0 2>/dev/null | tail -1
        check_cargo_dependency serde 1.0.0
        check_go_dependency example.com/lib 1.0.0' _ "$SCRIPTS" > out.txt
)
assert_contains "$(cat "$WORK/out.txt")" "1.0.190" "cargo version read"
assert_contains "$(cat "$WORK/out.txt")" "1.4.2" "go version read"
assert_contains "$(cat "$WORK/out.txt")" "2.31.0" "pip version read"

print_test_header "projects-restore clones with no branch argument"
git init -q "$WORK/origin"
git -C "$WORK/origin" -c user.email=t@example.com -c user.name=t commit -q --allow-empty -m init
mkdir -p "$WORK/home/.acp"
printf 'projects:\n  demo:\n    path: %s\n    git_origin: %s\n    status: active\n' \
    "$WORK/clone" "$WORK/origin" > "$WORK/home/.acp/projects.yaml"
restore_out="$(HOME="$WORK/home" /bin/bash "$SCRIPTS/acp.projects-restore.sh" 2>&1)"
assert_contains "$restore_out" "Cloned" "restore reports a clone"
assert_dir_exists "$WORK/clone/.git" "clone exists"

print_test_header "meta-scan ignores agent/drivers"
mkdir -p "$WORK/scan/agent/drivers" "$WORK/scan/docs"
for f in agent/drivers/state.md docs/real.md; do
    printf '<!-- @acp.meta.task\ntopic: x\n@acp.meta.end -->\n' > "$WORK/scan/$f"
done
scan_out="$(/bin/bash "$SCRIPTS/acp.meta-scan.sh" "$WORK/scan" 2>&1)"
assert_contains "$scan_out" "real.md" "normal file scanned"
assert_not_contains "$scan_out" "state.md" "driver state skipped"

print_test_header "package install resolves command scripts under Bash 3.2 (F-151-06)"
mkdir -p "$WORK/pkg/agent/commands" "$WORK/pkg/agent/scripts" "$WORK/consumer"
printf 'name: demo\nversion: 1.0.0\ndescription: d\nauthor: a\ncontents:\n  commands:\n    - name: demo.run.md\n      description: r\n      scripts:\n        - demo.run.sh\n  scripts:\n    - name: demo.run.sh\n      description: s\n' > "$WORK/pkg/package.yaml"
printf '# Command: run\n\n> Agent Directive: run\n' > "$WORK/pkg/agent/commands/demo.run.md"
printf '#!/bin/bash\n' > "$WORK/pkg/agent/scripts/demo.run.sh"
(cd "$WORK/consumer" && HOME="$WORK/home" /bin/bash "$SCRIPTS/acp.package-install.sh" --repo "$WORK/pkg" -y >"$WORK/pkg.log" 2>&1)
assert_true "install exits 0" "$?"
assert_file_exists "$WORK/consumer/agent/scripts/demo.run.sh" "bound script installed"
printf '# no directive\n' > "$WORK/pkg/agent/commands/demo.run.md"
mkdir -p "$WORK/consumer2"
(cd "$WORK/consumer2" && HOME="$WORK/home" /bin/bash "$SCRIPTS/acp.package-install.sh" --repo "$WORK/pkg" -y >"$WORK/pkg2.log" 2>&1)
assert_true "install exits 0 when every command is skipped" "$?"

print_test_header "a script that aborts never exits 0 (audit-152)"
mkdir -p "$WORK/abort"
cp "$SCRIPTS"/* "$WORK/abort/"
printf '# ACP\n\n> v1.0.0 — test\n' > "$WORK/AGENTS.md"
trapped="$(grep -lE "^ *trap .*EXIT$" "$SCRIPTS"/*.sh | xargs grep -lE '^set -[a-z]*u')"
assert_true "found the scripts with an EXIT trap" "$([ "$(printf '%s\n' "$trapped" | wc -l)" -ge 8 ]; echo $?)"
for script in $trapped; do
    name="$(basename "$script")"
    awk '{ print } /^ *trap .*EXIT$/ && !/trap - / && !n++ { print ": \"$ACP_ABORT_PROBE\"" }' "$script" > "$WORK/abort/$name"
    set --
    case "$name" in
        acp.package-install.sh) set -- --repo "$WORK/pkg" -y ;;
        acp.install.sh) set -- --target "$WORK/abort-target" --yes ;;
        acp.workflow-scan.sh) mkdir -p "$WORK/wf"; printf 'on: push\n' > "$WORK/wf/a.yml"; set -- "$WORK/wf" ;;
        acp.atomic-write.sh) set -- "$WORK/abort-out" /dev/null ;;
    esac
    out="$(cd "$WORK" && HOME="$WORK/home" /bin/bash "$WORK/abort/$name" "$@" 2>&1 </dev/null)"
    rc=$?
    assert_contains "$out" "ACP_ABORT_PROBE" "$name reached the abort"
    assert_true "$name exits non-zero (got $rc)" "$([ "$rc" -ne 0 ]; echo $?)"
done

print_test_header "optimized installer runs under Bash 3.2"
/bin/bash -n "$SCRIPTS/acp.package-install-optimized.sh"
assert_true "parses" "$?"

echo ""
echo "Tests run: ${TESTS_RUN}  passed: ${TESTS_PASSED}  failed: ${TESTS_FAILED}"
[ "$TESTS_FAILED" -eq 0 ]
