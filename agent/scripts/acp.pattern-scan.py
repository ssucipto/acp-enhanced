"""Pattern scanner for /acp-integrity — exfiltration & persistence rules (M64)."""
import os
import re
import sys
from pathlib import Path

NETWORK = re.compile(r"fetch\s*\(|axios\.|http\.request|WebSocket|XMLHttpRequest|(?<!pull)(?<!pull_)request\s*\(", re.I)
ENV = re.compile(r"process\.env|os\.environ|getenv\s*\(", re.I)
READ_FILE = re.compile(r"fs\.readFile|readFileSync", re.I)
OPEN_READ = (re.compile(r"open\s*\(", re.I), re.compile(r"['\"]r", re.I))
CLIPBOARD = re.compile(r"clipboard|navigator\.clipboard|pyperclip", re.I)
STORAGE = re.compile(r"localStorage|sessionStorage|getItem\s*\(", re.I)
EVAL_NET = (re.compile(r"eval\s*\(", re.I), re.compile(r"fetch|axios|request", re.I))
DNS_ENV = (re.compile(r"dns\.(?:resolve|lookup)", re.I), re.compile(r"process\.env|environ", re.I))
TOKEN_LOG = (
    re.compile(r"console\.(?:log|info|debug)|logger\.|print\s*\(", re.I),
    re.compile(r"token|api[_-]?key|password|secret|bearer", re.I),
)
URL_TEXT = re.compile(r"https?://([^\s\"']*)", re.I)
TOKEN_PARAM = re.compile(r"(?:token|api[_-]?key|password|secret)=", re.I)
PII_BODY = (
    re.compile(r"email|ssn|social.security|credit.card", re.I),
    re.compile(r"fetch|axios|post|send", re.I),
)
SCREENSHOT = re.compile(r"(html2canvas|screenshot|capturePage|getDisplayMedia)", re.I)
# "system (cached)" is ordinary text, so only the others may have a space.
# execFile passes arguments without a shell, so it is not listed.
EXEC_DYN = re.compile(r"\b(?:(?:exec|execSync|spawn|spawnSync)\s*|system)\(", re.I)
WRITE_ARGS = re.compile(r"writeFile(?:Sync)?\s*\(([^)]*)", re.I)
SYSTEM_PATH = re.compile(r"['\"](?:/etc/|/usr/|C:\\Windows|System32)", re.I)
CRON = re.compile(r"node-cron|cron\.schedule|crontab|schtasks", re.I)
SELF_MOD = re.compile(r"\beval\s*\(|\bFunction\s*\(")
DYN_IMPORT = re.compile(r"(require|import)\s*\(\s*[^\"']", re.I)
INJECT = re.compile(r"(ptrace|LD_PRELOAD|CreateRemoteThread|process\.inject)", re.I)
DYN_CMD = re.compile(r"\$\{|`\$\{|\+\s*[^\"']", re.I)

SKIP = {"node_modules", ".git"}
# Scanner sources contain pattern literals for documentation — skip self-scan (INT-004)
SELF_SCANNER_NAMES = {"acp.pattern-scan.py", "acp.taint-scan.py", "acp.network-scan.py", "acp.review-scan-ts.py"}
EXT = {".ts", ".tsx", ".js", ".jsx", ".mjs", ".cjs", ".py"}


UNREADABLE = []


def ordered(line: str, *patterns) -> bool:
    """True when the patterns occur in this order. Same as joining them with ".*", but a long line stays fast."""
    position = 0
    for pattern in patterns:
        match = pattern.search(line, position)
        if not match:
            return False
        position = match.end()
    return True


def iter_files(root: Path):
    if root.is_file():
        yield root
        return
    for p in root.rglob("*"):
        if not p.is_file() or p.suffix.lower() not in EXT:
            continue
        if any(part in SKIP for part in p.parts):
            continue
        if p.name in SELF_SCANNER_NAMES:
            continue
        yield p


def scan_file(path: Path, findings: list):
    try:
        lines = path.read_text(encoding="utf-8", errors="replace").splitlines()
    except OSError as exc:
        print(f"Error: cannot read {path}: {exc}", file=sys.stderr)
        UNREADABLE.append(path)
        return
    block = "\n".join(lines)

    for i, line in enumerate(lines, 1):
        if ordered(line, *EVAL_NET):
            findings.append((path.as_posix(), i, "IG-04", "eval of network-fetched content pattern"))
        if ordered(line, *DNS_ENV):
            findings.append((path.as_posix(), i, "IG-05", "DNS lookup from environment variable"))
        if EXEC_DYN.search(line) and DYN_CMD.search(line):
            findings.append((path.as_posix(), i, "IG-21", "child_process.exec with dynamic command"))
        if any(SYSTEM_PATH.search(m.group(1)) for m in WRITE_ARGS.finditer(line)):
            findings.append((path.as_posix(), i, "IG-22", "fs.writeFile to system path"))
        if CRON.search(line):
            findings.append((path.as_posix(), i, "IG-23", "cron or scheduled task creation"))
        if SELF_MOD.search(line) and "test" not in line.lower():
            findings.append((path.as_posix(), i, "IG-24", "self-modifying code pattern"))
        if DYN_IMPORT.search(line):
            findings.append((path.as_posix(), i, "IG-25", "dynamic require/import"))
        if INJECT.search(line):
            findings.append((path.as_posix(), i, "IG-26", "process injection pattern"))
        if ordered(line, *TOKEN_LOG):
            findings.append((path.as_posix(), i, "IG-11", "auth token in log output"))
        if any(TOKEN_PARAM.search(m.group(1)) for m in URL_TEXT.finditer(line)):
            findings.append((path.as_posix(), i, "IG-11", "auth token in URL"))
        if ordered(line, *PII_BODY):
            findings.append((path.as_posix(), i, "IG-12", "PII in request without encryption wrapper"))
        if SCREENSHOT.search(line) and "test" not in path.name.lower():
            findings.append((path.as_posix(), i, "IG-13", "screenshot API usage"))

    if ENV.search(block) and NETWORK.search(block):
        findings.append((path.as_posix(), 1, "IG-07", "process.env access with network call in file"))
    reads_file = READ_FILE.search(block) or any(ordered(line, *OPEN_READ) for line in lines)
    if reads_file and NETWORK.search(block):
        findings.append((path.as_posix(), 1, "IG-08", "fs.readFile with network call in file"))
    if CLIPBOARD.search(block) and NETWORK.search(block):
        findings.append((path.as_posix(), 1, "IG-09", "clipboard access with network call in file"))
    if STORAGE.search(block) and NETWORK.search(block):
        findings.append((path.as_posix(), 1, "IG-10", "storage read with network call in file"))


def main():
    target = Path(os.environ.get("ACP_TARGET", "."))
    findings = []
    if target.is_file():
        scan_file(target, findings)
    else:
        for fp in iter_files(target):
            scan_file(fp, findings)
    for file, line, rule, msg in findings:
        print(f"{file}:{line}:{rule}:{msg}")
    print(f"ACP_FINDING_COUNT={len(findings)}")
    return 3 if UNREADABLE else 0


if __name__ == "__main__":
    sys.exit(main())
