#!/usr/bin/env bash
# M97: the combined integrity scan, workflow checks, baseline and SARIF output.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
source "${PROJECT_ROOT}/tests/common.sh"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
R="$WORK/repo"
mkdir -p "$R/agent" "$R/.github/workflows" "$R/src" "$R/local"
cp -R "${PROJECT_ROOT}/agent/scripts" "${PROJECT_ROOT}/agent/core" "${PROJECT_ROOT}/agent/configurables" "$R/agent/"

print_suite_header "M97 combined integrity scan"

python3 - "$R" <<'PY'
import os, sys
root = sys.argv[1]
def w(name, text):
    with open(os.path.join(root, name), "w", encoding="utf-8", newline="\n") as fh:
        fh.write(text)
w("src/a.js", "// \u202e one\n// \u202e two\nexec(`ls ${a}`);\nspawn(`ls ${b}`);\n")
w("local/ignored.js", "// \u202e hidden\n")
w(".gitignore", "local/\n")
w(".github/workflows/bad.yml", """on: issues
permissions:
  contents: read
jobs:
  a:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
        with:
          persist-credentials: false
      - run: |
          echo "${{ github.event.issue.title }}"
          npm install left-pad
      - name: "fine"
        env:
          TITLE: ${{ github.event.issue.title }}
        run: echo "$TITLE"
      - run: echo "$TITLE"
        env:
          TITLE: ${{ github.event.issue.title }}
      - run: echo "${{ inputs.task }}"
      - run: echo "${{ github.event['issue']['body'] }}"
      - run: echo "${{ format('{0}', github.event.workflow_run.head_branch) }}"
      - run: echo "${{ github.event.issue.number }} ${{ steps.x.outputs.inputs.y }}"
      - run: |
          # ${{ github.event.comment.body }}
          true
""")
PY
( cd "$R" && git init -q && git add -A && git -c user.name=t -c user.email=t@example.com commit -q -m init ) >/dev/null 2>&1
scan() { bash "$R/agent/scripts/acp.integrity-scan.sh" --skip manifest-hash,git-provenance "$@" 2>&1; }

print_test_header "Every scanner reports through one command"
OUT="$(scan --ci --sarif "$WORK/out.sarif")"; RC=$?
assert_equals "1" "$RC" "--ci fails on CRITICAL findings"
assert_contains "$OUT" "src/a.js:1 IG-15" "first hidden character"
assert_contains "$OUT" "src/a.js:2 IG-15" "second hidden character is a separate finding"
assert_contains "$OUT" "src/a.js:3 IG-21" "first dynamic command"
assert_contains "$OUT" "src/a.js:4 IG-21" "second dynamic command is a separate finding"
assert_not_contains "$OUT" "ignored.js" "files git ignores are left out"

print_test_header "Workflow checks work without zizmor or actionlint"
assert_contains "$OUT" "bad.yml:8 IG-44" "unpinned action"
assert_contains "$OUT" "bad.yml:12 IG-64" "issue title expanded in a shell script"
assert_contains "$OUT" "bad.yml:13 IG-68" "npm install without --ignore-scripts"
assert_not_contains "$OUT" "bad.yml:16 IG-64" "a value passed through env is fine"

assert_not_contains "$OUT" "bad.yml:20 IG-64" "env after an inline run is fine"
assert_contains "$OUT" "HIGH. .github/workflows/bad.yml:21 IG-64" "workflow input"
assert_contains "$OUT" "CRITICAL. .github/workflows/bad.yml:22 IG-64" "index syntax"
assert_contains "$OUT" "CRITICAL. .github/workflows/bad.yml:23 IG-64" "expression that contains braces"
assert_not_contains "$OUT" "bad.yml:24 IG-64" "issue numbers and step outputs are fine"
assert_contains "$OUT" "bad.yml:26 IG-64" "expression in a shell comment is expanded too"
mkdir -p "$WORK/none"
bash "$R/agent/scripts/acp.workflow-scan.sh" "$WORK/none" >/dev/null 2>&1
assert_equals "0" "$?" "a folder without workflows is fine"
bash "$R/agent/scripts/acp.workflow-scan.sh" "$WORK/typo" >/dev/null 2>&1
assert_equals "2" "$?" "a folder that does not exist is an error"

