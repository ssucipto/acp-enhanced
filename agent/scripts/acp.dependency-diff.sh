#!/usr/bin/env bash
# acp.dependency-diff.sh — Shadow Dependency & Supply Chain Checker
# Part of /acp-integrity v1.0 (M56), M64 routes 180/182/183
#
# Covered rules: IG-27, IG-28, IG-29, IG-30, IG-31, IG-32

set -euo pipefail
trap 'echo "Error: dependency-diff.sh failed at line $LINENO" >&2; exit 3' ERR

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=acp.integrity-output.sh
source "${SCRIPT_DIR}/acp.integrity-output.sh"

PROJECT_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"
IG_REMAINING_ARGS=()
ig_parse_common_args "$@"
# Restore positionals only when non-empty: "${arr[@]:-}" injects a single
# empty-string argument for an empty array, which downstream loops treat
# as a scan target (CodeRabbit PR#13 / F-107-01).
if [[ ${#IG_REMAINING_ARGS[@]} -gt 0 ]]; then
  set -- "${IG_REMAINING_ARGS[@]}"
else
  set --
fi
while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help)
      echo "Usage: acp.dependency-diff.sh [--ci] [--json] [project_root]"
      exit 0
      ;;
    -*) echo "Error: unexpected flag: $1" >&2; exit 2 ;;
    *) PROJECT_ROOT="$1"; shift ;;
  esac
done

TOP_PACKAGES=(
  react lodash axios express next typescript eslint webpack babel jest
  vue angular svelte tailwindcss jquery moment uuid zod graphql prisma
  passport jsonwebtoken bcrypt cors helmet dotenv commander chalk
)

PACKAGE_JSON="${PROJECT_ROOT}/package.json"
LOCK_FILE=""
[[ -f "${PROJECT_ROOT}/package-lock.json" ]] && LOCK_FILE="${PROJECT_ROOT}/package-lock.json"
[[ -f "${PROJECT_ROOT}/yarn.lock" ]] && LOCK_FILE="${PROJECT_ROOT}/yarn.lock"

# IG-31 only. bun.lock stays out of LOCK_FILE so IG-27/IG-29 stay off until they understand workspaces.
STALE_LOCK_FILE=""
for candidate in bun.lock bun.lockb pnpm-lock.yaml yarn.lock package-lock.json; do
  if [[ -f "${PROJECT_ROOT}/${candidate}" ]]; then
    STALE_LOCK_FILE="${PROJECT_ROOT}/${candidate}"
    break
  fi
done

