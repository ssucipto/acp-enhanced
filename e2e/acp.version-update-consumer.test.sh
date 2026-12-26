#!/usr/bin/env bash
# E2E: version-update in consumer projects keeps their identity and never leaks ours (M96)
# Offline: uses ACP_UPSTREAM_ROOT. Kept apart from version-update-preserve so both run in parallel.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

source "${PROJECT_ROOT}/tests/common.sh"

TMPDIR_ROOT="$(mktemp -d)"
trap 'rm -rf "${TMPDIR_ROOT}"' EXIT

print_suite_header "Version Update in Consumer Projects — E2E Tests"

# ── M96 task-417: project-owned content survives; ACP's own details never leak ──
new_consumer() {
    local dir
    dir="$(mktemp -d "${TMPDIR_ROOT}/consumer.XXXXXX")"
    mkdir -p "$dir/agent/scripts" "$dir/agent/core"
    cp "${PROJECT_ROOT}/agent/scripts/acp.common.sh" "${PROJECT_ROOT}/agent/scripts/acp.version-update.sh" "$dir/agent/scripts/"
    printf 'packages: {}\nmanifest_version: 1.0.0\nlast_updated: null\n' > "$dir/agent/manifest.yaml"
    echo "$dir"
}
# A checkout in CI has no history, so name the older release here: its files said "stale".
STALE_ID="$(echo stale | git hash-object --stdin)"
PUBLISHED="${TMPDIR_ROOT}/published"
printf '%s AGENT.md\n%s agent/commands/acp.sessions.md\n' "$STALE_ID" "$STALE_ID" > "$PUBLISHED"
update_consumer() {
    (cd "$1" && shift && ACP_PUBLISHED_FILE="$PUBLISHED" ACP_UPSTREAM_ROOT="${PROJECT_ROOT}" bash agent/scripts/acp.version-update.sh --yes "$@" 2>&1)
}
who_of() { awk '/^## Who You Are/{on=1} /^## Context Loading Protocol/{exit} on' "$1"; }

print_test_header "C1 — custom 'Who You Are' survives; protocol text is refreshed"
C="$(new_consumer)"
WHO='## Who You Are

You work on **Acme Billing**.

---

### House rules
- Prices are integers in cents.

---
'
printf '# ACP Enhanced\n\n> v6.0.0 — old\n\n---\n\n%s\n## Context Loading Protocol\n\nold protocol text\n' "$WHO" > "$C/AGENTS.md"
cp "$C/AGENTS.md" "$C/CLAUDE.md"
echo "stale" > "$C/AGENT.md"
mkdir -p "$C/agent/configurables" "$C/agent/preferences"
echo 'runner: "scripts/my-smoke.sh"' > "$C/agent/configurables/smoke.yml"
echo 'acp: {mine: true}' > "$C/agent/preferences/acp.default.yaml"
out="$(update_consumer "$C")"
assert_true "update exits 0" "$?"
assert_equals "$WHO" "$(who_of "$C/AGENTS.md")
" "Who You Are kept verbatim, inner rules included"
assert_not_contains "$(cat "$C/AGENTS.md")" "old protocol text" "protocol section refreshed"
assert_contains "$(cat "$C/AGENTS.md")" "$(grep -m1 '^> v' "${PROJECT_ROOT}/AGENTS.md")" "version header refreshed"
cmp -s "$C/AGENTS.md" "$C/CLAUDE.md"
assert_true "CLAUDE.md identical to AGENTS.md" "$?"
[ ! -e "$C/.github/copilot-instructions.md" ]
assert_true "absent mirror not created by an update" "$?"
cmp -s "$C/AGENT.md" "${PROJECT_ROOT}/AGENT.md"
assert_true "existing AGENT.md refreshed" "$?"
AGENTS_ONCE="$(cat "$C/AGENTS.md")"
update_consumer "$C" >/dev/null
assert_equals "$AGENTS_ONCE" "$(cat "$C/AGENTS.md")" "second update changes nothing in AGENTS.md"

print_test_header "C2 — framework assets delivered; self-repo tools and project settings are not"
for f in specs/spec.template.md drafts/draft.template.md artifacts/glossary.template.md index/acp.core.yaml \
    index/local.main.template.yaml driver.template.yaml configurables/acp.configurables.yaml \
    preferences/acp.batch-planning.yaml wiki/integrity-rules.md wiki/exec-host.md core/network_whitelist.yml upstream-delta.template.yml; do
    assert_file_exists "$C/agent/$f" "delivered: agent/$f"
