#!/usr/bin/env bash
# Unit: acp.package-search.sh reads each repository's own default branch (M96 task-418).
# Offline: a stub curl answers for GitHub.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
source "${PROJECT_ROOT}/tests/common.sh"

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
mkdir "$WORK/bin"
cat > "$WORK/pretty.json" << 'EOF'
{
  "total_count": 2,
  "items": [
    {
      "id": 1,
      "full_name": "alice/acp-one",
      "owner": { "login": "alice", "id": 7 },
      "description": "First, \"quoted\" package",
      "stargazers_count": 12,
      "license": null,
      "default_branch": "mainline",
      "score": 1.0
    },
    {
      "id": 2,
      "full_name": "bob/acp-two",
      "description": null,
      "stargazers_count": 3,
      "default_branch": "develop"
    }
  ]
}
EOF
tr -d '\n' < "$WORK/pretty.json" | sed 's/": /":/g; s/,   */,/g; s/{  */{/g; s/  *}/}/g' > "$WORK/compact.json"
cat > "$WORK/bin/curl" << 'EOF'
#!/bin/sh
for url; do :; done
echo "$url" >> "$STUB_DIR/urls"
case "$url" in
  *api.github.com*) cat "$STUB_DIR/response.json" ;;
  *alice/acp-one/mainline/*) printf 'name: one\nversion: 1.2.3\n' ;;
  *bob/acp-two/develop/*) printf 'name: two\nversion: 4.5.6\n' ;;
  *) exit 22 ;;
esac
EOF
chmod +x "$WORK/bin/curl"

for style in pretty compact; do
    print_test_header "package-search with ${style} JSON"
    cp "$WORK/${style}.json" "$WORK/response.json"
    : > "$WORK/urls"
    out="$(STUB_DIR="$WORK" PATH="$WORK/bin:$PATH" bash "${PROJECT_ROOT}/agent/scripts/acp.package-search.sh" acp 2>&1)"
    assert_true "exits 0" "$?"
    assert_contains "$(cat "$WORK/urls")" "alice/acp-one/mainline/package.yaml" "uses the default branch"
    assert_contains "$out" "1. one (1.2.3) ⭐ 12" "version and stars read"
    assert_contains "$out" 'First, "quoted" package' "description read"
    assert_contains "$out" "2. two (4.5.6) ⭐ 3" "second repository read"
    assert_not_contains "$out" "null" "null description hidden"
done

print_suite_summary
