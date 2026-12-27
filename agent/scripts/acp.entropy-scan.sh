#!/usr/bin/env bash
# acp.entropy-scan.sh — Shannon Entropy Calculator for String Literals
# Part of /acp-integrity v1.0 (M56), M64 routes 179/182
#
# Covered rules: IG-17 (entropy), IG-18 (hex/base64 runtime decoding)
# Shared machine mode: --review-sc01 emits SC-01 TSV findings for
# secret-like high-entropy assignments so /acp-review reuses the same
# Shannon entropy calculation instead of copying it.

set -euo pipefail
trap 'echo "Error: entropy-scan.sh failed at line $LINENO" >&2; exit 3' ERR

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=acp.integrity-output.sh
source "${SCRIPT_DIR}/acp.integrity-output.sh"

DEFAULT_THRESHOLD="4.5"
THRESHOLD="$DEFAULT_THRESHOLD"
TARGET="."
REVIEW_SC01_MODE=false

IG_REMAINING_ARGS=()
ig_parse_common_args "$@"
# Restore positionals only when non-empty: "${arr[@]:-}" injects a single
# empty-string argument for an empty array, which downstream loops treat
# as a scan target (CodeRabbit PR#13 / F-107-01).
if [[ ${#IG_REMAINING_ARGS[@]} -gt 0 ]]; then
  set -- "${IG_REMAINING_ARGS[@]}"
else
  set --
fi
while [[ $# -gt 0 ]]; do
  case "$1" in
    --threshold)
      [[ $# -ge 2 ]] || { echo "Error: --threshold requires a number" >&2; exit 2; }
      THRESHOLD="$2"; shift 2 ;;
    --review-sc01) REVIEW_SC01_MODE=true; shift ;;
    -h|--help)
      echo "Usage: acp.entropy-scan.sh [--ci] [--json] [--threshold N] [--review-sc01] [file|dir]"
      exit 0
      ;;
    -*) echo "Error: unexpected flag: $1" >&2; exit 2 ;;
    *) TARGET="$1"; shift ;;
  esac
done

if ! command -v python3 &>/dev/null; then
  echo "Warning: python3 not found — entropy scan requires Python 3" >&2
  exit 2
fi

# Reads file paths on stdin, so a whole tree needs one Python process.
run_entropy_python() {
  ACP_THRESHOLD="$THRESHOLD" ACP_REVIEW_SC01_MODE="$REVIEW_SC01_MODE" \
    python3 "${SCRIPT_DIR}/acp.entropy-scan.py"
}

list_files() {
  local file
  if [[ -f "$TARGET" ]]; then
    printf '%s\n' "$TARGET"
    return 0
  fi
  while IFS= read -r file; do
    case "$file" in
      */node_modules/*|*/.git/*|*.min.js) continue ;;
      */package-lock.json|*/pnpm-lock.yaml|*/integrity-manifest.yaml)
        # Lockfiles hold checksums, not secrets. SC-01 needs a secret name, so it still reads them.
        [[ "$REVIEW_SC01_MODE" == "true" ]] || continue ;;
    esac
    case "$file" in
      *.ts|*.tsx|*.js|*.jsx|*.py|*.sh|*.ps1|*.psm1|*.psd1|*.yml|*.yaml|*.md|*.json) printf '%s\n' "${file#./}" ;;
    esac
  done < <(find "$TARGET" -type f 2>/dev/null | LC_ALL=C sort)
}

if [[ ! -e "$TARGET" ]]; then
  echo "Error: $TARGET not found" >&2
  exit 2
fi

if [[ "$REVIEW_SC01_MODE" == "true" ]]; then
  list_files | acp_native_paths | run_entropy_python
  exit 0
fi

combined="$(list_files | acp_native_paths | run_entropy_python)"
while IFS= read -r line; do
  if [[ "$line" =~ ^(.+):([0-9]+):(IG-[0-9]+):(.+)$ ]]; then
    ig_emit_finding "${BASH_REMATCH[1]}" "${BASH_REMATCH[2]}" "${BASH_REMATCH[3]}" "${BASH_REMATCH[4]}"
  fi
done <<< "$combined"

ig_finalize_scan "entropy-scan"
