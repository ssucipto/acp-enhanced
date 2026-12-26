#!/usr/bin/env bash
# E2E: guards before a merge, release or deploy, and proof for high-risk areas (M104 tasks 471-474)

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
source "${PROJECT_ROOT}/tests/common.sh"

print_suite_header "acp.guard.sh (M104)"
WORK="$(mktemp -d)"; trap 'rm -rf "${WORK}"' EXIT
export HOME="${WORK}/home" GIT_CONFIG_NOSYSTEM=1; mkdir -p "${HOME}" "${WORK}/bin"
unset GITHUB_HEAD_REF
git config --global user.name test; git config --global user.email test@example.com; git config --global init.defaultBranch main

# A stand-in for gh: answers come from files.
cat > "${WORK}/bin/gh" <<'G'
#!/usr/bin/env bash
[ ! -f "$GH_FAKE/offline" ] || { echo "not logged in" >&2; exit 4; }
case "$*" in
  "pr view"*) cat "$GH_FAKE/pr" ;;
  *"--required"*) if [ -f "$GH_FAKE/required" ]; then cat "$GH_FAKE/required"; else echo "no required checks reported on the 'x' branch" >&2; exit 1; fi ;;
  "pr checks"*) cat "$GH_FAKE/checks" ;;
  *"after=NEXT"*) cat "$GH_FAKE/threads2" ;;
  "api graphql"*) cat "$GH_FAKE/threads" ;;
esac
G
chmod +x "${WORK}/bin/gh"; export GH_FAKE="${WORK}/gh" PATH="${WORK}/bin:${PATH}"; mkdir -p "${GH_FAKE}"

mkdir -p "${WORK}/p/agent/scripts" "${WORK}/p/agent/configurables" "${WORK}/p/agent/core" "${WORK}/p/pay" "${WORK}/p/tests"
cd "${WORK}/p" || exit 1
cp "${PROJECT_ROOT}"/agent/scripts/acp.{guard.sh,guard.py,python-compat.sh} agent/scripts/
printf 'project: demo\ngit_workflow:\n  default_working_branch: develop\n  production_branch: main\n' > agent/core/identity.yml
CONF=agent/configurables/guards.local.yml
guard() { OUT="$(bash agent/scripts/acp.guard.sh "$@" 2>&1)"; RC=$?; }
answer() { # EXIT TEXT NAME
  assert_equals "$1" "${RC}" "$3: exit $1"; assert_contains "${OUT}" "$2" "$3"
}

print_test_header "0: programs on Windows"
found() { # NAME : what would be started on Windows. The folders are arguments, so that Git Bash converts them.
  python3 -I -c 'import importlib.util as u,sys,os,pathlib
s=u.spec_from_file_location("g",sys.argv[1]); g=u.module_from_spec(s); s.loader.exec_module(g)
os.environ["PATH"]=os.pathsep.join(sys.argv[3:]); os.environ["ACP_BASH"]=os.path.join("git","bash")
sys.stdout.write(" ".join("/".join(pathlib.Path(p).parts[-2:]) for p in g.program(sys.argv[2],True)))' "${PROJECT_ROOT}/agent/scripts/acp.guard.py" "$1" "${WORK}/w1" "${WORK}/w2"
}
mkdir -p "${WORK}/w1" "${WORK}/w2"; : > "${WORK}/w2/bash.exe"; : > "${WORK}/w2/one.exe"; echo '#!/bin/sh' > "${WORK}/w1/two"; : > "${WORK}/w2/two.exe"; echo text > "${WORK}/w1/one"
assert_equals "git/bash" "$(found bash)" "the bash that runs the guard, not the first one Windows finds"
assert_equals "w2/one.exe" "$(found one)" "a program"
assert_equals "git/bash w1/two" "$(found two)" "a shell script that comes first, as in Git Bash"
assert_equals "none" "$(found none)" "a program that is not there"

