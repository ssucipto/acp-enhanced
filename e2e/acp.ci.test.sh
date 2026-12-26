#!/usr/bin/env bash
# E2E Tests for /acp-ci (M86 task-311)
# FG contracts: unknown/empty fail-closed; dry-run ≠ verification; real static execution.
# NOTE: Do NOT add set -e here. assert_* functions return exit code 1 on failure.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

source "${PROJECT_ROOT}/tests/common.sh"

CI_SH="${PROJECT_ROOT}/agent/scripts/acp.ci.sh"
CMD_FILE="${PROJECT_ROOT}/agent/commands/acp.ci.md"

print_suite_header "/acp-ci — E2E Tests (M86)"

print_test_header "S1 — command doc + scripts exist"
assert_file_exists "${CMD_FILE}" "acp.ci.md exists"
assert_contains "$(head -20 "${CMD_FILE}")" "Agent Directive" "Agent Directive header"
assert_file_exists "${CI_SH}" "acp.ci.sh exists"
assert_file_exists "${PROJECT_ROOT}/agent/scripts/acp.ci-steps.sh" "acp.ci-steps.sh exists (P-PATH-1)"
bash -n "${CI_SH}"
assert_true "acp.ci.sh passes bash -n" $?

print_test_header "B1 — --help / --doctor exit 0, doctor runs no gates"
HELP_OUT="$(bash "${CI_SH}" --help 2>&1)"
HELP_RC=$?
assert_equals "0" "${HELP_RC}" "--help exit 0"
assert_contains "${HELP_OUT}" "DEFAULT" "help documents default fast tier"
assert_contains "${HELP_OUT}" "CI-equivalent" "help documents full tier cost"

DOC_OUT="$(bash "${CI_SH}" --doctor 2>&1)"
DOC_RC=$?
assert_equals "0" "${DOC_RC}" "--doctor exit 0"
assert_contains "${DOC_OUT}" "runs no gates" "doctor states no gates"
assert_contains "${DOC_OUT}" "validate-ts" "doctor lists steps"

print_test_header "S2 — every script GitHub CI runs has a local step"
STEP_BODIES="$(cat "${PROJECT_ROOT}/agent/scripts/acp.ci-steps.sh")"
while IFS= read -r ci_script; do
  [ -n "${ci_script}" ] || continue
  assert_contains "${STEP_BODIES}" "${ci_script}" "local step runs ${ci_script}"
done <<EOF
$(grep -oE '(bash|tsx) [A-Za-z0-9_./-]+\.(sh|ts)' "${PROJECT_ROOT}/.github/workflows/ci.yaml" | awk '{print $2}' | sort -u)
EOF

print_test_header "S3 — steps for ACP Enhanced only are skipped in other projects"
assert_not_contains "${DOC_OUT}" "not in this project" "every step applies in this repository"
OTHER="$(mktemp -d "${TMPDIR:-/tmp}/acp-ci-other.XXXXXX")"
mkdir -p "${OTHER}/agent"
cp -R "${PROJECT_ROOT}/agent/scripts" "${PROJECT_ROOT}/agent/configurables" "${PROJECT_ROOT}/agent/core" "${OTHER}/agent/"
rm -f "${OTHER}/agent/scripts/acp.m95-name-scan.sh" # not installed into other projects
git -C "${OTHER}" init -q
if bash "${OTHER}/agent/scripts/acp.ci.sh" --fast >"${OTHER}/out.txt" 2>&1; then OTHER_RC=0; else OTHER_RC=$?; fi
OTHER_OUT="$(cat "${OTHER}/out.txt")"
assert_equals "0" "${OTHER_RC}" "/acp-ci --fast passes in a clean project"
assert_contains "${OTHER_OUT}" "ci-validate — SKIP .not-in-this-project" "a missing step is shown as SKIP"
assert_contains "${OTHER_OUT}" "PASS (with SKIPs)" "the result says that steps were skipped"
for id in workflow-scan integrity-scan review-scan; do
  assert_contains "${OTHER_OUT}" "${id}  *PASS" "${id} runs"
