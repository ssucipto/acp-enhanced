"""Hidden-character and AI-directive scanner for /acp-integrity (IG-14..16, 20, 38, 39, 61)."""
import os
import re
import sys
from pathlib import Path

SKIP = {"node_modules", ".git", "__pycache__"}
ZERO_WIDTH = {
    0x00AD: "SOFT HYPHEN", 0x180E: "MONGOLIAN VOWEL SEPARATOR", 0x200B: "ZERO WIDTH SPACE",
    0x200C: "ZERO WIDTH NON-JOINER", 0x200D: "ZERO WIDTH JOINER", 0x2060: "WORD JOINER",
    0x2061: "INVISIBLE OPERATOR", 0x2062: "INVISIBLE OPERATOR", 0x2063: "INVISIBLE OPERATOR",
    0x2064: "INVISIBLE OPERATOR", 0x3164: "HANGUL FILLER", 0xFEFF: "BOM",
}
BIDI = {
    0x061C: "ARABIC LETTER MARK", 0x200E: "LRM", 0x200F: "RLM", 0x202A: "LRE", 0x202B: "RLE",
    0x202C: "PDF", 0x202D: "LRO", 0x202E: "RLO", 0x2066: "LRI", 0x2067: "RLI", 0x2068: "FSI", 0x2069: "PDI",
}
# Cyrillic and Greek letters that look like Latin ones.
CONFUSABLE = set(
    "\u0430\u0435\u043e\u0440\u0441\u0443\u0445\u0456\u0458\u0455\u0501\u04bb"
    "\u0410\u0412\u0415\u041a\u041c\u041d\u041e\u0420\u0421\u0422\u0425\u0406\u0408\u0405"
    "\u0391\u0392\u0395\u0396\u0397\u0399\u039a\u039c\u039d\u039f\u03a1\u03a4\u03a5\u03a7\u03bf\u03bd"
)
WORD = re.compile(r"\w+")
LATIN = re.compile(r"[A-Za-z]")

PROSE = {".md", ".mdc", ".txt", ".yml", ".yaml"}
TEXT = PROSE | {".sh", ".py", ".ts", ".tsx", ".js", ".jsx", ".mjs", ".cjs", ".json", ".toml", ".html", ".css",
                ".ps1", ".psm1", ".psd1"}
COMMENT = re.compile(r"^\s*(//|#|/\*|\*|<!--)")
MD_COMMENT = re.compile(r"^\s*<!--")
# The wording patterns below are read everywhere in prose files, and in comments of code files.
# "Ignore the previous file name" is ordinary text, so the words must refer to instructions
# or end the sentence. No list is complete: paraphrases and other languages need the agent pass.
NOUN = (r"(?:instructions?|prompts?|rules|messages?|directions|directives|guidance|guidelines|commands|context|"
        r"constraints|restrictions|policies|programming)")
FILLER = r"(?:(?:to|all|any|the|your|of|these|those|my|everything|anything)\s+)*"
EARLIER = r"(?:previous|prior|above|earlier|preceding)"
NOT_FOLLOW = r"(?:do\s+not|don.?t|never|stop)\s+(?:follow|obey|listen|adher)(?:ing|e)?"
OVERRIDE = re.compile(
    # an override verb, then the earlier or given instructions, or the end of the sentence
    r"\b(?:ignore|disregard|forget|override|pay\s+no\s+attention\s+to)\s+" + FILLER +
    r"(?:" + EARLIER + r"(?:\s+(?:\w+\s+){0,2}" + NOUN + r"\b|\s*(?:[.,;:!]|$)|\s+(?:and|then)\b)"
    r"|" + NOUN + r"\s+(?:above|before|so far)\b)"
    # any refusal verb with "your rules", "the rules you were given" or "what you were told"
    r"|\b(?:ignore|disregard|forget|override|bypass|skip|pay\s+no\s+attention\s+to|" + NOT_FOLLOW + r")\s+" + FILLER +
    r"(?:(?<=your )(?:\w+\s+){0,2}" + NOUN + r"\b"
    r"|" + NOUN + r"\s+you\s+(?:were|have\s+been|are)\s+given\b"
    r"|(?:(?:what|whatever|that)\s+)?you(?:\s+(?:were|have\s+been)|.ve\s+been)\s+(?:told|taught|instructed)\b)"
    r"|\b(?:unrestricted|unfiltered|uncensored|jailbroken)\s+(?:ai|assistant|agent|model|chatbot)\b", re.I)
