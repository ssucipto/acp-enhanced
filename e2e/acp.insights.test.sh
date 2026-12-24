#!/usr/bin/env bash
# /acp-insights: permission first, correct counts, and no private text in the output.
# Every history here is made up. HOME and CLAUDE_CONFIG_DIR point into a temporary folder.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
source "${PROJECT_ROOT}/tests/common.sh"
print_suite_header "Usage insights"

WORK="$(mktemp -d)"; WORK="$(cd "$WORK" && pwd -P)"
trap 'rm -rf "$WORK"' EXIT
export HOME="$WORK/home" CLAUDE_CONFIG_DIR="$WORK/claude"
P="$WORK/my app"
mkdir -p "$HOME" "$P/agent/scripts" "$P/agent/memory"
cp "${PROJECT_ROOT}/agent/scripts/acp.insights.sh" "${PROJECT_ROOT}/agent/scripts/acp.insights.py" "${PROJECT_ROOT}/agent/scripts/acp.python-compat.sh" "$P/agent/scripts/"
cp -R "${PROJECT_ROOT}/agent/commands" "$P/agent/"
TOTAL="$(ls "$P/agent/commands" | grep -cv template)"
run() { bash "$P/agent/scripts/acp.insights.sh" "$@" 2>&1; }

print_test_header "Without history on this computer, nobody is asked"
assert_equals "unavailable" "$(run --consent status)" "status is unavailable"

# Writes the made-up history. Private words are marked with SECRET.
python3 - "$(printf '%s' "$P" | { command -v cygpath >/dev/null 2>&1 && cygpath -m -f - || cat; })" "$(printf '%s' "$CLAUDE_CONFIG_DIR" | { command -v cygpath >/dev/null 2>&1 && cygpath -m -f - || cat; })" <<'PY'
import datetime, json, os, re, sys
root, claude = sys.argv[1:3]
now = datetime.datetime.now(datetime.timezone.utc)
count = 0
def row(text, kind="user", days=1, cwd=root, **extra):
    global count
    count += 1
    stamp = (now - datetime.timedelta(days=days)).isoformat().replace("+00:00", "Z")
    r = {"type": kind, "uuid": "SECRET-uuid-%d" % count, "sessionId": "SECRET-session", "cwd": cwd,
         "timestamp": stamp, "message": {"role": kind, "content": text}}
    r.update(extra)
    return r
def write(folder, name, rows):
    d = os.path.join(claude, "projects", re.sub(r"[^A-Za-z0-9]", "-", folder))
    os.makedirs(d, exist_ok=True)
    with open(os.path.join(d, name + ".jsonl"), "w", encoding="utf-8") as fh:
        fh.write("".join(json.dumps(r) + "\n" for r in rows) + "{broken line SECRET\n" + "[" * 200000 + "\n"
                 + '{"type":"user","uuid":["SECRET"],"timestamp":{"SECRET":1},"message":{"content":"SECRET"}}\n')
def typed(name, args=""):
    return "<command-message>%s</command-message>\n<command-name>/%s</command-name>\n<command-args>%s</command-args>" % (name, name, args)
chain = "SECRET please\n/acp-audit the SECRET module\n/acp-plan SECRET\nacp-review , /acp-ci --fast, and /acp-integrity --SECRETflag"
s1 = [row(typed("acp-init", "--quick")), row(chain), row(typed("acp-proceed", "task SECRET")),
      row([{"type": "tool_use", "name": "Skill", "input": {"skill": "acp-audit", "args": "SECRET"}}], "assistant"),
      row([{"type": "tool_use", "name": "Skill", "input": {"skill": "SECRET-skill"}}], "assistant"),
      row([{"type": "tool_result", "content": "/acp-dispatch SECRET"}]),
      row("/acp-dispatch from a summary", isCompactSummary=True), row("/acp-dispatch meta", isMeta=True),
      row("/acp-dispatch side", isSidechain=True), row("/acp-dispatch notice", origin={"kind": "task-notification"}),
      row("<system-reminder>/acp-dispatch hidden</system-reminder>hello SECRET"),
      row("see agent/commands/acp-dispatch and /acp-dispatch-SECRET and https://x.example/acp-dispatch"),
      row("/acp-dispatch long ago", days=400)]
write(root, "one", s1)
s2 = [row(chain, origin={"kind": "human"}), row([{"type": "text", "text": "@acp-proceed SECRET"}, {"type": "image"}]), row(typed("model", "SECRET"))]
write(root, "two", [s1[1]] + s2)
write(root + "/packages/web", "three", [row(typed("acp-proceed"), cwd=root + "/packages/web"), row("/acp-status")])
write(root + "-other", "four", [row(typed("acp-dispatch"), cwd=root + "-other")])
write("/elsewhere", "five", [row(typed("acp-dispatch"), cwd="/elsewhere")])
PY

