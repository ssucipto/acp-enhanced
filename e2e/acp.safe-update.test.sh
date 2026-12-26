#!/usr/bin/env bash
# E2E: an update never overwrites ACP files a project changed (M103, tasks 460 and 462)
# Offline: uses ACP_UPSTREAM_ROOT and a list of published files. No set -e: assertions return 1.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
source "${PROJECT_ROOT}/tests/common.sh"

WORK="$(mktemp -d)"
trap 'rm -rf "${WORK}"' EXIT
print_suite_header "Safe Updates — E2E Tests (M103)"

blob() { printf '%s' "$1" | git hash-object --stdin; }
PUBLISHED="${WORK}/published"
{
    echo "$(blob $'old release\n') agent/commands/acp.status.md"
    echo "$(blob $'old release\n') agent/skills/typescript.md"
    echo "$(blob $'old release\n') agent/wiki/exec-host.md"
    echo "$(blob $'old release\n') agent/configurables/pr.yml"
} > "$PUBLISHED"

new_project() {
    local dir
    dir="$(mktemp -d "${WORK}/project.XXXXXX")"
    mkdir -p "$dir/agent/"{scripts,core,commands,skills,wiki,configurables}
    cp "${PROJECT_ROOT}/agent/scripts/acp.common.sh" "${PROJECT_ROOT}/agent/scripts/acp.version-update.sh" "$dir/agent/scripts/"
    cp "${PROJECT_ROOT}/AGENTS.md" "$dir/AGENTS.md"
    printf 'manifest_version: 1.0.0\npackages: {}\n' > "$dir/agent/manifest.yaml"
    echo "$dir"
}
update() {
    (cd "$1" && shift && ACP_PUBLISHED_FILE="${LIST:-$PUBLISHED}" ACP_UPSTREAM_ROOT="${PROJECT_ROOT}" \
        bash agent/scripts/acp.version-update.sh --yes "$@" 2>&1)
}

print_test_header "U1 — changed files are kept, older releases are refreshed"
P="$(new_project)"
echo "our own ci command" > "$P/agent/commands/acp.ci.md"
echo "our own pr script" > "$P/agent/scripts/acp.pr.sh"
echo "old release" > "$P/agent/commands/acp.status.md"
printf 'old release\r\n' > "$P/agent/wiki/exec-host.md"
echo "old release" > "$P/agent/configurables/pr.yml"
out="$(update "$P")"
assert_true "update exits 0" "$?"
assert_equals "our own ci command" "$(cat "$P/agent/commands/acp.ci.md")" "changed command kept"
assert_equals "our own pr script" "$(cat "$P/agent/scripts/acp.pr.sh")" "changed script kept"
cmp -s "$P/agent/commands/acp.ci.md.acp-new" "${PROJECT_ROOT}/agent/commands/acp.ci.md"
assert_true "new version saved beside it" "$?"
assert_contains "$out" "agent/commands/acp.ci.md" "kept file is reported"
for f in commands/acp.status.md wiki/exec-host.md configurables/pr.yml; do
    cmp -s "$P/agent/$f" "${PROJECT_ROOT}/agent/$f"
    assert_true "unedited old release refreshed: $f" "$?"
    [ ! -e "$P/agent/$f.acp-new" ]
    assert_true "no .acp-new for $f" "$?"
done

for f in scripts/acp.records.sh scripts/acp.records.py configurables/ci.local.template.yml; do
    assert_file_exists "$P/agent/$f" "delivered: agent/$f"
done

print_test_header "U2 — the same version is offered once"
rm "$P/agent/commands/acp.ci.md.acp-new"
update "$P" >/dev/null
[ ! -e "$P/agent/commands/acp.ci.md.acp-new" ]
assert_true "a removed .acp-new does not come back" "$?"
assert_equals "our own ci command" "$(cat "$P/agent/commands/acp.ci.md")" "still kept"

print_test_header "U3 — shared helpers are replaced after a backup"
P="$(new_project)"
printf '\n# our change\n' >> "$P/agent/scripts/acp.common.sh"
out="$(update "$P")"
cmp -s "$P/agent/scripts/acp.common.sh" "${PROJECT_ROOT}/agent/scripts/acp.common.sh"
assert_true "helper replaced" "$?"
assert_contains "$(cat "$P"/agent/.acp-backup/*/agent/scripts/acp.common.sh)" "# our change" "project's version saved"
assert_equals "*" "$(cat "$P/agent/.acp-backup/.gitignore")" "backups stay out of Git"
assert_contains "$out" "Replaced, with your version saved in" "backup is reported"

