"""Count ACP command use from local Claude Code history, for /acp-insights.

Privacy rule: this file prints only command names and flags that exist in agent/commands,
counts, and dates. Text from a message must never reach stdout or stderr.
acp.insights.sh runs it, and passes ACP_HISTORY=yes only when the user agreed.
"""
import json
import os
import re
import sys
from collections import Counter
from datetime import date, datetime, timedelta, timezone
from pathlib import Path

MIN_SESSIONS = 3
PARALLEL_GAP = timedelta(minutes=30)
REMINDER = re.compile(r"<system-reminder>.*?</system-reminder>", re.S)
TYPED = re.compile(r"<command-name>/?([a-z0-9.:-]+)</command-name>")
ARGS = re.compile(r"<command-args>(.*?)</command-args>", re.S)
# "/acp-plan" or "@acp-plan" anywhere, or "acp-plan" at the start of a line.
MENTION = re.compile(r"(?:(?<![\w/.@`-])[/@]|^[ \t]*)([a-z][a-z0-9]*-[a-z0-9-]+)(?![\w/.-])", re.M)
FLAG = re.compile(r"(?<![\w-])--[a-z][a-z-]*")


def load_commands(folder: Path) -> dict:
    """Map each command name to the flags its document mentions."""
    commands = {}
    for doc in sorted(folder.glob("*.md")):
        parts = doc.name[:-3].split(".")
        if len(parts) == 2 and parts[1] != "template":
            commands["-".join(parts)] = set(FLAG.findall(doc.read_text(encoding="utf-8", errors="replace")))
    return commands


def purposes(folder: Path) -> dict:
    """Map each command name to the Purpose line of its document."""
    found = {}
    for doc in folder.glob("*.md"):
        line = re.search(r"(?m)^\*\*Purpose\*\*:\s*(.+)$", doc.read_text(encoding="utf-8", errors="replace"))
        if line:
            found[doc.name[:-3].replace(".", "-")] = re.sub(r"[*`]", "", line.group(1)).strip()
    return found


def slug(path: str) -> str:
    return re.sub(r"[^A-Za-z0-9]", "-", path)


def inside(path, roots) -> bool:
    if not isinstance(path, str):
        return False
    clean = path.replace("\\", "/").rstrip("/").lower()
    return any(clean == r or clean.startswith(r + "/") for r in roots)


def history_files(base: Path, roots: list) -> list:
    """History of this project, including sessions started in one of its subfolders."""
    exact = {slug(r) for r in roots}
    lowered = [r.replace("\\", "/").rstrip("/").lower() for r in roots]
    files = []
    for folder in sorted(base.iterdir()) if base.is_dir() else []:
        if folder.name in exact:
            files += sorted(folder.glob("*.jsonl"))
        elif any(folder.name.startswith(name + "-") for name in exact):
            files += [f for f in sorted(folder.glob("*.jsonl")) if inside(first_folder(f), lowered)]
    return files


def rows(path: Path):
    with open(path, encoding="utf-8", errors="replace") as fh:
        for line in fh:
            try:
                row = json.loads(line)
            except (ValueError, RecursionError):  # One damaged line must not stop the count.
                continue
            if isinstance(row, dict):
                yield row


def first_folder(path: Path):
    return next((row["cwd"] for row in rows(path) if "cwd" in row), None)


def time_of(row):
    try:
        return datetime.fromisoformat(str(row.get("timestamp")).replace("Z", "+00:00")).astimezone()
    except (ValueError, OverflowError, OSError):
        return None


def user_text(row) -> str:
    """Text the user typed, or nothing for tool results, summaries and automatic messages."""
    origin = row.get("origin")
    kind = origin.get("kind") if isinstance(origin, dict) else None
    if row.get("isMeta") or row.get("isSidechain") or row.get("isCompactSummary") or kind not in (None, "human"):
        return ""
    content = row["message"].get("content")
    if isinstance(content, list):
        blocks = [b for b in content if isinstance(b, dict)]
        if any(b.get("type") == "tool_result" for b in blocks):
            return ""
        content = "\n".join(str(b.get("text", "")) for b in blocks if b.get("type") == "text")
    return REMINDER.sub("", content) if isinstance(content, str) else ""


