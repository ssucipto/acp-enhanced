#!/usr/bin/env bash
# acp.branch-protection-setup.sh — protect a project's branches on GitHub (M70, M103)
#
# Shows what it would set. Changes GitHub only with --yes. A branch that is already
# protected is never changed, so existing rules cannot get weaker.
#
# Branches come from git_workflow in agent/core/identity.yml. Required checks are the
# GitHub Actions jobs that ran and passed on each of the latest pull requests into that
# branch. A name that does not run on every pull request would block merging forever.
#
# Requires: gh, signed in with admin access to the repository.

set -euo pipefail
trap 'echo "Error: branch-protection-setup.sh failed at line $LINENO" >&2; exit 3' ERR

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "${SCRIPT_DIR}/../.."

APPLY=false
CHECKS=""
APPROVALS=""

usage() {
  cat <<'U'
Usage: acp.branch-protection-setup.sh [--yes] [--checks "a,b"] [--approvals N]

  (no option)     Show the settings, change nothing (same as --dry-run)
  --yes           Apply them on GitHub
  --checks LIST   Required check names, comma separated, instead of the detected ones.
                  "none" protects a branch without required checks
  --approvals N   Approvals per pull request (default: 1 on production, 0 on the working branch).
                  You cannot approve your own pull request, so use 0 when you work alone.
U
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dry-run) APPLY=false; shift ;;
    --yes) APPLY=true; shift ;;
    --checks|--approvals)
      [[ $# -ge 2 ]] || { echo "$1 needs a value" >&2; exit 2; }
      if [[ "$1" == "--checks" ]]; then CHECKS="$2"; else APPROVALS="$2"; fi
      shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done
if [[ -n "$APPROVALS" && ! "$APPROVALS" =~ ^[0-6]$ ]]; then
  echo "--approvals must be a number from 0 to 6" >&2; exit 2
fi

command -v gh >/dev/null 2>&1 || { echo "Error: gh (GitHub CLI) not found. Install it and run: gh auth login" >&2; exit 1; }
REPO="$(gh repo view --json nameWithOwner -q .nameWithOwner 2>/dev/null || true)"
[[ -n "$REPO" ]] || { echo "Error: cannot find the GitHub repository. Run this in the project, signed in with gh." >&2; exit 1; }

workflow_value() {
  awk -v key="$1" '
    { sub(/\r$/, "") }
    /^git_workflow:/ { on = 1; next }
    /^[^ #]/ { on = 0 }
    on && $1 == key ":" { gsub(/["\047]/, "", $2); print $2; exit }
  ' agent/core/identity.yml 2>/dev/null || true
}
PRODUCTION="$(workflow_value production_branch)"
WORKING="$(workflow_value default_working_branch)"
if [[ -z "$PRODUCTION" ]]; then
  PRODUCTION="$(gh repo view --json defaultBranchRef -q .defaultBranchRef.name 2>/dev/null || true)"
  echo "Note: agent/core/identity.yml names no production branch; using GitHub's default branch."
fi
[[ -n "$PRODUCTION" ]] || { echo "Error: no branch to protect" >&2; exit 1; }
for name in "$PRODUCTION" "$WORKING"; do
  [[ -z "$name" || "$name" =~ ^[A-Za-z0-9._/-]+$ ]] || { echo "Error: unusual branch name: $name" >&2; exit 1; }
done

# Jobs that passed on every one of the latest three pull requests into $1
detect_checks() {
  local sha run names="" all="" count=0
  while IFS= read -r sha; do
    [[ -n "$sha" ]] || continue
    names=""
    while IFS= read -r run; do
      [[ -n "$run" ]] || continue
      names="$names$(gh api "repos/$REPO/actions/runs/$run/jobs?per_page=100" \
        --jq '.jobs[] | select(.conclusion == "success") | .name' 2>/dev/null || true)
"
    done < <(gh api "repos/$REPO/actions/runs?event=pull_request&head_sha=$sha&per_page=50" --jq '.workflow_runs[].id' 2>/dev/null || true)
    names="$(printf '%s' "$names" | tr -d '\r' | sed '/^$/d' | sort -u)"
    [[ -n "$names" ]] || continue
    count=$((count + 1))
    all="$all$names
"
  done < <(gh pr list --repo "$REPO" --base "$1" --state merged --limit 3 --json headRefOid --jq '.[].headRefOid' 2>/dev/null | tr -d '\r' || true)
  [[ "$count" -gt 0 ]] || return 0
  printf '%s' "$all" | sort | uniq -c | awk -v n="$count" '$1 == n { sub(/^ *[0-9]+ /, ""); print }'
}

FAILED=0
protect() {
  local branch="$1" approvals="$2" checks="" body answer
  echo ""
  echo "$branch on $REPO"
  answer="$(gh api "repos/$REPO/branches/$branch" --jq .protected 2>/dev/null | tr -d '\r' || true)"
  case "$answer" in
    true) echo "  already protected; not changed. See it on GitHub: Settings, Branches."; return 0 ;;
    false) ;;
    *) echo "  cannot read this branch: does it exist, and may your account see it?" >&2; FAILED=$((FAILED + 1)); return 0 ;;
  esac
  if [[ "$CHECKS" == none ]]; then
    checks=""
  elif [[ -n "$CHECKS" ]]; then
    checks="$(printf '%s\n' "$CHECKS" | tr ',' '\n' | sed 's/^ *//; s/ *$//; /^$/d')"
  else
    checks="$(detect_checks "$branch")"
  fi
  echo "  - changes only through a pull request, with $approvals approval(s)"
  echo "  - no force-push, no deletion"
  if [[ -n "$checks" ]]; then
    echo "  - these checks must pass, on an up-to-date branch:"
    printf '%s\n' "$checks" | sed 's/^/      /'
  else
    echo "  - no required checks: no job was seen passing on a merged pull request into $branch."
    echo "    A pull request could then be merged with failing tests."
    if [[ "$CHECKS" != none ]]; then
      echo "    Run this again after a pull request with tests was merged, or use --checks none to protect the branch without them."
      [[ "$APPLY" != true ]] || { echo "  not protected yet." >&2; FAILED=$((FAILED + 1)); }
      return 0
    fi
    echo "    Add your checks later on GitHub: Settings, Branches."
  fi
  [[ "$APPLY" == true ]] || return 0

  body="$(printf '%s\n' "$checks" | python3 -I -c '
import json, sys
names = [line.strip() for line in sys.stdin.buffer.read().decode("utf-8").splitlines() if line.strip()]
print(json.dumps({
    "required_status_checks": {"strict": True, "contexts": names} if names else None,
    "enforce_admins": False,
    "required_pull_request_reviews": {"required_approving_review_count": int(sys.argv[1]), "dismiss_stale_reviews": True},
    "restrictions": None, "allow_force_pushes": False, "allow_deletions": False}))' "$approvals")"
  if printf '%s' "$body" | gh api --method PUT -H "Accept: application/vnd.github+json" \
    "repos/$REPO/branches/$branch/protection" --input - >/dev/null 2>&1; then
    echo "  protected. Administrators can still bypass this; change that on GitHub if you want."
  else
    echo "  FAILED: your account needs admin rights, and a private repository needs a paid GitHub plan." >&2
    FAILED=$((FAILED + 1))
  fi
}

protect "$PRODUCTION" "${APPROVALS:-1}"
if [[ -n "$WORKING" && "$WORKING" != "$PRODUCTION" ]]; then protect "$WORKING" "${APPROVALS:-0}"; fi

echo ""
if [[ "$FAILED" -gt 0 ]]; then
  echo "$FAILED branch(es) could not be handled. You can set this up by hand: GitHub, Settings, Branches."
  exit 1
fi
if [[ "$APPLY" == true ]]; then echo "Done."; else echo "Nothing was changed. Run again with --yes to apply this."; fi
