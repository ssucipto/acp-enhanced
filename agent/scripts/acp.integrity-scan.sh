#!/usr/bin/env bash
# acp.integrity-scan.sh — run every scripted /acp-integrity check (Phase 1) and merge the results
#
# Usage: acp.integrity-scan.sh [--ci] [--json] [--sarif file] [--baseline file]
#                              [--write-baseline file] [--skip name[,name]] [path ...]
# Exit: 0 clean or report only, 1 CRITICAL/HIGH with --ci, 2 usage error, 3 a scanner failed.
# Files that git ignores are left out, so a local run and a CI run agree.

set -euo pipefail
trap 'echo "Error: integrity-scan.sh failed at line $LINENO" >&2; exit 3' ERR

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=acp.integrity-output.sh
source "${SCRIPT_DIR}/acp.integrity-output.sh"

PATH_SCANNERS="unicode-scan entropy-scan pattern-scan taint-scan network-whitelist-validate"
REPO_SCANNERS="workflow-scan dependency-diff git-provenance manifest-hash"
SKIP=","
TARGETS=()
IG_REMAINING_ARGS=()
ig_parse_common_args "$@"
set -- ${IG_REMAINING_ARGS[@]+"${IG_REMAINING_ARGS[@]}"}
while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help) sed -n '4,8s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; exit 0 ;;
    --skip)
      [[ $# -ge 2 ]] || { echo "Error: --skip requires scanner names" >&2; exit 2; }
      for name in $(printf '%s' "$2" | tr ',' ' '); do
        case " $PATH_SCANNERS $REPO_SCANNERS " in
          *" $name "*) SKIP="${SKIP}${name}," ;;
          *) echo "Error: unknown scanner: $name (known: $PATH_SCANNERS $REPO_SCANNERS)" >&2; exit 2 ;;
        esac
      done
      shift 2
      ;;
    -*) echo "Error: unexpected flag: $1" >&2; exit 2 ;;
    *) [[ -e "$1" ]] || { echo "Error: $1 not found" >&2; exit 2; }; TARGETS+=("$1"); shift ;;
  esac
done
command -v python3 >/dev/null 2>&1 || { echo "Error: python3 required" >&2; exit 2; }

