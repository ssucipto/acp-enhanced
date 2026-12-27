"""PowerShell rule back-end for acp.review-scan.sh (PS-01 to PS-09, SC-01).

Reads file paths on stdin. Prints: file, line, rule, message, severity (tab separated).
With --secrets, checks files of any language for well-known kinds of keys only.
Rules read the code without comments and string contents. This is a lexer, not a parser.
"""
import bisect
import importlib.util
import re
import sys
from pathlib import Path

sys.dont_write_bytecode = True  # loading the file below must not leave a cache in the project
_spec = importlib.util.spec_from_file_location("acp_review_ts", Path(__file__).with_name("acp.review-scan-ts.py"))
_ts = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(_ts)
SC_PREFIX_PATTERNS = _ts.SC_PREFIX_PATTERNS
find_matching_brace = _ts.find_matching_brace

SINGLE = "'\u2018\u2019\u201a\u201b"  # PowerShell accepts typographic quotes too
DOUBLE = "\"\u201c\u201d\u201e"
# These bytes of a UTF-8 character become a quote in Windows PowerShell 5.1 (code page 1252)
SINGLE_BYTES, DOUBLE_BYTES = {0x82, 0x91, 0x92}, {0x84, 0x93, 0x94}
MAX_DEPTH = 50  # strings in code in strings; no real script comes near
UNREADABLE = []


def decode(data):
    """Text, and whether it is UTF-8 without a byte order mark."""
    if data[:2] in (b"\xff\xfe", b"\xfe\xff"):
        return data.decode("utf-16", "replace"), False
    if data[:3] == b"\xef\xbb\xbf":
        return data[3:].decode("utf-8", "replace"), False
    try:
        return data.decode("utf-8"), True
    except UnicodeDecodeError:
        return data.decode("cp1252", "replace"), False


class Lexer:
    """code: comments and string contents blanked. text: only comments blanked. Same length as the source."""

    def __init__(self, src):
        self.src = src
        self.code = list(src)
        self.text = list(src)
        self.depth = 0
        self.strings = []  # (start, end, kind) of the contents; kind is single, double or here
        i = 0
        while i < len(src):
            i = self.step(i)

    def blank(self, start, end, comment=False):
        for k in range(start, min(end, len(self.src))):
            if self.src[k] not in "\r\n":
                self.code[k] = " "
                if comment:
                    self.text[k] = " "

    def step(self, i):
        src = self.src
        c = src[i]
        if c == "`":
            if i + 1 < len(src) and src[i + 1] not in "\r\n":
                self.code[i + 1] = "_"
            return i + 2
        if src.startswith("<#", i):
            end = src.find("#>", i + 2)
            end = len(src) if end < 0 else end + 2
            self.blank(i, end, comment=True)
            return end
        if c == "#" and (i == 0 or src[i - 1] in " \t\r\n;|&(){}[],=" + SINGLE + DOUBLE):
            end = src.find("\n", i)
            end = len(src) if end < 0 else end
            self.blank(i, end, comment=True)
            return end
        if c == "@" and i + 1 < len(src) and src[i + 1] in SINGLE + DOUBLE:
            head = re.compile(r"[ \t]*\r?\n").match(src, i + 2)
            if head:
                double = src[i + 1] in DOUBLE
                close = re.compile(r"^[" + (DOUBLE if double else SINGLE) + r"]@", re.M).search(src, head.end())
                end = close.start() if close else len(src)
                self.string(head.end(), end, double, "here")
                return end + 2
        if c in SINGLE:
            end = i + 1
            while end < len(src):
                if src[end] in SINGLE:
                    if end + 1 < len(src) and src[end + 1] in SINGLE:
                        end += 2
                        continue
                    break
                end += 1
            self.string(i + 1, end, False, "single")
            return end + 1
        if c in DOUBLE:
            return self.double(i + 1)
        return i + 1

    def subexpression(self, i):
        """i is at "$(" inside a string. Its content is code. Returns the position after ")"."""
        if self.depth >= MAX_DEPTH:
            return i + 2
        self.depth += 1
        depth, i = 1, i + 2
        while i < len(self.src) and depth:
            c = self.src[i]
            if c in "()":
                depth += 1 if c == "(" else -1
                i += 1
            else:
                i = self.step(i)
        self.depth -= 1
        return i

    def string(self, start, end, double, kind):
        self.strings.append((start, end, kind))
        i = seg = start
        while double and i < end:
            if self.src[i] == "`":
                i += 2
            elif self.src.startswith("$(", i):
                self.blank(seg, i)
                i = seg = self.subexpression(i)
            else:
                i += 1
        self.blank(seg, end)

    def double(self, start):
        src, i, seg = self.src, start, start
        while i < len(src):
            if src[i] == "`":
                i += 2
            elif src.startswith("$(", i):
                self.blank(seg, i)
                i = seg = self.subexpression(i)
            elif src[i] in DOUBLE:
                if i + 1 < len(src) and src[i + 1] in DOUBLE:
                    i += 2
                    continue
                break
            else:
                i += 1
        i = min(i, len(src))
        self.blank(seg, i)
        self.strings.append((start, i, "double"))
        return i + 1


