#!/usr/bin/env bash
# M101 (audit 163): the user guides only mention what exists, their links work, their
# templates are valid, and the Word versions match the Markdown.
# No set -e: a failed check is counted, not fatal.

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
. "$ROOT/tests/common.sh"
W="$(mktemp -d)"; W="$(cd "$W" && pwd -P)"
trap 'rm -rf "$W"' EXIT
cd "$ROOT" || exit 1
GUIDES="docs/EXECUTIVE-SUMMARY.md docs/QUICK-START.md docs/USER-GUIDE.md docs/TEMPLATES.md"

# --- commands and options -----------------------------------------------------------
missing=""
# the character before the slash tells a command from part of a web address
for name in $(cat $GUIDES | grep -oE '(^|[^A-Za-z0-9./])/(acp|git)-[a-z][a-z-]*[a-z]' | sed 's/.*\///' | sort -u); do
  [ -f "agent/commands/${name%%-*}.${name#*-}.md" ] || missing="$missing /$name"
done
assert_equals "" "$missing" "every command in the guides exists"

missing=""
while read -r cmd opt; do
  grep -qF -- "$opt" "agent/commands/${cmd%%-*}.${cmd#*-}.md" || missing="$missing /$cmd $opt;"
done <<EOF
$(cat $GUIDES | grep -oE '/(acp|git)-[a-z][a-z-]*[a-z]( [a-z.]+)*( --?[a-z][a-z-]*)+' | awk '{c=substr($1,2); for(i=2;i<=NF;i++) if ($i ~ /^-/) print c, $i}' | sort -u)
EOF
assert_equals "" "$missing" "every option in the guides is documented by its command"

# --- files --------------------------------------------------------------------------
# Files a project creates itself are allowed; anything else must be in this repository.
missing=""
for path in $(cat $GUIDES | grep -oE '(agent|scripts)/[A-Za-z0-9._/*-]+' | sed 's/[.,]*$//' | sort -u); do
  case "$path" in
    agent/progress.yaml | agent/drafts/my-feature.md | *'*'*) continue ;;
    # created in a project by setup or an update
    agent/skills/project.md) [ -e agent/skills/project.template.md ] && continue ;;
    agent/.acp-backup/) grep -q '\.acp-backup' agent/scripts/acp.common.sh && continue ;;
    # created by the first use of a command, and ignored by Git
    agent/reports/ | agent/drafts/ | agent/feedback/ | agent/preferences/) continue ;;
  esac
  [ -e "$path" ] || missing="$missing $path"
done
assert_equals "" "$missing" "every file in the guides exists"

# --- links, templates and Word files ------------------------------------------------
PY=""
for p in python3 python; do "$p" -c 'import sys; sys.exit(sys.version_info[0] < 3)' >/dev/null 2>&1 && { PY="$p"; break; }; done
cat > "$W/check.py" <<'P'
import hashlib, os, re, sys, zipfile
what, files = sys.argv[1], ["README.md", "AGENT.md", "docs/README.md", "docs/USAGE.md", "scripts/QUICKSTART.md",
                            "docs/EXECUTIVE-SUMMARY.md", "docs/QUICK-START.md", "docs/USER-GUIDE.md", "docs/TEMPLATES.md"]
def read(p):
    with open(p, encoding="utf-8") as f: return f.read()
def anchors(p):
    text = re.sub(r"(?s)```.*?```", "", read(p))
    return {re.sub(r"[^\w\- ]", "", h.lower()).strip().replace(" ", "-") for h in re.findall(r"(?m)^#+ (.*)$", text)}
bad = []
if what == "links":
    for f in files:
        for link in re.findall(r"\]\(([^)\s]+)\)", re.sub(r"(?s)```.*?```", "", read(f))):
            if re.match(r"https?:|mailto:", link): continue
            path, _, anchor = link.partition("#")
            target = os.path.normpath(os.path.join(os.path.dirname(f), path)) if path else f
            if not os.path.exists(target): bad.append(f + " -> " + link)
            elif anchor and target.endswith(".md") and anchor not in anchors(target): bad.append(f + " -> " + link)
elif what == "word":
    for name in ("EXECUTIVE-SUMMARY", "QUICK-START", "USER-GUIDE", "TEMPLATES"):
        with open("docs/%s.md" % name, "rb") as f:
            want = hashlib.sha256(f.read().replace(b"\r\n", b"\n")).hexdigest()
        with zipfile.ZipFile("docs/word/%s.docx" % name) as z:
            core = z.read("docProps/core.xml").decode("utf-8")
            pictures = sum(n.startswith("word/media/") for n in z.namelist())
        if want not in core: bad.append(name + ": run scripts/build-user-docs.py")
        if pictures != read("docs/%s.md" % name).count("```mermaid"): bad.append(name + ": flowcharts")
        if set(re.findall(r"<(?:dc:creator|cp:lastModifiedBy)>([^<]*)<", core)) != {"ACP Enhanced"}: bad.append(name + ": author")
elif what == "yaml":
    blocks = re.findall(r"(?s)```yaml\n(.*?)```", read("docs/TEMPLATES.md"))
    for name, block in zip(("identity.yml", "progress.yaml"), blocks):
        with open(os.path.join(sys.argv[2], name), "w", encoding="utf-8", newline="") as f: f.write(block)
sys.stdout.write("; ".join(bad))
P
if [ -n "$PY" ]; then
  assert_equals "" "$("$PY" "$W/check.py" links 2>&1)" "links in the user documents work"
  assert_equals "" "$("$PY" "$W/check.py" word 2>&1)" "the Word versions match the Markdown and name no person"
  assert_equals "" "$("$PY" "$W/check.py" yaml "$W" 2>&1)" "the YAML templates can be extracted"

  value() { bash -c '. "$1"; yaml_get "$2" "$3"' _ agent/scripts/acp.yaml-parser.sh "$W/$1" "$2" 2>&1; }
  assert_equals develop "$(value identity.yml git_workflow.default_working_branch)" "identity template: working branch"
  assert_equals main "$(value identity.yml git_workflow.production_branch)" "identity template: production branch"
  assert_equals M1 "$(value progress.yaml project.current_milestone)" "progress template: current milestone"
  assert_equals 0 "$(value progress.yaml milestones.M1.priority)" "progress template: the dashboard needs a priority"
  assert_equals not_started "$(value progress.yaml milestones.M1.status)" "progress template: milestone status"
else
  echo "  python not found: links, templates and Word files not checked"
fi

print_test_summary
[ "${TESTS_FAILED:-0}" -eq 0 ]
