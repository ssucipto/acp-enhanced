#!/usr/bin/env bash
# acp.guard.sh — checks before the steps that are expensive to get wrong (M104)
#
# Usage:
#   acp.guard.sh merge [PR]         GitHub's checks passed, and no review comment is open
#   acp.guard.sh review [PR]        Only the open review comments
#   acp.guard.sh proof [--base REF] [--fix|--feature]
#                                   High-risk areas: the new tests pass, and for a bug fix
#                                   they fail on the old code. Works in a temporary copy.
#   acp.guard.sh tested             /acp-ci passed on exactly this commit, on this computer
#   acp.guard.sh hook               For Claude Code: ask before a merge, release, force-push
#                                   or deploy. Reads the hook's JSON from standard input.
#   acp.guard.sh install-hook [--apply]    Show, or add, that hook in .claude/settings.json
#   acp.guard.sh remove-hook [--apply]     Show, or take out, that hook
#
# Three answers: PASSED (exit 0), BLOCKED (1), NOT CHECKED (2). "Not checked" is never a pass.
# Settings: agent/configurables/guards.local.yml, see guards.local.template.yml beside it.
# In mode "warn", the default, the answer is printed and the exit code is 0. --strict, or mode
# "block", uses the real exit code.

set -euo pipefail

# shellcheck source=acp.python-compat.sh
source "$(dirname "${BASH_SOURCE[0]}")/acp.python-compat.sh"
trap 'echo "[acp.guard] Error on line ${LINENO}" >&2; exit 2' ERR

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "${SCRIPT_DIR}/../.."

case "${1:-}" in
  ""|-h|--help) sed -n '2,19s/^# \{0,1\}//p' "${SCRIPT_DIR}/acp.guard.sh"; exit 0 ;;
esac

rc=0
python3 -I "${SCRIPT_DIR}/acp.guard.py" "$@" || rc=$?
exit "${rc}"
