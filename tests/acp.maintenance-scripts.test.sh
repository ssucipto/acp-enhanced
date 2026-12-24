#!/usr/bin/env bash
# Scripts that had no tests of their own: marker backfill, branch protection setup, gitleaks helper,
# package.yaml validator, atomic write, Copilot and OpenCode wrapper sync, commit provenance.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
source "${PROJECT_ROOT}/tests/common.sh"
S="${PROJECT_ROOT}/agent/scripts"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
export HOME="$WORK/home"; mkdir -p "$HOME"
# A minimal PATH folder for stand-in tools.
BIN="$WORK/bin"; mkdir -p "$BIN"

print_suite_header "Maintenance scripts"

print_test_header "wrapper sync: unusual command descriptions"
mkdir "$WORK/cmds"
printf '# C\r\n**Purpose**: say "hi" & \\1 $HOME `x`  \t\r\nb\n' > "$WORK/cmds/acp.odd-one.md"
printf 'no purpose' > "$WORK/cmds/git.none.md"
for x in claude-commands cursor-commands github-prompts opencode-commands; do
  O="$WORK/out-$x"; ACP_SYNC_CMD_DIR="$WORK/cmds" ACP_SYNC_OUT_DIR="$O" bash "$S/acp.$x-sync.sh" >/dev/null
  assert_equals 'description: "say \"hi\" & \1 $HOME `x`"' "$(grep -h '^description' "$O"/acp-odd-one.*)" "$x: quotes escaped, the rest unchanged"
  assert_equals 'description: "ACP Enhanced command"' "$(grep -h '^description' "$O"/git-none.*)" "$x: default description"
done

print_test_header "atomic-write"
printf 'one\n' | bash "$S/acp.atomic-write.sh" "$WORK/deep/dir/f.txt"
assert_equals "one" "$(cat "$WORK/deep/dir/f.txt")" "writes stdin and creates the folder"
printf 'two\n' > "$WORK/src.txt"
bash "$S/acp.atomic-write.sh" "$WORK/deep/dir/f.txt" "$WORK/src.txt"
assert_equals "two" "$(cat "$WORK/deep/dir/f.txt")" "replaces from a source file"
bash "$S/acp.atomic-write.sh" "$WORK/deep/dir/f.txt" "$WORK/missing.txt" >/dev/null 2>&1
assert_true "a missing source fails" "$([ $? -ne 0 ] && echo 0 || echo 1)"
assert_equals "two" "$(cat "$WORK/deep/dir/f.txt")" "a failed write keeps the old content"
assert_equals "f.txt" "$(ls -A "$WORK/deep/dir")" "no temporary file is left behind"
bash "$S/acp.atomic-write.sh" >/dev/null 2>&1
assert_equals "2" "$?" "no arguments is a usage error"

print_test_header "backfill-markers"
B="$WORK/bf"; mkdir -p "$B/agent/scripts" "$B/agent/tasks/milestone-1-x" "$B/agent/design" "$B/agent/patterns"
cp "$S/acp.backfill-markers.sh" "$B/agent/scripts/"
T="$B/agent/tasks/milestone-1-x/task-1.md"
printf '# Task One\n\n**Status**: Complete\n**Last Updated**: 2026-01-02\n\n## Overview\nDo it.\n\nBody text\n' > "$T"
printf '# Design A\n\n**Concept**: A small thing\n**Status**: Proposal\n\nBody\n' > "$B/agent/design/local.a.md"
printf '# Pattern\n\nBody\n' > "$B/agent/patterns/local.p.md"
printf '# Template\n' > "$B/agent/design/design.template.md"
cp "$T" "$WORK/before.md"
bash "$B/agent/scripts/acp.backfill-markers.sh" --dry-run >/dev/null 2>&1
assert_equals "0" "$?" "dry run succeeds"
assert_true "dry run changes nothing" "$(cmp -s "$T" "$WORK/before.md"; echo $?)"
OUT="$(bash "$B/agent/scripts/acp.backfill-markers.sh" 2>&1)"; RC=$?
assert_equals "0" "$RC" "live run succeeds"
assert_contains "$OUT" "Added=3" "three files marked"
for f in "$T" "$B/agent/design/local.a.md" "$B/agent/patterns/local.p.md"; do
  assert_equals "1 1" "$(grep -c '^<!-- @acp\.meta\.' "$f") $(grep -c '^@acp\.meta\.end -->$' "$f")" "$(basename "$f") has one complete marker"
done
assert_contains "$(cat "$T")" "milestone: M1" "milestone comes from the folder"
assert_contains "$(cat "$T")" "status: completed" "status is mapped"
assert_contains "$(cat "$T")" "updated: 2026-01-02" "date is kept"
assert_contains "$(cat "$T")" "Body text" "body is kept"
assert_contains "$(cat "$B/agent/design/local.a.md")" "description: A small thing" "concept becomes the description"
assert_not_contains "$(cat "$B/agent/design/design.template.md")" "acp.meta" "templates are skipped"
assert_contains "$(bash "$B/agent/scripts/acp.backfill-markers.sh" 2>&1)" "Added=0" "a second run adds nothing"