print_test_header "SARIF and JSON output are valid"
python3 - "$WORK/out.sarif" <<'PY'
import json, sys
run = json.load(open(sys.argv[1], encoding="utf-8"))["runs"][0]
assert len(run["results"]) >= 7
prints = [r["partialFingerprints"]["acpFinding/v1"] for r in run["results"]]
assert len(set(prints)) == len(prints)
assert all(r["ruleId"] and r["level"] in ("error", "warning", "note") for r in run["results"])
PY
assert_equals "0" "$?" "SARIF has unique fingerprints and levels"
scan --json 2>/dev/null | python3 -c 'import json,sys; assert json.load(sys.stdin)["summary"]["critical"] >= 4'
assert_equals "0" "$?" "JSON parses, including taint markers"
bash "$R/agent/scripts/acp.unicode-scan.sh" "$R/src" --sarif "$WORK/one.sarif" >/dev/null 2>&1
python3 -c 'import json,sys; assert len(json.load(open(sys.argv[1], encoding="utf-8"))["runs"][0]["results"]) == 2' "$WORK/one.sarif"
assert_equals "0" "$?" "a single scanner writes SARIF too"

print_test_header "A baseline accepts old findings and blocks new ones"
scan --write-baseline "$WORK/base.json" >/dev/null
scan --ci --baseline "$WORK/base.json" >/dev/null
assert_equals "0" "$?" "baselined findings pass"
( cd "$WORK" && scan --ci --baseline base.json --sarif rel.sarif >/dev/null )
assert_equals "0" "$?" "file arguments are relative to the caller's folder"
assert_file_exists "$WORK/rel.sarif" "SARIF is written to the caller's folder"
printf 'exec(`rm ${c}`);\n' > "$R/src/new.js"
OUT="$(scan --ci --baseline "$WORK/base.json")"; RC=$?
assert_equals "1" "$RC" "a new finding fails"
assert_contains "$OUT" "src/new.js:1 IG-21" "names the new finding"
assert_not_contains "$OUT" "src/a.js" "old findings stay quiet"

print_test_header "The full scan, with every scanner, works with a baseline"
rm "$R/src/new.js"
bash "$R/agent/scripts/acp.manifest-hash.sh" --generate >/dev/null 2>&1
bash "$R/agent/scripts/acp.integrity-scan.sh" --write-baseline "$WORK/full.json" >/dev/null 2>&1
bash "$R/agent/scripts/acp.integrity-scan.sh" --ci --baseline "$WORK/full.json" >/dev/null 2>&1
assert_equals "0" "$?" "unchanged repository passes"
echo "# changed" >> "$R/agent/scripts/acp.pr.sh"
OUT="$(bash "$R/agent/scripts/acp.integrity-scan.sh" --ci --baseline "$WORK/full.json" 2>&1)"; RC=$?
assert_equals "1" "$RC" "a tampered script fails"
assert_contains "$OUT" "acp.pr.sh IG-42" "names the tampered script"

print_test_header "Only this project's own code is reported"
P="$WORK/own"; mkdir -p "$P/agent/benchmarks/suite/x" "$P/src"
cp -R "${PROJECT_ROOT}/agent/scripts" "${PROJECT_ROOT}/agent/core" "${PROJECT_ROOT}/agent/configurables" "$P/agent/"
printf 'fetch("https://...");\nfetch(`https://www.${name}`);\nfetch("https://example.com/a");\n' > "$P/src/names.js"
printf 'fetch("https://evil.example./a");\nfetch("https://notexample.com/a");\nfetch("https://www.evil.example/a");\n' > "$P/src/hosts.js"
echo 'const s = require("sample-only");' > "$P/agent/benchmarks/suite/x/a.js"; echo 'const r = require("really-missing");' > "$P/src/dep.js"
echo '{"name":"x","dependencies":{}}' > "$P/package.json"; echo '{"lockfileVersion":3,"packages":{}}' > "$P/package-lock.json"
(cd "$P" && git init -q && git add -A && git -c user.name=t -c user.email=t@example.com commit -qm one \
    && git worktree add -q .worktrees/other -b other) 2>/dev/null
