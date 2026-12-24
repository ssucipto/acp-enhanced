#!/usr/bin/env bash
# acp.network-whitelist-validate.sh — Outbound Network Call Validator
# Part of /acp-integrity v1.0 (M56), M64 routes 182/183
#
# Covered rules: IG-01, IG-02, IG-03, IG-05, IG-06

set -euo pipefail
trap 'echo "Error: network-whitelist-validate.sh failed at line $LINENO" >&2; exit 3' ERR

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"
WHITELIST_FILE="${PROJECT_ROOT}/agent/core/network_whitelist.yml"
# shellcheck source=acp.integrity-output.sh
source "${SCRIPT_DIR}/acp.integrity-output.sh"
source "${SCRIPT_DIR}/acp.yaml-parser.sh"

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
      echo "Usage: acp.network-whitelist-validate.sh [--ci] [--json] [file|dir]"
      exit 0
      ;;
    -*) echo "Error: unexpected flag: $1" >&2; exit 2 ;;
    *) TARGET="$1"; shift ;;
  esac
done

WHITELISTED_DOMAINS=()
if [[ -f "$WHITELIST_FILE" ]]; then
  host_count=$(yaml_get_array "$WHITELIST_FILE" "approved_hosts" 2>/dev/null || echo "0")
  if [[ "$host_count" =~ ^[0-9]+$ ]] && [[ "$host_count" -gt 0 ]]; then
    for ((i = 0; i < host_count; i++)); do
      host=$(yaml_get_nested "$WHITELIST_FILE" "approved_hosts[${i}]" 2>/dev/null || true)
      host="${host//$'\r'/}"
      host="${host//\"/}"
      host="${host//\'/}"
      [[ -n "$host" ]] && WHITELISTED_DOMAINS+=("$host")
    done
  fi
else
  echo "Warning: $WHITELIST_FILE not found — all outbound calls flagged" >&2
fi

[[ -e "$TARGET" ]] || { echo "Error: $TARGET not found" >&2; exit 2; }
command -v python3 >/dev/null 2>&1 || { echo "Error: python3 required" >&2; exit 2; }

combined=$(printf '%s\n' ${WHITELISTED_DOMAINS[@]+"${WHITELISTED_DOMAINS[@]}"} \
  | ACP_TARGET="$TARGET" python3 "${SCRIPT_DIR}/acp.network-scan.py")

while IFS= read -r line; do
  if [[ "$line" =~ ^(.+):([0-9]+):(IG-[0-9]+):(.+)$ ]]; then
    ig_emit_finding "${BASH_REMATCH[1]}" "${BASH_REMATCH[2]}" "${BASH_REMATCH[3]}" "${BASH_REMATCH[4]}"
  fi
done <<< "$combined"

ig_finalize_scan "network-whitelist-validate"