echo "our installer" > "$P/agent/scripts/install.sh"
update "$P" >/dev/null
assert_equals "our installer" "$(cat "$P"/agent/.acp-backup/*/agent/scripts/install.sh)" "a file with a retired script's name is saved before removal"

print_test_header "U4 — --diff changes nothing, --force replaces after a backup"
P="$(new_project)"
echo "ours" > "$P/agent/commands/acp.ci.md"
sums() { (cd "$P" && find . -type f -exec cksum {} + | sort); }
BEFORE="$(sums)"
out="$(update "$P" --diff)"
assert_equals "$BEFORE" "$(sums)" "--diff writes no file"
assert_contains "$out" "agent/commands/acp.ci.md" "--diff names the changed file"
update "$P" --force >/dev/null
cmp -s "$P/agent/commands/acp.ci.md" "${PROJECT_ROOT}/agent/commands/acp.ci.md"
assert_true "--force replaces it" "$?"
assert_equals "ours" "$(cat "$P"/agent/.acp-backup/*/agent/commands/acp.ci.md)" "--force saves it first"

print_test_header "U5 — without history, everything that differs is saved first"
P="$(new_project)"
echo "ours" > "$P/agent/commands/acp.ci.md"
LIST=/dev/null update "$P" >/dev/null
cmp -s "$P/agent/commands/acp.ci.md" "${PROJECT_ROOT}/agent/commands/acp.ci.md"
assert_true "replaced" "$?"
assert_equals "ours" "$(cat "$P"/agent/.acp-backup/*/agent/commands/acp.ci.md)" "but saved"

print_test_header "U6 — published files are read from real Git history"
UP="${WORK}/up"; mkdir -p "$UP/agent/commands"
git -C "$UP" init -q
git -C "$UP" config user.email test@example.com; git -C "$UP" config user.name test; git -C "$UP" config commit.gpgsign false
for v in one two; do
    echo "$v" > "$UP/agent/commands/acp.a.md"; echo "$v" > "$UP/agent/commands/acp.b.md"
    git -C "$UP" add -A && git -C "$UP" commit -qm "$v"
done
P="${WORK}/hist"; mkdir -p "$P/agent/commands"
echo one > "$P/agent/commands/acp.a.md"; echo mine > "$P/agent/commands/acp.b.md"
got="$(cd "$P" && unset ACP_PUBLISHED_FILE && export ACP_UPSTREAM_ROOT="$UP" && . "${PROJECT_ROOT}/agent/scripts/acp.common.sh" \
    && acp_detect_customised && echo "$ACP_HISTORY|$ACP_OUTDATED|$ACP_KEEP")"
assert_equals "known|agent/commands/acp.a.md|agent/commands/acp.b.md" "$got" "old release and own change told apart"

# A version that is no longer in the history, but in the list of early versions
P="${WORK}/early"; mkdir -p "$P/agent/commands" "$UP/scripts"
printf 'early\r\n' > "$P/agent/commands/acp.a.md"; echo early-but-mine > "$P/agent/commands/acp.b.md"
echo "$(printf 'agent/commands/acp.a.md\nearly\n' | python3 -c 'import hashlib,sys; print(hashlib.sha256(sys.stdin.buffer.read()).hexdigest()[:20])') agent/commands/acp.a.md" > "$UP/scripts/acp-published-early.txt"
got="$(cd "$P" && unset ACP_PUBLISHED_FILE && export ACP_UPSTREAM_ROOT="$UP" && . "${PROJECT_ROOT}/agent/scripts/acp.common.sh" \
    && acp_detect_customised && echo "$ACP_OUTDATED|$ACP_KEEP")"