done
if bash "${OTHER}/agent/scripts/acp.ci.sh" --only ci-validate >/dev/null 2>&1; then ONLY_RC=0; else ONLY_RC=$?; fi
assert_equals "2" "${ONLY_RC}" "a plan with only skipped steps does not pass"
# A scan that finds something must still fail there.
mkdir -p "${OTHER}/.github/workflows"
printf 'on: issues\njobs:\n  a:\n    runs-on: ubuntu-latest\n    steps:\n      - run: echo "${{ github.event.issue.title }}"\n' > "${OTHER}/.github/workflows/a.yml"
if bash "${OTHER}/agent/scripts/acp.ci.sh" --only workflow-scan >/dev/null 2>&1; then BAD_RC=0; else BAD_RC=$?; fi
assert_equals "1" "${BAD_RC}" "a real finding fails in another project"
rm -rf "${OTHER}"

print_test_header "B2 — --only unknown → non-zero (FG-4)"
UNK_OUT="$(bash "${CI_SH}" --only bogus-step-id 2>&1 || true)"
UNK_RC=$?
# capture rc without set -e issues
if bash "${CI_SH}" --only bogus-step-id >/tmp/acp-ci-unk.out 2>&1; then UNK_RC=0; else UNK_RC=$?; fi
assert_true "--only bogus exits non-zero" "$([ "${UNK_RC}" -ne 0 ] && echo 0 || echo 1)"
assert_contains "$(cat /tmp/acp-ci-unk.out)" "unknown step" "unknown step message"

print_test_header "B3 — empty --only refuse PASS (FG-2/FG-7)"
if bash "${CI_SH}" --only '' >/tmp/acp-ci-empty.out 2>&1; then EMPTY_RC=0; else EMPTY_RC=$?; fi
assert_true "empty --only exits non-zero" "$([ "${EMPTY_RC}" -ne 0 ] && echo 0 || echo 1)"
assert_contains "$(cat /tmp/acp-ci-empty.out)" "empty --only" "empty plan message"

print_test_header "B4 — --dry-run lists steps, executes nothing (FG-6)"
DRY_OUT="$(bash "${CI_SH}" --static --dry-run 2>&1)"
DRY_RC=$?
assert_equals "0" "${DRY_RC}" "dry-run exit 0"
assert_contains "${DRY_OUT}" "dry-run" "dry-run banner"
assert_contains "${DRY_OUT}" "executed_steps: 0" "dry-run executed_steps 0"
assert_contains "${DRY_OUT}" "ci-validate" "dry-run plans ci-validate"

print_test_header "B5 — real --only npm-test execution (not dry-run)"
# Prefer a cheap gate that does not need system PyYAML
if bash "${CI_SH}" --only npm-test >/tmp/acp-ci-npm.out 2>&1; then NPM_RC=0; else NPM_RC=$?; fi
NPM_OUT="$(cat /tmp/acp-ci-npm.out)"
assert_contains "${NPM_OUT}" "executed_steps:" "reports executed_steps"
assert_contains "${NPM_OUT}" "npm-test" "ran npm-test"
# Allow PASS or FAIL depending on workspace; require real execution count ≥1
assert_contains "${NPM_OUT}" "executed_steps: 1" "exactly one step executed"
assert_true "npm-test path executed (rc 0 or 1)" "$([ "${NPM_RC}" -eq 0 ] || [ "${NPM_RC}" -eq 1 ]; echo $?)"

print_test_header "B6 — output_contains fail even when exit 0 (FG-5)"
TMPCFG="$(mktemp "${TMPDIR:-/tmp}/acp-ci-cfg.XXXXXX.yml")"
cat > "${TMPCFG}" <<'EOF'
workflow: .github/workflows/ci.yaml
node_ci_version: "20"
tiers:
  static:
    - echo-ok
  fast:
    - echo-ok
  full:
    - echo-ok
steps:
  echo-ok:
    description: "stub that exits 0 without required substring"
    command: echo-ok
    ci_job: validate
    cost_rank: 1
    ci_rank: 1
    tools: [bash]
    output_contains: ["REQUIRED_MARKER_M86"]