def statements(code):
    """(start, end) of each statement. A pipe, comma, backtick or open bracket continues on the next line."""
    start = depth = 0
    for i, c in enumerate(code):
        if c in "([":
            depth += 1
        elif c in ")]":
            depth = max(0, depth - 1)
        elif c in "{}":
            depth = 0
            yield start, i
            start = i + 1
        elif c == ";" and not depth:
            yield start, i
            start = i + 1
        elif c == "\n" and not depth:
            before = code[max(start, i - 200):i].rstrip()
            if before.endswith(("|", ",", "`", "&&")) or re.match(r"\s*\|", code[i + 1:i + 200]):
                continue
            yield start, i
            start = i + 1
    yield start, len(code)


COMMAND_START = r"(?:^|[|;{(&=!]|\breturn\b|\belse\b)\s*(?:[\w.]+\\)?"
INVOKE = re.compile(COMMAND_START + r"(?P<cmd>Invoke-Expression|iex)(?![\w-])(?!\s*=)", re.I)
BLOCK_CREATE = re.compile(r"\[(?:System\.Management\.Automation\.)?scriptblock\]\s*::\s*Create\s*\(", re.I)
DOWNLOAD = re.compile(
    r"\.\s*Download(?:String|Data)(?:Async|TaskAsync)?\s*\(|(?<![\w$.-])(?:Invoke-WebRequest|iwr|Invoke-RestMethod|irm|curl|wget)"
    r"(?:\.exe)?(?![\w-])(?!\s*=)", re.I)
SHELL = re.compile(COMMAND_START + r"(?:powershell|pwsh)(?:\.exe)?(?![\w-])", re.I)
INVOKE_ANY = re.compile(r"(?<![\w$-])(?:Invoke-Expression|iex)(?![\w-])", re.I)
ASSIGN = re.compile(r"\$(?:\w+:)?(\w+)\s*=(?!=)")
CERT_CALLBACK = re.compile(r"ServerCertificate(?:Custom)?ValidationCallback\s*=\s*\{\s*(?:param\s*\([^)]{0,300}\)\s*)?(?:return\s+)?\$true\s*;?\s*\}", re.I)
CERT_SKIP = re.compile(r"(?<![\w$-])-SkipCertificateCheck\b(?!\s*:\s*\$false)", re.I)
CERT_POLICY = re.compile(r"ICertificatePolicy\b.{0,2000}?\breturn\s+true\b", re.I | re.S)
CATCH = re.compile(r"(?<![\w$.-])catch\s*(?:\[[^\]\n]{1,200}\]\s*,?\s*){0,20}\{", re.I)
STOP = re.compile(r"\$(?:\w+:)?ErrorActionPreference\s*=\s*(?:['\"]?Stop\b|\[[\w.]*ActionPreference\]\s*::\s*Stop\b)"
                  r"|\$PSDefaultParameterValues\b[^\n]{0,200}:ErrorAction['\"]\s*\]?\s*=\s*['\"]Stop", re.I)
