"""CH-05 for Bash: blocks copied between shell scripts. dupehound does not read Bash.

Reads file paths on stdin. Prints: file, line, rule, message, severity (tab separated).
"""
import re
import sys

WINDOW = 8
MIN_TOKENS = 40
TOKEN = re.compile(r"\w+|[^\w\s]")


UNREADABLE = []


def code_lines(path):
    try:
        with open(path, encoding="utf-8", errors="replace") as fh:
            for number, raw in enumerate(fh, 1):
                text = " ".join(raw.split())
                if text and not text.startswith("#"):
                    yield number, text
    except OSError as exc:
        print(f"Error: cannot read {path}: {exc}", file=sys.stderr)
        UNREADABLE.append(path)


def main():
    first = {}
    for path in sorted({p.strip() for p in sys.stdin if p.strip()}):
        lines = list(code_lines(path))
        i = 0
        while i + WINDOW <= len(lines):
            block = "\n".join(t for _, t in lines[i:i + WINDOW])
            origin = first.get(block)
            if origin is None or origin[0] == path or len(TOKEN.findall(block)) < MIN_TOKENS:
                first.setdefault(block, (path, lines[i][0]))
                i += 1
                continue
            end = i + WINDOW
            while end < len(lines):
                nxt = "\n".join(t for _, t in lines[end - WINDOW + 1:end + 1])
                if first.get(nxt, (path,))[0] != origin[0]:
                    break
                end += 1
            print(f"{path}\t{lines[i][0]}\tCH-05\t{end - i} lines of shell copied from "
                  f"{origin[0]}:{origin[1]}\tMEDIUM")
            i = end
    return 3 if UNREADABLE else 0


if __name__ == "__main__":
    sys.exit(main())