echo 'fetch("https://other-branch.example/a"); require("other-only");' > "$P/.worktrees/other/src/b.js"
OUT="$(cd "$P" && bash agent/scripts/acp.integrity-scan.sh 2>&1)"
assert_not_contains "$OUT" "names.js" "a placeholder or example.com is not an unknown host"
assert_equals "3" "$(printf '%s\n' "$OUT" | grep -c 'src/hosts.js.*IG-01')" "real hosts are, also with a dot at the end"
assert_not_contains "$OUT" "sample-only" "ACP's sample projects do not count as this project's imports"
assert_contains "$OUT" "really-missing" "the project's own missing package does"
assert_not_contains "$OUT" "other-branch.example" "another worktree inside the folder is left out"
assert_not_contains "$OUT" "other-only" "also when looking for missing packages"
assert_contains "$OUT" "1 other worktree(s)" "and that is said"
assert_contains "$(cd "$P/.worktrees/other" && bash agent/scripts/acp.integrity-scan.sh 2>&1)" "other-branch.example" "it is checked from its own folder"
assert_contains "$(cd "$P" && bash agent/scripts/acp.integrity-scan.sh .worktrees/other 2>&1)" "other-branch.example" "or when named"

print_test_header "Ignored files, submodules, built-in modules and path aliases"
L="$WORK/lib"; mkdir -p "$L"; echo 'exec(`ls ${a}`);' > "$L/s.js"
(cd "$L" && git init -q && git add -A && git -c user.name=t -c user.email=t@example.com commit -qm lib)
mkdir -p "$P/dist" "$P/web" "$P/src/shared"
printf 'exec(`ls ${a}`); require("built-only");\ntry { a() } catch (e) {}\n' > "$P/dist/out.js"; echo 'dist/' >> "$P/.gitignore"
printf 'require("fs"); require("node:path"); require("@/lib/u"); require("shared/x"); require("@scope/gone/x");\n' > "$P/src/std.js"
echo '{"compilerOptions":{"baseUrl":"src"}}' > "$P/tsconfig.json"
echo '{"dependencies":{"inner-only":"1.0.0"}}' > "$P/web/package.json"; echo 'require("inner-only");' > "$P/web/a.js"
(cd "$P" && git -c protocol.file.allow=always submodule add -q "$L" alib) >/dev/null 2>&1
OUT="$(cd "$P" && bash agent/scripts/acp.integrity-scan.sh 2>&1)"
assert_contains "$OUT" "alib/s.js" "a submodule is shipped, so it is reported"
assert_not_contains "$OUT" "dist/out.js" "ignored build output is left out, also when there is a submodule"
missing="$(printf '%s\n' "$OUT" | sed -n 's/.*IG-29.*package.json: //p' | sort | xargs)"
assert_equals "@scope/gone really-missing" "$missing" "only packages that are really missing are named"
# F-168-01: every kind of import, and nothing that only looks like one
I="$WORK/imports"; mkdir -p "$I/src" "$I/packages/ui" "$I/config"
cat > "$I/package.json" <<'J'
{"name":"root-app","workspaces":["packages/*"],"dependencies":{"declared":"1.0.0","@docusaurus/core":"3.0.0"},"devDependencies":{"@types/geojson":"1.0.0"}}
J
echo '{"lockfileVersion":3,"packages":{}}' > "$I/package-lock.json"
echo '{"name":"@acme/ui"}' > "$I/packages/ui/package.json"
printf '{\n  // shared settings\n  "extends": "./config/base.json",\n  "compilerOptions": {"paths": {"@app/*": ["src/*"], "exact-alias": ["src/exact.ts"]}}\n}\n' > "$I/tsconfig.json"
echo '{"compilerOptions":{"paths":{"@base/*":["src/base/*"]}}}' > "$I/config/base.json"
printf 'export default { resolve: { alias: { "@bundled": "/src/b", plain: "/src/p" } } }\n' > "$I/vite.config.js"
cat > "$I/src/missing.ts" <<'J'
import one from 'miss-default';
import { two,
  three } from "miss-named/deep/path";
