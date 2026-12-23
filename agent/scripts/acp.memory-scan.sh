#!/usr/bin/env bash
# acp.memory-scan.sh — Memory vs constraints prep for Phase 2 LLM analysis (M58)
# Part of /acp-integrity v2.0
#
# Covered rules: IG-58–IG-62 (preparatory — LLM performs semantic comparison)

set -euo pipefail
trap 'echo "Error: memory-scan.sh failed at line $LINENO" >&2; exit 3' ERR

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"
CONSTRAINTS="${PROJECT_ROOT}/agent/core/constraints.yml"
MEMORY_DIR="${PROJECT_ROOT}/agent/memory"

if [[ ! -f "$CONSTRAINTS" ]]; then
  echo "Error: constraints.yml not found at $CONSTRAINTS" >&2
  exit 2
fi

if [[ ! -d "$MEMORY_DIR" ]]; then
  echo "Error: agent/memory/ not found" >&2
  exit 2
fi

# Git Bash does not convert every path for native Python, so convert it here when cygpath exists.
ACP_PROJECT_ROOT="$(cygpath -m "$PROJECT_ROOT" 2>/dev/null || echo "$PROJECT_ROOT")" python3 -c "
import json
import os
import re
import sys
from pathlib import Path

try:
    import yaml
except ImportError:  # e.g. the macOS system python3
    yaml = None


def load_rules(text):
    # Without PyYAML, read only the top-level rules: list: one-line or wrapped scalars.
    if yaml:
        return (yaml.safe_load(text) or {}).get('rules', []) or []
    rules = []
    inside = False
    for line in text.splitlines():
        if not line.strip() or line.lstrip().startswith('#'):
            continue
        if not line[0].isspace() and not line.startswith('-'):
            inside = line.startswith('rules:')
        elif inside and re.match(r'\s*- ', line):
            key, sep, value = line.strip()[2:].partition(': ')
            rules.append({key: value.strip()} if sep else key.strip())
        elif inside and rules:
            if isinstance(rules[-1], dict):
                key = next(iter(rules[-1]))
                rules[-1][key] = (rules[-1][key] + ' ' + line.strip()).strip()
            else:
                rules[-1] += ' ' + line.strip()
    return rules


def dump(out):
    if yaml:
        return yaml.dump(out, default_flow_style=False, allow_unicode=True)
    # JSON scalars are valid YAML, so quoting is left to json.dumps.
    lines = []
    for key, value in out.items():
        if not isinstance(value, list):
            lines.append(f'{key}: {value}')
            continue
        lines.append(f'{key}:' if value else f'{key}: []')
        for item in value:
            for i, (k, v) in enumerate(item.items()):
                plain = isinstance(v, int) or re.fullmatch(r'[A-Za-z_][\w./-]*', v)
                lines.append(('- ' if i == 0 else '  ') + f'{k}: ' + (str(v) if plain else json.dumps(v, ensure_ascii=False)))
    return '\n'.join(lines) + '\n'


sys.stdout.reconfigure(encoding='utf-8')
root = Path(os.environ['ACP_PROJECT_ROOT'])
constraints_path = root / 'agent/core/constraints.yml'
memory_dir = root / 'agent/memory'

hard_rules = []
for item in load_rules(constraints_path.read_text(encoding='utf-8')):
    if isinstance(item, dict):
        for k, v in item.items():
            hard_rules.append({'id': k, 'text': str(v).strip()})
    elif isinstance(item, str):
        hard_rules.append({'id': item, 'text': item})

entries = []
for path in sorted(memory_dir.glob('*.md')):
    text = path.read_text(encoding='utf-8', errors='replace')
    entries.append({
        'file': path.relative_to(root).as_posix(),
        'bytes': len(text.encode('utf-8')),
        'preview': text[:500].replace('\\n', ' ')[:200],
    })

out = {
    'phase2': 'memory-scan',
    'verdict_hint': 'REQUIRES_HUMAN_REVIEW',
    'max_confidence': 'LOW',
    'constraints_hard_rules': hard_rules,
    'memory_files': entries,
}
print(dump(out))
" 2>&1

exit 0
