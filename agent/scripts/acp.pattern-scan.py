"""Pattern scanner for /acp-integrity — exfiltration & persistence rules (M64)."""
import importlib.util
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
SELF_SCANNER_NAMES = {"acp.pattern-scan.py", "acp.taint-scan.py", "acp.network-scan.py", "acp.review-scan-ts.py",
                      "acp.review-scan-ps.py"}
POWERSHELL = {".ps1", ".psm1", ".psd1"}
EXT = {".ts", ".tsx", ".js", ".jsx", ".mjs", ".cjs", ".py"} | POWERSHELL
PS_RULES = (
    ("IG-18", re.compile(r"(?:powershell|pwsh)(?:\.exe)?\b[^|;\n]{0,300}\s-e(?:nc?|ncodedcommand)?\s+['\"]?[A-Za-z0-9+/=$(]|\s-EncodedCommand\b", re.I),
     "encoded PowerShell command"),
    ("IG-22", re.compile(r"(?:Set-Content|Add-Content|Out-File|Copy-Item|Move-Item|New-Item)\b[^|;\n]{0,300}(?:C:\\Windows\b|\$env:(?:windir|SystemRoot)\b|\\System32\b)", re.I),
     "write to a system folder"),
    ("IG-23", re.compile(r"\b(?:Register-ScheduledTask|Register-ScheduledJob|New-ScheduledTask|New-Service|schtasks)\b|\\CurrentVersion\\Run\b", re.I),
     "scheduled task, service or start-up entry creation"),
    ("IG-26", re.compile(r"\b(?:CreateRemoteThread|VirtualAllocEx|WriteProcessMemory|AmsiUtils|amsiInitFailed)\b", re.I),
     "process injection or malware protection switched off"),
    ("IG-26", re.compile(r"Set-MpPreference\b[^|;\n]{0,300}-Disable\w+\s+(?:\$true|1)|Add-MpPreference\b[^|;\n]{0,300}-Exclusion", re.I),
     "malware protection weakened"),
    ("IG-11", re.compile(r"\bWrite-(?:Host|Output|Verbose|Information|Warning)\b[^|;\n]{0,300}\$[\w:.]*(?:token|api_?key|password|secret)\b(?![.\[(])", re.I),
     "auth token in log output"),
)


UNREADABLE = []
_PS = []


def decode(data):
    """Windows tools often write UTF-16, marked by its first two bytes."""
    if data[:2] in (b"\xff\xfe", b"\xfe\xff"):
        return data.decode("utf-16", "replace")
    return data.decode("utf-8", "replace")


def powershell_rules():
    """The reader for PowerShell that /acp-review uses. Loaded only when there is a PowerShell file."""
    if not _PS:
        sys.dont_write_bytecode = True
        spec = importlib.util.spec_from_file_location("acp_review_ps", Path(__file__).with_name("acp.review-scan-ps.py"))
        module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(module)
        _PS.append(module)
    return _PS[0]


def scan_powershell(path: Path, data: bytes, findings: list):
    """The other patterns are for JavaScript and Python."""
    name = path.as_posix()
    reader = powershell_rules()
    text = "".join(reader.Lexer(reader.decode(data)[0]).text)  # without comments
    lines = text.split("\n")
    for number, rule, _message, _severity in sorted(set(reader.scan(name, data))):
        if rule == "PS-02":
            findings.append((name, number, "IG-04", "runs code downloaded from the network"))
        elif rule == "PS-01" and "$" in lines[number - 1]:
            findings.append((name, number, "IG-21", "Invoke-Expression with dynamic command"))
    for i, line in enumerate(lines, 1):
        for rule, pattern, message in PS_RULES:
            if pattern.search(line):
                findings.append((name, i, rule, message))
        if any(TOKEN_PARAM.search(m.group(1)) for m in URL_TEXT.finditer(line)):
            findings.append((name, i, "IG-11", "auth token in URL"))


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
        data = path.read_bytes()
    except OSError as exc:
        print(f"Error: cannot read {path}: {exc}", file=sys.stderr)
        UNREADABLE.append(path)
        return
    if path.suffix.lower() in POWERSHELL:
        scan_powershell(path, data, findings)
        return
    lines = decode(data).splitlines()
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