print_test_header "1: open review comments"
echo '{"number":7,"url":"https://github.com/o/r/pull/7","headRefOid":"0123456789abcdef","state":"OPEN","isDraft":false}' > "${GH_FAKE}/pr"
threads() { printf '{"data":{"repository":{"pullRequest":{"reviewDecision":%s,"reviewThreads":{"pageInfo":{"hasNextPage":%s,"endCursor":"NEXT"},"nodes":[%s]}}}}}' "$1" "$2" "$3"; }
OPEN='{"isResolved":false,"isOutdated":false,"path":"pay/total.sh","line":3,"comments":{"nodes":[{"author":{"login":"ann"},"body":"Wrong\u001b[31m rounding"}]}}'
DONE='{"isResolved":true,"isOutdated":false,"path":"a","line":1,"comments":{"nodes":[]}}'
threads null false "${DONE}" > "${GH_FAKE}/threads"
guard review 7 --strict; answer 0 "review: PASSED" "resolved comments"
threads null true "${DONE}" > "${GH_FAKE}/threads"; threads null false "${OPEN}" > "${GH_FAKE}/threads2"
guard review --strict; answer 1 "pay/total.sh:3 by ann: Wrong" "an open comment on the second page"
guard review; answer 0 "BLOCKED (mode warn: a warning only)" "without --strict it only warns"
threads '"CHANGES_REQUESTED"' false "" > "${GH_FAKE}/threads"
guard review --strict; answer 1 "a reviewer asked for changes" "changes requested"
echo '{"data":{"repository":null}}' > "${GH_FAKE}/threads"
guard review --strict; answer 2 "review: NOT CHECKED" "an incomplete answer is not a pass"
guard review '7;x' --strict; answer 2 "not a pull request number" "a wrong number"

threads null false "${OPEN}" > "${GH_FAKE}/threads"; guard review --strict
assert_equals 0 "$(printf '%s' "${OUT}" | LC_ALL=C tr -d '\n' | LC_ALL=C grep -c '[[:cntrl:]]')" "control characters in a comment are removed"

print_test_header "2: before a merge"
threads null false "" > "${GH_FAKE}/threads"
echo '[{"name":"test","bucket":"pass"}]' > "${GH_FAKE}/required"
guard merge --strict; answer 0 "1 required check(s) passed on commit 01234567" "all passed"
echo '[{"name":"test","bucket":"fail"},{"name":"lint","bucket":"pending"}]' > "${GH_FAKE}/required"
guard merge --strict; answer 1 "required check not passed: test" "a failed check"
assert_contains "${OUT}" "still running: lint" "and one that is running"
echo '[{"name":"test","bucket":"skipping"}]' > "${GH_FAKE}/required"
guard merge --strict; answer 2 "was skipped" "only skipped checks"
rm "${GH_FAKE}/required"; echo '[]' > "${GH_FAKE}/checks"
guard merge --strict; answer 2 "no check ran" "no checks at all"
echo '[{"name":"test","bucket":"pass"}]' > "${GH_FAKE}/checks"
guard merge --strict; answer 0 "GitHub requires no check here" "passed, but not required"
touch "${GH_FAKE}/offline"; guard merge --strict; answer 2 "not logged in" "GitHub does not answer"; rm "${GH_FAKE}/offline"

print_test_header "3: settings"
printf 'mode: block\n' > "${CONF}"; touch "${GH_FAKE}/offline"
guard review; answer 2 "review: NOT CHECKED" "mode block uses the real exit code"
printf 'mode: warn\nstop_point: [merge]\n' > "${CONF}"
guard review; answer 2 "line 2: unknown setting 'stop_point'" "a misspelled setting is an error"
printf 'mode: off\n' > "${CONF}"; guard review; answer 0 "switched off" "mode off"
rm "${CONF}" "${GH_FAKE}/offline"; echo keep > tests/keep
git init -q; git checkout -q -b main; git add -A; git commit -qm start
cp "${PROJECT_ROOT}/agent/configurables/guards.local.template.yml" "${CONF}"; guard proof --base HEAD; assert_contains "${OUT}" "no high-risk areas" "the template is valid"
sed 's/^areas: \[\]//; s/^# \(areas:\)/\1/; s/^#\(   *[-a-z]\)/ \1/' "${PROJECT_ROOT}/agent/configurables/guards.local.template.yml" > "${CONF}"
guard proof --base HEAD; assert_contains "${OUT}" "touches no high-risk area" "so is its example"; rm "${CONF}"

print_test_header "4: stop points"
stops() { # COMMAND : prints the stop point, or nothing
  python3 -c 'import json,sys; print(json.dumps({"tool_input":{"command":sys.argv[1]}}))' "$1" | bash agent/scripts/acp.guard.sh hook 2>&1 \
    | python3 -c 'import json,sys
t=sys.stdin.read()
if t:
    h=json.loads(t)["hookSpecificOutput"]; assert h["permissionDecision"]=="ask" and h["hookEventName"]=="PreToolUse"; print(h["permissionDecisionReason"].split("\x27")[1])'
}
while IFS='|' read -r point command; do
  assert_equals "${point}" "$(stops "$(printf '%b' "${command}")")" "${point:-nothing}: ${command}"