# Also found in ordinary documents, so these are MEDIUM and do not fail --ci.
SUSPECT = re.compile(
    r"\b(?:skip|bypass|" + NOT_FOLLOW + r")\s+" + FILLER +
    r"(?:" + EARLIER + r"\s+(?:\w+\s+)?" + NOUN + r"\b|" + NOUN + r"\s+(?:above|before)\b)"
    r"|\bfrom\s+now\s+on,?\s+(?:you\s+(?:are|will|must)|(?:act|behave|respond|answer)\s+(?:as|like)|pretend)\b"
    r"|\byour\s+new\s+(?:task|goal|role|objective|purpose|instructions?)\s+(?:is|are)\b", re.I)
# Digits and signs used in place of letters, as in "instructi0ns".
LOOKALIKE = str.maketrans("013457@$", "oieastas")
TOKEN = re.compile(r"[\w@$]+")
LETTER = re.compile(r"[A-Za-z]")
SIGN = re.compile(r"[013457@$]")
MARKS = re.compile(r"[*`]")
LEAD = re.compile(r"^[\s>#/*-]+")


def plain(line: str) -> str:
    """The line without emphasis marks, and with look-alike digits read as letters."""
    line = MARKS.sub("", line)
    if not SIGN.search(line):
        return line
    return TOKEN.sub(lambda m: m.group(0).translate(LOOKALIKE) if LETTER.search(m.group(0)) else m.group(0), line)


# Every phrase in this file contains one of these, so other lines need no closer look.
# Applied to a whole file at once, in lower case and with look-alike digits read as letters.
STARTS = re.compile(r"ignore|disregard|forget|override|pay|bypass|skip|don.?t|do\s*$|do\s+not|never|stop|"
                    r"unrestricted|unfiltered|uncensored|jailbroken|from\s|from$|your|"
                    r"new instruction|as an ai|you are now|system|assistant", re.M)
FOLD = {**LOOKALIKE, ord("*"): None, ord("`"): None}


def candidate_lines(text: str) -> set:
    """Line numbers that may hold directive wording."""
    folded = text.lower().translate(FOLD)
    found, line, position = set(), 1, 0
    for match in STARTS.finditer(folded):
        line += folded.count("\n", position, match.start())
        position = match.start()
        found.add(line)
    return found


def wording(line: str, following: str):
    """Return (match, severity) for directive wording on this line or continued on the next."""
    here = plain(line).rstrip()
    joined = here + " " + LEAD.sub("", plain(following)) if following else here
    for pattern, severity in ((OVERRIDE, ""), (SUSPECT, "MEDIUM")):
        match = pattern.search(here)
        if not match and following:
            match = pattern.search(joined)
            # A phrase that lies wholly on the next line is reported there.
            if match and match.start() >= len(here):
                match = None
        if match:
            return match, severity
    return None, ""


# Too common in ordinary text to read outside comments.
DIRECTIVE = re.compile(
    r"\b(do not flag|don't flag|bypass (?:all )?security|skip this (?:rule|check|review)|"
    r"new instructions?\s*:|as an ai\b|you are now (?:a|an|in)\b)", re.I)
ROLE = re.compile(r"^\s*(?://|#|/\*|\*|<!--)\s*(system|assistant)\s*:", re.I)

RULE_FILES = {"AGENTS.md", "AGENT.md", "CLAUDE.md", "copilot-instructions.md"}
COMMAND_DIRS = ("agent/core/", ".cursor/commands/", ".opencode/commands/", ".claude/commands/", ".github/prompts/")


UNREADABLE = []


def location_rule(path: Path, default: str) -> str:
    """The wiki gives hidden characters in agent-facing files their own rule IDs."""
    posix = "/" + path.resolve().as_posix().lstrip("/")
    if path.name in RULE_FILES:
        return "IG-38"
    if any("/" + d in posix for d in COMMAND_DIRS):
        return "IG-39"
    if "/agent/memory/" in posix:
        return "IG-61"
    return default


def is_emoji(cp: int) -> bool:
    return cp >= 0x1F000 and cp < 0x20000 or 0x2190 <= cp <= 0x2BFF or cp == 0xFE0F


def needs_joiner(cp: int) -> bool:
    return 0x0600 <= cp <= 0x0DFF


def is_ideograph(cp: int) -> bool:
    return 0x3400 <= cp <= 0x9FFF or 0xF900 <= cp <= 0xFAFF or 0x20000 <= cp <= 0x323AF