print_test_header "branch-protection-setup (stand-in gh, no network)"
cat > "$BIN/gh" <<'GH'
#!/usr/bin/env bash
if [ "$1 $2" = "repo view" ]; then echo "owner/repo"; exit 0; fi
echo "$*" >> "$GH_LOG"
cat >> "$GH_LOG"
exit "${GH_RC:-0}"
GH
chmod +x "$BIN/gh"; export GH_LOG="$WORK/gh.log"; : > "$GH_LOG"
OUT="$(PATH="$BIN:$PATH" bash "$S/acp.branch-protection-setup.sh" --dry-run 2>&1)"
assert_contains "$OUT" "would protect branch mainline on owner/repo" "dry run names the branch"
assert_equals "" "$(cat "$GH_LOG")" "dry run sends nothing"
PATH="$BIN:$PATH" bash "$S/acp.branch-protection-setup.sh" >/dev/null 2>&1
assert_equals "0" "$?" "applies both branches"
assert_contains "$(cat "$GH_LOG")" "/repos/owner/repo/branches/mainline/protection" "mainline request"
assert_contains "$(cat "$GH_LOG")" "/repos/owner/repo/branches/develop/protection" "develop request"
GH_RC=1 PATH="$BIN:$PATH" bash "$S/acp.branch-protection-setup.sh" >/dev/null 2>&1
assert_equals "1" "$?" "a refused request fails"
bash "$S/acp.branch-protection-setup.sh" --nope >/dev/null 2>&1
assert_equals "2" "$?" "unknown option is a usage error"

print_test_header "gitleaks helper"
G="$WORK/gl"; mkdir -p "$G/agent/preferences"; ( cd "$G" && git init -q )
gl() { ( cd "$G" && PATH="$1" bash "$S/acp.gitleaks.sh" "$2" 2>&1 ); }
CLEAN="/usr/bin:/bin:/usr/sbin:/sbin:$(dirname "$(command -v python3)"):$(dirname "$(command -v git)")"
if ! PATH="$CLEAN" command -v gitleaks >/dev/null 2>&1; then
  assert_equals "unavailable" "$(gl "$CLEAN" available)" "reports a missing tool"
  assert_equals "inactive" "$(gl "$CLEAN" active)" "a missing tool is inactive"
fi
printf '#!/bin/sh\nexit 0\n' > "$BIN/gitleaks"; chmod +x "$BIN/gitleaks"
assert_equals "active" "$(gl "$BIN:$CLEAN" active)" "an installed tool is active by default"
gl "$CLEAN" bogus >/dev/null 2>&1
assert_equals "2" "$?" "unknown action is a usage error"

print_test_header "yaml-validate"
pkg() { cat > "$WORK/package.yaml" <<Y
name: $1
version: $2
description: A package used by the tests
author: Someone
license: MIT
repository: $3
contents:
  commands: []
Y
bash "$S/acp.yaml-validate.sh" "$WORK/package.yaml" > "$WORK/yv.log" 2>&1; }
pkg my-pack 1.2.3 https://example.com/x.git
assert_equals "0" "$?" "a valid file passes"
pkg My_Pack 1.2.3 https://example.com/x.git
assert_equals "1" "$?" "a bad name fails"
pkg core 1.2.3 https://example.com/x.git
assert_contains "$(cat "$WORK/yv.log")" "reserved" "a reserved name is explained"
pkg my-pack 1.2 https://example.com/x.git
assert_contains "$(cat "$WORK/yv.log")" "X.Y.Z" "a bad version is explained"
pkg my-pack 1.2.3 https://example.com/x
assert_contains "$(cat "$WORK/yv.log")" "ending with .git" "a bad repository is explained"
printf 'name: my-pack\n' > "$WORK/package.yaml"
OUT="$(bash "$S/acp.yaml-validate.sh" "$WORK/package.yaml" 2>&1)"; RC=$?
assert_equals "1" "$RC" "missing fields fail"
for f in version description author license repository contents; do assert_contains "$OUT" "'$f'" "names missing $f"; done
bash "$S/acp.yaml-validate.sh" "$WORK/none.yaml" >/dev/null 2>&1
assert_equals "1" "$?" "a missing file fails"