assert_equals "agent/commands/acp.a.md|agent/commands/acp.b.md" "$got" "an early version is recognised, a change is not"
# Its new version was offered by an earlier update: that offer goes, an edited one stays
P="${WORK}/offer"; mkdir -p "$P/agent/commands"
for f in a b; do printf 'early\n' > "$P/agent/commands/acp.$f.md"; echo two > "$P/agent/commands/acp.$f.md.acp-new"; done
echo "$(git -C "$P" hash-object --stdin <<< two) agent/commands/acp.a.md" > "$P/agent/.acp-kept"; sed 's/a\.md/b.md/' "$P/agent/.acp-kept" >> "$P/agent/.acp-kept.2"
cat "$P/agent/.acp-kept.2" >> "$P/agent/.acp-kept"; echo edited >> "$P/agent/commands/acp.b.md.acp-new"
(cd "$P" && unset ACP_PUBLISHED_FILE && export ACP_UPSTREAM_ROOT="$UP" && . "${PROJECT_ROOT}/agent/scripts/acp.common.sh" && ACP_KEEP="" && acp_report_customised) >/dev/null
assert_equals "acp.b.md.acp-new" "$(cd "$P/agent/commands" && ls | grep acp-new)" "an offer that is no longer needed is removed, an edited one is kept"
assert_equals "" "$(grep -vE '^#|^[0-9a-f]{20} (agent/|AGENT.md)' "${PROJECT_ROOT}/scripts/acp-published-early.txt")" "the list holds only fingerprints and paths"

# A project's own Git settings must not make every file look customised
found() { (cd "$1" && unset ACP_PUBLISHED_FILE && export ACP_UPSTREAM_ROOT="$UP" && . "${PROJECT_ROOT}/agent/scripts/acp.common.sh" \
    && acp_detect_customised && echo "$ACP_OUTDATED|$ACP_KEEP"); }
for kind in sha256 filter no-text; do
    P="${WORK}/git-$kind"; mkdir -p "$P/agent/commands"
    if [ "$kind" = sha256 ]; then git -C "$P" init -q --object-format=sha256; else git -C "$P" init -q; fi
    printf 'one\r\n' > "$P/agent/commands/acp.a.md"; echo mine > "$P/agent/commands/acp.b.md"
    [ "$kind" != filter ] || { git -C "$P" config filter.x.clean "sed s/o/0/"; echo '*.md filter=x' > "$P/.gitattributes"; }
    [ "$kind" != no-text ] || echo '* -text' > "$P/.gitattributes"
    assert_equals "agent/commands/acp.a.md|agent/commands/acp.b.md" "$(found "$P")" "project with $kind: same answer"
done

print_test_header "U7 — AGENTS.md: own rules outside 'Who You Are' are saved"
P="$(new_project)"
echo "- Our extra rule at the end" >> "$P/AGENTS.md"
out="$(update "$P")"
assert_contains "$out" "Rules of this project" "the user is told"
who() { awk '/^## Who You Are/{on=1} /^## Context Loading Protocol/{exit} on' "$1/AGENTS.md"; }
assert_contains "$(who "$P")" "- Our extra rule at the end" "the rule moved into Who You Are"
once="$(cat "$P/AGENTS.md")"; update "$P" >/dev/null
assert_equals "$once" "$(cat "$P/AGENTS.md")" "a second update changes nothing"
P="$(new_project)"
awk '{print} /^### Step 1 /{print "> | We changed the app | Run our tests |"} /^## Correction Protocol/{print "\n```bash\nour command\n```"}' "$P/AGENTS.md" > "${WORK}/a"; cp "${WORK}/a" "$P/CLAUDE.md"
update "$P" >/dev/null
assert_contains "$(who "$P")" "> | We changed the app | Run our tests |" "also a rule that was only in CLAUDE.md"
assert_contains "$(who "$P")" "$(printf 'From "Correction Protocol":\n\n```bash\nour command\n```')" "a code block stays complete"
assert_contains "$(cat "$P"/agent/.acp-backup/*/CLAUDE.md)" "We changed the app" "CLAUDE.md saved too"
cmp -s "$P/AGENTS.md" "$P/CLAUDE.md"; assert_true "the copies are equal" "$?"