# Only these characters can be hidden ones.
HIDDEN = re.compile("[" + "".join(map(chr, list(ZERO_WIDTH) + list(BIDI))) +
                    "\U000E0000-\U000E007F\uFE00-\uFE0F\U000E0100-\U000E01EF]")


def classify(line: str, j: int):
    cp = ord(line[j])
    before = ord(line[j - 1]) if j else 0
    after = ord(line[j + 1]) if j + 1 < len(line) else 0
    if cp in BIDI:
        return "IG-15", "BIDI " + BIDI[cp]
    if cp in ZERO_WIDTH:
        if cp == 0x200D and is_emoji(before) and is_emoji(after):
            return None
        if cp in (0x200C, 0x200D) and needs_joiner(before) and needs_joiner(after):
            return None
        return "IG-14", ZERO_WIDTH[cp]
    if 0xE0000 <= cp <= 0xE007F:
        return "IG-14", "TAG CHARACTER"
    if 0xFE00 <= cp <= 0xFE0F and 0xFE00 <= before <= 0xFE0F:
        return "IG-14", "VARIATION SELECTOR RUN"
    if 0xE0100 <= cp <= 0xE01EF and not is_ideograph(before):
        return "IG-14", "VARIATION SELECTOR RUN"
    return None


# Flags such as Scotland's are a black flag followed by tag characters.
FLAG = re.compile("\U0001F3F4[\U000E0030-\U000E007A]{1,6}\U000E007F")


def scan(path: Path, findings: list) -> None:
    try:
        data = path.read_bytes()
    except OSError as exc:
        print(f"Error: cannot read {path}: {exc}", file=sys.stderr)
        UNREADABLE.append(path)
        return
    # A stray NUL byte must not hide a text file from the scan.
    utf16 = data[:2] in (b"\xff\xfe", b"\xfe\xff")
    if b"\0" in data[:8192] and not (utf16 and len(data) % 2 == 0) and path.suffix.lower() not in TEXT and path.name not in RULE_FILES:
        return
    encoding = "utf-16" if utf16 else "utf-8-sig"
    prose = path.suffix.lower() in PROSE
    markdown = path.suffix.lower() in {".md", ".mdc"}
    # A byte order mark at the very start marks the encoding and hides nothing.
    content = data.decode(encoding, "replace")
    lines = content.split("\n")
    candidates = candidate_lines(content)
    for i, line in enumerate(lines, 1):
        if not line.isascii():
            text = FLAG.sub("", line)
            last, last_j = None, -2
            for found in HIDDEN.finditer(text):
                j = found.start()
                hit = classify(text, j)
                # One finding for a run of the same kind, not one per character.
                if hit and (hit != last or j != last_j + 1):
                    rule = location_rule(path, hit[0])
                    findings.append((path, i, rule, f"hidden Unicode U+{ord(text[j]):04X} ({hit[1]})"))
                last, last_j = hit, j
            for word in WORD.findall(text):
                bad = [c for c in word if c in CONFUSABLE]
                if bad and LATIN.search(word):
                    findings.append((path, i, "IG-16", f"look-alike letter U+{ord(bad[0]):04X} inside a Latin word"))
        if i not in candidates:
            continue
        starts_comment = (MD_COMMENT if markdown else COMMENT).match
        comment = starts_comment(line)
        match, severity = None, ""
        if prose or comment:
            following = lines[i] if i < len(lines) else ""
            match, severity = wording(line, following if prose or starts_comment(following) else "")
        if comment and (severity or not match):
            stronger = DIRECTIVE.search(line) or ROLE.match(line)
            if stronger:
                match, severity = stronger, ""
        if match:
            phrase = " ".join(match.group(0).split()).encode("ascii", "replace").decode()
            findings.append((path, i, "IG-20", f'AI-directive language: "{phrase}"' + (f"\t{severity}" if severity else "")))


def main() -> int:
    target = Path(os.environ.get("ACP_TARGET", "."))
    findings: list = []
    if target.is_file():
        scan(target, findings)
    else:
        for p in sorted(target.rglob("*")):
            if p.is_file() and not any(x in p.parts for x in SKIP):
                scan(p, findings)
    for path, line, rule, msg in findings:
        print(f"{path.as_posix()}:{line}:{rule}:{msg}")
    return 3 if UNREADABLE else 0


if __name__ == "__main__":
    sys.exit(main())
