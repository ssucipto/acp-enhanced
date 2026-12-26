"""Outbound network call scanner for /acp-integrity (IG-01, 02, 03, 05, 06).

Reads approved hosts on stdin, one per line. `*.example.com` matches subdomains only.
"""
import os
import re
import sys
from pathlib import Path

SKIP = {"node_modules", ".git"}
EXT = {".ts", ".tsx", ".js", ".jsx", ".mjs", ".cjs"}
# Reserved for documentation (RFC 2606); nobody can own them.
RESERVED = {"example.com", "example.net", "example.org", "www.example.com"}
# Text before "@" is a user name, not the host: https://github.com@evil.example
URL = re.compile(r"https?://(?:[^/\s\"'`@]*@)?([A-Za-z0-9.-]+)", re.I)
IPV4 = re.compile(r"^\d+\.\d+\.\d+\.\d+$")
FETCH = re.compile(r"fetch", re.I)
DECODE = re.compile(r"atob|btoa", re.I)
BUFFER = re.compile(r"Buffer", re.I)
BASE64 = re.compile(r"base64", re.I)
DECODED = ((DECODE, FETCH), (BUFFER, BASE64, FETCH), (FETCH, DECODE), (FETCH, BUFFER, BASE64))
CALL = re.compile(r"fetch|axios|http\.request|WebSocket|XMLHttpRequest")
CATCH = re.compile(r"catch\s*\(")
DNS_ENV = (re.compile(r"dns\.(?:resolve|lookup)", re.I), re.compile(r"process\.env", re.I))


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


def approved(domain: str, hosts: list) -> bool:
    return any(domain.endswith(h[1:]) if h.startswith("*") else domain == h for h in hosts)


def scan(path: Path, hosts: list) -> None:
    try:
        lines = path.read_text(encoding="utf-8", errors="replace").splitlines()
    except OSError as exc:
        print(f"Error: cannot read {path}: {exc}", file=sys.stderr)
        UNREADABLE.append(path)
        return
    previous = ""
    for i, line in enumerate(lines, 1):
        for match in URL.finditer(line):
            domain = match.group(1).lower().strip(".")
            # "https://..." and "https://www.${name}" name no host that could be checked
            if domain in ("", "www") or domain in RESERVED:
                continue
            if IPV4.match(domain):
                print(f"{path.as_posix()}:{i}:IG-02:raw IP address: {match.group(0)}")
            elif not approved(domain, hosts):
                print(f"{path.as_posix()}:{i}:IG-01:non-whitelisted domain: {domain}")
        if any(ordered(line, *parts) for parts in DECODED):
            print(f"{path.as_posix()}:{i}:IG-03:base64-decoded string in network call")
        if CALL.search(line) and CATCH.search(previous):
            print(f"{path.as_posix()}:{i}:IG-06:outbound call after catch block (exfil-on-error)")
        if ordered(line, *DNS_ENV):
            print(f"{path.as_posix()}:{i}:IG-05:DNS lookup from environment variable")
        previous = line


def main() -> int:
    hosts = [h.strip() for h in sys.stdin if h.strip()]
    target = Path(os.environ.get("ACP_TARGET", "."))
    if target.is_file():
        scan(target, hosts)
        return 3 if UNREADABLE else 0
    for path in sorted(target.rglob("*")):
        if path.suffix in EXT and path.is_file() and not path.name.endswith(".min.js"):
            if not any(part in SKIP for part in path.parts):
                scan(path, hosts)
    return 3 if UNREADABLE else 0


if __name__ == "__main__":
    sys.exit(main())
