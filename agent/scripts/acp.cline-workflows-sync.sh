#!/usr/bin/env bash
# Generate Cline workflows (.clinerules/workflows/) from ACP's command documents, on request.
# agent/commands/acp.init.md becomes .clinerules/workflows/acp-init.md; type /acp-init.md in Cline.
# A workflow with the same name that ACP did not write is left alone.

set -euo pipefail
trap 'echo "Error: acp.cline-workflows-sync.sh failed at line $LINENO" >&2; exit 3' ERR

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
CMD_DIR="${ACP_SYNC_CMD_DIR:-$ROOT/agent/commands}"
OUT_DIR="${ACP_SYNC_OUT_DIR:-$ROOT/.clinerules/workflows}"

if [ -f "$ROOT/.clinerules" ]; then
  echo "Not generated: .clinerules is a file here. Cline needs a folder for workflows: move the file to .clinerules/rules.md first." >&2
  exit 1
fi
mkdir -p "$OUT_DIR"

count=0
for doc in "$CMD_DIR"/acp.*.md "$CMD_DIR"/git.*.md "$CMD_DIR"/local.*.md; do
  [ -f "$doc" ] || continue
  base="${doc##*/}"; name="${base%.md}"; name="${name//./-}"
  out="$OUT_DIR/$name.md"
  if [ -f "$out" ] && ! grep -qF "**Canonical source**: \`agent/commands/$base\`" "$out"; then
    echo "  skipped, not written by ACP: ${out#"$ROOT"/}"
    continue
  fi
  printf '%s\n' "# ACP command: $name" "" \
    "1. Read and follow **every step** in \`agent/commands/$base\`." \
    "2. Treat the text after the command in the user's message as its arguments." \
    "3. Where that document names another command, such as \`/acp-commit\`, read \`agent/commands/acp.commit.md\` in the same way." "" \
    "**Canonical source**: \`agent/commands/$base\`" > "$out"
  count=$((count + 1))
done
echo "Generated ${count} Cline workflows in ${OUT_DIR}/"