REMOVE = re.compile(COMMAND_START + r"(?:Remove-Item|rm|ri|del|erase|rmdir|rd)(?![\w-])", re.I)
RECURSE = re.compile(r"\s-r(?:e(?:c(?:u(?:r(?:se?)?)?)?)?)?(?![\w-])(?!\s*:\s*\$false)", re.I)
FORCE = re.compile(r"\s-fo(?:r(?:ce?)?)?(?![\w-])(?!\s*:\s*\$false)", re.I)
VARIABLE_PATH = re.compile(r"(?:^|[\s\"'(,:])\$(?:\{(?P<a>[\w:]+)\}|(?P<b>(?:\w+:)?\w+))[\\/]")
NULL_RIGHT = re.compile(r"(\$null\s*)?-[ci]?(?:eq|ne)\s+\$null\b", re.I)
SECURE = re.compile(r"ConvertTo-SecureString\b", re.I)
PLAIN = re.compile(r"\s-(?:AsPlainText|AsPlain\w*|AsP)\b", re.I)
LITERAL = r"(?:'[^'\n]+'|\"[^\"$\n]+\")"
SECURE_LITERAL = re.compile(r"ConvertTo-SecureString\s+(?:-(?:AsPlainText|Force)\s+)*(?:-String\s+)?" + LITERAL
                            + r"|ConvertTo-SecureString\b[^|]{0,300}\s-String\s+" + LITERAL
                            + r"|" + LITERAL + r"\s*\|\s*ConvertTo-SecureString\b", re.I)
PASSWORD_ARGUMENT = re.compile(r"\s-(?:\w*Password|Passwd|Pwd|Passphrase)\s+" + LITERAL, re.I)
SECRET_ASSIGN = re.compile(
    r"(?<![\w-])\$?(?:\w+:)?\w*(?:password|passwd|passphrase|secret|token|api_?key|access_?key|private_?key|credential)"
    r"\s*=\s*(?:'(?P<a>[^'\n]{4,})'|\"(?P<b>[^\"$\n]{4,})\")", re.I)
NOT_A_SECRET = re.compile(r"\s|^<|^[A-Z][A-Z0-9]*(?:_[A-Z0-9]+)+$|^%.*%$|^\*+$|^\{\{")
# 'ProxyCredential' or ';issecret=true' names a secret and is none
NAMES_ONE = re.compile(r"^[^0-9]*(?:password|passwd|passphrase|secret|token|key|credential)[^0-9]*$", re.I)
CORE_ONLY = re.compile(r"^[ \t]*#requires\b[^\n]*(?:-PSEdition\s+Core\b|-Version\s+[67]\b)", re.I | re.M)
# Set by the system, or by PowerShell itself
SAFE_NAMES = {"psscriptroot", "pshome", "pwd", "home", "profile", "testdrive", "_", "env:temp", "env:tmp", "env:userprofile",
              "env:localappdata", "env:appdata", "env:programdata", "env:systemroot", "env:windir", "env:systemdrive",
              "env:programfiles", "env:home", "env:runner_temp", "env:github_workspace", "env:public", "env:allusersprofile"}