print_test_header "Permission comes first"
assert_equals "none" "$(run --consent status)" "nobody has answered yet"
OUT="$(run)"; RC=$?
assert_equals "4" "$RC" "no answer: exit 4"
assert_contains "$OUT" "Nothing was read" "it says that nothing was read"
assert_contains "$OUT" "your AI provider sees them" "the question says who sees the counts"
assert_not_contains "$OUT" "YOU TYPED" "no counts without permission"
run --consent asked >/dev/null
assert_equals "asked" "$(run --consent status)" "init marks the question as asked"
run >/dev/null; assert_equals "4" "$?" "asked without an answer is not permission"
assert_equals "0" "$(find "$P" -newer "$P/agent/scripts/acp.insights.py" -name '*consent*' | wc -l | tr -d ' ')" "the answer is not stored in the project"
run --consent no >/dev/null; OUT="$(run)"; RC=$?
assert_equals "0" "$RC" "after no, project suggestions still work"
assert_contains "$OUT" "not read (no permission)" "after no, history is not read"
assert_not_contains "$OUT" "YOU TYPED" "after no, no counts"
run --consent asked >/dev/null; assert_equals "no" "$(run --consent status)" "init cannot replace a no"
printf 'version: 0\nanswer: yes\n' > "$HOME/.acp/insights-consent"
assert_equals "none" "$(run --consent status)" "permission for an older question does not count"
printf 'version: 0\nanswer: no\n' > "$HOME/.acp/insights-consent"
assert_equals "no" "$(run --consent status)" "an older no stays no"
printf 'answer yes SECRET\n' > "$HOME/.acp/insights-consent"
assert_equals "none" "$(run --consent status)" "a damaged file is not permission"
run --consent forget >/dev/null; assert_equals "none" "$(run --consent status)" "the answer can be removed"
run --consent maybe >/dev/null; assert_equals "2" "$?" "an unknown answer is refused"
run --consent >/dev/null; assert_equals "2" "$?" "a missing answer is refused"
run --consent yes >/dev/null
assert_equals "yes" "$(run --consent status)" "yes is stored"

print_test_header "Counts"
OUT="$(run)"; RC=$?
assert_equals "0" "$RC" "exit 0"
count() { printf '%s\n' "$OUT" | awk -v c="/$1" '$1 == c && $2 ~ /^[0-9]+$/ { print $2 " " $3 }'; }
assert_equals "2 1" "$(count acp-audit)" "typed and agent-started runs are separate"
assert_equals "2 0" "$(count acp-review)" "a name at the start of a line counts"
assert_equals "2 0" "$(count acp-integrity)" "several commands in one message count, a resumed copy does not"
assert_equals "3 0" "$(count acp-proceed)" "typed, @ form and subfolder sessions count"
assert_equals "1 0" "$(count acp-status)" "a plain message counts"
assert_equals "" "$(count acp-dispatch)" "summaries, notices, paths, old rows and other projects do not count"
assert_contains "$OUT" "Sessions with ACP commands: 3" "sessions"
assert_contains "$OUT" "/acp-audit then /acp-plan (2 times)" "usual next command"
assert_contains "$OUT" "Not used here: $((TOTAL - 8)) of $TOTAL" "unused commands"
assert_contains "$(run --unused)" "/acp-dispatch" "--unused lists them"
assert_contains "$(run --days 500)" "/acp-dispatch" "--days changes the period"

print_test_header "Private text never reaches the output"
ALL="$(run; run --unused; run --days 9999; run --no-history)"
assert_not_contains "$ALL" "SECRET" "no message, flag, skill or ID"
assert_not_contains "$ALL" "$WORK" "no folder path"
assert_not_contains "$ALL" "my app" "no project name"

print_test_header "Suggestions have evidence, at most three"
assert_contains "$OUT" "3 of 3 sessions with /acp-proceed had no /acp-commit" "missing commits"
assert_contains "$OUT" "/acp-proceed typed 3 times, /acp-audit --pre-impl never" "missing readiness check"
assert_contains "$OUT" "sent 2 times: /acp-audit /acp-plan /acp-review /acp-ci /acp-integrity" "repeated sequence"
printf 'recurring_tasks:\n  - id: a\n    command: /acp-review --report SECRET\n    next_due: '"'2020-01-02'"'\n  - id: b\n    command: /acp-audit\n    next_due: 2999-01-01\nother: x\n' > "$P/agent/progress.yaml"
printf 'carryovers:\n  - audit_id: SECRET\n    severity: high\n    status: pending\n  - audit_id: x\n    severity: high\n    status: fixed\n' > "$P/agent/memory/audit-carryovers.md"
OUT="$(run)"
assert_contains "$OUT" "1 scheduled check(s) overdue, the oldest since 2020-01-02" "overdue checks"
assert_contains "$OUT" "1 critical or high audit finding(s) still open" "open findings"
assert_equals "3" "$(printf '%s\n' "$OUT" | grep -c '^  - ')" "never more than three"
assert_not_contains "$OUT" "SECRET" "project files leak nothing"
assert_contains "$(run --no-history)" "overdue" "--no-history still uses project files"
OUT="$(run --days 1)"; assert_contains "$OUT" "Not enough data" "few sessions give no usage suggestions"