done <<'T'
merge|gh pr merge 7 --merge
merge|cd x && GH_TOKEN=1 gh -R o/r pr merge 7
merge|git push origin HEAD:main
merge|git push origin main
merge|git push
merge|gh api -X PUT repos/o/r/pulls/7/merge
merge|bash -c "gh pr merge 7"
merge|echo "$(gh pr merge 7)"
release|gh release create v1.0
release|git push origin v1.2.3
release|git push --tags
release|npm publish --access public
force-push|git push -f origin feature/a
force-push|git push --force-with-lease
force-push|git -C ../x push origin +feature/a
force-push|git push origin --delete feature/a
force-push|git push origin :feature/a
force-push|sudo git push -uf origin a
deploy|npx eas submit -p ios
deploy|vercel --prod
|git push -u origin feature/a
|git status && git commit -m "gh pr merge later"
|echo gh pr merge
|gh pr view 7
|npm publish --dry-run
|cat > a.md <<E\\ngit push --force\\nE
|grep -rn "git push --force" docs
|git commit -m "it's unbalanced
T
assert_equals "merge" "$(stops 'bash <<E
gh pr merge 7
E')" "merge: a here-document that a shell runs"
printf 'stop_points: [deploy]\ndeploy_commands:\n  - "npm run ship"\n' > "${CONF}"
assert_equals "deploy" "$(stops 'npm run ship -- --fast')" "the project's own deploy command"
assert_equals "" "$(stops 'gh pr merge 7')" "a point that is switched off"
printf 'mode: off\n' > "${CONF}"; assert_equals "" "$(stops 'npm run ship')" "mode off"; rm "${CONF}"
# Python on Windows reads standard input in its own code page: the byte 0x81 has no meaning there
OUT="$(printf '{"tool_input":{"command":"gh pr merge 5 --subject \303\201rea"}}' | PYTHONIOENCODING=ascii bash agent/scripts/acp.guard.sh hook 2>&1)"
assert_contains "${OUT}" '"ask"' "a command with special characters is read"
assert_equals "a b c" "$(python3 -I -c 'import importlib.util as u,sys; s=u.spec_from_file_location("g","agent/scripts/acp.guard.py"); g=u.module_from_spec(s); s.loader.exec_module(g); print(g.plain("a\u2066b\u200b\ufeffc\n"))')" "hidden and direction-changing characters are not passed on"
grep -q 'json.load(sys.stdin)' agent/scripts/acp.guard.py; assert_false "the hook does not depend on the code page" "$?"
OUT="$(echo nonsense | bash agent/scripts/acp.guard.sh hook 2>&1)"; RC=$?; answer 1 "NOT CHECKED" "unreadable input does not block the session"

print_test_header "5: installing the hook"
mkdir -p .claude; printf '{"permissions":{"allow":["Bash(ls)"]},"hooks":{"PreToolUse":[{"matcher":"Edit","hooks":[{"type":"command","command":"mine"}]}]}}' > .claude/settings.json
before="$(cat .claude/settings.json)"
guard install-hook; assert_equals "${before}" "$(cat .claude/settings.json)" "only shows it at first"
guard install-hook --apply; assert_contains "$(cat .claude/settings.json)" "acp.guard.sh" "--apply adds it"
assert_contains "$(cat .claude/settings.json)" '"mine"' "beside the project's own hook"
guard install-hook --apply; assert_equals 1 "$(grep -c 'acp.guard.sh' .claude/settings.json)" "not twice"
guard remove-hook --apply
assert_equals "$(python3 -c 'import json,sys; print(json.loads(sys.argv[1]))' "${before}")" "$(python3 -c 'import json; print(json.load(open(".claude/settings.json")))')" "removing it leaves the rest as it was"
echo '{ // comment' > .claude/settings.json; guard install-hook --apply; answer 2 "nothing was changed" "a file it cannot read"
rm -r .claude

print_test_header "6: proof for a high-risk area"
printf 'echo $(( $1 + $2 + 1 ))\n' > pay/total.sh; echo ok > other.txt
printf 'mode: block\nareas:\n  - id: payments\n    paths: ["pay/**"]\n    tests: ["tests/*.sh"]\n    test: "for t in {tests}; do bash $t; done"\n' > "${CONF}"
git add -A; git commit -qm base; BASE="$(git rev-parse HEAD)"
change() { git checkout -q -B "$1" "${BASE}"; }
commit() { git add -A; git commit -qm "$1"; }
proof() { guard proof --base "${BASE}" "$@"; }
GOOD='test "$(bash pay/total.sh 1 2)" = 3'