def find_commands(text: str, commands: dict) -> list:
    """Commands in the order written, each once per message, with their known flags."""
    typed = TYPED.search(text)
    if typed:
        args = ARGS.search(text)
        text = "/" + typed.group(1) + " " + (args.group(1) if args else "")
    hits = [m for m in MENTION.finditer(text) if m.group(1) in commands]
    found = {}
    for i, hit in enumerate(hits):
        end = hits[i + 1].start() if i + 1 < len(hits) else len(text)
        name = hit.group(1)
        flags = set(FLAG.findall(text[hit.end():end].split("\n", 1)[0])) & commands[name]
        found.setdefault(name, set()).update(flags)
    return list(found.items())


class Usage:
    def __init__(self):
        self.typed, self.agent, self.flags, self.pairs, self.chains = (Counter() for _ in range(5))
        self.sessions = []
        self.rows = 0
        self.moments = []  # (time, number of the session file), never printed

    def parallel_days(self) -> int:
        """Days on which one session went on while another was active."""
        days, last = set(), {}  # last: session -> (position, time) of its latest message
        for position, (moment, session) in enumerate(sorted(self.moments)):
            before = last.get(session)
            if before and position - before[0] > 1 and moment - before[1] < PARALLEL_GAP:
                days.add(moment.date())
            last[session] = (position, moment)
        return len(days)


def read_history(files: list, commands: dict, since: date) -> Usage:
    usage, seen = Usage(), set()
    for number, path in enumerate(files):
        order = []
        for row in rows(path):
            message = row.get("message")
            if row.get("type") not in ("user", "assistant") or not isinstance(message, dict):
                continue
            usage.rows += 1
            # A resumed session repeats earlier rows.
            uid = row.get("uuid")
            if isinstance(uid, str):
                if uid in seen:
                    continue
                seen.add(uid)
            moment = time_of(row)
            if moment is None or moment.date() < since:
                continue
            if not row.get("isSidechain"):
                usage.moments.append((moment, number))
            if row["type"] == "assistant":
                blocks = message.get("content")
                for block in blocks if isinstance(blocks, list) else []:
                    if isinstance(block, dict) and block.get("type") == "tool_use" and block.get("name") == "Skill":
                        skill = block.get("input")
                        name = skill.get("skill") if isinstance(skill, dict) else None
                        if isinstance(name, str) and name in commands:
                            usage.agent[name] += 1
                continue
            found = find_commands(user_text(row), commands)
            for name, flags in found:
                usage.typed[name] += 1
                usage.flags.update((name, flag) for flag in flags)
                order.append(name)
            if len(found) >= 3:
                usage.chains[tuple(name for name, _ in found)] += 1
        usage.pairs.update((a, b) for a, b in zip(order, order[1:]) if a != b)
        if order:
            usage.sessions.append(set(order))
    return usage


def read_text(path: Path) -> str:
    try:
        return path.read_text(encoding="utf-8", errors="replace")
    except OSError:
        return ""


def project_suggestions(root: Path, commands: dict, today: date) -> list:
    out = []
    block = re.search(r"(?ms)^recurring_tasks:\n(.*?)(?=^\S|\Z)", read_text(root / "agent/progress.yaml"))
    late = []
    for item in re.split(r"(?m)^\s*- (?=id:)", block.group(1) if block else ""):
        name = re.search(r"(?m)^\s*command:\s*['\"]?/([a-z0-9-]+)", item)
        due = re.search(r"(?m)^\s*next_due:\s*['\"]?(\d{4}-\d{2}-\d{2})", item)
        if name and due and name.group(1) in commands and due.group(1) < today.isoformat():
            late.append((due.group(1), name.group(1)))
    if late:
        due, name = min(late)
        out.append((f"Run /{name}", f"{len(late)} scheduled check(s) overdue, the oldest since {due}"))
    entries = re.split(r"(?m)^\s*- (?=audit_id:)", read_text(root / "agent/memory/audit-carryovers.md"))
    urgent = [e for e in entries if re.search(r"(?m)^\s*status:\s*pending\b", e)
              and re.search(r"(?m)^\s*severity:\s*(critical|high)\b", e)]
    if urgent and "acp-carryover-query" in commands:
        out.append(("Review open findings with /acp-carryover-query", f"{len(urgent)} critical or high audit finding(s) still open"))
    return out


