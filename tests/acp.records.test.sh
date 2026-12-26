#!/usr/bin/env bash
# acp.records.sh: active plan, record checks and archive (M103, tasks 463 and 466)

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
source "${SCRIPT_DIR}/common.sh"
WORK="$(mktemp -d)"
trap 'rm -rf "${WORK}"' EXIT
print_suite_header "acp.records.sh"

P="${WORK}/p"
mkdir -p "$P/agent/scripts" "$P/agent/memory" "$P/agent/tasks"
cp "${PROJECT_ROOT}"/agent/scripts/acp.records.{sh,py} "${PROJECT_ROOT}/agent/scripts/acp.python-compat.sh" "$P/agent/scripts/"
rec() { bash "$P/agent/scripts/acp.records.sh" "$@" 2>&1; }

print_test_header "R1 — an empty project is not an error"
out="$(rec current)"; assert_true "current exits 0" "$?"
assert_contains "$out" "/acp-plan creates it" "says how to start"
assert_contains "$(rec check)" "not checked" "a missing file is not reported as passed"

cat > "$P/agent/progress.yaml" <<'Y'
project:
  name: demo
  current_milestone: M2
milestones:
  M1:
    name: Finished one
    status: completed
  M2:
    name: Active one
    status: in_progress
tasks:
  M1:
    - id: task-1
      name: Old
      status: completed
      file: agent/tasks/task-1.md
  M2:
    - id: task-2
      name: Current work
      status: not_started
      file: agent/tasks/task-2.md
recent_work:
Y
for i in $(seq 25 -1 1); do printf -- '- date: 2026-01-%02d\n  description: "Work %s"\n' "$i" "$i"; done >> "$P/agent/progress.yaml"
printf '\n# Steps\nnext_steps:\n- Finish M2\n' >> "$P/agent/progress.yaml"
printf '**Status**: Completed\n' > "$P/agent/tasks/task-1.md"
printf '**Status**: Not Started\n' > "$P/agent/tasks/task-2.md"
cat > "$P/agent/memory/audit-carryovers.md" <<'Y'
# Findings
carryovers:
  - finding_id: F-1
    status: fixed
    finding: "Closed, with status: pending in its text"
  - finding_id: F-2
    status: pending
    finding: Open
  - finding_id: F-3
    status: closed-wontfix
    finding: Closed too
Y
git -C "$P" init -q; git -C "$P" config user.email t@example.com; git -C "$P" config user.name t; git -C "$P" config commit.gpgsign false
git -C "$P" add -A; git -C "$P" commit -qm one

print_test_header "R2 — current prints only what is active"
out="$(rec current)"
assert_contains "$out" "Active one" "active milestone"
assert_contains "$out" "task-2" "its open task"
assert_not_contains "$out" "Finished one" "no finished milestone"
assert_contains "$out" "Work 25" "latest work"
assert_not_contains "$out" "Work 20" "no old work"
assert_contains "$out" "Finish M2" "next steps"

print_test_header "R3 — check"
assert_contains "$(rec check)" "0 warning(s) | 2 task files compared | 3 findings, 3 in HEAD" "consistent records give no warning"
printf '**Status**: Not Started\n' > "$P/agent/tasks/task-1.md"
out="$(rec check)"; assert_true "a warning does not fail" "$?"
assert_contains "$out" "task-1: the plan says 'completed'" "contradiction found"
rec check --strict >/dev/null; assert_equals "1" "$?" "--strict fails"
printf '**Status**: Not Started | In Progress | Completed\n' > "$P/agent/tasks/task-1.md"
assert_not_contains "$(rec check)" "task-1" "an unfilled template line is no claim"
printf '**Status**: Completed\n' > "$P/agent/tasks/task-1.md"
cp "$P/agent/memory/audit-carryovers.md" "${WORK}/ledger"
sed 's/F-2/F-1/' "${WORK}/ledger" > "$P/agent/memory/audit-carryovers.md"
out="$(rec check)"
assert_contains "$out" "finding F-1 is recorded more than once" "duplicate found"
assert_contains "$out" "finding F-2 was in HEAD and is gone" "loss found"
cp "${WORK}/ledger" "$P/agent/memory/audit-carryovers.md"

print_test_header "R4 — archive moves, never deletes"
BEFORE="$(cat "$P/agent/progress.yaml" "$P/agent/memory/audit-carryovers.md")"
out="$(rec archive)"
assert_contains "$out" "would move 2 closed findings" "preview"
assert_equals "$BEFORE" "$(cat "$P/agent/progress.yaml" "$P/agent/memory/audit-carryovers.md")" "preview changes nothing"
rec archive --apply >/dev/null; assert_true "apply exits 0" "$?"
A="$P/agent/memory/archive"
assert_equals "F-2" "$(sed -n 's/.*finding_id: //p' "$P/agent/memory/audit-carryovers.md")" "only the open finding stays"
assert_equals "F-1 F-3" "$(sed -n 's/.*finding_id: //p' "$A/audit-carryovers.md" | xargs)" "closed ones are in the archive"
assert_equals "20" "$(grep -c '^- date' "$P/agent/progress.yaml")" "20 newest work notes stay"
assert_equals "5" "$(grep -c '^- date' "$A/recent-work.yaml")" "5 older ones archived"
assert_contains "$(cat "$P/agent/progress.yaml")" "Work 25" "the newest stays"
assert_contains "$(cat "$P/agent/progress.yaml")" "# Steps
next_steps:
- Finish M2" "the next section is untouched"
assert_contains "$(rec check)" "0 warning(s) | 2 task files compared | 3 findings" "archived findings are not reported missing"
AFTER="$(cat "$P/agent/progress.yaml" "$A/recent-work.yaml" "$A/audit-carryovers.md")"
rec archive --apply >/dev/null
assert_equals "$AFTER" "$(cat "$P/agent/progress.yaml" "$A/recent-work.yaml" "$A/audit-carryovers.md")" "a second run changes nothing"

