#!/usr/bin/env bash
# M102 (audit 163): a new project is ready to use, a second setup run restores missing
# files, /acp-review checks the project and not ACP, and teams can share handoffs.
# No set -e: a failed check is counted, not fatal.

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
. "$ROOT/tests/common.sh"
W="$(mktemp -d)"; W="$(cd "$W" && pwd -P)"
trap 'rm -rf "$W"' EXIT
export HOME="$W/home"; mkdir -p "$HOME"
export GIT_CONFIG_NOSYSTEM=1 ACP_UPSTREAM_ROOT="$ROOT" ACP_SELF_REPO=false

run() { bash "$@" </dev/null 2>&1; }
yes_if() { if "$@" >/dev/null 2>&1; then echo yes; else echo no; fi; }
value() { bash -c '. "$1"; yaml_get "$2" "$3"' _ "$ROOT/agent/scripts/acp.yaml-parser.sh" "$1" "$2" 2>&1; }
# commits nothing, only asks Git which of the files it would share
shared() { git check-ignore -q "$1" && echo no || echo yes; }

# --- a new project ------------------------------------------------------------------
mkdir "$W/my shop" && cd "$W/my shop" && git init -q || exit 1
log="$(run "$ROOT/scripts/acp-bootstrap.sh" --yes)"; assert_equals 0 "$?" "setup succeeds"
P="agent/progress.yaml"
assert_equals "my shop" "$(value "$P" project.name)" "the plan has the project's name"
assert_equals "$(date +%Y-%m-%d)" "$(value "$P" project.started)" "the plan has today's date"
assert_equals not_started "$(value "$P" milestones.M1.status)" "milestones are a map, as in the schema"
assert_equals 0 "$(value "$P" milestones.M1.priority)" "the milestone has the priority the dashboard needs"
assert_contains "$(cat agent/core/identity.yml)" "# git_workflow:" "identity.yml has the block the message mentions"
assert_equals yes "$(yes_if cmp agent/core/identity.yml "$ROOT/agent/core/identity.template.yml")" "both identity templates are the same"
sed 's/^# \(git_workflow:\)/\1/; s/^#\(   *[a-z_]*branch\)/ \1/' agent/core/identity.yml > "$W/id.yml"
assert_equals develop "$(value "$W/id.yml" git_workflow.default_working_branch)" "the block works without the #"
assert_contains "$log" "  Claude Code" "the message names a tool that has commands"
assert_equals no "$(yes_if grep -qx '  GitHub Copilot' <<< "$log")" "the message does not claim Copilot commands"
assert_contains "$log" "--generate-prompts" "the message says how to get Copilot commands"
assert_equals yes "$(yes_if test -f agent/templates/stakeholder-report.template.md)" "templates that commands use are installed"
assert_equals yes "$(yes_if grep -q 'total_max_tokens: 5000' agent/core/constraints.yml)" "context budget in constraints.yml"
assert_equals "" "$(grep -rlE '2,?800' AGENTS.md agent/core)" "no second context budget"

# --- what Git shares ----------------------------------------------------------------
assert_equals yes "$(shared agent/reports/handoff-human-x-2026-01-01.md)" "handoffs are shared"
assert_equals no "$(shared agent/reports/HANDOFF-LATEST.md)" "the copy of the last handoff is not"
assert_equals no "$(shared agent/reports/audit-1.md)" "reports stay local"
assert_equals yes "$(shared agent/preferences/acp.default.yaml)" "project preferences are shared"
assert_equals no "$(shared agent/preferences/acp.mine.yaml)" "other preference files stay local"
assert_equals no "$(shared agent/core/team.local.yml)" "personal addresses stay local"
assert_equals yes "$(shared agent/progress.yaml)" "the plan is shared"