done
for f in scripts/acp.m94-purge-paths.sh scripts/acp.m95-name-scan.sh scripts/acp.private-pack.sh \
    configurables/m95-name-deny.b64 schemas/command-e2e-coverage.yaml upstream-delta.yml; do
    [ ! -e "$C/agent/$f" ]
    assert_true "not shipped: agent/$f" "$?"
done
assert_contains "$(cat "$C/agent/configurables/smoke.yml")" "my-smoke.sh" "edited smoke.yml kept"
assert_equals "acp: {mine: true}" "$(cat "$C/agent/preferences/acp.default.yaml")" "acp.default.yaml kept"
assert_contains "$(cat "$C/agent/core/identity.yml")" "YOUR_PROJECT_NAME" "missing identity created from the neutral template"
assert_equals "" "$(grep -rlE '[A-Za-z0-9.]+@gmail\.com' "$C/agent/core" || true)" "no maintainer email in agent/core"
assert_equals "packages:" "$(grep '^packages' "$C/agent/manifest.yaml")" "empty manifest upgraded to valid YAML"

print_test_header "C3 — leaked self-repo identity and 'Who You Are' are healed"
C="$(new_consumer)"
cp "${PROJECT_ROOT}/AGENTS.md" "$C/AGENTS.md"
sed 's/^version: .*/version: 6.30.0/' "${PROJECT_ROOT}/agent/core/identity.yml" > "$C/agent/core/identity.yml"
out="$(update_consumer "$C")"
assert_true "a leaked identity does not make it the self-repo" "$?"
assert_not_contains "$(cat "$C/AGENTS.md")" "This project is the ACP protocol itself" "leaked Who You Are replaced"
assert_contains "$(cat "$C/agent/core/identity.yml")" "YOUR_PROJECT_NAME" "leaked identity replaced"
[ ! -e "$C/agent/scripts/acp.m94-purge-paths.sh" ]
assert_true "still treated as a consumer" "$?"

print_test_header "C4 — an edited identity with leaked lines is reported, never replaced"
C="$(new_consumer)"
cp "${PROJECT_ROOT}/AGENTS.md" "$C/AGENTS.md"
sed 's/^project: .*/project: acme/' "${PROJECT_ROOT}/agent/core/identity.yml" > "$C/agent/core/identity.yml"
BEFORE="$(cat "$C/agent/core/identity.yml")"
out="$(update_consumer "$C" --force)"
assert_equals "$BEFORE" "$(cat "$C/agent/core/identity.yml")" "identity unchanged, even with --force"
assert_contains "$out" "still contains ACP Enhanced's own details" "warning shown"
assert_contains "$out" "repo: github.com/ssucipto/acp-enhanced" "leaked line listed"

print_test_header "C5 — the self-repo gets AGENTS.md verbatim and keeps its own tools"
C="$(new_consumer)"
git -C "$C" init -q
git -C "$C" remote add origin git@github.com:ssucipto/acp-enhanced.git
cp "${PROJECT_ROOT}/AGENTS.md" "$C/AGENTS.md"
update_consumer "$C" >/dev/null
cmp -s "$C/AGENTS.md" "${PROJECT_ROOT}/AGENTS.md"
assert_true "AGENTS.md verbatim" "$?"
assert_file_exists "$C/agent/scripts/acp.m95-name-scan.sh" "self-repo script kept up to date"
(
    . "${PROJECT_ROOT}/agent/scripts/acp.common.sh"
    git -C "$C" remote set-url origin https://github.com/someone/acp-enhanced-fork.git
    ! acp_is_self_repo "$C" && ACP_SELF_REPO=true acp_is_self_repo "$C"
)
assert_true "other remotes are consumers unless ACP_SELF_REPO=true" "$?"

print_test_header "C6 — an instruction file ACP did not write is backed up"
C="$(new_consumer)"
echo "# My own agent notes" > "$C/AGENTS.md"
update_consumer "$C" >/dev/null
assert_equals "# My own agent notes" "$(cat "$C/AGENTS.md.pre-acp.bak")" "original AGENTS.md saved"
assert_contains "$(awk '/^## Context Loading Protocol/ { exit } { print }' "$C/AGENTS.md")" "#### My own agent notes" "and its text stays active, among the rules that updates keep"

