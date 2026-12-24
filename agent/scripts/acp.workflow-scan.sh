#!/usr/bin/env bash
# acp.workflow-scan.sh — GitHub Actions scanner
# Part of /acp-integrity (M97, ADR-32)
#
# Covered rules: IG-44, IG-64, IG-66, IG-68, IG-71
# Built-in checks always run. zizmor (offline) and actionlint are added when installed,
# unless integrations.workflow_linters.enabled is false. --require-tools fails without them.

set -euo pipefail
trap 'echo "Error: workflow-scan.sh failed at line $LINENO" >&2; exit 3' ERR

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=acp.integrity-output.sh
source "${SCRIPT_DIR}/acp.integrity-output.sh"
# shellcheck source=acp.preferences.sh
source "${SCRIPT_DIR}/acp.preferences.sh"

TARGET=".github/workflows"
REQUIRE_TOOLS=false
IG_REMAINING_ARGS=()
ig_parse_common_args "$@"
set -- ${IG_REMAINING_ARGS[@]+"${IG_REMAINING_ARGS[@]}"}
while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help)
      echo "Usage: acp.workflow-scan.sh [--ci] [--json] [--sarif file] [--require-tools] [workflow_dir]"
      exit 0
      ;;
    --require-tools) REQUIRE_TOOLS=true; shift ;;
    -*) echo "Error: unexpected flag: $1" >&2; exit 2 ;;
    *) [[ -d "$1" ]] || { echo "Error: $1 is not a folder" >&2; exit 2; }; TARGET="$1"; shift ;;
  esac
done

command -v python3 >/dev/null 2>&1 || { echo "Error: python3 required" >&2; exit 2; }
if ! compgen -G "$TARGET/*.yml" >/dev/null && ! compgen -G "$TARGET/*.yaml" >/dev/null; then
  echo "[ACP] no workflows at ${TARGET}; nothing to scan" >&2
  ig_finalize_scan "workflow-scan"
fi

work="$(mktemp -d)"
# Bash 3.2 hands status 0 to an EXIT trap after an unbound-variable abort.
ACP_DONE=false
trap '_rc=$?; rm -rf "$work"; [ "$ACP_DONE" = true ] || [ "$_rc" -ne 0 ] || { echo "ERROR: acp.workflow-scan.sh stopped before finishing" >&2; _rc=3; }; exit "$_rc"' EXIT
zizmor_report="-"
actionlint_report="-"
enabled=false
if command -v zizmor >/dev/null 2>&1 || command -v actionlint >/dev/null 2>&1; then
  [[ "$(get_preference_or "acp" "integrations.workflow_linters.enabled" "auto" 2>/dev/null || echo auto)" == "false" ]] || enabled=true
fi

if [[ "$enabled" == "true" ]] && command -v zizmor >/dev/null 2>&1; then
  # Without --offline, zizmor would call the GitHub API. It exits 11-14 when it has findings.
  rc=0
  zizmor --offline --no-progress --format json "$TARGET" > "$work/zizmor.json" 2> "$work/zizmor.err" || rc=$?
  if [[ $rc -eq 0 || ( $rc -ge 11 && $rc -le 14 ) ]]; then
    zizmor_report="$work/zizmor.json"
  else
    cat "$work/zizmor.err" >&2
    echo "Error: zizmor failed (exit $rc)" >&2; exit 3
  fi
elif [[ "$REQUIRE_TOOLS" == "true" ]]; then
  echo "Error: zizmor is required but not available" >&2; exit 2
fi

if [[ "$enabled" == "true" ]] && command -v actionlint >/dev/null 2>&1; then
  rc=0
  actionlint -format '{{json .}}' "$TARGET"/*.y*ml > "$work/actionlint.json" 2> "$work/actionlint.err" || rc=$?
  if [[ $rc -le 1 ]]; then
    actionlint_report="$work/actionlint.json"
  else
    cat "$work/actionlint.err" >&2
    echo "Error: actionlint failed (exit $rc)" >&2; exit 3
  fi
elif [[ "$REQUIRE_TOOLS" == "true" ]]; then
  echo "Error: actionlint is required but not available" >&2; exit 2
fi

combined="$(python3 "${SCRIPT_DIR}/acp.workflow-scan.py" "$TARGET" "$zizmor_report" "$actionlint_report")"
while IFS=$'\t' read -r file line rule severity message; do
  [[ -z "$file" ]] || ig_emit_finding "$file" "$line" "$rule" "$message" "$severity"
done <<< "$combined"

rm -rf "$work"
trap - EXIT

ig_finalize_scan "workflow-scan"
