#!/usr/bin/env bash
# acp.insights.sh — show how ACP commands are used in this project, with the user's permission
#
# Usage: bash agent/scripts/acp.insights.sh [--days N] [--unused] [--no-history]
#        bash agent/scripts/acp.insights.sh --consent status|question|asked|yes|no|forget
#
# Exit codes: 0 done, 2 usage, 3 nothing could be counted, 4 permission not given yet.
# The answer is personal, so it is stored in ~/.acp and never in the project.
# No network. No report is saved.

set -euo pipefail
trap 'echo "[acp.insights] Error on line ${LINENO}" >&2; exit 1' ERR

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"
# shellcheck source=acp.python-compat.sh
source "${SCRIPT_DIR}/acp.python-compat.sh"

CLAUDE_DIR="${CLAUDE_CONFIG_DIR:-${HOME}/.claude}"
CONSENT_FILE="${HOME}/.acp/insights-consent"
# Raise this when the question changes, for example to read another tool's history.
# Everyone is then asked again.
CONSENT_VERSION=1
DAYS=90
UNUSED=no
HISTORY=ask

usage() { sed -n '4,5p' "${BASH_SOURCE[0]}" | sed 's/^# //'; }

# Prints: yes, no, asked, or none.
consent_state() {
  local version="" answer=""
  if [[ -f "$CONSENT_FILE" ]]; then
    version="$(sed -n 's/^version: *//p' "$CONSENT_FILE" | tr -d '\r')"
    answer="$(sed -n 's/^answer: *//p' "$CONSENT_FILE" | tr -d '\r')"
  fi
  # A "no" stays a "no", also when the question changes.
  if [[ "$answer" == "no" ]]; then echo no; return 0; fi
  [[ "$version" == "$CONSENT_VERSION" ]] || { echo none; return 0; }
  case "$answer" in yes|asked) echo "$answer" ;; *) echo none ;; esac
}

save_consent() {
  mkdir -p "$(dirname "$CONSENT_FILE")"
  ( umask 077; printf 'version: %s\nanswer: %s\ndate: %s\n' "$CONSENT_VERSION" "$1" "$(date +%Y-%m-%d)" > "$CONSENT_FILE" )
}

question() {
  cat <<'EOF'
May ACP count which ACP commands you use, to suggest better workflows?

  Reads:   the Claude Code history of the current project, on this computer.
  Shows:   command names, their flags, counts and dates. Never your messages, code or file names.
  Sends:   nothing by itself. The counts appear in this chat, so your AI provider sees them,
           like everything else in the chat.
  Stores:  only your answer, in ~/.acp/insights-consent. It covers all your ACP projects, and
           each report reads only the project it is run in.
  Runs:    only when you use /acp-insights.

Answer yes or no. You can change it later with: /acp-insights --consent no
EOF
}

consent() {
  case "$1" in
    status)
      if [[ "$(consent_state)" == "none" && ! -d "${CLAUDE_DIR}/projects" ]]; then echo unavailable; else consent_state; fi ;;
    question) question ;;
    asked) [[ "$(consent_state)" != "none" ]] || save_consent asked ;;
    yes) save_consent yes; echo "Saved: yes. /acp-insights may read this project's Claude Code history." ;;
    no) save_consent no; echo "Saved: no. ACP will not read your history or ask again." ;;
    forget) rm -f "$CONSENT_FILE"; echo "Your answer was removed." ;;
    *) echo "Error: --consent takes status, question, asked, yes, no or forget" >&2; exit 2 ;;
  esac
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --consent)
      [[ $# -eq 2 ]] || { echo "Error: --consent takes one value and no other flags" >&2; exit 2; }
      consent "$2"
      exit 0 ;;
    --days)
      [[ $# -ge 2 && "$2" =~ ^[1-9][0-9]{0,3}$ ]] || { echo "Error: --days needs a number from 1 to 9999" >&2; exit 2; }
      DAYS="$2"; shift 2 ;;
    --unused) UNUSED=yes; shift ;;
    --no-history) HISTORY=no; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Error: unexpected argument: $1" >&2; usage >&2; exit 2 ;;
  esac
done

command -v python3 >/dev/null 2>&1 || { echo "Error: python3 is required" >&2; exit 2; }

if [[ "$HISTORY" == "ask" ]]; then
  case "$(consent_state)" in
    yes) HISTORY=yes ;;
    no) HISTORY=no ;;
    *) question; echo; echo "Nothing was read. Use --no-history for suggestions from project files only."; exit 4 ;;
  esac
fi

# Windows Python needs C:/ paths.
native() { printf '%s\n' "$1" | acp_native_paths; }
ACP_ROOT="$(native "$ROOT")" ACP_CLAUDE_DIR="$(native "$CLAUDE_DIR")" ACP_HISTORY="$HISTORY" \
  ACP_DAYS="$DAYS" ACP_UNUSED="$UNUSED" python3 "${SCRIPT_DIR}/acp.insights.py" || exit $?