if [[ -f "$PACKAGE_JSON" ]]; then
  if grep -q '"postinstall"' "$PACKAGE_JSON" 2>/dev/null || grep -q '"preinstall"' "$PACKAGE_JSON" 2>/dev/null; then
    postinstall_content=$(ACP_PACKAGE_JSON="$PACKAGE_JSON" python3 -c "
import json, os
with open(os.environ['ACP_PACKAGE_JSON'], encoding='utf-8-sig') as f:
    data = json.load(f)
for key in ['postinstall', 'preinstall']:
    if key in data.get('scripts', {}):
        print(f'{key}: {data[\"scripts\"][key]}')
" 2>/dev/null || echo "present")
    if echo "$postinstall_content" | grep -qiE 'curl|wget|bash|sh |eval|exec' 2>/dev/null; then
      ig_emit_finding "$PACKAGE_JSON" "0" "IG-28" "postinstall/preinstall executes shell: ${postinstall_content}"
    fi
  fi

  SECURITY_PACKAGES="jsonwebtoken|bcrypt|passport|helmet|cors|crypto|auth|session|jwt|oauth"
  while IFS= read -r line; do
    pkg=$(echo "$line" | sed -n 's/^[^"]*"\([^"]*\)".*/\1/p')
    version=$(echo "$line" | sed -n 's/.*"[^"]*"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')
    if echo "$version" | grep -qE '^[\^~]' 2>/dev/null; then
      ig_emit_finding "$PACKAGE_JSON" "0" "IG-30" "unpinned security package: ${pkg}@${version}"
    fi
  done < <(grep -E "^\s*\"(${SECURITY_PACKAGES})\"" "$PACKAGE_JSON" 2>/dev/null || true)

  if [[ -n "$LOCK_FILE" ]]; then
    while IFS= read -r dep; do
      [[ -z "$dep" ]] && continue
      for top in "${TOP_PACKAGES[@]}"; do
        if [[ "$dep" != "$top" && ${#dep} -le $((${#top} + 2)) ]]; then
          if ACP_DEP="$dep" ACP_TOP="$top" python3 -c "
import os
a,b=os.environ['ACP_DEP'],os.environ['ACP_TOP']
# Levenshtein distance <= 2
if a==b: exit(1)
m,n=len(a),len(b)
dp=[[0]*(n+1) for _ in range(m+1)]
for i in range(m+1): dp[i][0]=i
for j in range(n+1): dp[0][j]=j
for i in range(1,m+1):
  for j in range(1,n+1):
    cost=0 if a[i-1]==b[j-1] else 1
    dp[i][j]=min(dp[i-1][j]+1,dp[i][j-1]+1,dp[i-1][j-1]+cost)
exit(0 if dp[m][n]<=2 else 1)
" 2>/dev/null; then
            ig_emit_finding "$PACKAGE_JSON" "0" "IG-27" "potential typosquat: ${dep} (close to ${top})"
          fi
        fi
      done
    done < <(ACP_PACKAGE_JSON="$PACKAGE_JSON" python3 -c "
import json, re, os
pj=os.environ['ACP_PACKAGE_JSON']
deps=set()
try:
    with open(pj, encoding='utf-8-sig') as f: data=json.load(f)
    for sec in ['dependencies','devDependencies']:
        deps.update((data.get(sec) or {}).keys())
except Exception: pass
print('\\n'.join(sorted(deps)))
" 2>/dev/null || true)

    # IG-29: shadow dependencies — import in src not in package.json
    if [[ -d "${PROJECT_ROOT}/src" || -d "${PROJECT_ROOT}/scripts" ]]; then
      shadow=$(ACP_ROOT="$PROJECT_ROOT" python3 -c "
import json, os, re, subprocess
from pathlib import Path
root=Path(os.environ['ACP_ROOT'])
pj=root/'package.json'
lock_names=set()
try:
    data=json.loads(pj.read_text(encoding='utf-8-sig'))
    for sec in ['dependencies','devDependencies','peerDependencies','optionalDependencies']:
        lock_names.update((data.get(sec) or {}).keys())
except Exception: pass
imports=set()
pat=re.compile(r\"(?:import|require)\\s*\\(?['\\\"]([^./][^'\\\"]*)['\\\"]\")
# The project's own files: not what Git ignores, not other checkouts inside the folder
try:
    done=subprocess.run(['git','-C',str(root),'ls-files','-co','--exclude-standard','-z'],capture_output=True)
    names=done.stdout.decode('utf-8','surrogateescape').split('\\0') if done.returncode==0 else None
except OSError: names=None
if names is None: names=[f.relative_to(root).as_posix() for f in root.rglob('*')]
names=[n for n in names if n and 'node_modules' not in n.split('/')]
# A folder with its own package.json declares its own packages. ACP ships sample projects.
inner=tuple(n[:-len('package.json')] for n in names if n.endswith('/package.json'))+('agent/benchmarks/',)
paths=False
for c in ('tsconfig.json','jsconfig.json'):
    try: paths=paths or bool(re.search('(baseUrl|paths)[^:]?:',(root/c).read_text(encoding='utf-8',errors='ignore')))
    except OSError: pass
builtin=set('assert async_hooks buffer child_process cluster console constants crypto dgram diagnostics_channel dns domain events fs http http2 https inspector module net os path perf_hooks process punycode querystring readline repl stream string_decoder sys timers tls trace_events tty url util v8 vm wasi worker_threads zlib'.split())
def known(pkg):
    if pkg in lock_names or pkg in builtin or pkg.startswith(('node:','bun:','@/','~','#','/')): return True
    # With baseUrl or paths, a first part that is a folder here is not a package
    return paths and ((root/pkg).exists() or (root/'src'/pkg).exists())
for n in sorted(set(names)):
        f=root/n
        if f.suffix not in {'.ts','.tsx','.js','.jsx'} or n.startswith(inner): continue
        try: text=f.read_text(encoding='utf-8',errors='ignore')
        except OSError: continue
        for m in pat.finditer(text):
            pkg=m.group(1).split('/')[0]
            if pkg.startswith('@'): pkg='/'.join(m.group(1).split('/')[:2])
            if not known(pkg) and not pkg.startswith('.'):
                imports.add(pkg)
for s in sorted(imports):
    print(s)
" 2>/dev/null || true)
      while IFS= read -r pkg; do
        [[ -z "$pkg" ]] && continue
        ig_emit_finding "${PROJECT_ROOT}" "0" "IG-29" "shadow dependency imported but not in package.json: ${pkg}"
      done <<< "$shadow"
    fi
  fi
fi

# IG-31: stale lockfile via git commit dates (route-183 — not mtime)
if [[ -f "$STALE_LOCK_FILE" && -f "$PACKAGE_JSON" ]] && git -C "$PROJECT_ROOT" rev-parse --git-dir >/dev/null 2>&1; then
  rel_lock="${STALE_LOCK_FILE#"${PROJECT_ROOT}"/}"
  lock_ts=$(git -C "$PROJECT_ROOT" log -1 --format=%ct -- "$rel_lock" 2>/dev/null || echo "0")
  pkg_ts=$(git -C "$PROJECT_ROOT" log -1 --format=%ct -- "package.json" 2>/dev/null || echo "0")
  if [[ "$lock_ts" != "0" && "$pkg_ts" != "0" ]]; then
    diff_days=$(( (pkg_ts - lock_ts) / 86400 ))
    if [[ $diff_days -gt 30 ]]; then
      ig_emit_finding "$STALE_LOCK_FILE" "0" "IG-31" "lockfile commit is ${diff_days}d older than package.json changes"
    fi
  fi
fi

# IG-32: recent commits adding deps without task ID
if git -C "$PROJECT_ROOT" rev-parse --git-dir >/dev/null 2>&1; then
  while IFS= read -r hash; do
    # The task ID may be in the message body.
    msg="$(git -C "$PROJECT_ROOT" log -1 --format='%B' "$hash" 2>/dev/null || true)"
    changed="$(git -C "$PROJECT_ROOT" diff-tree --no-commit-id --name-only -r "$hash" 2>/dev/null || true)"
    if grep -qE '(package(-lock)?\.json|bun\.lockb?|pnpm-lock\.yaml|yarn\.lock)$' <<< "$changed"; then
      if ! grep -qE 'route-[0-9]+|task-[0-9]+|M[0-9]+' <<< "$msg"; then
        ig_emit_finding "$PACKAGE_JSON" "0" "IG-32" "dependency change in ${hash:0:7} without task ID in message"
      fi
    fi
  done < <(git -C "$PROJECT_ROOT" log --format='%H' -n 5 2>/dev/null || true)
fi

ig_finalize_scan "dependency-diff"
