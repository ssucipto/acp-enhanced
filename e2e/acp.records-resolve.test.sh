#!/usr/bin/env bash
# E2E: two people add notes, and old session entries are archived unchanged (M104 task 475)

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
source "${PROJECT_ROOT}/tests/common.sh"

print_suite_header "acp.records.sh resolve and session archive (M104)"
WORK="$(mktemp -d)"; trap 'rm -rf "${WORK}"' EXIT
export HOME="${WORK}/home" GIT_CONFIG_NOSYSTEM=1; mkdir -p "${HOME}" "${WORK}/p/agent/scripts" "${WORK}/p/agent/memory"
git config --global user.name test; git config --global user.email test@example.com; git config --global init.defaultBranch main
cd "${WORK}/p" || exit 1
cp "${PROJECT_ROOT}"/agent/scripts/acp.{records.sh,records.py,python-compat.sh} agent/scripts/
S=agent/memory/sessions.md; C=agent/memory/audit-carryovers.md
records() { OUT="$(bash agent/scripts/acp.records.sh "$@" 2>&1)"; RC=$?; }
entry() { printf -- '- date: 2026-01-%s\n  tasks: [%s]\n  done: [same-work]\n  key_fact: "about %s"\n\n' "$1" "$2" "$2"; }
on_top() { { printf '# Sessions, newest first\n\n'; entry "$1" "$2"; tail -n +3 "$S"; } > s; mv s "$S"; }
finding() { printf '  - finding_id: %s\n    audit_id: 1\n    status: %s\n' "$1" "$2"; }

{ printf '# Sessions, newest first\n\n'; entry 02 old-b; entry 01 old-a; } > "$S"
{ echo 'carryovers:'; finding F-1 pending; finding F-2 pending; } > "$C"
git init -q; git add -A; git commit -qm start; git branch ann; git branch same
on_top 03 ben-1; on_top 04 ben-2; { echo 'carryovers:'; finding F-1 fixed; finding F-2 pending; finding F-3 pending; } > "$C"; git commit -qam ben
git checkout -q ann; on_top 05 ann-1; { echo 'carryovers:'; finding F-1 pending; finding F-2 pending; finding F-4 pending; } > "$C"; git commit -qam ann

print_test_header "1: both sides of a conflict are kept"
git merge -q main >/dev/null 2>&1; assert_contains "$(git status --short)" "UU $S" "Git reports a conflict"
before="$(cat "$S")"; records resolve
assert_equals 0 "${RC}" "can be joined"; assert_equals "${before}" "$(cat "$S")" "without --apply nothing changes"
records resolve --apply; assert_equals 0 "${RC}" "joined"
assert_equals "ann-1 ben-2 ben-1 old-b old-a" "$(sed -n 's/.*tasks: \[\(.*\)\]/\1/p' "$S" | xargs)" "every entry once, in order"
assert_equals "5" "$(grep -c 'done: \[same-work\]' "$S")" "lines that look the same are not mixed up"
assert_equals "0" "$(grep -c '<<<<\|>>>>\|====' "$S")" "no conflict marks"
assert_equals "F-1 fixed F-2 pending F-4 pending F-3 pending" "$(sed -n 's/.*finding_id: //p; s/.*status: //p' "$C" | xargs)" "findings: the change and both new ones"
git add -A; git commit -qm merged; records resolve; assert_contains "${OUT}" "No conflicts" "nothing left"

print_test_header "2: when a person has to decide"
git checkout -q same; { echo 'carryovers:'; finding F-1 accepted; finding F-2 pending; } > "$C"; git commit -qam same
git merge -q main >/dev/null 2>&1; records resolve --apply
assert_equals 1 "${RC}" "the same finding changed twice"; assert_contains "${OUT}" "both sides changed the same finding: F-1" "says which"
assert_contains "$(cat "$C")" "<<<<" "and leaves the file as it was"
git merge --abort

print_test_header "3: old sessions move unchanged"
git checkout -q main; for n in 05 06 07 08 09 10 11 12 13 14 15 16; do on_top "$n" "t-$n"; done; cp "$S" all
records archive --only sessions; assert_contains "${OUT}" "would move 6 entries" "shows it first"; assert_equals "$(cat all)" "$(cat "$S")" "nothing changed yet"
records archive --only sessions --apply
A=agent/memory/archive/sessions.md
assert_equals 10 "$(grep -c '^- date' "$S")" "10 stay"; assert_equals 6 "$(grep -c '^- date' "$A")" "6 are in the archive"
assert_contains "$(sed -n 3p "$S")" "2026-01-16" "the newest stay"
assert_equals "$(sed -n '/^- date/,$p' all)" "$(sed -n '/^- date/,$p' "$S"; sed -n '/^- date/,$p' "$A")" "together they are word for word the old file"
records archive --only sessions --apply; assert_contains "${OUT}" "nothing to archive" "a second run does nothing"
for n in 17 18 19 20 21 22; do on_top "$n" "t-$n"; done; records archive --only sessions --apply
assert_equals 12 "$(grep -c '^- date' "$A")" "the next time they are added"; assert_contains "$(grep -m1 '^- date' "$A")" "2026-01-12" "newest first"
sed 's/$/\r/' "$S" > s; mv s "$S"; for n in 23 24 25 26 27 28; do printf -- '- date: 2026-01-%s\r\n  tasks: [x%s]\r\n\r\n' "$n" "$n" >> "$S"; done
records archive --only sessions --apply; assert_equals "$(wc -l < "$S" | tr -d ' ')" "$(grep -c $'\r$' "$S")" "Windows line endings stay"
print_suite_summary
