#!/usr/bin/env bash
# M100 (audits 161 and 162): files with Windows line endings, saving YAML without losing
# anything, package entries, quoted values and options without a value.
# No set -e: a failed check is counted, not fatal.

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
S="$ROOT/agent/scripts"
. "$ROOT/tests/common.sh"
W="$(mktemp -d)"; W="$(cd "$W" && pwd -P)"
trap 'rm -rf "$W"' EXIT
export HOME="$W/home"; mkdir -p "$HOME"
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@example.com GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@example.com
export GIT_CONFIG_NOSYSTEM=1

run() { bash "$@" </dev/null 2>&1; }
crlf() { local t; t="$(tr -d '\r' < "$1")"; printf '%s\n' "$t" | sed $'s/$/\r/' > "$1"; }
has() { case "$1" in *"$2"*) echo yes ;; *) echo no ;; esac; }
rewrite() { bash -c '. "$1"; yaml_parse "$2" && yaml_write "$3"' _ "$S/acp.yaml-parser.sh" "$1" "$2"; }
parser() { bash -c '. "$1"; shift; eval "$1"' _ "$S/acp.yaml-parser.sh" "$1" 2>&1; }

# --- YAML -----------------------------------------------------------------------------
cd "$W" || exit 1
cat > a.yaml <<'Y'
# heading

project:
  name: demo   # why
  text: >
    first: line
    second

    # not a comment
  quoted: "one
    two"
  plain: word
    more
# list below
items:
  # about a
  - name: a
    tags:
      -  x
  - name: b

last: {}
# the end
Y
rewrite a.yaml b.yaml
assert_equals "$(cat a.yaml)" "$(cat b.yaml)" "saving keeps comments, blank lines and multi-line values"
cp a.yaml c.yaml; crlf c.yaml; rewrite c.yaml d.yaml
assert_equals "$(cat a.yaml)" "$(cat d.yaml)" "a file with Windows line endings is read the same"
printf 'items:\n  -\n    name: a\n    v: 1\n' > e.yaml
assert_equals "a" "$(parser 'yaml_parse e.yaml; yaml_query ".items[0].name"')" "a dash on its own line starts an item"
printf 'items:\n- name: a\n- name: b\nafter: 1\n' > f.yaml
assert_equals "b 1" "$(parser 'yaml_parse f.yaml; echo "$(yaml_query ".items[1].name") $(yaml_query .after)"')" "a list may be indented like its key"
printf 'a:\n  b: 1\nc:\n' > g.yaml
parser 'yaml_parse g.yaml; yaml_set a.b.x 2' >/dev/null
assert_equals 1 "$(parser 'yaml_parse g.yaml; yaml_set a.b.x 2 2>/dev/null; echo $?')" "setting below a plain value is an error"
assert_equals "two" "$(parser 'yaml_parse g.yaml; yaml_set c two; yaml_write h.yaml; yaml_parse h.yaml; yaml_query .c')" "an empty key can be set"
assert_equals "1" "$(parser 'yaml_parse g.yaml; x=$(yaml_parse f.yaml); yaml_query .a.b')" "reading in a subshell keeps the loaded file"
mkdir -p tmp; TMPDIR="$W/tmp" parser 'x=$(yaml_get g.yaml a.b); y=$(yaml_get f.yaml after)' >/dev/null
assert_equals "" "$(ls tmp)" "reading a value leaves no temporary file"
for v in 'a # b' 'a: b' '&x' '*x' '!x' '%x' '@x' 'plain'; do
    V="$v" parser 'yaml_parse g.yaml; yaml_set c "$(yaml_text "$V")"; yaml_write i.yaml; yaml_parse i.yaml; yaml_plain "$(yaml_query .c)"' > out
    assert_equals "$v" "$(cat out)" "text survives saving: $v"
done

# --- Packages -------------------------------------------------------------------------
P="$W/pkg"; mkdir -p "$P/agent/commands" "$P/agent/design"; cd "$P" || exit 1
for c in a b c; do printf '# Command: demo.%s\n\n> **🤖 Agent Directive**: Follow the steps.\n' $c > agent/commands/demo.$c.md; done
printf '# d\n' > agent/design/demo.d.md
cat > package.yaml <<'Y'
name: "demo"
version: "1.0.0"
description: Demo
repository: https://example.com/demo.git
contents:
  commands:
    - name: demo.a.md
    - name: demo.b.md
    - name: demo.c.md
      version: 1.0.0
      description: long
      more: text
      experimental: true
  designs:
    - name: demo.d.md
      experimental: true
Y
git init -q; git add -A; git commit -qm x
mkdir -p "$W/proj/agent"; cd "$W/proj" || exit 1; git init -q
run "$S/acp.package-install.sh" --repo "$P" -y > "$W/install.log"
[ -z "${ACP_TEST_DEBUG:-}" ] || cat "$W/install.log"
assert_equals "demo.a.md demo.b.md" "$(ls agent/commands 2>/dev/null | tr '\n' ' ' | sed 's/ $//')" "only the entry marked experimental is skipped"
assert_equals no "$([ -e agent/design/demo.d.md ] && echo yes || echo no)" "an experimental design is skipped"
assert_equals yes "$(has "$(run "$S/acp.package-list.sh")" 'demo (1.0.0)')" "a quoted version is shown without quotes"
crlf agent/manifest.yaml
assert_equals yes "$(has "$(run "$S/acp.package-list.sh")" 'demo (1.0.0)')" "package-list reads a manifest with Windows line endings"
crlf agent/manifest.yaml
assert_equals yes "$(has "$(run "$S/acp.package-info.sh" demo)" '1.0.0')" "package-info reads it too"
tr -d '\r' < agent/manifest.yaml > m && mv m agent/manifest.yaml
run "$S/acp.package-remove.sh" -y demo > "$W/out"
assert_equals yes "$(has "$(cat agent/manifest.yaml)" 'manifest_version:')" "removing the last package keeps manifest_version"
assert_equals yes "$(has "$(cat agent/manifest.yaml)" 'last_updated:')" "and last_updated"
assert_equals no "$(has "$(cat agent/manifest.yaml)" 'demo')" "and drops the package"

