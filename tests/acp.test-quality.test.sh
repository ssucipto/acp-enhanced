#!/usr/bin/env bash
# Guards for the test suites themselves: every script is tested, every suite can fail,
# and no suite writes to the real home folder.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
source "${PROJECT_ROOT}/tests/common.sh"
print_suite_header "Test quality"

RESULT="$(cd "${PROJECT_ROOT}" && python3 - <<'PY'
import glob, os, re
def read(p):
    with open(p, encoding="utf-8", errors="replace") as fh:
        return fh.read()
suites = {p: read(p) for p in sorted(glob.glob("e2e/*.test.sh") + glob.glob("tests/*.test.sh"))}
suites.pop("tests/acp.test-quality.test.sh", None)
code = {p: re.sub(r"(?m)^\s*#.*$", "", t) for p, t in suites.items()}
everything = "\n".join(code.values())
scripts = {os.path.basename(p): read(p) for p in glob.glob("agent/scripts/*.sh") + glob.glob("agent/scripts/*.py")}

def named(script):
    stem = re.sub(r"\.(sh|py)$", "", script)
    # Suites may build a name from a loop variable: "$S/acp.$name.sh".
    short = stem[4:] if stem.startswith("acp.") else stem
    return script in everything or re.search(r"(?<![\w.-])" + re.escape(short) + r"(?![\w-])", everything)

covered = {s for s in scripts if named(s)}
# A back-end or sourced library is covered through a tested script that uses it.
grew = True
while grew:
    more = {s for s in scripts if s not in covered and any(s in scripts[c] for c in covered)}
    grew = bool(more)
    covered |= more
for s in sorted(set(scripts) - covered):
    print("untested script:", s)

# A fresh install copies only the scripts that package.yaml lists under its commands.
listed, experimental, section = {}, set(), ""
for line in read("package.yaml").splitlines():
    top = re.match(r"  (\w+):\s*$", line)
    if top:
        section, item = top.group(1), None
    name = re.match(r"    - name: (\S+)", line)
    if section == "commands" and name:
        item = name.group(1); listed[item] = set()
    if section == "commands" and item:
        if re.match(r"\s+experimental: true", line):
            experimental.add(item)
        script = re.match(r"        - (acp[\w.-]+)", line)
        if script:
            listed[item].add(script.group(1))
shipped = set().union(*(v for k, v in listed.items() if k not in experimental))
if len(shipped) < 20:
    print("package.yaml could not be read")
for s in sorted(shipped & set(scripts)):
    text = re.sub(r"(?m)^\s*#.*$", "", scripts[s])
    for used in sorted(set(re.findall(r"(?:SCRIPT_DIR|BASH_SOURCE\[0\]\}\")\)?\}?/(acp\.[\w.-]+\.(?:sh|py))", text)) - shipped):
        if used in scripts:
            print("a fresh install misses", used, "used by", s)

for p, text in code.items():
    tail = "\n".join([l for l in text.splitlines() if l.strip()][-6:])
    if not re.search(r"print_(suite|test)_summary|exit 1|exit \"?\$|run_tests|\bmain\b|TESTS_FAILED\W+-eq 0", tail):
        print("suite cannot fail:", p)
    if re.search(r"(?:rm|mv|cp|>)[^\n]*(?:\$\{?HOME\}?|~)/\.acp", text) and not re.search(r"(?m)(^|\s|\()(export )?HOME=", text):
        print("suite writes to the real home folder:", p)
    if re.search(r"acp\.(sessions|project-set|project-update|project-remove|projects-sync)\.sh", text) and re.search(r"bash [^\n]*(SESSIONS_SCRIPT|acp\.sessions\.sh)", text) and not re.search(r"(?m)(^|\s|\()(export )?HOME=", text):
        print("suite runs a home-folder script without a private HOME:", p)
PY
)"; RC=$?
print_test_header "Every script has a test, every suite can fail, no suite touches the real home folder"
assert_equals "0" "$RC" "the check ran"
assert_equals "" "$RESULT" "no problems"
print_suite_summary
