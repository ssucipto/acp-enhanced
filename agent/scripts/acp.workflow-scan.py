"""GitHub Actions scanner for /acp-integrity (IG-44, 64, 66, 68, 71).

The built-in checks always run. Reports from zizmor and actionlint are added when
the caller passes them: argv = workflow_dir [zizmor.json|-] [actionlint.json|-]
"""
import json
import re
import sys
from pathlib import Path

USES = re.compile(r"^\s*(?:-\s+)?uses:\s*['\"]?([^\s'\"#]+)")
RUN = re.compile(r"^(\s*(?:-\s+)?)run:")
EXPRESSION = re.compile(r"\$\{\{(.*?)\}\}")
INDEX = re.compile(r"\[\s*['\"]([\w-]+)['\"]\s*\]")
UNTRUSTED = re.compile(
    r"\b(github\.event\.(?:pull_request|issue|comment|review|discussion|head_commit|commits|workflow_run|"
    r"client_payload|inputs)[\w.*\[\]-]*|github\.head_ref|(?<![\w.])inputs\.[\w-]+)")
# Numbers and hashes that GitHub sets; nobody can put shell code in them.
FIXED = re.compile(r"\.(number|id|node_id|sha|draft|merged|run_number)$")
NPM = re.compile(r"\bnpm\s+(?:install|i|ci)\b")
ZIZMOR_RULE = {"template-injection": "IG-64", "excessive-permissions": "IG-66", "unpinned-uses": "IG-44"}
found = {}


def add(path, line, rule, message, severity):
    found.setdefault((Path(path).as_posix(), line, rule), (message, severity))


def builtin(path):
    run_indent = None
    for i, line in enumerate(path.read_text(encoding="utf-8", errors="replace").splitlines(), 1):
        uses = USES.match(line)
        if uses and not uses.group(1).startswith(("./", "docker://")):
            ref = uses.group(1).partition("@")[2]
            if not re.fullmatch(r"[0-9a-f]{40}", ref):
                add(path, i, "IG-44", f"action not pinned to a commit: {uses.group(1)}", "HIGH")
        indent = len(line) - len(line.lstrip())
        if run_indent is not None and line.strip() and indent <= run_indent:
            run_indent = None
        run = RUN.match(line)
        if run:
            run_indent = len(run.group(1))
        if run_indent is None:
            continue
        # GitHub expands expressions in shell comments too, so those lines count.
        names = [m.group(1) for e in EXPRESSION.findall(line) for m in UNTRUSTED.finditer(INDEX.sub(r".\1", e))]
        names = [n for n in names if not FIXED.search(n)]
        if names:
            name = next((n for n in names if "inputs." not in n), names[0])
            severity = "HIGH" if "inputs." in name else "CRITICAL"
            add(path, i, "IG-64", f"{name} is expanded inside a shell script; pass it through env", severity)
        if not line.lstrip().startswith("#") and NPM.search(line) and "--ignore-scripts" not in line:
            add(path, i, "IG-68", "npm install without --ignore-scripts", "HIGH")


def load(path):
    if path in ("", "-"):
        return []
    with open(path, encoding="utf-8") as fh:
        return json.load(fh) or []


def zizmor(items):
    for item in items:
        severity = item["determinations"]["severity"].upper()
        if item.get("ignored") or severity not in ("HIGH", "MEDIUM", "LOW"):
            continue
        primary = next((l for l in item["locations"] if l["symbolic"].get("kind") == "Primary"), item["locations"][0])
        path = primary["symbolic"]["key"]["Local"]["verbatim_path"]
        line = primary["concrete"]["location"]["start_point"]["row"] + 1
        add(Path(path), line, ZIZMOR_RULE.get(item["ident"], "IG-71"), f"zizmor {item['ident']}: {item['desc']}", severity)


def actionlint(items):
    for item in items:
        # actionlint passes shellcheck notes through; only its own errors matter here.
        severity = "LOW" if item.get("kind") == "shellcheck" else "HIGH"
        message = " ".join(item["message"].split())
        add(Path(item["filepath"]), item["line"], "IG-71", f"actionlint: {message}", severity)


def main():
    root = Path(sys.argv[1])
    for path in sorted(p for p in root.iterdir() if p.suffix in (".yml", ".yaml")):
        builtin(path)
    zizmor(load(sys.argv[2] if len(sys.argv) > 2 else "-"))
    actionlint(load(sys.argv[3] if len(sys.argv) > 3 else "-"))
    for (name, line, rule), (message, severity) in sorted(found.items()):
        print(f"{name}\t{line}\t{rule}\t{severity}\t{message}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