print_test_header "U7b — 'Who You Are' that an older update replaced comes back"
P="$(new_project)"; (cd "$P" && git init -q 2>/dev/null; git config user.email t@example.com; git config user.name t)
theirs="$(cat "$P/AGENTS.md")"
printf '# ACP\n\n> v6.30.0 — old\n\n## Who You Are\n\nYou work on **Acme**.\n\n---\n\n## Context Loading Protocol\n\nold\n' > "$P/AGENTS.md"
(cd "$P" && git add AGENTS.md && git commit -qm one)
cp "${PROJECT_ROOT}/AGENTS.md" "$P/AGENTS.md"; cp "$P/AGENTS.md" "$P/CLAUDE.md"; (cd "$P" && git commit -qam two)
out="$(update "$P")"
assert_contains "$(who "$P")" "You work on" "restored from Git"
assert_contains "$out" "from commit" "and said so"
assert_not_contains "$(cat "$P/AGENTS.md" "$P/CLAUDE.md")" "This project is the ACP protocol itself" "ACP's own text is gone"
P="$(new_project)"; cp "${PROJECT_ROOT}/AGENTS.md" "$P/AGENTS.md"; rm -f "$P/CLAUDE.md" "$P/.github/copilot-instructions.md"
printf 'project: acme-billing  # x\ntype: api\ndescription: >\n  Sends invoices\n  to customers.\nteam: small\n' > "$P/agent/core/identity.yml"
update "$P" >/dev/null
assert_contains "$(who "$P")" "$(printf 'Sends invoices\nto customers.')" "no history: written from identity.yml"
assert_contains "$(who "$P")" "acme-billing" "with the project's name"
assert_not_contains "$(who "$P")" "TODO" "nothing left to fill in"

print_test_header "U8 — a project gets its own standards, not ACP's coding rules"
P="$(new_project)"
echo "old release" > "$P/agent/skills/typescript.md"
echo "our edited testing rules" > "$P/agent/skills/testing.md"
update "$P" >/dev/null
assert_file_exists "$P/agent/skills/project.md" "project.md created"
assert_file_exists "$P/agent/skills/code-review.md" "review skill delivered"
[ ! -e "$P/agent/skills/scripts.md" ] && [ ! -e "$P/agent/skills/crosscut.md" ]
assert_true "ACP's own coding rules not delivered" "$?"
[ ! -e "$P/agent/skills/typescript.md" ]
assert_true "an unedited one from an older release is removed" "$?"
assert_equals "our edited testing rules" "$(cat "$P/agent/skills/testing.md")" "an edited one stays"
echo "our standards" > "$P/agent/skills/project.md"
update "$P" --force >/dev/null
assert_equals "our standards" "$(cat "$P/agent/skills/project.md")" "project.md survives --force"

print_test_header "U10 — the new version's helpers decide, not the project's old ones"
P="$(new_project)"
printf 'init_colors() { :; }\n' > "$P/agent/scripts/acp.common.sh"
echo "ours" > "$P/agent/commands/acp.ci.md"
update "$P" >/dev/null
assert_true "an old helper file does not stop the update" "$?"
assert_equals "ours" "$(cat "$P/agent/commands/acp.ci.md")" "changed command kept"
OLD="${WORK}/oldsource"; mkdir -p "$OLD/agent/scripts"
echo 'init_colors() { :; }' > "$OLD/agent/scripts/acp.common.sh"
BEFORE="$(sums)"
(cd "$P" && ACP_UPSTREAM_ROOT="$OLD" bash agent/scripts/acp.version-update.sh --yes >/dev/null 2>&1)
assert_equals "1" "$?" "an older source is refused"
assert_equals "$BEFORE" "$(sums)" "and nothing is changed"

print_test_header "U9 — the installer keeps changed files too"
P="$(new_project)"
echo "our own ci command" > "$P/agent/commands/acp.ci.md"
out="$(ACP_PUBLISHED_FILE="$PUBLISHED" ACP_UPSTREAM_ROOT="${PROJECT_ROOT}" bash "${PROJECT_ROOT}/agent/scripts/acp.install.sh" --target "$P" --yes </dev/null 2>&1)"
assert_true "installer exits 0" "$?"
assert_equals "our own ci command" "$(cat "$P/agent/commands/acp.ci.md")" "changed command kept"
assert_contains "$out" "acp.ci.md" "and reported"
cat > "$P/agent/upstream-delta.yml" <<'Y'
acp_core_version: 0.0.0
collisions:
  - path: AGENTS.md
    change: own rule
    sentinel: "a rule only this project has"
    upstream_ref: none
    supersede_when: never
Y
out="$(ACP_PUBLISHED_FILE="$PUBLISHED" ACP_UPSTREAM_ROOT="${PROJECT_ROOT}" bash "${PROJECT_ROOT}/agent/scripts/acp.install.sh" --target "$P" --yes </dev/null 2>&1)"
assert_contains "$out" "listed in agent/upstream-delta.yml are no longer there" "a lost registered change is reported"
assert_contains "$out" "a rule only this project has" "and named"

print_test_summary "acp.safe-update.test.sh"
exit $?
