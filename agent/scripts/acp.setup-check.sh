#!/usr/bin/env bash
# acp.setup-check.sh — what a project should decide or fill in itself (M104)
#
# Runs after an installation or update, and in /acp-init. It only prints: it never
# changes a file, never uses the network, and always leaves the decision to the project.
#
# Usage: bash agent/scripts/acp.setup-check.sh [--quiet]
#   --quiet   print nothing when there is nothing to decide

set -euo pipefail
trap 'echo "[acp.setup-check] Error on line ${LINENO}" >&2; exit 1' ERR

cd "$(dirname "${BASH_SOURCE[0]}")/../.."
QUIET=false
case "${1:-}" in
  "") ;;
  --quiet) QUIET=true ;;
  -h|--help) echo "Usage: acp.setup-check.sh [--quiet]"; echo "  Lists what this project should decide or fill in. Changes nothing."; exit 0 ;;
  *) echo "Unknown option: $1" >&2; exit 2 ;;
esac

IDENTITY=agent/core/identity.yml
COUNT=0
item() { COUNT=$((COUNT + 1)); [[ "$COUNT" -gt 1 ]] || echo "For you to decide (ACP changes none of this by itself):"; echo "  $COUNT. $1"; shift; for line in "$@"; do echo "     $line"; done; }

value() { # KEY : a top-level key, or a key below git_workflow
  awk -v key="$1" '
    { sub(/\r$/, "") }
    /^git_workflow:/ { on = 1; next }
    /^[^ #]/ { on = 0 }
    ($0 ~ "^" key ":" || (on && $1 == key ":")) { sub(/^[^:]*:[ \t]*/, ""); sub(/[ \t]+#.*$/, ""); gsub(/["\047]/, ""); print; exit }
  ' "$IDENTITY" 2>/dev/null || true
}

# ACP's own repository has nothing to fill in.
if [[ "$(value project)" == agent-context-protocol ]] && grep -q 'This project is the ACP protocol itself' AGENTS.md 2>/dev/null \
  && [[ -f scripts/acp-validate.ts ]]; then
  [[ "$QUIET" == true ]] || echo "Nothing to decide."
  exit 0
fi

if [[ -f "$IDENTITY" ]]; then
  # What this computer last saw of the remote. Without that, say nothing about branches that may exist.
  remote="$(git for-each-ref --format='%(refname)' refs/remotes/origin 2>/dev/null | sed 's|^refs/remotes/origin/||' | grep -vx HEAD || true)"
  known() { [[ -z "$remote" ]] || printf '%s\n' "$remote" | grep -qxF -- "$1"; }
  production="$(value production_branch)"; working="$(value default_working_branch)"
  if [[ -z "$production" || -z "$working" ]]; then
    main="$(git symbolic-ref -q --short refs/remotes/origin/HEAD 2>/dev/null | sed 's|^origin/||' || true)"
    if [[ -z "$main" ]]; then for name in main mainline master; do if [[ -n "$remote" ]] && known "$name"; then main="$name"; break; fi; done; fi
    main="${main:-main}"; work="$main"
    if [[ -n "$remote" ]] && known develop; then work=develop; fi
    item "Name your branches in $IDENTITY, so that agents and /acp-pr use the right ones. This would fit:" \
      "git_workflow:" "  default_working_branch: $work" "  production_branch: $main"
  else
    for name in "$working" "$production"; do
      known "$name" || item "$IDENTITY names the branch '$name', but the remote has no such branch." "Correct git_workflow, or create the branch. If it is new, run: git fetch"
      [[ "$working" != "$production" ]] || break
    done
  fi
  case "$(value project)" in
    ""|YOUR_*|agent-context-protocol) item "Give your project's name in $IDENTITY. It still has ACP's example." ;;
  esac
fi

if [[ -f AGENTS.md ]]; then
  who="$(awk '/^## Who You Are/ { on = 1 } /^## Context Loading Protocol/ { on = 0 } on' AGENTS.md)"
  # What is left without ACP's standard paragraph
  own="$(printf '%s\n' "$who" | tr -d '\r' | grep -vE '^(## Who You Are|You are an AI coding assistant working on this project under the|Agent Context Protocol \(ACP\) Enhanced framework\. You have structured|access to persistent project memory, a task routing system, and a|self-improving correction layer\.|<!-- TODO: Add 2-3 sentences.*|---|[[:space:]]*)$' || true)"
  case "${own:-none}" in
    none|*"This project is the ACP protocol itself"*)
      item "Describe your project in AGENTS.md, under 'Who You Are'. Agents read it in every session." ;;
  esac
fi

waiting="$(git ls-files -co --exclude-standard -- '*.acp-new' 2>/dev/null | while IFS= read -r f; do if [[ -f "$f" ]]; then echo "$f"; fi; done || true)"
if [[ -n "$waiting" ]]; then
  item "$(printf '%s\n' "$waiting" | wc -l | tr -d ' ') ACP file(s) that you changed have a newer version beside them, called <file>.acp-new." \
    "Compare them when it suits you, take over what you want, and delete the .acp-new file. Your files work until then." \
    "First ones: $(printf '%s\n' "$waiting" | head -3 | sed 's/\.acp-new$//' | paste -sd ' ' -)"
fi

if [[ "$COUNT" -eq 0 && "$QUIET" != true ]]; then echo "Nothing to decide."; fi