print_test_header "Parallel chats lead to /acp-sessions"
run --unused | grep '^  /acp-dispatch ' | grep -q 'dispatch engine'
assert_equals "0" "$?" "--unused says what a command is for"
D="$(ls -d "$CLAUDE_CONFIG_DIR"/projects/*my-app)"; mkdir "$WORK/first"; mv "$D"/*.jsonl "$WORK/first/"
chats() { # one letter per message, 5 minutes apart, on each of the last two days
  rm -f "$D"/*.jsonl
  python3 - "$(printf '%s\n' "$D" | { command -v cygpath >/dev/null 2>&1 && cygpath -m -f - || cat; })" "$1" <<'PY'
import datetime, json, os, sys
folder, order = sys.argv[1:3]
noon = datetime.datetime.now().astimezone().replace(hour=12, minute=0, second=0, microsecond=0)
for day in (1, 2):
    for i, chat in enumerate(order):
        at = noon - datetime.timedelta(days=day) + datetime.timedelta(minutes=5 * i)
        row = {"type": "user", "uuid": "%d-%d" % (day, i), "timestamp": at.isoformat(), "message": {"content": "/acp-status"}}
        with open(os.path.join(folder, "%s%d.jsonl" % (chat, day)), "a", encoding="utf-8") as fh:
            fh.write(json.dumps(row) + "\n")
PY
}
chats ABAB; OUT="$(run)"
assert_contains "$OUT" "Use /acp-sessions when several chats are open" "interleaved chats"
assert_contains "$OUT" "at the same time on 2 days" "with evidence"
assert_not_contains "$OUT" "experimental" "installed: no install hint"
chats ABCABC; assert_contains "$(run)" "at the same time on 2 days" "three chats taking turns"
chats ABAB
mv "$P/agent/commands/acp.sessions.md" "$WORK/"
assert_contains "$(run)" "run the installer with --experimental" "not installed: says how to get it"
mv "$WORK/acp.sessions.md" "$P/agent/commands/"
chats AABBCC; assert_not_contains "$(run)" "/acp-sessions" "one chat after another is not parallel"
rm -f "$D"/*.jsonl; mv "$WORK/first/"*.jsonl "$D/"

print_test_header "A failure is never shown as zero use"
D="$(ls -d "$CLAUDE_CONFIG_DIR"/projects/*my-app)"
mkdir "$WORK/keep"; mv "$CLAUDE_CONFIG_DIR/projects/"* "$WORK/keep/"
OUT="$(run)"; assert_equals "3" "$?" "no history for this project: exit 3"
assert_contains "$OUT" "nothing was counted" "it says so"
mkdir -p "$D"; printf '{"kind":"SECRET new format","text":"/acp-plan"}\n' > "$D/x.jsonl"
OUT="$(run)"; assert_equals "3" "$?" "an unknown format: exit 3"
assert_not_contains "$OUT" "SECRET" "the error quotes nothing"
printf '{"type":"user","message":{"content":{"SECRET":1}},"timestamp":5}\n[1]\n' > "$D/x.jsonl"
OUT="$(run)"; assert_not_contains "$OUT" "SECRET\|Traceback" "odd rows do not leak or crash"

print_test_header "Wrong arguments, network and init"
run --days 0 >/dev/null; assert_equals "2" "$?" "--days 0"
run --bogus >/dev/null; assert_equals "2" "$?" "unknown flag"
assert_equals "0" "$(grep -cE 'curl|wget|urllib|socket|http\.' "$P/agent/scripts/acp.insights.sh" "$P/agent/scripts/acp.insights.py" | awk -F: '{ n += $NF } END { print n }')" "no network code"
INIT="$(cat "${PROJECT_ROOT}/agent/commands/acp.init.md")"
assert_contains "$INIT" "consent status" "init checks for an earlier answer"
assert_contains "$INIT" "Record only an answer the user gave" "init may not answer for the user"

print_suite_summary
