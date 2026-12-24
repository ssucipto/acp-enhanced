"""Merge scanner JSON reports and print them as text, JSON, SARIF or a baseline.

Usage: acp.findings-format.py text|json|sarif|baseline [--ignored FILE] [--tool NAME] report.json...
Reports are the --json output of the ACP scanners; "-" reads stdin.
"""
import hashlib
import json
import sys

LEVEL = {"CRITICAL": "error", "HIGH": "error", "MEDIUM": "warning", "LOW": "note"}
ORDER = ["CRITICAL", "HIGH", "MEDIUM", "LOW"]


def read(path):
    if path == "-":
        return json.load(sys.stdin)
    with open(path, encoding="utf-8") as fh:
        return json.load(fh)


def sarif(findings, tool):
    results, seen = [], {}
    for f in findings:
        key = "|".join((f["rule"], f["file"], f["message"]))
        seen[key] = seen.get(key, 0) + 1
        result = {
            "ruleId": f["rule"],
            "level": LEVEL.get(f["severity"], "warning"),
            "message": {"text": f["message"]},
            "partialFingerprints": {"acpFinding/v1": hashlib.sha256(f"{key}|{seen[key]}".encode()).hexdigest()},
            "properties": {"severity": f["severity"]},
        }
        if f["file"]:
            result["locations"] = [{"physicalLocation": {
                "artifactLocation": {"uri": f["file"].replace("\\", "/").removeprefix("./")},
                "region": {"startLine": max(int(f["line"]), 1)},
            }}]
        results.append(result)
    return {
        "$schema": "https://json.schemastore.org/sarif-2.1.0.json",
        "version": "2.1.0",
        "runs": [{
            "tool": {"driver": {
                "name": tool,
                "informationUri": "https://github.com/ssucipto/acp-enhanced",
                "rules": [{"id": r} for r in sorted({f["rule"] for f in findings})],
            }},
            "results": results,
        }],
    }


def main():
    mode, args = sys.argv[1], sys.argv[2:]
    ignored, tool, paths = set(), "acp", []
    while args:
        arg = args.pop(0)
        if arg == "--ignored":
            with open(args.pop(0), encoding="utf-8") as fh:
                ignored = {line.rstrip("\r\n") for line in fh}
        elif arg == "--tool":
            tool = args.pop(0)
        else:
            paths.append(arg)
    reports = [read(p) for p in paths]
    if mode == "baseline":
        entries = [e for r in reports for e in r.get("entries", []) if e.get("file") not in ignored]
        print(json.dumps({"format": "acp-baseline-v1", "entries": entries}, indent=2))
        return 0
    findings = [f for r in reports for f in r["findings"] if f["file"] not in ignored]
    findings.sort(key=lambda f: (ORDER.index(f["severity"]) if f["severity"] in ORDER else 9, f["file"], int(f["line"])))
    count = {s: sum(f["severity"] == s for f in findings) for s in ORDER}
    suppressed = sum(r["summary"]["suppressed_total"] for r in reports)
    if mode == "sarif":
        print(json.dumps(sarif(findings, tool), indent=2))
    elif mode == "json":
        summary = {"active_total": len(findings), **{s.lower(): count[s] for s in ORDER}, "suppressed_total": suppressed}
        print(json.dumps({"findings": findings, "summary": summary}, indent=2))
    else:
        for f in findings:
            where = f"{f['file']}:{f['line']} " if f["file"] and int(f["line"]) else (f["file"] + " " if f["file"] else "")
            print(f"[{f['severity']}] {where}{f['rule']} — {f['message']}")
        print(f"Total: {len(findings)} (" + ", ".join(f"{count[s]} {s}" for s in ORDER) + f"), {suppressed} suppressed")
    return 0


if __name__ == "__main__":
    sys.exit(main())
