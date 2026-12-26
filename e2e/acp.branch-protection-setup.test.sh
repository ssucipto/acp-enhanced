#!/usr/bin/env bash
# acp.branch-protection-setup.sh uses the project's own branches and checks (M103, task-461)
# A fake gh answers; GitHub is never contacted.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
source "${PROJECT_ROOT}/tests/common.sh"
WORK="$(mktemp -d)"
trap 'rm -rf "${WORK}"' EXIT
print_suite_header "Branch Protection Setup — E2E Tests (M103)"

P="${WORK}/p"; mkdir -p "$P/agent/scripts" "$P/agent/core" "${WORK}/bin"
cp "${PROJECT_ROOT}/agent/scripts/acp.branch-protection-setup.sh" "$P/agent/scripts/"
printf 'project: demo\ngit_workflow:\n  default_working_branch: "staging"   # daily work\n  production_branch: live\n' > "$P/agent/core/identity.yml"
cat > "${WORK}/bin/gh" <<'G'
#!/usr/bin/env bash
echo "$*" >> "$GH_LOG"
case "$*" in
  "repo view --json nameWithOwner"*) echo acme/shop ;;
  "repo view --json defaultBranchRef"*) echo main ;;
  "api --method PUT"*) cat > "$GH_LOG.body.$(echo "$*" | sed 's#.*branches/##; s#/.*##')"; [ -z "${GH_DENY:-}" ] ;;
  "api repos/acme/shop/branches/"*) echo "${GH_PROTECTED:-false}" ;;
  "pr list"*) [ -n "${GH_NO_PR:-}" ] || printf 'sha1\nsha2\n' ;;
  *head_sha=sha1*) echo 11 ;;
  *head_sha=sha2*) echo 22 ;;
  *runs/11/jobs*) printf 'unit tests (18)\nlint\nonly once\n' ;;
  *runs/22/jobs*) printf 'lint\nunit tests (18)\n' ;;
  *) exit 1 ;;
esac
G
chmod +x "${WORK}/bin/gh"
export GH_LOG="${WORK}/log"
run() { rm -f "$GH_LOG"*; PATH="${WORK}/bin:$PATH" bash "$P/agent/scripts/acp.branch-protection-setup.sh" "$@" 2>&1; }

print_test_header "B1 — preview"
out="$(run)"; assert_true "exits 0" "$?"
assert_contains "$out" "live on acme/shop" "production branch from identity.yml"
assert_contains "$out" "staging on acme/shop" "working branch from identity.yml"
assert_contains "$out" "unit tests (18)" "the project's own check"
assert_not_contains "$out" "only once" "a check that does not run every time is not required"
assert_not_contains "$out" "e2e-smoke" "none of ACP's own checks"
assert_not_contains "$(cat "$GH_LOG")" "PUT" "nothing changed on GitHub"

print_test_header "B2 — --yes applies exactly that"
run --yes >/dev/null; assert_true "exits 0" "$?"
got="$(python3 -I -c 'import json,sys
for f in sys.argv[1:]:
    d=json.load(open(f)); print(d["required_status_checks"], d["required_pull_request_reviews"]["required_approving_review_count"], d["allow_force_pushes"], d["allow_deletions"])' "$GH_LOG.body.live" "$GH_LOG.body.staging")"
assert_equals "{'strict': True, 'contexts': ['lint', 'unit tests (18)']} 1 False False
{'strict': True, 'contexts': ['lint', 'unit tests (18)']} 0 False False" "$(echo "$got" | tr -d '\r')" "request bodies"

print_test_header "B3 — existing protection and missing checks"
out="$(GH_PROTECTED=true run --yes)"
assert_contains "$out" "already protected; not changed" "existing rules stay"
assert_not_contains "$(cat "$GH_LOG")" "PUT" "no write"
rm -f "$GH_LOG.body.live"
out="$(GH_NO_PR=1 run --yes)"; assert_equals "1" "$?" "no checks found: not applied"
[ ! -e "$GH_LOG.body.live" ]; assert_true "GitHub was not changed" "$?"
assert_contains "$out" "--checks none" "and the choice is explained"
out="$(GH_NO_PR=1 run --yes --checks none)"
assert_contains "$out" "no required checks" "says that nothing is required"
assert_contains "$(cat "$GH_LOG.body.live")" '"required_status_checks": null' "and invents no name"
run --yes --checks "build, my test" --approvals 2 >/dev/null
assert_contains "$(cat "$GH_LOG.body.staging")" '["build", "my test"]' "--checks"
assert_contains "$(cat "$GH_LOG.body.staging")" '"required_approving_review_count": 2' "--approvals"

print_test_header "B4 — failures are not reported as success"
out="$(GH_DENY=1 run --yes)"; assert_equals "1" "$?" "denied: exit 1"
assert_not_contains "$out" "Done." "no Done"
run --approvals many >/dev/null; assert_equals "2" "$?" "bad value: exit 2"
run --checks >/dev/null; assert_equals "2" "$?" "missing value: exit 2"

print_test_summary "acp.branch-protection-setup.test.sh"
exit $?