import * as four from 'miss-star';
import five, { six } from '@miss/scoped/deep';
import type { Seven } from 'miss-type';
export { eight } from 'miss-export';
export * from 'miss-export-star';
import{nine}from"miss-tight";
import 'miss-effect';
const ten = await import('miss-dynamic');
const eleven = require('geojson');
J
cat > "$I/src/fine.ts" <<'J'
import a from 'declared/sub';
import { b } from '@acme/ui';
import c from 'root-app/c';
import d from '@app/d';
import e from 'exact-alias';
import f from '@base/f';
import g from '@bundled/g';
import h from 'plain/h';
import { i } from '@theme/Layout';
import { j } from 'virtual:pages';
import { k } from '$lib/k';
import { l } from 'node:fs/promises';
import m from './local';
/* An old version:
import n from 'in-a-comment';
*/
// import o from 'in-a-line-comment';
const text = "copied from 'some-text'";
const verbs = ['import', 'other'];
el.on('import', async () => { el.set('title', x) });
J
echo "import { Feature } from 'geojson';" > "$I/src/types.ts"
missing="$(bash "$P/agent/scripts/acp.dependency-diff.sh" "$I" 2>&1 | sed -n 's/.*IG-29.*package.json: //p' | LC_ALL=C sort | xargs)"
assert_equals "@miss/scoped geojson miss-default miss-dynamic miss-effect miss-export miss-export-star miss-named miss-star miss-tight miss-type" "$missing" "every kind of import is found; aliases, own packages, comments and text are not"
rm "$I/src/missing.ts"
assert_not_contains "$(bash "$P/agent/scripts/acp.dependency-diff.sh" "$I" 2>&1)" "IG-29" "a declared @types package is enough for import ... from"
T="$WORK/tiny"; mkdir -p "$T/src" "$T/dist"; echo 'dist/' > "$T/.gitignore"
printf 'try { a() } catch (e) {}\n' | tee "$T/src/empty.js" > "$T/dist/out.js"
(cd "$T" && git init -q && git add -A && git -c user.name=t -c user.email=t@example.com commit -qm one && git worktree add -q .worktrees/other -b other) 2>/dev/null
OUT="$(cd "$T" && bash "$P/agent/scripts/acp.review-scan.sh" . 2>&1)"
assert_contains "$OUT" "src/empty.js" "the review scan reports the project's code"
assert_not_contains "$OUT" "dist/out.js" "and leaves out ignored build output"
assert_not_contains "$OUT" ".worktrees/" "and other worktrees"
assert_contains "$(cd "$T" && bash "$P/agent/scripts/acp.review-scan.sh" dist 2>&1)" "dist/out.js" "a folder that was named is checked"
assert_contains "$(cd "$T" && bash "$P/agent/scripts/acp.review-scan.sh" .worktrees/other 2>&1)" "src/empty.js" "also a worktree"

print_test_header "A broken scanner is never reported as clean"
printf '#!/usr/bin/env bash\nexit 3\n' > "$R/agent/scripts/acp.taint-scan.sh"
OUT="$(scan)"; RC=$?
assert_equals "3" "$RC" "incomplete scan exits 3"
assert_contains "$OUT" "incomplete scan" "says the scan is incomplete"
scan --skip nonsense >/dev/null
assert_equals "2" "$?" "unknown scanner name is rejected"

print_suite_summary