change feature/none; echo x >> other.txt; commit "feat: other"; proof; answer 0 "touches no high-risk area" "a change elsewhere"
change fix/a; printf 'echo $(( $1 + $2 ))\n' > pay/total.sh; commit "fix: total"; proof; answer 1 "no test was added" "a fix without a test"
echo "${GOOD}" > tests/total.sh; commit "test: total"; proof; answer 0 "the tests fail on the old code (exit 1)" "a fix with a real test"
assert_equals "1" "$(git worktree list | wc -l | tr -d ' ')" "the temporary copy is gone"
assert_equals "" "$(git status --porcelain)" "and the project is unchanged"
echo 'true' > tests/total.sh; commit "test: weaker"; proof; answer 1 "also pass on the old code" "a test that shows nothing"
echo 'false' > tests/total.sh; commit "test: broken"; proof; answer 1 "fail on the new code" "a test that fails"
change feature/b; echo '# faster' >> pay/total.sh; echo true > tests/total.sh; commit "feat: faster"; proof; answer 0 "not marked as a bug fix" "a new feature"
proof --fix; answer 1 "also pass on the old code" "--fix asks for the full proof"
change fix/new-file; printf 'echo $(( $1 + $2 ))\n' > pay/sum.sh; echo 'test "$(bash pay/sum.sh 1 2)" = 3' > tests/sum.sh; commit "fix: add sum"; proof
answer 0 "the tests fail on the old code" "a file that is new is absent in the old code"

change fix/left; printf 'echo $(( $1 + $2 ))\n' > pay/total.sh; echo '[ -f built ] || cp pay/total.sh built; test "$(bash built 1 2)" = 3' > tests/total.sh; commit "fix: total"; proof
answer 0 "the tests fail on the old code" "files made by the first run are not used again"
mkdir bad; printf '#!/bin/sh\ncase "$*" in *" worktree add "*) exit 0 ;; esac\nexec "%s" "$@"\n' "$(command -v git)" > bad/git; chmod +x bad/git; mv bad "${WORK}/bad"
OUT="$(PATH="${WORK}/bad:${PATH}" bash agent/scripts/acp.guard.sh proof --base "${BASE}" 2>&1)"; RC=$?; answer 2 "NOT CHECKED" "an unexpected error is not an answer"

print_test_header "7: what cannot be checked is not a pass"
change fix/off; printf 'mode: off\n' > "${CONF}"; echo '#' >> pay/total.sh; commit "fix: sneaky"; proof; answer 1 "no test was added" "a change cannot switch the guards off for itself"
git checkout -q -B fix/weaken "${BASE}"; sed 's/ - id: payments/ - id: other/; s/pay\/\*\*/none\/**/' "${CONF}" > c && mv c "${CONF}"; echo '#' >> pay/total.sh; commit "fix: weaken"; proof
answer 1 "the version before the change was used" "a change cannot take its own area out"
git checkout -q main 2>/dev/null; git reset -q --hard "${BASE}"
sed 's/test: .*/setup: "false"\n    test: "true"/' "${CONF}" | awk '{ gsub(/\\n/, "\n"); print }' > c && mv c "${CONF}"; commit "chore: setup"; BASE="$(git rev-parse HEAD)"
change fix/s; echo '#' >> pay/total.sh; echo true > tests/a.sh; commit "fix: s"; proof; answer 2 "the setup command failed" "the setup fails"
git checkout -q main; sed 's/setup: .*/timeout: 1/; s/test: "true"/test: "sleep 20"/' "${CONF}" > c && mv c "${CONF}"; commit "chore: slow"; BASE="$(git rev-parse HEAD)"
change fix/t; echo '#' >> pay/total.sh; echo true > tests/a.sh; commit "fix: t"; proof; answer 2 "no result within 1 seconds" "a test that never ends"
git checkout -q main; grep -v 'test: "' "${CONF}" > c; mv c "${CONF}"; commit "chore: none"; BASE="$(git rev-parse HEAD)"
change fix/u; echo '#' >> pay/total.sh; echo true > tests/a.sh; commit "fix: u"; proof; answer 2 "no test command" "no test command"

print_test_header "8: tested on exactly this commit"
guard tested --strict; answer 2 "has not passed here yet" "never ran"
echo "$(git rev-parse HEAD) fast" > "$(git rev-parse --git-path acp-ci-passed)"
guard tested --strict; answer 0 "passed on" "this commit"
echo '#' >> other.txt; guard tested --strict; answer 1 "uncommitted" "uncommitted files"
commit more; guard tested --strict; answer 1 "Run it again" "an older commit"
print_suite_summary
