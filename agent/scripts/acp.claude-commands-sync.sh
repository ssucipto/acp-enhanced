#!/bin/bash
# Generate Claude Code slash commands (.claude/commands/) from ACP command sources.
# Maps agent/commands/acp.init.md -> .claude/commands/acp-init.md (slash form).
# Mirrors agent/scripts/acp.cursor-commands-sync.sh (see ADR-6, extended per its
# explicit "third tool ecosystem" trigger for Claude Code's own command directory).
#
# local.*.md: emit local-* wrappers. If the destination already exists, skip
# (do not clobber custom overlays). version-update re-runs this sync (F-127-16);
# skip-if-exists is mandatory.

set -euo pipefail
trap 'echo "Error: acp.claude-commands-sync.sh failed at line $LINENO" >&2; exit 3' ERR

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
CMD_DIR="${ACP_SYNC_CMD_DIR:-$ROOT/agent/commands}"
OUT_DIR="${ACP_SYNC_OUT_DIR:-$ROOT/.claude/commands}"

mkdir -p "$OUT_DIR"

# Shell built-ins only: this runs for every command, and starting a program is slow on Windows.
extract_purpose() {
  local line quote='"' escaped='\"'
  purpose=""
  while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in
      '**Purpose**:'*) purpose="${line#'**Purpose**: '}"; break ;;
    esac
  done < "$1"
  purpose="${purpose%"${purpose##*[![:space:]]}"}"
  [ -n "$purpose" ] || purpose="ACP Enhanced command"
  # YAML frontmatter safety: escape double quotes
  purpose=${purpose//$quote/"$escaped"}
}

emit_wrapper() {
  local cmd_file="$1"
  local skip_if_exists="${2:-false}"
  local base slash_name purpose out_file body
  [ -f "$cmd_file" ] || return 0
  base="${cmd_file##*/}"
  slash_name="${base%.md}"
  slash_name="${slash_name//./-}"
  extract_purpose "$cmd_file"
  out_file="$OUT_DIR/${slash_name}.md"

  if [ "$skip_if_exists" = true ] && [ -f "$out_file" ]; then
    echo "  ⊘ skip existing: ${out_file}"
    return 0
  fi

  IFS= read -r -d '' body <<EOF || true
---
description: "${purpose}"
---

# ACP Command: /${slash_name}

Execute ACP Enhanced command \`/${slash_name}\`.

1. Read and follow **every step** in \`agent/commands/${base}\`.
2. Treat text after the command in the user's message as command arguments (\$ARGUMENTS).
3. Run the command header from the source file, then continue unless the source explicitly waits for input.

**Canonical source**: \`agent/commands/${base}\`
**Equivalent invocations**: \`/${slash_name}\`, \`@${slash_name}\`, \`@agent/commands/${base}\`
EOF
  printf '%s' "$body" > "$out_file"
  count=$((count + 1))
}

count=0
for cmd_file in "$CMD_DIR"/acp.*.md "$CMD_DIR"/git.*.md; do
  emit_wrapper "$cmd_file" false
done

for cmd_file in "$CMD_DIR"/local.*.md; do
  [ -f "$cmd_file" ] || continue
  emit_wrapper "$cmd_file" true
done

echo "Generated ${count} Claude Code slash commands in ${OUT_DIR}/"
