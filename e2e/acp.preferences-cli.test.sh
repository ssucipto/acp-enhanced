#!/usr/bin/env bash
# E2E tests for acp.preferences.sh CLI subcommand interface.
# Tests the direct invocation mode (not the sourced function API tested in tests/acp.preferences.test.sh).
# Covers: help, get, has, set, validate, generate, unknown-subcommand error handling.

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

. "${PROJECT_ROOT}/tests/common.sh"

PREF="${PROJECT_ROOT}/agent/scripts/acp.preferences.sh"

echo "${BLUE}Running E2E Tests: acp.preferences.sh CLI interface${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# ---------------------------------------------------------------------------
# Test 1: Script exists
# ---------------------------------------------------------------------------
assert_file_exists "$PREF" "acp.preferences.sh exists"

# ---------------------------------------------------------------------------
# Test 2: No-arg invocation (help) exits 0
# ---------------------------------------------------------------------------
bash "$PREF" > /dev/null 2>&1
assert_true "no-arg invocation exits 0 (shows help)" "$?"

# ---------------------------------------------------------------------------
# Test 3: 'help' subcommand exits 0 and prints Usage:
# ---------------------------------------------------------------------------
help_out=$(bash "$PREF" help 2>&1)
assert_true "'help' subcommand exits 0" "$?"
assert_contains "$help_out" "Usage:" "'help' subcommand prints Usage:"

# ---------------------------------------------------------------------------
# Test 4: Unknown subcommand exits non-zero
# ---------------------------------------------------------------------------
bash "$PREF" no_such_subcommand > /dev/null 2>&1
assert_false "unknown subcommand exits non-zero" "$?"

# ---------------------------------------------------------------------------
# Test 5: 'get' with missing args exits non-zero
# ---------------------------------------------------------------------------
bash "$PREF" get > /dev/null 2>&1
assert_false "'get' with no args exits non-zero" "$?"

# ---------------------------------------------------------------------------
# Test 6: 'get' on non-existent namespace/key exits non-zero
# ---------------------------------------------------------------------------
bash "$PREF" get "e2e_test_ns_nonexistent" "nonexistent.key" > /dev/null 2>&1
assert_false "'get' for unknown namespace/key exits non-zero" "$?"

# ---------------------------------------------------------------------------
# Test 7: 'has' on non-existent key exits non-zero
# ---------------------------------------------------------------------------
bash "$PREF" has "e2e_test_ns_nonexistent" "nonexistent.key" > /dev/null 2>&1
assert_false "'has' for unknown key exits non-zero" "$?"

# ---------------------------------------------------------------------------
# Test 8: 'set' and 'get' round-trip in a temp directory
# ---------------------------------------------------------------------------
TMPDIR_PREF=$(mktemp -d)
mkdir -p "$TMPDIR_PREF/agent/preferences"
(
    cd "$TMPDIR_PREF"
    bash "$PREF" set "acp" "plan.draft.create_mode" "turbo" "project" > /dev/null 2>&1
)
set_exit=$?
assert_true "'set' exits 0 when writing a preference" "$set_exit"

# Verify the value was written (file should now exist and contain the key)
pref_file="$TMPDIR_PREF/agent/preferences/acp.default.yaml"
if [ -f "$pref_file" ]; then
    # set_preference writes nested YAML: key is 'create_mode: turbo', not the flat-dot path
    written=$(grep "create_mode" "$pref_file" || true)
    assert_not_empty "$written" "'set' writes the preference key to the project file"
else
    assert_equals "file exists" "file missing" "preferences file created by 'set'"
fi

rm -rf "$TMPDIR_PREF"

# ---------------------------------------------------------------------------
# Test 9: 'validate' with missing args exits non-zero
# ---------------------------------------------------------------------------
bash "$PREF" validate > /dev/null 2>&1
assert_false "'validate' with no args exits non-zero" "$?"

# ---------------------------------------------------------------------------
# Test 10: 'generate' with missing args exits non-zero
# ---------------------------------------------------------------------------
bash "$PREF" generate > /dev/null 2>&1
assert_false "'generate' with no args exits non-zero" "$?"

# ---------------------------------------------------------------------------
# Test 11: generate is fast, well formed, and quote-safe (M96 task-411)
# ---------------------------------------------------------------------------
cd "$PROJECT_ROOT"
start=$SECONDS
gen="$(bash "$PREF" generate acp yaml)"
assert_true "'generate acp yaml' exits 0" "$?"
case "${OSTYPE:-}" in msys*|cygwin*) limit=15 ;; *) limit=2 ;; esac
[ $((SECONDS - start)) -lt "$limit" ]
assert_true "'generate' finishes in under ${limit}s" "$?"
assert_contains "$gen" "plan.draft.create_mode: 'structured'" "generate resolves a value"
quotes="''"
assert_not_contains "$gen" "${quotes}${quotes}" "empty string is not double quoted"

if [ "$limit" -eq 2 ]; then  # the pure-Bash parser takes many minutes on Windows
    fallback="$(bash -c '. "$1"; _pref_fast_path_available() { return 1; }; generate_preferences acp yaml' _ "$PREF" 2>/dev/null)"
    assert_equals "$gen" "$fallback" "bash fallback output matches the python path"
fi

# ---------------------------------------------------------------------------
# Test 12: shipped presets
# ---------------------------------------------------------------------------
presets="$(bash "$PREF" list-presets acp)"
for preset in batch-planning interactive-planning rapid-prototyping; do
    assert_contains "$presets" "$preset" "list-presets shows ${preset}"
done
assert_equals "$(bash "$PREF" load-preset acp batch-planning)" \
    "$(bash "$PREF" load-preset acp acp.batch-planning)" "namespace prefix on a preset name is accepted"
with_preset="$(bash "$PREF" generate-with-preset acp acp.batch-planning)"
assert_contains "$with_preset" "plan.batch.auto_confirm: 'true'" "preset overrides the stored value"
bash "$PREF" generate-with-preset acp no-such-preset >/dev/null 2>&1
assert_false "unknown preset exits non-zero" "$?"

# ---------------------------------------------------------------------------
# Print summary
# ---------------------------------------------------------------------------
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Test Summary: acp.preferences.sh CLI interface"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  Tests run:    ${TESTS_RUN}"
echo "  Tests passed: ${TESTS_PASSED}"
echo "  Tests failed: ${TESTS_FAILED}"
echo ""

if [ "$TESTS_FAILED" -eq 0 ]; then
    echo "${GREEN}✓ All tests passed!${NC}"
    exit 0
else
    echo "${RED}✗ ${TESTS_FAILED} test(s) failed${NC}"
    exit 1
fi
