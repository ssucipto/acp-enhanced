"""Entropy scanner back-end (IG-17, IG-18, SC-01). Reads file paths on stdin."""
import math
import os
import re
import sys

threshold = float(os.environ.get("ACP_THRESHOLD", "4.5"))
# Only unbroken random text, not sentences that mention a password
strict_mode = os.environ.get("ACP_REVIEW_SC01_STRICT", "false") == "true"
review_mode = os.environ.get("ACP_REVIEW_SC01_MODE", "false") == "true"


def shannon_entropy(value: str) -> float:
    if not value:
        return 0.0
    freq: dict[str, int] = {}
    for ch in value:
        freq[ch] = freq.get(ch, 0) + 1
    length = len(value)
    return -sum((count / length) * math.log2(count / length) for count in freq.values())


def emit_review(filepath: str, line_num: int, entropy: float) -> None:
    print(
        f"{filepath}\t{line_num}\tSC-01\t"
        f"high-entropy secret-like assignment (entropy={entropy:.2f})\tCRITICAL"
    )


def emit_integrity(filepath: str, line_num: int, rule: str, message: str) -> None:
    print(f"{filepath}:{line_num}:{rule}:{message}")


string_pattern = re.compile(r'(["\'`])(?:(?=(\\?))\2.)*?\1')
secret_context = re.compile(
    r"(?i)\b("
    r"secret|token|credential|password|passphrase|"
    r"api[_-]?key|access[_-]?key|private[_-]?key|"
    r"client[_-]?secret|jwtsecret|databasepassword"
    r")\b"
)
legacy_runtime = re.compile(r"(?:0x[0-9a-fA-F]{16,}|[A-Za-z0-9+/]{40,}={0,2})")
# A secret is one unbroken token. Sentences, templates and paths are not.
token_like = re.compile(r"^[A-Za-z0-9+/=_.~-]{20,}$")


# A file name or path: it has a folder or a file ending, and every part is a word or a number.
# Parts of a random token mix letters, digits and case, so they do not match.
name_part = re.compile(r"(?:[A-Z]?[a-z]+|[A-Z]+|(?:[A-Z][a-z]+)+|[vV]?[0-9]{1,8})")
file_ending = re.compile(r"\.[A-Za-z][A-Za-z0-9]{0,4}$")


def is_path(value: str) -> bool:
    stem = file_ending.sub("", value)
    if stem == value and "/" not in value:
        return False
    return all(name_part.fullmatch(part) for part in re.split(r"[/_.~-]+", stem) if part)


def mixed(value: str) -> bool:
    return bool(re.search(r"[a-z]", value) and re.search(r"[A-Z]", value) and re.search(r"[0-9]", value))


legacy_skip = re.compile(r"^\s*(?:const|let|var|#define|0x[0-9a-fA-F]{1,8}\b)")

UNREADABLE = []


def scan(filepath: str) -> None:
    try:
        with open(filepath, "rb") as fh:
            data = fh.read()
        utf16 = data[:2] in (b"\xff\xfe", b"\xfe\xff")  # written by Windows tools
        lines = data.decode("utf-16" if utf16 else "utf-8", "ignore").splitlines()
    except OSError as exc:
        print(f"Error: cannot read {filepath}: {exc}", file=sys.stderr)
        UNREADABLE.append(filepath)
        return
    for line_num, line in enumerate(lines, 1):
        for match in string_pattern.finditer(line):
            string_literal = match.group(0)
            if len(string_literal) < 20:
                continue
            entropy = shannon_entropy(string_literal)
            if entropy <= threshold:
                continue
            if review_mode:
                value = string_literal[1:-1]
                if strict_mode and not (token_like.match(value) and mixed(value) and not is_path(value)):
                    continue
                if secret_context.search(line):
                    emit_review(filepath, line_num, entropy)
            elif token_like.match(string_literal[1:-1]) and mixed(string_literal) and not is_path(string_literal[1:-1]):
                emit_integrity(
                    filepath,
                    line_num,
                    "IG-17",
                    f"entropy={entropy:.2f} high-entropy string literal",
                )
        encoded = None if review_mode or legacy_skip.search(line) else legacy_runtime.search(line)
        if encoded and (encoded.group(0).startswith("0x") or mixed(encoded.group(0))):
            emit_integrity(filepath, line_num, "IG-18", "potential hex/base64 runtime decoding")


for name in sys.stdin.read().splitlines():
    if name:
        scan(name)
sys.exit(3 if UNREADABLE else 0)