print_test_header "C7 — update check goes from 1 to 0 after updating; old source URL is migrated"
C="$(new_consumer)"
sed 's/^> v[0-9.]*/> v6.0.0/' "${PROJECT_ROOT}/AGENTS.md" > "$C/AGENTS.md"
cat > "$C/agent/manifest.yaml" << 'EOF'
packages:
  acp-core:
    source: https://github.com/prmichaelsen/agent-context-protocol.git
    package_version: 6.0.0
  mine:
    source: https://example.com/mine.git
    package_version: 1.0.0
    updated_at: 2020-01-01T00:00:00Z
manifest_version: 1.0.0
last_updated: null
EOF
check() { (cd "$C" && ACP_UPSTREAM_ROOT="${PROJECT_ROOT}" bash "${PROJECT_ROOT}/agent/scripts/acp.version-check-for-updates.sh" --silent); }
check
assert_equals "1" "$?" "update available before"
update_consumer "$C" >/dev/null
check
assert_equals "0" "$?" "up to date immediately after"
manifest="$(cat "$C/agent/manifest.yaml")"
assert_contains "$manifest" "source: https://github.com/ssucipto/acp-enhanced.git" "acp-core source migrated"
assert_not_contains "$manifest" "prmichaelsen" "old source gone"
assert_contains "$manifest" "  mine:
    source: https://example.com/mine.git
    package_version: 1.0.0
    updated_at: 2020-01-01T00:00:00Z" "other package untouched"

print_test_header "C8 — package commands refuse acp-core"
BEFORE="$(cd "$C" && find . -type f -exec cksum {} + | sort)"
out="$(cd "$C" && bash "${PROJECT_ROOT}/agent/scripts/acp.package-update.sh" acp-core --yes 2>&1; echo "EXIT:$?")"
assert_contains "$out" "acp.version-update.sh" "package-update points to version-update"
assert_contains "$out" "EXIT:1" "package-update exits 1"
out="$(cd "$C" && bash "${PROJECT_ROOT}/agent/scripts/acp.package-remove.sh" acp-core --yes 2>&1; echo "EXIT:$?")"
assert_contains "$out" "acp.uninstall.sh" "package-remove points to uninstall"
assert_contains "$out" "EXIT:1" "package-remove exits 1"
sed '/^  mine:/,/updated_at/d' "$C/agent/manifest.yaml" > "$C/m" && mv "$C/m" "$C/agent/manifest.yaml"
out="$(cd "$C" && bash "${PROJECT_ROOT}/agent/scripts/acp.package-update.sh" --all --yes 2>&1; echo "EXIT:$?")"
assert_contains "$out" "Skipping acp-core" "--all skips acp-core"
assert_contains "$out" "EXIT:0" "--all exits 0"
assert_equals "$(printf '%s\n' "$BEFORE" | grep -v manifest.yaml)" \
    "$(cd "$C" && find . -type f -exec cksum {} + | sort | grep -v manifest.yaml)" "no file touched"

print_test_header "C9 — experimental commands: refreshed when present, added only on request"
C="$(new_consumer)"
cp "${PROJECT_ROOT}/AGENTS.md" "$C/AGENTS.md"
mkdir -p "$C/agent/commands"
echo "stale" > "$C/agent/commands/acp.sessions.md"
out="$(update_consumer "$C")"
assert_true "update exits 0" "$?"
assert_contains "$out" "experimental commands not added:.*acp.project-list" "the update names what it left out"
[ ! -e "$C/agent/commands/acp.project-list.md" ]
assert_true "new experimental command not added" "$?"
cmp -s "$C/agent/commands/acp.sessions.md" "${PROJECT_ROOT}/agent/commands/acp.sessions.md"
assert_true "experimental command the project already has is refreshed" "$?"
assert_file_exists "$C/agent/commands/acp.status.md" "ordinary command added"
update_consumer "$C" --experimental >/dev/null
assert_file_exists "$C/agent/commands/acp.project-list.md" "--experimental adds it"

print_test_summary "acp.version-update-consumer.test.sh"
exit $?