def checked(name, code, text):
    """True when the variable gets a value here, or the script tests that it has one."""
    if name.lower() in SAFE_NAMES:
        return True
    var = r"\$\{?(?:(?:script|global|local|private):)?" + re.escape(name) + r"\b\}?"
    for match in re.finditer(var + r"\s*=(?!=)\s*(\S*)", text, re.I):
        if not re.match(r"(?:''|\"\"|\$null)(?:[,;)\s]|$)", match.group(1), re.I):
            return True
    for match in re.finditer(var, code, re.I):
        # The attributes of a parameter stand before its name, after the last comma outside brackets
        before = code[max(0, match.start() - 400):match.start()]
        attributes = re.search(r"((?:\s*\[(?:[^\[\]]|\[[^\[\]]*\])*\])+)\s*$", before)
        if attributes and re.search(r"Mandatory(?!\s*=\s*\$false)|ValidateNotNullOr|ValidateSet|ValidateScript|ValidatePattern",
                                    attributes.group(1), re.I):
            return True
    tests = (r"IsNullOr\w+\s*\(\s*" + var, r"\bif\s*\(\s*(?:!|-not\b)?\s*\(?\s*" + var + r"\s*(?:\)|-)",
             r"Test-Path\s+(?:-\w+\s+)*[\"']?" + var, r"\bforeach\s*\(\s*" + var + r"\s+in\b")
    return any(re.search(t, text, re.I) for t in tests)


def runs_commands(code):
    """True when the script does something at its top level, and does not only define functions."""
    out, i = [], 0
    definition = re.compile(r"(?<![\w$.-])(?:(?:function|filter|class|enum|configuration)\s+[\w:-]+[^{]{0,500}\{|param\s*\()", re.I)
    while True:
        match = definition.search(code, i)
        if not match:
            out.append(code[i:])
            break
        out.append(code[i:match.start()])
        if match.group(0).endswith("{"):
            end = find_matching_brace(code, match.end() - 1)
        else:
            depth, end = 0, None
            for k in range(match.end() - 1, len(code)):
                depth += {"(": 1, ")": -1}.get(code[k], 0)
                if not depth:
                    end = k
                    break
        if end is None:
            break
        i = end + 1
    rest = re.sub(r"(?im)^[ \t]*(?:using\s+[^\n]*|\[(?:CmdletBinding|OutputType|Diagnostics\.)[^\n]*\])[ \t\r]*$", "", "".join(out))
    return bool(re.search(r"(?m)^[ \t]*(?:&|\.\s|[A-Za-z]+-[A-Za-z]+\b|if\b|foreach\b|for\b|while\b|try\b|switch\b|[\w.\\/-]+(?:\.exe)?\s)", rest))


