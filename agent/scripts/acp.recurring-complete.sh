#!/usr/bin/env bash
# acp.recurring-complete.sh — Mark a recurring task complete and advance next_due (F-068-03 / F-062-03)
#
# Usage: acp.recurring-complete.sh --id <task-id> [--findings-count N] [--date YYYY-MM-DD]
#
# Updates agent/progress.yaml recurring_tasks: last_run, next_due (from frequency), status.

set -euo pipefail

# shellcheck source=acp.python-compat.sh
source "$(dirname "${BASH_SOURCE[0]}")/acp.python-compat.sh"
trap 'echo "Error: recurring-complete.sh failed at line $LINENO" >&2; exit 3' ERR

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"
PROGRESS_FILE="${PROJECT_ROOT}/agent/progress.yaml"

TASK_ID=""
FINDINGS_COUNT=""
RUN_DATE="$(date +%Y-%m-%d)"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --id) TASK_ID="${2?--id needs a value}"; shift 2 ;;
    --findings-count) FINDINGS_COUNT="${2?--findings-count needs a value}"; shift 2 ;;
    --date) RUN_DATE="${2?--date needs a value}"; shift 2 ;;
    -h|--help)
      echo "Usage: acp.recurring-complete.sh --id <task-id> [--findings-count N] [--date YYYY-MM-DD]"
      exit 0
      ;;
    *) echo "Unknown option: $1" >&2; exit 2 ;;
  esac
done

if [[ -z "$TASK_ID" ]]; then
  echo "Error: --id required" >&2
  exit 2
fi

if ! command -v python3 &>/dev/null; then
  echo "Error: python3 required" >&2
  exit 2
fi

python3 - "$PROGRESS_FILE" "$TASK_ID" "$RUN_DATE" "${FINDINGS_COUNT:-}" <<'PY'
import re
import sys
from datetime import date, timedelta

path, task_id, run_date_s, findings_s = sys.argv[1:5]
try:
    run_date = date.fromisoformat(run_date_s)
    findings = int(findings_s) if findings_s else None
except ValueError as err:
    print(f"Error: {err}", file=sys.stderr)
    sys.exit(2)

# Change only this task's lines: rewriting the whole file would drop its comments.
with open(path, encoding="utf-8", newline="") as f:
    lines = f.read().splitlines(keepends=True)


def value(line, key):
    m = re.match(rf"\s*(?:- )?{key}:\s*(.*?)\s*(?:#.*)?$", line.rstrip("\r\n"))
    return m.group(1).strip("'\"") if m else None


start = next((i for i, l in enumerate(lines) if l.startswith("recurring_tasks:")), None)
items = []
if start is not None:
    for i in range(start + 1, len(lines)):
        if re.match(r"[^\s#-]", lines[i]):
            break
        m = re.match(r"(\s*)- ", lines[i])
        if m and (not items or len(m.group(1)) == items[0][1]):
            items.append([i, len(m.group(1)), i + 1])
        elif items and lines[i].strip() and not lines[i].lstrip().startswith("#"):
            items[-1][2] = i + 1
item = next((x for x in items if any(value(l, "id") == task_id for l in lines[x[0]:x[2]])), None)
if item is None:
    print(f"Error: recurring task id not found: {task_id}", file=sys.stderr)
    sys.exit(1)

first, indent, end = item
frequency = next((v for v in (value(l, "frequency") for l in lines[first:end]) if v), "").lower()
days = {"daily": 1, "weekly": 7, "biweekly": 14, "monthly": 30, "quarterly": 91, "annually": 365}.get(frequency)
changes = {"last_run": f"'{run_date_s}'"}
if days:
    changes["next_due"] = f"'{(run_date + timedelta(days=days)).isoformat()}'"
    changes["status"] = "current"
if findings is not None:
    changes["last_findings_count"] = str(findings)

eol = "\r\n" if lines[first].endswith("\r\n") else "\n"
if not lines[end - 1].endswith("\n"):
    lines[end - 1] += eol
for key, new in changes.items():
    for i in range(first, end):
        m = re.match(rf"((?:\s*- |\s+){key}:)", lines[i])
        if m:
            lines[i] = f"{m.group(1)} {new}{eol}"
            break
    else:
        lines.insert(end, f"{' ' * (indent + 2)}{key}: {new}{eol}")
        end += 1

with open(path, "w", encoding="utf-8", newline="") as f:
    f.writelines(lines)

due = f"next_due={changes['next_due']}" if days else f"next_due unchanged (frequency: {frequency or 'not set'})"
print(f"✓ recurring_tasks.{task_id}: last_run={run_date_s}, {due}")
PY