# --- run the slow parts side by side, each in its own copy ---------------------------
cp -R . "$W/again"; cp -R . "$W/update"; cp -R . "$W/review"
(
  cd "$W/again" || exit 1
  run "$ROOT/scripts/acp-bootstrap.sh" --yes > "$W/again1.log"
  printf 'project:\n  name: kept\n' > "$P"
  rm agent/commands/acp.plan.md agent/scripts/acp.unicode-scan.sh
  run "$ROOT/scripts/acp-bootstrap.sh" --yes > "$W/again2.log"; echo "$?" > "$W/again.rc"
) &
(
  cd "$W/update" || exit 1
  awk '/TODO: Add 2-3/ { print "A shop.\n\n"; next } { print }' AGENTS.md > a.md && mv a.md AGENTS.md
  cp AGENTS.md "$W/before.md"
  awk '{ sub(/tokens: 500$/, "tokens: 300"); sub(/tokens: 1000$/, "tokens: 500"); sub(/tokens: 3500$/, "tokens: 2000"); sub(/tokens: 5000$/, "tokens: 2800"); print }' \
    agent/core/constraints.yml > c.yml && mv c.yml agent/core/constraints.yml
  printf 'reports/\npreferences/*\n' > agent/.gitignore; cp agent/.gitignore "$W/ignore"; rm "$P"
  run agent/scripts/acp.version-update.sh --diff > "$W/diff.log"
  test -e "$P"; echo "$?" > "$W/diff.rc"
  run agent/scripts/acp.version-update.sh --yes > "$W/update.log"
) &
(
  cd "$W/review" || exit 1
  mkdir app; printf 'try { a() } catch (e) {}\n' > app/a.js
  run agent/scripts/acp.review-scan.sh > "$W/default.log"
  mkdir src; cp app/a.js src/b.js
  run agent/scripts/acp.review-scan.sh > "$W/src.log"
  # A dot means everything; a small project keeps this quick.
  find agent -name '*.md' ! -name 'acp.init.md' -delete; find agent -name '*.sh' ! -name 'acp.review*' ! -name 'acp.integrity-output.sh' \
    ! -name 'acp.gitleaks.sh' ! -name 'acp.dupehound.sh' ! -name 'acp.psscriptanalyzer.sh' ! -name 'acp.common.sh' ! -name 'acp.entropy-scan.sh' ! -name 'acp.py*' ! -name 'acp.pref*' ! -name 'acp.yaml*' -delete
  cp app/a.js agent/scripts/x.js
  run agent/scripts/acp.review-scan.sh . > "$W/dot.log"
) &
wait

# --- a second run -------------------------------------------------------------------
assert_contains "$(cat "$W/again1.log")" "already installed" "a complete installation is left alone"
assert_equals 0 "$(cat "$W/again.rc")" "the second run succeeds"
assert_contains "$(cat "$W/again2.log")" "agent/commands/acp.plan.md" "it names the missing command"
assert_contains "$(cat "$W/again2.log")" "agent/scripts/acp.unicode-scan.sh" "it names the missing script"
assert_equals yes "$(yes_if test -f "$W/again/agent/commands/acp.plan.md")" "the command is back"
assert_equals yes "$(yes_if test -f "$W/again/agent/scripts/acp.unicode-scan.sh")" "the script is back"
assert_equals kept "$(value "$W/again/$P" project.name)" "the plan is untouched"

# --- updates ------------------------------------------------------------------------
assert_equals 1 "$(cat "$W/diff.rc")" "--diff creates nothing"
assert_equals yes "$(yes_if grep -q 'would create: agent/progress.yaml' "$W/diff.log")" "--diff announces the plan file"
assert_equals yes "$(yes_if cmp "$W/update/AGENTS.md" "$W/before.md")" "an update keeps AGENTS.md byte for byte"
assert_equals yes "$(yes_if cmp "$W/update/agent/.gitignore" "$W/ignore")" "an update does not make private files public"
assert_equals yes "$(yes_if grep -q 'not shared through Git' "$W/update.log")" "it says how to share them"
assert_equals yes "$(yes_if test -f "$W/update/$P")" "an update creates a missing plan"
assert_equals yes "$(yes_if cmp "$W/update/agent/core/constraints.yml" "$W/again/agent/core/constraints.yml")" "old default limits become the current ones"
mkdir -p "$W/own/agent/core"; printf '  layer1_max_tokens: 300\n  total_max_tokens: 2800\n  layer2_max_tokens: 400\n' > "$W/own/agent/core/constraints.yml"; cp "$W/own/agent/core/constraints.yml" "$W/own.yml"
(cd "$W/own" && bash -c '. "$1"; acp_sync_consumer_core' _ "$ROOT/agent/scripts/acp.common.sh" >/dev/null 2>&1)
assert_equals yes "$(yes_if cmp "$W/own/agent/core/constraints.yml" "$W/own.yml")" "a project's own limits stay"
echo '# handoff- files stay local' >> "$W/update/agent/.gitignore"
assert_equals "" "$(bash -c '. "$1"; acp_create_agent_gitignore "$2"' _ "$ROOT/agent/scripts/acp.common.sh" "$W/update" 2>&1)" "the reminder can be turned off"

# --- names YAML could misread -------------------------------------------------------
for name in true "2048" "a # c" "it's"; do
  mkdir -p "$W/n/$name/agent"
  bash -c '. "$1"; acp_create_progress "$2"' _ "$ROOT/agent/scripts/acp.common.sh" "$W/n/$name" >/dev/null 2>&1
  assert_equals "\"$name\"" "$(sed -n 's/^  name: //p' "$W/n/$name/$P" | head -1)" "project name: $name"
done

# Windows allows no colon in a folder name, so this one comes from identity.yml.
mkdir -p "$W/n/colon/agent/core"; echo "project: 'Shop: Berlin'  # ours" > "$W/n/colon/agent/core/identity.yml"
bash -c '. "$1"; acp_create_progress "$2"' _ "$ROOT/agent/scripts/acp.common.sh" "$W/n/colon" >/dev/null 2>&1
assert_equals '"Shop: Berlin"' "$(sed -n 's/^  name: //p' "$W/n/colon/$P" | head -1)" "project name from identity.yml"

