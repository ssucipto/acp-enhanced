#!/usr/bin/env bash
# Git Bash on Windows, imitated (on Windows itself, the real tools are used): native Python writes CRLF in a legacy code page,
# sha256sum marks files with "*", and path-like arguments are rewritten. Runs everywhere; no Windows needed.
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
. "${PROJECT_ROOT}/tests/common.sh"

SCRIPTS="${ACP_TEST_SCRIPTS:-${PROJECT_ROOT}/agent/scripts}"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$WORK/bin"
case "${OSTYPE:-}" in msys*|cygwin*) ;; *)
REAL_PYTHON="$(command -v python3)"
cat > "$WORK/bin/python3" <<EOF
#!/bin/bash
[ "\${PYTHONUTF8:-}" = 1 ] && enc=utf-8 || enc=cp1252
for a in "\$@"; do shift; case "\$a" in /*) a="/\$a" ;; esac; set -- "\$@" "\$a"; done
PYTHONIOENCODING=\$enc "$REAL_PYTHON" "\$@" > "$WORK/out.\$\$"; rc=\$?
awk '{ printf "%s\r\n", \$0 }' "$WORK/out.\$\$"; rm -f "$WORK/out.\$\$"
exit \$rc
EOF
cat > "$WORK/bin/sha256sum" <<'EOF'
#!/bin/bash
for f in "$@"; do printf '%s *%s\n' "$(openssl dgst -sha256 < "$f" | awk '{ print $NF }')" "$f"; done
EOF
chmod +x "$WORK/bin/"*
;; esac
win() { PATH="$WORK/bin:$PATH" OSTYPE=msys bash "$@" 2>&1; }

print_test_header "upgrade guard reads its register"
win "$SCRIPTS/acp.upgrade-guard.sh" >/dev/null
assert_equals "0" "$?" "intact enhancements pass"

print_test_header "ci --doctor prints non-ASCII text"
out="$(win "$SCRIPTS/acp.ci.sh" --doctor)"
assert_equals "0" "$?" "exit 0"
assert_contains "$out" "validate-ts" "every step listed"

print_test_header "review --ci fails on a critical finding"
win "$SCRIPTS/acp.review-scan.sh" --ci --include-tests "${PROJECT_ROOT}/tests/fixtures/review-scan/multi-a" >/dev/null
assert_equals "1" "$?" "exit 1"

print_test_header "a review baseline suppresses the findings it recorded"
echo 'const token = "ghp_fixture_baseline_token";' > "$WORK/secret.ts"
win "$SCRIPTS/acp.review-scan.sh" --write-baseline "$WORK/baseline.json" --include-tests "$WORK/secret.ts" >/dev/null
assert_contains "$(cat "$WORK/baseline.json")" "\"$WORK/secret.ts\"" "path recorded unchanged"
win "$SCRIPTS/acp.review-scan.sh" --ci --baseline "$WORK/baseline.json" --include-tests "$WORK/secret.ts" >/dev/null
assert_equals "0" "$?" "recorded finding suppressed"

print_test_header "package install records checksums, so an update refreshes files"
PKG="$WORK/pkg"; PROJ="$WORK/proj"
mkdir -p "$PKG/agent/patterns" "$PROJ/agent"
publish() {
  echo "pattern v$1" > "$PKG/agent/patterns/demo.one.md"
  printf 'name: demo\nversion: %s\ndescription: demo\ncontents:\n  patterns:\n    - name: demo.one.md\n      version: %s\n' "$1" "$1" > "$PKG/package.yaml"
  git -C "$PKG" add -A && git -C "$PKG" -c user.name=t -c user.email=t@example.com commit -qm "v$1"
}
git -C "$PKG" init -q
publish 1.0.0 2>/dev/null
(cd "$PROJ" && win "$SCRIPTS/acp.package-install.sh" --repo "file://$PKG" -y </dev/null >/dev/null)
assert_not_contains "$(cat "$PROJ/agent/manifest.yaml")" "sha256:unknown" "checksum recorded"
publish 1.1.0 2>/dev/null
(cd "$PROJ" && win "$SCRIPTS/acp.package-update.sh" demo --skip-modified -y </dev/null >/dev/null)
assert_equals "pattern v1.1.0" "$(cat "$PROJ/agent/patterns/demo.one.md")" "file refreshed"

print_test_header "third-party clones ignore the user's line-ending settings"
assert_equals "" "$(grep -nE 'git clone --depth' "$SCRIPTS"/*.sh || true)" "every shallow clone sets core.autocrlf=false"

print_suite_summary "Windows behaviour"