print_test_header "Copilot and OpenCode wrappers"
sync_check() { # script ext committed-dir
  local out="$WORK/sync-$1" cmds="$WORK/cmds" f drift
  ACP_SYNC_OUT_DIR="$out" bash "$S/$1" >/dev/null 2>&1
  assert_equals "0" "$?" "$1 runs"
  drift="$(for f in "$out"/*; do cmp -s "$f" "${PROJECT_ROOT}/$3/$(basename "$f")" || basename "$f"; done)"
  assert_equals "" "$drift" "committed $3 matches the generator"
  assert_equals "$(ls "${PROJECT_ROOT}/agent/commands" | grep -cE '^(acp|git)\..*\.md$')" "$(ls "$out" | grep -cE '^(acp|git)-')" "$1 writes one file per command"
  mkdir -p "$cmds"; printf '**Purpose**: Say "hi"\n' > "$cmds/local.foo.md"; printf '**Purpose**: Demo\n' > "$cmds/acp.demo.md"; printf '**Purpose**: G\n' > "$cmds/git.demo.md"
  ACP_SYNC_CMD_DIR="$cmds" ACP_SYNC_OUT_DIR="$out-l" bash "$S/$1" >/dev/null 2>&1
  assert_contains "$(cat "$out-l/local-foo$2")" 'Say \\"hi\\"' "quotes are escaped"
  printf 'MINE\n' > "$out-l/local-foo$2"
  ACP_SYNC_CMD_DIR="$cmds" ACP_SYNC_OUT_DIR="$out-l" bash "$S/$1" >/dev/null 2>&1
  assert_equals "MINE" "$(cat "$out-l/local-foo$2")" "an edited local wrapper is kept"
}
# Covers acp.github-prompts-sync.sh and acp.opencode-commands-sync.sh
sync_check acp.github-prompts-sync.sh .prompt.md .github/prompts
sync_check acp.opencode-commands-sync.sh .md .opencode/commands

print_test_header "git-provenance rules (IG-33 to IG-37)"
P="$WORK/gp"; mkdir -p "$P/agent/routing/tasks"
cp -R "${PROJECT_ROOT}/agent/scripts" "${PROJECT_ROOT}/agent/core" "$P/agent/"
printf 'team_members:\n  - "dev@example.com"\n  - plain@example.com\n' > "$P/agent/core/identity.yml"
c() { local who="$1"; shift; git -C "$P" add -A; git -C "$P" -c user.name=t -c user.email="$who" -c commit.gpgsign=false commit -q "$@"; }
git -C "$P" init -q; c dev@example.com -m "task-1 first commit"
scan() { bash "$P/agent/scripts/acp.git-provenance.sh" --since 1 2>&1; }
assert_contains "$(scan)" "No findings" "a commit by a team member with a task ID is clean"
echo 1 > "$P/n.txt"; c plain@example.com -m "task-1 more"
assert_contains "$(scan)" "No findings" "an unquoted member matches too"
cp "$P/agent/core/identity.yml" "$WORK/identity.keep"
printf 'project: x\n' > "$P/agent/core/identity.yml"
assert_contains "$(scan)" "IG-37: skipped" "without a list the check says that it is skipped"
printf 'team_members:\n  - plain@example.com\n' > "$P/agent/team.local.yml"
assert_not_contains "$(scan)" "IG-37" "the ignored local list works"
printf 'team_members:\n  - other@example.com\n' > "$P/agent/team.local.yml"
assert_contains "$(scan)" "plain@example.com not in team_members" "and it is really used"
rm "$P/agent/team.local.yml"; cp "$WORK/identity.keep" "$P/agent/core/identity.yml"
printf 'x' > "$P/a.png"; printf 'y' > "$P/b.png"; c stranger@example.com -m "add pictures"
OUT="$(scan)"
assert_contains "$OUT" "stranger@example.com not in team_members" "IG-37 unknown author"
assert_contains "$OUT" "a.png IG-36" "IG-36 first binary"
assert_contains "$OUT" "b.png IG-36" "IG-36 second binary in the same commit"
printf 'z' > "$P/c.png"; c dev@example.com -m "document the logo"
assert_not_contains "$(scan)" "IG-36" "a documented binary is fine"
echo "# x" >> "$P/agent/core/constraints.yml"; c dev@example.com -m "tweak"
assert_contains "$(scan)" "IG-34" "IG-34 core file without a task ID"
i=0; while [ "$i" -lt 220 ]; do echo "line $i"; i=$((i + 1)); done > "$P/agent/core/big.txt"; c dev@example.com -m "big change"
assert_contains "$(scan)" "IG-33" "IG-33 large change without a task ID"
echo "line" >> "$P/agent/core/big.txt"; j=0; while [ "$j" -lt 220 ]; do echo "more $j"; j=$((j + 1)); done >> "$P/agent/core/big.txt"; echo "# z" >> "$P/agent/core/constraints.yml"
c dev@example.com -m "another big change" -m "task-3: the ID is in the body"
assert_not_contains "$(scan)" "IG-3[34]" "a task ID in the message body counts"
echo '{"dependencies":{}}' > "$P/package.json"; c dev@example.com -m "add a dependency" -m "task-4: in the body"
assert_not_contains "$(bash "$P/agent/scripts/acp.dependency-diff.sh" 2>&1)" "$(git -C "$P" rev-parse --short=7 HEAD) without task ID" "IG-32 reads the message body too"
printf -- '---\nid: route-7\nfiles_affected:\n  - agent/scripts/\n---\n' > "$P/agent/routing/tasks/route-7.md"; c dev@example.com -m "task-2 add route"
echo x > "$P/agent/other.md"; echo "# y" >> "$P/agent/scripts/acp.pr.sh"; c dev@example.com -m "route-7 change"
OUT="$(scan)"
assert_contains "$OUT" "agent/other.md IG-35" "IG-35 file outside the route"
assert_not_contains "$OUT" "acp.pr.sh IG-35" "a declared file is fine"

print_suite_summary