printf 'project\n\tname\n' > "${WORK}/broken"; cp "$P/agent/progress.yaml" "${WORK}/plan"; cp "${WORK}/broken" "$P/agent/progress.yaml"
out="$(rec current)"; assert_equals "1" "$?" "an unreadable plan is an error"
assert_not_contains "$out" "open tasks" "not an empty plan"
sed 's/current_milestone: M2/current_milestone: M7/' "${WORK}/plan" > "$P/agent/progress.yaml"
assert_contains "$(rec current)" "the plan has no milestone M7" "a missing current milestone is named"
cp "${WORK}/plan" "$P/agent/progress.yaml"

awk '/id: task-2/{skip=4} skip>0{skip--; next} {print} /name: Active one/{print "    tasks_completed: 2\n    tasks_total: 13\n    file: agent/milestones/m2.md"}' "${WORK}/plan" > "$P/agent/progress.yaml"
assert_contains "$(rec current)" "M2 has 2 of 13 tasks done, but its open tasks are not in this plan. Read agent/milestones/m2.md" "tasks kept elsewhere are not reported as none"
cp "${WORK}/plan" "$P/agent/progress.yaml"
python3 -I - "$P/agent/progress.yaml" <<'Y'
import sys
old = "".join(f"  OLD{i}:\n    name: Forgotten {i}\n    status: in_progress\n" for i in range(50))
text = open(sys.argv[1], encoding="utf-8").read().replace("milestones:\n", "milestones:\n" + old, 1)
text = text.replace("    name: Active one\n", "    name: Active one\n    status: in_progress\n    notes: |\n" + "      long note\n" * 5000, 1)
open(sys.argv[1], "w", encoding="utf-8", newline="").write(text)
Y
out="$(rec current)"
assert_contains "$out" "Active one" "the current milestone is shown among 50 old ones"
assert_not_contains "$out" "Forgotten" "old ones are not printed in full"
assert_contains "$out" "also in progress (50)" "but counted"
assert_contains "$out" "task-2" "the open task is still shown"
[ "${#out}" -lt 8000 ]; assert_true "the output stays short (${#out} characters)" "$?"
cp "${WORK}/plan" "$P/agent/progress.yaml"

cat > "$P/agent/progress.yaml" <<'Y'
project:
  current_milestone: M2
milestones:
  M1:
    name: Old
    status: in_progress
  M2:
    name: Now
    status: in_progress
tasks:
  M1:
    - id: task-91
      status: in_progress
    - id: task-92
      status: not_started
  M2:
    - id: task-93
      status: not_started
Y
out="$(rec current)"
assert_contains "$out" "in progress in other milestones (1): task-91" "work under way elsewhere is named"
assert_contains "$out" "task-93" "with the current milestone's task"
assert_not_contains "$out" "task-92" "but not tasks nobody started"
cp "${WORK}/plan" "$P/agent/progress.yaml"

LEDGER="$P/agent/memory/audit-carryovers.md"; mkdir -p "$P/agent/memory"; [ ! -f "$LEDGER" ] || cp "$LEDGER" "${WORK}/ledger"
printf 'carryovers:\n  - finding_id: F-900\n    note: >\n      status: fixed\n    history:\n      status: closed\n    status: open\n' > "$LEDGER"
assert_contains "$(rec archive)" "no closed findings" "an open finding whose notes say 'status: fixed' stays"
if [ -f "${WORK}/ledger" ]; then cp "${WORK}/ledger" "$LEDGER"; else rm -f "$LEDGER"; fi

print_test_header "R5 — an interrupted archive does not duplicate; CRLF survives"
cp "${WORK}/ledger" "$P/agent/memory/audit-carryovers.md"
rec archive --apply >/dev/null
assert_equals "2" "$(grep -c finding_id "$A/audit-carryovers.md")" "no duplicates"
rm "$A/audit-carryovers.md"; sed 's/$/\r/' "${WORK}/ledger" > "$P/agent/memory/audit-carryovers.md"
rec archive --apply >/dev/null
assert_equals "F-2" "$(tr -d '\r' < "$P/agent/memory/audit-carryovers.md" | sed -n 's/.*finding_id: //p')" "works with Windows line endings"
assert_equals "$(wc -l < "$A/audit-carryovers.md" | tr -d ' ')" "$(grep -c $'\r$' "$A/audit-carryovers.md")" "archive keeps them"

print_test_summary "acp.records.test.sh"
exit $?