EOF
TMPSTEPS="$(mktemp "${TMPDIR:-/tmp}/acp-ci-steps.XXXXXX.sh")"
cat > "${TMPSTEPS}" <<'EOF'
ci_run_step() {
  echo "hello without marker"
  return 0
}
EOF
if ACP_CI_CONFIG="${TMPCFG}" ACP_CI_STEPS_LIB="${TMPSTEPS}" bash "${CI_SH}" --only echo-ok >/tmp/acp-ci-outc.out 2>&1; then OUTC_RC=0; else OUTC_RC=$?; fi
assert_true "output_contains miss exits non-zero" "$([ "${OUTC_RC}" -ne 0 ] && echo 0 || echo 1)"
assert_contains "$(cat /tmp/acp-ci-outc.out)" "missing required substring" "FG-5 message"
rm -f "${TMPCFG}" "${TMPSTEPS}"

print_test_header "B7 — soft SKIP when optional tool missing (FG-2 banner)"
TMPCFG2="$(mktemp "${TMPDIR:-/tmp}/acp-ci-cfg2.XXXXXX.yml")"
cat > "${TMPCFG2}" <<'EOF'
workflow: .github/workflows/ci.yaml
node_ci_version: "20"
tiers:
  static:
    - soft-tool
  fast:
    - soft-tool
  full:
    - soft-tool
steps:
  soft-tool:
    description: "requires missing optional binary"
    command: soft-tool
    ci_job: supply-chain
    cost_rank: 1
    ci_rank: 1
    tools: [definitely-missing-m86-tool]
    allow_skip: true
    output_contains: []
EOF
TMPSTEPS2="$(mktemp "${TMPDIR:-/tmp}/acp-ci-steps2.XXXXXX.sh")"
echo 'ci_run_step() { return 0; }' > "${TMPSTEPS2}"
if ACP_CI_CONFIG="${TMPCFG2}" ACP_CI_STEPS_LIB="${TMPSTEPS2}" bash "${CI_SH}" --only soft-tool >/tmp/acp-ci-skip.out 2>&1; then SKIP_RC=0; else SKIP_RC=$?; fi
SKIP_BODY="$(cat /tmp/acp-ci-skip.out)"
assert_contains "${SKIP_BODY}" "SKIP" "SKIP row present"
assert_true "all-SKIP does not claim full PASS" "$([ "${SKIP_RC}" -ne 0 ] && echo 0 || echo 1)"
if echo "${SKIP_BODY}" | grep -q '\[ACP CI\] PASS |'; then
  assert_true "must not claim full PASS on all-SKIP" 1
else
  assert_true "no full PASS on all-SKIP" 0
fi
rm -f "${TMPCFG2}" "${TMPSTEPS2}"

print_test_header "B9 — --only smoke is unknown (D15, not e2e-smoke)"
if bash "${CI_SH}" --only smoke >/tmp/acp-ci-only-smoke.out 2>&1; then SMOKEONLY_RC=0; else SMOKEONLY_RC=$?; fi
assert_true "--only smoke exits non-zero" "$([ "${SMOKEONLY_RC}" -ne 0 ] && echo 0 || echo 1)"
assert_contains "$(cat /tmp/acp-ci-only-smoke.out)" "unknown step" "smoke is not a ci step id"

print_test_header "B10 — a repository without a commit is not safe to push"
FRESH="$(mktemp -d)"; mkdir -p "$FRESH/agent"; cp -R "${PROJECT_ROOT}/agent/scripts" "${PROJECT_ROOT}/agent/configurables" "$FRESH/agent/"
OUT="$(cd "$FRESH" && git init -q && bash agent/scripts/acp.ci.sh --only workflow-scan 2>&1)"
assert_contains "$OUT" "has no commit yet" "the result says there is no commit"
assert_not_contains "$OUT" "safe to /acp-pr" "and does not call it safe"
(cd "$FRESH" && git add -A && git -c user.name=t -c user.email=t@example.com commit -qm one)
OUT="$(cd "$FRESH" && bash agent/scripts/acp.ci.sh --only workflow-scan 2>&1)"
assert_not_contains "$OUT" "safe to /acp-pr" "one step alone is not called safe either"
echo "$(git -C "$FRESH" rev-parse HEAD) fast" > "$FRESH/.git/acp-ci-passed"; mkdir -p "$FRESH/.github/workflows"
printf 'on: issues\njobs:\n  a:\n    runs-on: ubuntu-latest\n    steps:\n      - run: echo "${{ github.event.issue.title }}"\n' > "$FRESH/.github/workflows/a.yml"
(cd "$FRESH" && bash agent/scripts/acp.ci.sh --only workflow-scan >/dev/null 2>&1); assert_equals "1" "$?" "a finding fails"
assert_equals "gone" "$([ -f "$FRESH/.git/acp-ci-passed" ] || echo gone)" "and an earlier pass is forgotten"
rm -rf "$FRESH"

