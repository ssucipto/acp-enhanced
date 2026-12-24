#!/usr/bin/env bash
# acp.unicode-scan.sh — Hidden Unicode Character Scanner
# Part of /acp-integrity v1.0 (M56), M64 routes 179/182
#
# Covered rules: IG-14–IG-16, IG-20, IG-38, IG-39, IG-61

set -euo pipefail
trap 'echo "Error: unicode-scan.sh failed at line $LINENO" >&2; exit 3' ERR

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=acp.integrity-output.sh
source "${SCRIPT_DIR}/acp.integrity-output.sh"

TARGET="."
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
    -h|--help)
      echo "Usage: acp.unicode-scan.sh [--ci] [--json] [file|dir]"
      exit 0
      ;;
    -*) echo "Error: unexpected flag: $1" >&2; exit 2 ;;
    *) TARGET="$1"; shift ;;
  esac
done

if ! command -v python3 &>/dev/null; then
  echo "Error: python3 required" >&2
  exit 2
fi

if [[ ! -e "$TARGET" ]]; then
  echo "Error: $TARGET not found" >&2
  exit 2
fi

combined=$(ACP_TARGET="$TARGET" python3 "${SCRIPT_DIR}/acp.unicode-scan.py")

while IFS= read -r line; do
  [[ -z "$line" ]] && continue
  if [[ "$line" =~ ^(.+):([0-9]+):(IG-[0-9]+):(.+)$ ]]; then
    message="${BASH_REMATCH[4]}"
    severity=""
    # An optional severity follows a tab.
    [[ "$message" != *$'\t'* ]] || { severity="${message##*$'\t'}"; message="${message%$'\t'*}"; }
    ig_emit_finding "${BASH_REMATCH[1]}" "${BASH_REMATCH[2]}" "${BASH_REMATCH[3]}" "$message" "$severity"
  fi
done <<< "$combined"

ig_finalize_scan "unicode-scan"
