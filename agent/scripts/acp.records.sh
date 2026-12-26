#!/usr/bin/env bash
# acp.records.sh — read, check and archive a project's records (M103)
#
# Usage:
#   acp.records.sh current                   Only the active part of agent/progress.yaml
#   acp.records.sh check [--since REF] [--strict]
#                                            Plan and task files that disagree; findings that
#                                            are duplicated or disappeared. Warns only.
#   acp.records.sh archive [--apply] [--keep N]
#                                            Move closed findings and old work notes to
#                                            agent/memory/archive/. Without --apply: preview.

set -euo pipefail

# shellcheck source=acp.python-compat.sh
source "$(dirname "${BASH_SOURCE[0]}")/acp.python-compat.sh"
trap 'echo "[acp.records] Error on line ${LINENO}" >&2; exit 1' ERR

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "${SCRIPT_DIR}/../.."

case "${1:-}" in
  ""|-h|--help) sed -n '2,13s/^# \{0,1\}//p' "${SCRIPT_DIR}/acp.records.sh"; exit 0 ;;
esac

rc=0
python3 -I "${SCRIPT_DIR}/acp.records.py" "$@" || rc=$?
exit "${rc}"