# --- the default of /acp-review -----------------------------------------------------
assert_equals yes "$(yes_if grep -q 'app/a.js' "$W/default.log")" "without src/, the project's code is checked"
assert_equals "" "$(grep -oE '(^|[ :/])(agent/[a-z]+|\.claude|\.cursor|\.opencode)/[^ ]*' "$W/default.log" | head -3)" "ACP's own files are not"
assert_equals yes "$(yes_if grep -q 'agent/scripts/x.js' "$W/dot.log")" "a dot still checks everything"
assert_equals yes "$(yes_if grep -q 'src/b.js' "$W/src.log")" "with src/, that folder is checked"
assert_equals no "$(yes_if grep -q 'app/a.js' "$W/src.log")" "and nothing else"

# --- a package's file names are data, not commands -----------------------------------
# Bash 4.1 and later ran the command; the Bash 3.2 of macOS stopped with an error.
mkdir -p "$W/pkg/agent/files" "$W/pkg/agent/commands" "$W/names" && cd "$W/pkg" || exit 1
git init -q && printf 'name: demo\nversion: 1.0.0\ncontents:\n  commands:\n    - name: demo.x.md\n      version: 1.0.0\n' > package.yaml
printf '# x\n> **🤖 Agent Directive**: x\n' > agent/commands/demo.x.md; printf 'x\n' > 'agent/files/y[$(echo${IFS}1>PWNED)]'
git add -A && git -c user.name=t -c user.email=t@example.com commit -qm x
cd "$W/again" || exit 1
printf 'y\ny\n' | bash agent/scripts/acp.package-install.sh --yes --repo "file://$W/pkg" > "$W/pkg.log" 2>&1
assert_equals yes "$(yes_if test -f agent/commands/demo.x.md)" "the package is installed"
assert_equals "" "$(find "$W" -name PWNED)" "a file name does not run a command"
printf 'x\n' > "$W/pkg/agent/files/two words.txt"; cp agent/manifest.yaml "$W/manifest"
(cd "$W/pkg" && git add -A && git -c user.name=t -c user.email=t@example.com commit -qm y)
bash agent/scripts/acp.package-install.sh --yes --repo "file://$W/pkg" > "$W/pkg2.log" 2>&1 </dev/null
assert_equals "1 yes" "$? $(yes_if grep -q 'two words.txt' "$W/pkg2.log")" "a name with a space is refused by name"
assert_equals yes "$(yes_if cmp agent/manifest.yaml "$W/manifest")" "before anything is changed"
for sh in /bin/bash bash; do
  # shellcheck disable=SC2016 # the inner shell expands these
  assert_equals "1|2|3|no" "$("$sh" -c "$(sed -n '/^_aenc()/,/^_ahas()/p' "$ROOT/agent/scripts/acp.package-install.sh")"'
    _aset T "a/b-c.md" 1; _aset T "a_b" 2; _aset T "é[\$(x)]" 3
    printf "%s|%s|%s|" "$(_aget T a/b-c.md)" "$(_aget T a_b)" "$(_aget T "é[\$(x)]")"; _ahas T none || echo no' 2>&1)" "names are stored exactly ($sh)"
done
cd "$W/my shop" || exit 1

# --- every frequency the schema allows has a next date -------------------------------
mkdir -p "$W/due/agent/scripts"; cp "$ROOT"/agent/scripts/acp.{recurring-complete,common,yaml-parser,python-compat}.sh "$W/due/agent/scripts/"
for pair in daily:2026-01-02 weekly:2026-01-08 biweekly:2026-01-15 monthly:2026-01-31 quarterly:2026-04-02 annually:2027-01-01; do
  printf 'recurring_tasks:\n  - id: t\n    frequency: %s\n    last_run: null\n    next_due: null\n' "${pair%%:*}" > "$W/due/$P"
  (cd "$W/due" && run agent/scripts/acp.recurring-complete.sh --id t --date 2026-01-01) > "$W/due.log"
  assert_contains "$(cat "$W/due/$P")" "next_due: '${pair#*:}'" "next date: ${pair%%:*}"
done

# --- commands say what is not installed ---------------------------------------------
assert_equals no "$(yes_if test -e scripts/acp-dispatch.ts)" "dispatch is not part of an installation"
assert_contains "$(cat agent/commands/acp.dispatch.md)" "Dispatch is not installed in this project" "/acp-dispatch says so"
assert_contains "$(cat agent/commands/acp.validate.md)" "skipped (not installed)" "/acp-validate says so"
assert_equals no "$(yes_if grep -q 'Read all design documents' agent/commands/acp.init.md)" "/acp-init reads what the work needs"

print_test_summary
[ "${TESTS_FAILED:-0}" -eq 0 ]
