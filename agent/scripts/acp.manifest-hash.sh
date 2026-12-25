#!/usr/bin/env bash
# acp.manifest-hash.sh — SHA-256 Manifest Generator & Verifier
# Part of /acp-integrity v1.0 (M56), M64 routes 182/183
#
# Covered rules: IG-42 (framework tamper detection via --verify)

set -euo pipefail
trap 'echo "Error: manifest-hash.sh failed at line $LINENO" >&2; exit 3' ERR

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"
MANIFEST_FILE="${PROJECT_ROOT}/agent/integrity-manifest.yaml"
# shellcheck source=acp.integrity-output.sh
source "${SCRIPT_DIR}/acp.integrity-output.sh"

TRACKED_FILES=(
  "AGENTS.md"
  "CLAUDE.md"
  ".github/copilot-instructions.md"
  "agent/core/identity.yml"
  "agent/core/constraints.yml"
  "agent/core/routing.yml"
  "agent/core/network_whitelist.yml"
)

TRACKED_DIRS=(
  "agent/core"
  "agent/skills"
  "agent/scripts"
  ".cursor/commands"
  ".claude/commands"
  ".github/prompts"
  ".opencode/commands"
)

MODE=""
SINGLE_FILE=""
OUTPUT_FILE=""

IG_PREFS_ROOT="${IG_PREFS_ROOT:-$PROJECT_ROOT}"
IG_REMAINING_ARGS=()
ig_parse_common_args "$@"
set -- ${IG_REMAINING_ARGS[@]+"${IG_REMAINING_ARGS[@]}"}
while [[ $# -gt 0 ]]; do
  case "$1" in
    --generate) MODE="generate"; shift ;;
    --verify|--diff) MODE="verify"; shift ;;
    --file) SINGLE_FILE="${2?--file needs a value}"; shift 2 ;;
    --output) OUTPUT_FILE="${2?--output needs a value}"; shift 2 ;;
    -h|--help)
      echo "Usage: acp.manifest-hash.sh --generate|--verify [--output path] [--ci] [--json] [--sarif file] [--baseline file] [--file path]"
      exit 0
      ;;
    -*) echo "Error: unexpected flag: $1" >&2; exit 2 ;;
    *) echo "Error: unexpected argument: $1" >&2; exit 2 ;;
  esac
done


collect_tracked_paths() {
  local d dirs=()
  for d in "${TRACKED_DIRS[@]}"; do
    [[ -d "${PROJECT_ROOT}/${d}" ]] && dirs+=("$d")
  done
  {
    printf '%s\n' "${TRACKED_FILES[@]}"
    [[ -z "$SINGLE_FILE" ]] || printf '%s\n' "$SINGLE_FILE"
    if [[ ${#dirs[@]} -gt 0 ]]; then
      (cd "$PROJECT_ROOT" && find "${dirs[@]}" -type f \
        ! -path '*/node_modules/*' ! -path '*/.git/*' ! -path '*/__pycache__/*' ! -name '.DS_Store')
    fi
  } | LC_ALL=C sort -u
}

# Print "<sha256><TAB><path>" for every tracked path, hashing in batches rather
# than one process per file. A path that is not on disk gets the hash MISSING.
hash_tracked_paths() {
  local paths f hasher
  if command -v sha256sum >/dev/null 2>&1; then hasher=(sha256sum)
  elif command -v shasum >/dev/null 2>&1; then hasher=(shasum -a 256)
  else echo "Error: sha256sum or shasum required" >&2; return 2; fi
  paths="$(collect_tracked_paths)"
  {
    while IFS= read -r f; do
      [[ -f "${PROJECT_ROOT}/${f}" ]] || printf 'MISSING\t%s\n' "$f"
    done <<< "$paths"
    while IFS= read -r f; do
      [[ ! -f "${PROJECT_ROOT}/${f}" ]] || printf '%s\0' "$f"
    done <<< "$paths" | (cd "$PROJECT_ROOT" && xargs -0 "${hasher[@]}") |
      awk '{ print substr($0, 1, 64) "\t" substr($0, 67) }'
  } | LC_ALL=C sort -t "$(printf '\t')" -k2
}

if [[ -z "$MODE" ]]; then
  echo "Error: --generate or --verify required" >&2
  exit 2
fi

if [[ "$MODE" == "generate" ]]; then
  today="$(date +%Y-%m-%d)"
  hashes="$(hash_tracked_paths)"
  {
    echo "# agent/integrity-manifest.yaml"
    echo "# SHA-256 hashes of ACP framework files — generated ${today}"
    echo "# Used by /acp-integrity --diff for tamper detection (separate from package manifest.yaml)"
    echo ""
    echo "version: \"1.1\""
    echo "generated: \"${today}\""
    echo "files:"
    awk -F '\t' -v today="$today" '{
      printf "  - path: \"%s\"\n    sha256: \"%s\"\n    last_verified: \"%s\"\n", $2, $1, today
    }' <<< "$hashes"
  } | tee "${OUTPUT_FILE:-$MANIFEST_FILE}"
  echo "✓ Manifest generated" >&2
  exit 0
fi

if [[ ! -f "$MANIFEST_FILE" ]]; then
  echo "Error: $MANIFEST_FILE not found. Run --generate first." >&2
  exit 2
fi

# One awk pass: read the manifest into a map (checking its shape), then compare
# it with the hashes on disk. Prints "<path><TAB><message>" per problem.
actual_hashes="$(hash_tracked_paths)"
problems="$(awk -F '\t' '
  function value(line) { sub(/^[^"]*"/, "", line); sub(/".*$/, "", line); return line }
  FNR == NR {
    sub(/\r$/, "")
    if ($0 ~ /^files:[[:space:]]*$/) { in_files = 1; next }
    if (!in_files || $0 ~ /^[[:space:]]*(#|$)/) next
    if ($0 ~ /^  - path: "[^"]+"$/) {
      if (path != "") bad = 1
      path = value($0)
      next
    }
    if ($0 ~ /^    sha256: "([0-9a-f]+|MISSING)"$/) {
      hash = value($0)
      if (path == "" || (hash != "MISSING" && length(hash) != 64)) bad = 1
      expected[path] = hash; path = ""
      next
    }
    if ($0 !~ /^    last_verified: "[^"]*"$/) bad = 1
    next
  }
  $2 != "" {
    seen[$2] = 1
    if (!($2 in expected)) print $2 "\tfile not in manifest (sha256: " substr($1, 1, 12) "...)"
    else if ($1 != expected[$2])
      print $2 "\thash mismatch (expected " substr(expected[$2], 1, 12) "..., actual " substr($1, 1, 12) "...)"
  }
  END {
    if (!in_files || bad || path != "") print "agent/integrity-manifest.yaml\tintegrity-manifest.yaml is malformed"
    for (p in expected) if (!(p in seen)) print p "\tlisted in manifest but missing or no longer tracked"
  }
' "$MANIFEST_FILE" - <<< "$actual_hashes")"

while IFS=$'\t' read -r f message; do
  [[ -z "$f" ]] || ig_emit_finding "$f" "0" "IG-42" "$message"
done <<< "$problems"

ig_finalize_scan "manifest-hash"