# --- Projects -------------------------------------------------------------------------
mkdir -p "$HOME/.acp" "$W/my one" "$W/two"
cat > "$HOME/.acp/projects.yaml" <<Y
# my projects
current_project: one
projects:
  one:
    path: $W/my one
    type: app
    status: active
    description: First
    tags:
      - web
  two:
    path: $W/two
    type: lib
    status: active
    description: Second
    tags: [cli, "api"]
last_updated: 2026-01-01T00:00:00Z
Y
assert_equals "$W/my one" "$(bash -c '. "$1"; get_current_project_path' _ "$S/acp.common.sh" 2>&1)" "the current project's path, with a space"
o="$(run "$S/acp.project-list.sh" --tags api,none)"
assert_equals "no yes" "$(has "$o" First) $(has "$o" Second)" "--tags filters projects"
o="$(run "$S/acp.project-list.sh" --tags web)"
assert_equals "yes no" "$(has "$o" First) $(has "$o" Second)" "--tags reads a list of tags"
crlf "$HOME/.acp/projects.yaml"
run "$S/acp.project-remove.sh" one -y > "$W/out"
run "$S/acp.project-set.sh" two > "$W/out"
assert_equals yes "$(has "$(cat "$HOME/.acp/projects.yaml")" 'current_project: two')" "a new current project can be set after the old one is removed"
run "$S/acp.project-update.sh" two --status archived > "$W/out"
assert_equals "yes yes" "$(has "$(cat "$HOME/.acp/projects.yaml")" '# my projects') $(has "$(cat "$HOME/.acp/projects.yaml")" 'status: archived')" "comments in the registry are kept"

# --- Production branch ----------------------------------------------------------------
for q in 'main' '"main"' "'main'"; do
    G="$W/guard"; rm -rf "$G"; mkdir -p "$G/agent/core"; cp -R "$S" "$ROOT/agent/configurables" "$G/agent/"
    printf 'git_workflow:\r\n  production_branch: %s   # live\r\n  default_working_branch: "develop"\r\n' "$q" > "$G/agent/core/identity.yml"
    cd "$G" || exit 1; git init -q; git checkout -q -b main; git add -A 2>/dev/null; git commit -qm x
    o="$(run agent/scripts/acp.pr.sh --dry-run --skip-local --skip-push --title t)"; rc=$?
    assert_equals "1 yes" "$rc $(has "$o" 'Refusing to open PR from production branch')" "acp-pr refuses production_branch: $q"
done

# --- Options without a value ----------------------------------------------------------
cd "$W/proj" || exit 1
while read -r script args; do
    # shellcheck disable=SC2086
    o="$(run "$S/$script" $args)"; rc=$?
    assert_equals "yes yes" "$([ $rc -ne 0 ] && echo yes) $(has "$o" 'needs a value')" "$script $args says it needs a value"
done <<'L'
acp.project-list.sh --type
acp.project-update.sh two --status
acp.package-search.sh --tag
acp.package-install.sh --repo
acp.package-create.sh --name
acp.pr.sh --title
acp.sessions.sh register --project
acp.manifest-hash.sh --file
acp.meta-scan.sh --kind
acp.recurring-complete.sh --id
acp.review-measure.sh --min-recall
L

# --- A checkout made by Git on Windows --------------------------------------------------
mkdir -p "$W/win/agent"; cd "$W/win" || exit 1; git init -q
[ ! -f "$ROOT/agent/.gitattributes" ] || cp "$ROOT/agent/.gitattributes" agent/
cp -R "$S" agent/; printf 'packages: {}\n' > agent/manifest.yaml
git add -A 2>/dev/null; git commit -qm x
git -c core.autocrlf=true clone -q --no-local "$W/win" "$W/win2"
cd "$W/win2" || exit 1
assert_equals 0 "$(cat agent/scripts/*.sh agent/manifest.yaml | tr -dc '\r' | wc -c | tr -d ' ')" "ACP files keep LF in a Windows checkout"
assert_equals "" "$(git ls-files --eol agent | grep 'w/crlf')" "and Git reports none with CRLF"
touch -t 202001010000 agent/manifest.yaml
bash -c '. "$1"; acp_use_lf agent/manifest.yaml' _ "$S/acp.common.sh"
assert_equals yes "$([ agent/manifest.yaml -ot agent/scripts/acp.common.sh ] && echo yes)" "a file that already has LF is not rewritten"
mkdir -p "$W/up/agent" "$W/new"; cd "$W/new" || exit 1; mkdir agent; echo '# mine' > agent/.gitattributes
ACP_UPSTREAM_ROOT="$ROOT" bash -c '. "$1"; acp_copy_framework_file agent/.gitattributes A' _ "$S/acp.common.sh" >/dev/null 2>&1
assert_equals "# mine" "$(cat agent/.gitattributes)" "a project's own agent/.gitattributes is kept"

print_test_summary