def usage_suggestions(usage: Usage, commands: dict) -> list:
    out = []
    sessions = usage.sessions
    used = usage.typed + usage.agent
    working = [s for s in sessions if "acp-proceed" in s]
    unsaved = [s for s in working if "acp-commit" not in s]
    if "acp-commit" in commands and len(unsaved) >= 2:
        out.append(("End work sessions with /acp-commit",
                    f"{len(unsaved)} of {len(working)} sessions with /acp-proceed had no /acp-commit"))
    days = usage.parallel_days()
    if days >= 2:
        extra = "" if "acp-sessions" in commands else " (experimental: run the installer with --experimental to add it)"
        out.append(("Use /acp-sessions when several chats are open, to see what each one is working on" + extra,
                    f"two or more chats were active at the same time on {days} days"))
    if "acp-review" in commands and used["acp-pr"] >= 2 and not used["acp-review"]:
        out.append(("Run /acp-review before /acp-pr", f"/acp-pr used {used['acp-pr']} times, /acp-review never"))
    if "--pre-impl" in commands.get("acp-audit", ()) and usage.typed["acp-proceed"] >= 3 \
            and not usage.flags[("acp-audit", "--pre-impl")]:
        out.append(("Check larger plans with /acp-audit --pre-impl before /acp-proceed",
                    f"/acp-proceed typed {usage.typed['acp-proceed']} times, /acp-audit --pre-impl never"))
    if usage.chains and "acp-command-create" in commands:
        chain, count = usage.chains.most_common(1)[0]
        if count >= 2:
            out.append(("Save a sequence you repeat as one command with /acp-command-create",
                        f"sent {count} times: " + " ".join("/" + c for c in chain[:8]) + (" ..." if len(chain) > 8 else "")))
    return out


def report(root: Path, commands: dict, usage, days: int, show_unused: bool) -> None:
    suggestions = project_suggestions(root, commands, date.today())
    if usage is None:
        print("Command history: not read (no permission). Suggestions use project files only.")
    else:
        print(f"Command use in this project, last {days} days, Claude Code on this computer only")
        print(f"Sessions with ACP commands: {len(usage.sessions)}")
        names = sorted(set(usage.typed) | set(usage.agent), key=lambda n: (-usage.typed[n], -usage.agent[n], n))
        if names:
            print(f"\n{'COMMAND':34}{'YOU TYPED':>10}{'AGENT RAN':>11}")
            for name in names[:15]:
                print(f"/{name:33}{usage.typed[name]:>10}{usage.agent[name]:>11}")
            if len(names) > 15:
                print(f"and {len(names) - 15} more")
        pairs = [(p, c) for p, c in usage.pairs.most_common(3) if c >= 2]
        if pairs:
            print("\nUsual next command:")
            for (first, second), count in pairs:
                print(f"  /{first} then /{second} ({count} times)")
        unused = sorted(set(commands) - set(names))
        print(f"\nNot used here: {len(unused)} of {len(commands)} commands" + ("" if show_unused else " (--unused lists them)"))
        if show_unused:
            use = purposes(root / "agent" / "commands")
            for name in unused:
                print(f"  /{name:33}{use.get(name, '')[:100]}")
        if len(usage.sessions) >= MIN_SESSIONS:
            suggestions += usage_suggestions(usage, commands)
        else:
            print(f"\nNot enough data for suggestions from use: {MIN_SESSIONS} sessions needed.")
    print("\nSuggestions:")
    for title, evidence in suggestions[:3]:
        print(f"  - {title}\n    Why: {evidence}")
    if not suggestions:
        print("  none")


def main() -> int:
    root = Path(os.environ["ACP_ROOT"])
    days = int(os.environ.get("ACP_DAYS", "90"))
    commands = load_commands(root / "agent" / "commands")
    if not commands:
        print("Error: no command documents in agent/commands", file=sys.stderr)
        return 2
    usage = None
    if os.environ.get("ACP_HISTORY") == "yes":
        roots = sorted({os.environ["ACP_ROOT"], str(root.resolve())})
        files = history_files(Path(os.environ["ACP_CLAUDE_DIR"]) / "projects", roots)
        if not files:
            print("Error: found no Claude Code history for this project, so nothing was counted.", file=sys.stderr)
            return 3
        since = datetime.now(timezone.utc).astimezone().date() - timedelta(days=days - 1)
        usage = read_history(files, commands, since)
        if not usage.rows:
            print("Error: the Claude Code history format was not recognised, so nothing was counted.", file=sys.stderr)
            return 3
    report(root, commands, usage, days, os.environ.get("ACP_UNUSED") == "yes")
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except Exception as exc:  # A traceback could quote a message, so only the error type is shown.
        print(f"Error: could not read the data ({type(exc).__name__}); nothing was counted.", file=sys.stderr)
        sys.exit(3)