print_test_header "O1 — a project's own steps in ci.local.yml (M103)"
OWN="$(mktemp -d "${TMPDIR:-/tmp}/acp-ci-own.XXXXXX")"
mkdir -p "${OWN}/agent"
cp -R "${PROJECT_ROOT}/agent/scripts" "${PROJECT_ROOT}/agent/configurables" "${PROJECT_ROOT}/agent/core" "${OWN}/agent/"
own_ci() { bash "${OWN}/agent/scripts/acp.ci.sh" "$@" 2>&1; }
cat > "${OWN}/agent/configurables/ci.local.yml" <<'Y'
tiers:
  fast:
    - good
    - bad
    - empty
steps:
  good:
    description: "Passes"
    run: "echo \"quoted # text\" > own-ran; pwd"   # comment
    cost_rank: 1
  bad:
    description: "Fails in a pipe"
    run: 'false | cat'
    cost_rank: 2
  empty:
    description: "No command yet"
    run: ""
    cost_rank: 3
Y
out="$(own_ci --doctor)"
assert_contains "${out}" "own steps:" "doctor names the project's file"
assert_contains "${out}" "NO COMMAND (not checked)" "doctor shows a step without command"
own_ci --only good >/dev/null; assert_equals "0" "$?" "own step passes"
assert_equals "quoted # text" "$(cat "${OWN}/own-ran" 2>/dev/null)" "the exact command ran in the project root"
own_ci --only bad >/dev/null; assert_equals "1" "$?" "a failure inside a pipe fails the step"
out="$(own_ci --only good,empty)"
assert_contains "${out}" "empty — SKIP (no-command-not-checked)" "an empty command is reported as not checked"
printf 'tiers:\n  fast:\n    - nowhere\nsteps:\n' > "${OWN}/agent/configurables/ci.local.yml"
out="$(own_ci --fast)"; rc=$?
[ "${rc}" -ne 0 ]; assert_true "an undefined step is an error" "$?"
assert_contains "${out}" "nowhere" "and is named"
own_file() { printf '%b' "$1" > "${OWN}/agent/configurables/ci.local.yml"; own_ci --doctor; }
STEP='steps:\n  mine:\n    run: "true"\n'
while IFS='|' read -r name text; do
  assert_contains "$(own_file "${text}")" "mine   " "read: ${name}"
done <<'Y'
four spaces|tiers:\n    fast:\n        - mine\nsteps:\n    mine:\n        run: "true"\n
comments|tiers: # a\n  fast: # b\n    - mine # c\nsteps: # d\n  mine: # e\n    run: "true" # f\n
inline list|tiers:\n  fast: [mine]\nsteps:\n  mine:\n    run: "true"\n
Windows line endings|tiers:\r\n  fast:\r\n  - mine\r\nsteps:\r\n  mine:\r\n    run: "true"\r\n
Y
while IFS='|' read -r name text want; do
  out="$(own_file "${text}")"; rc=$?
  [ "${rc}" -ne 0 ]; assert_true "refused: ${name}" "$?"
  assert_contains "${out}" "${want}" "and explained"
done <<Y
unknown tier|tiers:\\n  quick:\\n    - mine\\n${STEP//\\/\\\\}|unknown tier 'quick'
misspelled setting|steps:\\n  mine:\\n    runs: "true"\\n|line 3: unknown setting 'runs'
text after the quote|steps:\\n  mine:\\n    run: "true" \\&\\& false\\n|Put the whole command in quotes
step twice|${STEP//\\/\\}  mine:\\n    run: "false"\\n|defined twice
tab|steps:\\n\\tmine:\\n|line 2: use spaces
Y
assert_contains "$(own_file "${STEP}")" "run only with --only: mine" "a step in no tier is pointed out"
assert_contains "$(own_file 'tiers:\n  fast:\n    - mine\nsteps:\n  mine:\n    description: x\n')" "NO COMMAND" "a step without run: is not checked"
rm -rf "${OWN}"

print_suite_summary
