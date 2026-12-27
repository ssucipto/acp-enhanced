#!/usr/bin/env bash
# A new project gets everything its commands need, and an update adds nothing nobody chose.
# Also: packages whose package.yaml has values in quotes. Offline.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
source "${PROJECT_ROOT}/tests/common.sh"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
export HOME="$WORK/home" ACP_UPSTREAM_ROOT="$PROJECT_ROOT" GIT_CONFIG_NOSYSTEM=1
mkdir -p "$HOME" "$WORK/p"
git config --global user.name t; git config --global user.email t@example.com; git config --global init.defaultBranch main

print_suite_header "A complete installation"

P="$WORK/p"; cd "$P" && git init -q
bash "$PROJECT_ROOT/agent/scripts/acp.install.sh" --yes > "$WORK/install.log" 2>&1
assert_equals "0" "$?" "the installer succeeds"

print_test_header "Files the commands need"
missing=""
for s in $(grep -h '^\*\*Scripts\*\*' agent/commands/*.md | grep -oE '[a-z][a-z.-]+\.(sh|py|ps1)' | sort -u); do
  [ -f "agent/scripts/$s" ] || missing="$missing $s"
done
assert_equals "" "$missing" "every script a command names is installed"
missing=""
for s in $(grep -hoE 'SCRIPT_DIR\}?/acp\.[a-z.-]+\.(sh|py|ps1)' agent/scripts/*.sh | sed 's|.*/||' | sort -u); do
  [ -f "agent/scripts/$s" ] || missing="$missing $s"
done
assert_equals "" "$missing" "every script another script starts is installed"
assert_not_contains "$(grep -rhoE '^bash .*(tests|e2e)/[^ ]*json.*' agent/commands agent/wiki)" "fixtures" "no example uses a test file of ACP itself"
assert_equals "carryovers: []" "$(grep -v '^#' agent/memory/audit-carryovers.md | grep .)" "an empty list of findings is ready"
assert_contains "$(cat agent/commands/acp.help.md)" "Leave out a command whose file is not in" "help shows installed commands only"
[ ! -e agent/commands/acp.sessions.md ] && [ ! -e agent/scripts/acp.sessions.sh ]
assert_equals "0" "$?" "an optional command and its script stay out together"
assert_contains "$(cat "$WORK/install.log")" "add --experimental" "and the installer says how to add them"

print_test_header "A colleague who clones the project has the same folders"
git add -A && git commit -qm one && git clone -q --no-local . "$WORK/clone"
for d in reports feedback sessions tasks milestones design; do
  [ -d "$WORK/clone/agent/$d" ]; assert_equals "0" "$?" "agent/$d"
done

print_test_header "The records work from the first day"
OUT="$(bash agent/scripts/acp.records.sh check 2>&1)"
assert_equals "0" "$?" "the records check passes"
assert_contains "$OUT" "0 warning(s)" "without a warning"

print_test_header "An update"
bash agent/scripts/acp.version-update.sh --yes > "$WORK/update.log" 2>&1
assert_equals "0" "$?" "succeeds"
assert_equals "" "$(git status --short | grep '^??')" "adds no file that a new installation leaves out"
rm agent/scripts/acp.guard.sh agent/memory/audit-carryovers.md
bash agent/scripts/acp.version-update.sh --yes > "$WORK/update.log" 2>&1
assert_file_exists agent/scripts/acp.guard.sh "restores a missing script"
assert_file_exists agent/memory/audit-carryovers.md "and the list of findings"
printf 'carryovers:\n- audit_id: "1"\n' > agent/memory/audit-carryovers.md
bash agent/scripts/acp.version-update.sh --yes --experimental > "$WORK/update.log" 2>&1
assert_contains "$(cat agent/memory/audit-carryovers.md)" 'audit_id: "1"' "never touches your findings"
assert_file_exists agent/scripts/acp.sessions.sh "--experimental adds the optional scripts"
assert_file_exists agent/commands/acp.sessions.md "with their commands"

print_test_header "An installer that is newer than the release it installs"
U="$WORK/older"; mkdir -p "$U" "$WORK/q"; (cd "$PROJECT_ROOT" && git ls-files -z agent package.yaml AGENTS.md AGENT.md CLAUDE.md .github .claude .cursor .opencode | tar --null -T - -cf - 2>/dev/null) | tar -xf - -C "$U"
sed -e '/needed=" \$(acp_required_scripts/d' -e 's/^acp_required_scripts()/older_a()/' -e 's/^acp_create_findings_file()/older_b()/' "$PROJECT_ROOT/agent/scripts/acp.common.sh" > "$U/agent/scripts/acp.common.sh"
(cd "$WORK/q" && git init -q && ACP_UPSTREAM_ROOT="$U" bash "$PROJECT_ROOT/agent/scripts/acp.install.sh" --yes) > "$WORK/older.log" 2>&1
assert_equals "0" "$?" "still succeeds"
assert_file_exists "$WORK/q/agent/scripts/acp.guard.sh" "and installs the scripts"

print_test_header "A package with values in quotes"
K="$WORK/pack"; mkdir -p "$K/agent/commands" "$K/agent/scripts" "$K/agent/files"
cat > "$K/package.yaml" <<'Y'
name: "quoted"
version: '1.2.3'
description: "A package used by the tests"
author: "Someone"
license: "MIT"
repository: "https://example.com/quoted.git"
requires:
  acp: ">=3.13.0"
contents:
  commands:
    - name: "quoted.hello.md"
      version: "1.0.0"
      scripts:
        - "quoted.hello.sh"
  scripts:
    - name: 'quoted.hello.sh'
      version: '1.0.0'
  files:
    - name: "settings.txt"
      target: "config/"
Y
printf '# Command: hello\n\n> **🤖 Agent Directive**: say hello\n\n**Namespace**: quoted\n**Version**: 1.0.0\n**Status**: Active\n**Scripts**: quoted.hello.sh\n' > "$K/agent/commands/quoted.hello.md"
printf '#!/bin/bash\necho hello\n' > "$K/agent/scripts/quoted.hello.sh"; echo "a=1" > "$K/agent/files/settings.txt"
(cd "$K" && git init -q && git add -A && git commit -qm one)
bash agent/scripts/acp.package-install.sh --repo "$K" -y > "$WORK/pack.log" 2>&1
assert_equals "0" "$?" "installs"
assert_file_exists agent/commands/quoted.hello.md "the command"
assert_file_exists agent/scripts/quoted.hello.sh "the script that belongs to it"
assert_file_exists config/settings.txt "and a file, in the folder it names"
OUT="$(cd "$K" && bash "$PROJECT_ROOT/agent/scripts/acp.package-validate.sh" 2>&1)"
assert_not_contains "$OUT" "Missing file" "the validator finds every file"
assert_not_contains "$OUT" "Scripts mismatch" "and matches the scripts"
assert_not_contains "$OUT" "package.yaml validation failed" "and accepts the values"

print_suite_summary