# The scan may change directory, so file arguments must not depend on it.
absolute() {
  case "$1" in ""|/*|[A-Za-z]:*) printf '%s' "$1" ;; *) printf '%s/%s' "$PWD" "$1" ;; esac
}
IG_BASELINE_FILE="$(absolute "$IG_BASELINE_FILE")"
IG_WRITE_BASELINE_FILE="$(absolute "$IG_WRITE_BASELINE_FILE")"
IG_SARIF_FILE="$(absolute "$IG_SARIF_FILE")"

ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"
WHOLE_REPO=false
if [[ ${#TARGETS[@]} -eq 0 ]]; then
  cd "$ROOT"
  TARGETS=(".")
  WHOLE_REPO=true
fi

WORK="$(mktemp -d)"
# Bash 3.2 hands status 0 to an EXIT trap after an unbound-variable abort.
ACP_DONE=false
trap '_rc=$?; rm -rf "$WORK"; [ "$ACP_DONE" = true ] || [ "$_rc" -ne 0 ] || { echo "ERROR: acp.integrity-scan.sh stopped before finishing" >&2; _rc=3; }; exit "$_rc"' EXIT
NAMES=()
# start <id> <scanner> [args...]: run one scanner in the background.
start() {
  local id="$1" name="$2" args=(--json)
  shift 2
  [[ -z "$IG_BASELINE_FILE" ]] || args+=(--baseline "$IG_BASELINE_FILE")
  [[ -z "$IG_WRITE_BASELINE_FILE" ]] || args+=(--write-baseline "$WORK/$id.baseline")
  NAMES+=("$id")
  (
    trap - ERR
    set +e
    bash "${SCRIPT_DIR}/acp.${name}.sh" "${args[@]}" "$@" > "$WORK/$id.json" 2> "$WORK/$id.err"
    echo $? > "$WORK/$id.rc"
  ) &
}

for name in $PATH_SCANNERS; do
  case "$SKIP" in *",$name,"*) continue ;; esac
  n=0
  for target in "${TARGETS[@]}"; do
    n=$((n + 1))
    start "$name-$n" "$name" "$target"
  done
done
if [[ "$WHOLE_REPO" == "true" ]]; then
  for name in $REPO_SCANNERS; do
    case "$SKIP" in *",$name,"*) continue ;; esac
    case "$name" in
      manifest-hash)
        if [[ -f agent/integrity-manifest.yaml ]]; then
          start "$name" "$name" --verify
        else
          echo "[ACP] manifest-hash skipped: no agent/integrity-manifest.yaml" >&2
        fi
        ;;
      dependency-diff)
        n=0
        while IFS= read -r package; do
          n=$((n + 1))
          start "$name-$n" "$name" "$(dirname "${package#./}")"
        done < <(find . -name package.json -not -path '*/node_modules/*' -not -path '*/fixtures/*' -not -path './.git/*' | sort)
        ;;
      *) start "$name" "$name" ;;
    esac
  done
fi
wait

[[ ${#NAMES[@]} -gt 0 ]] || { echo "Error: every scanner was skipped" >&2; exit 2; }
REPORTS=()
BASELINES=()
failed=""
for id in "${NAMES[@]}"; do
  rc="$(cat "$WORK/$id.rc" 2>/dev/null || echo 3)"
  if [[ "$rc" != "0" ]]; then
    failed="$failed $id"
    echo "Error: $id exited $rc" >&2
    tail -3 "$WORK/$id.err" >&2
  fi
  REPORTS+=("$WORK/$id.json")
  BASELINES+=("$WORK/$id.baseline")
done
if [[ -n "$failed" ]]; then
  echo "Error: incomplete scan; failed:$failed" >&2
  exit 3
fi

FORMAT="${SCRIPT_DIR}/acp.findings-format.py"
: > "$WORK/ignored"
if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  python3 "$FORMAT" json "${REPORTS[@]}" \
    | python3 -c 'import json,sys; print("\n".join(sorted({f["file"] for f in json.load(sys.stdin)["findings"] if f["file"]})))' \
    | sed '/^$/d' | { git check-ignore --stdin 2>/dev/null || true; } > "$WORK/ignored"
  # Another branch checked out inside this folder (git worktree) is not this project's code.
  if [[ "$WHOLE_REPO" == "true" ]]; then
    git worktree list --porcelain 2>/dev/null | tr -d '\r' | sed -n 's/^worktree //p' > "$WORK/worktrees" || true
    python3 "$FORMAT" json "${REPORTS[@]}" | python3 -c '
import json, os, sys
here = os.path.realpath(".")
trees = [os.path.realpath(t.rstrip("\n")) for t in open(sys.argv[1], encoding="utf-8")]
trees = [t + os.sep for t in trees if t.startswith(here + os.sep)]
files = {f["file"] for f in json.load(sys.stdin)["findings"] if f["file"]}
hits = sorted(f for f in files if (os.path.realpath(f) + os.sep).startswith(tuple(trees)))
print("".join(f + "\n" for f in hits), end="")
if trees: print("[ACP] not scanned: %d other worktree(s) inside this folder" % len(trees), file=sys.stderr)
' "$WORK/worktrees" >> "$WORK/ignored"
  fi
fi

if [[ -n "$IG_WRITE_BASELINE_FILE" ]]; then
  mkdir -p "$(dirname "$IG_WRITE_BASELINE_FILE")"
  python3 "$FORMAT" baseline --ignored "$WORK/ignored" "${BASELINES[@]}" > "$IG_WRITE_BASELINE_FILE"
fi
[[ -z "$IG_SARIF_FILE" ]] || python3 "$FORMAT" sarif --tool acp-integrity --ignored "$WORK/ignored" "${REPORTS[@]}" > "$IG_SARIF_FILE"
mode=text
[[ "$IG_JSON_MODE" != "true" ]] || mode=json
python3 "$FORMAT" "$mode" --ignored "$WORK/ignored" "${REPORTS[@]}"
blocking="$(python3 "$FORMAT" json --ignored "$WORK/ignored" "${REPORTS[@]}" \
  | python3 -c 'import json,sys; s=json.load(sys.stdin)["summary"]; print(s["critical"] + s["high"])')"
[[ "$IG_CI_MODE" != "true" || "$blocking" -eq 0 ]] || exit 1
ACP_DONE=true
exit 0