def scan(path, data):
    src, bare_utf8 = decode(data)
    lexed = Lexer(src)
    code, text = "".join(lexed.code), "".join(lexed.text)
    found = []
    starts = [m.end() for m in re.finditer("\n", src)]
    guarded = {}

    def add(offset, rule, message, severity):
        found.append((bisect.bisect_right(starts, offset) + 1, rule, message, severity))

    downloaded = set()
    for start, end in statements(code):
        part, words = code[start:end], text[start:end]
        target = ASSIGN.match(part.lstrip())
        download = DOWNLOAD.search(part)
        if target and download:
            downloaded.add(target.group(1).lower())
        invoke = INVOKE.search(part)
        run = invoke or BLOCK_CREATE.search(part)
        remote = download or any(v.lower() in downloaded for v in re.findall(r"\$(?:\w+:)?(\w+)", part))
        shell = SHELL.search(part)
        if (run and remote) or (shell and INVOKE_ANY.search(words) and DOWNLOAD.search(words)):
            at = invoke.start("cmd") if invoke else (run or shell).start()
            add(start + at, "PS-02", "runs code downloaded from the network", "HIGH")
        elif invoke:
            add(start + invoke.start("cmd"), "PS-01", "Invoke-Expression runs text as code", "HIGH")
        if CERT_SKIP.search(part):
            add(start + CERT_SKIP.search(part).start(), "PS-03", "certificate check switched off", "HIGH")
        secure = SECURE.search(part)
        literal = SECURE_LITERAL.search(words) if secure and PLAIN.search(part) else None
        argument = PASSWORD_ARGUMENT.search(words)
        if literal or argument:
            add(start + (secure.start() if literal else argument.start() + 1), "PS-04", "password in plain text", "HIGH")
        remove = REMOVE.search(part)
        if remove and RECURSE.search(part) and FORCE.search(part):
            for match in VARIABLE_PATH.finditer(words):
                name = match.group("a") or match.group("b")
                if name not in guarded:
                    guarded[name] = checked(name, code, text)
                if not guarded[name]:
                    add(start + remove.start() + len(remove.group(0)) - 1, "PS-07",
                        f"deletes ${name} with everything in it; when ${name} is empty, that is the root of the drive", "MEDIUM")
                    break
    for match in CERT_CALLBACK.finditer(code):
        add(match.start(), "PS-03", "certificate check switched off", "HIGH")
    for match in CERT_POLICY.finditer(text):
        add(match.start(), "PS-03", "certificate check switched off", "HIGH")
    for match in CATCH.finditer(code):
        end = find_matching_brace(code, match.end() - 1)
        # A comment that says why counts as handling
        if end is not None and not src[match.end():end].strip():
            add(match.start(), "PS-05", "empty catch block", "HIGH")
    for match in NULL_RIGHT.finditer(code):
        # In "Where-Object Name -ne $null" the words are parameters, and nothing is filtered
        if not match.group(1) and not re.search(r"(?:\bWhere(?:-Object)?|\?)\s+[\w.$]+\s*$", code[max(0, match.start() - 200):match.start()], re.I):
            add(match.start(), "PS-08", "$null belongs on the left: a list on the left is filtered, not compared", "MEDIUM")
    if path.lower().endswith(".ps1") and not STOP.search(text) and not re.search(r"profile\.ps1$", path, re.I) and runs_commands(code):
        found.append((1, "PS-06", "script goes on after an error: $ErrorActionPreference = 'Stop' is missing", "MEDIUM"))
    if bare_utf8 and not src.isascii() and not CORE_ONLY.search(src):
        # Only the quote that opened a string ends it. Nothing inside a here-string does.
        ends = {"single": SINGLE_BYTES, "double": DOUBLE_BYTES, "here": set()}
        inside = {k: ends[kind] for a, b, kind in lexed.strings for k in range(a, b)}
        breaking = other = None
        for k, c in enumerate(src):
            if ord(c) < 128 or text[k] != c:
                continue
            if inside.get(k, SINGLE_BYTES | DOUBLE_BYTES) & set(c.encode("utf-8")):
                breaking = k
                break
            other = k if other is None else other
        if breaking is not None:
            add(breaking, "PS-09", "Windows PowerShell 5.1 reads this character as a quote, and the script can fail to start; "
                "use ASCII or save as UTF-8 with BOM", "HIGH")
        elif other is not None:
            add(other, "PS-09", "Windows PowerShell 5.1 misreads this character; use ASCII or save as UTF-8 with BOM", "MEDIUM")
    for number, line in enumerate(text.split("\n"), 1):
        assigned = SECRET_ASSIGN.search(line)
        value = assigned and (assigned.group("a") or assigned.group("b"))
        if any(p.search(line) for p in SC_PREFIX_PATTERNS) or (
                value and not NOT_A_SECRET.search(value) and not NAMES_ONE.search(value)):
            found.append((number, "SC-01", "hardcoded secret pattern", "CRITICAL"))
    return found


def secrets(_path, data):
    text = decode(data)[0]
    return [(n, "SC-01", "hardcoded secret pattern", "CRITICAL") for n, line in enumerate(text.split("\n"), 1)
            if any(p.search(line) for p in SC_PREFIX_PATTERNS)]


def main():
    check = secrets if "--secrets" in sys.argv[1:] else scan
    for path in sys.stdin.read().splitlines():
        if not path:
            continue
        try:
            data = Path(path).read_bytes()
        except OSError as exc:
            print(f"Error: cannot read {path}: {exc}", file=sys.stderr)
            UNREADABLE.append(path)
            continue
        for line, rule, message, severity in sorted(set(check(path, data))):
            print(f"{path}\t{line}\t{rule}\t{message}\t{severity}")
    return 3 if UNREADABLE else 0


if __name__ == "__main__":
    sys.exit(main())
