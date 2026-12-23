#!/usr/bin/env bash
# Install, update and remove a real package: every file type must follow along.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
source "${PROJECT_ROOT}/tests/common.sh"
SCRIPTS="${PROJECT_ROOT}/agent/scripts"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
PKG="$WORK/pkg"; PROJ="$WORK/proj"

write_package() { # <version> <script list>
  local s
  mkdir -p "$PKG/agent/commands" "$PKG/agent/design" "$PKG/agent/scripts"
  printf '# Command: run\n\n> **🤖 Agent Directive**: run it.\n\nv%s\n' "$1" > "$PKG/agent/commands/demo.run.md"
  echo "design v$1" > "$PKG/agent/design/demo.arch.md"
  echo "design v$1" > "$PKG/agent/design/demo.other.md"
  {
    printf 'name: demo\nversion: %s\ndescription: demo\ncontents:\n  commands:\n    - name: demo.run.md\n      version: %s\n      scripts:\n' "$1" "$1"
    for s in $2; do printf '        - %s\n' "$s"; done
    printf '  designs:\n    - name: demo.arch.md\n      version: %s\n    - name: demo.other.md\n      version: %s\n  scripts:\n' "$1" "$1"
    for s in $2; do printf '    - name: %s\n      version: %s\n' "$s" "$1"; done
  } > "$PKG/package.yaml"
  for s in $2; do
    [ "$s" = demo.absent.sh ] || printf '#!/bin/bash\necho v%s\n' "$1" > "$PKG/agent/scripts/$s"
  done
  git -C "$PKG" add -A
  git -C "$PKG" -c user.name=t -c user.email=t@example.com commit -qm "v$1"
}
run() { (cd "$PROJ" && /bin/bash "$SCRIPTS/$1" "${@:2}" </dev/null 2>&1; echo "EXIT:$?"); }

mkdir -p "$PKG" "$PROJ/agent"
git -C "$PKG" init -q
write_package 1.0.0 "demo.run.sh"

print_test_header "install"
out="$(run acp.package-install.sh --repo "file://$PKG" -y)"
assert_contains "$out" "EXIT:0" "install succeeds"
assert_file_exists "$PROJ/agent/scripts/demo.run.sh" "bound script installed"
assert_file_exists "$PROJ/agent/design/demo.arch.md" "design installed"

print_test_header "update refreshes designs and scripts, and adds new scripts"
write_package 1.1.0 "demo.run.sh demo.extra.sh"
echo "my edit" > "$PROJ/agent/design/demo.other.md"
out="$(run acp.package-update.sh demo --skip-modified -y)"
assert_contains "$out" "EXIT:0" "update succeeds"
assert_equals "v1.1.0" "$(bash "$PROJ/agent/scripts/demo.run.sh" 2>&1)" "script refreshed"
assert_equals "design v1.1.0" "$(cat "$PROJ/agent/design/demo.arch.md")" "design refreshed"
assert_equals "my edit" "$(cat "$PROJ/agent/design/demo.other.md")" "edited design kept with --skip-modified"
assert_equals "v1.1.0" "$(bash "$PROJ/agent/scripts/demo.extra.sh" 2>&1)" "script needed by the new version added"
assert_contains "$(cat "$PROJ/agent/manifest.yaml")" "demo.extra.sh" "added script recorded in the manifest"

print_test_header "remove --keep-modified keeps edited files and removes the rest"
out="$(run acp.package-remove.sh demo --keep-modified -y)"
assert_contains "$out" "EXIT:0" "remove succeeds"
assert_equals "my edit" "$(cat "$PROJ/agent/design/demo.other.md" 2>/dev/null)" "edited design kept"
assert_file_not_exists "$PROJ/agent/design/demo.arch.md" "unedited design removed"
assert_file_not_exists "$PROJ/agent/scripts/demo.run.sh" "script removed"
assert_file_not_exists "$PROJ/agent/scripts/demo.extra.sh" "added script removed"

print_test_header "a package that lacks a declared script fails"
write_package 1.2.0 "demo.run.sh demo.absent.sh"
out="$(run acp.package-install.sh --repo "file://$PKG" -y)"
assert_contains "$out" "EXIT:1" "install exits 1"
assert_contains "$out" "package is incomplete" "and names the problem"

print_test_header "legacy .agent/ files that were not migrated are kept"
mkdir -p "$WORK/old/.agent/memory" "$WORK/empty/.agent/memory"
echo mine > "$WORK/old/.agent/memory/custom.md"
retire() { /bin/bash -c '. "$1/acp.common.sh"; acp_retire_legacy_agent_dir "$2"' _ "$SCRIPTS" "$1" >/dev/null; }
retire "$WORK/old"; retire "$WORK/empty"
assert_equals "mine" "$(cat "$WORK/old/.agent.pre-acp.bak/memory/custom.md" 2>/dev/null)" "file kept in the backup"
assert_equals "" "$(find "$WORK/empty" -name '.agent*')" "nothing left behind when all files migrated"

print_suite_summary "Package lifecycle"
