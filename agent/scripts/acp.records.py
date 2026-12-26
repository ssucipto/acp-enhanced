#!/usr/bin/env python3
"""Read, check and archive a project's records (M103). Run through acp.records.sh.

  current            print only what is active in agent/progress.yaml
  check              warn about records that contradict each other or went missing
  archive [--apply]  move closed findings, old work notes and old session entries to
                     agent/memory/archive/
  resolve [--apply]  join both sides of a Git conflict in the notes, entry by entry

Works on lines of text, not on a parsed document, so comments and unknown fields survive
and no YAML package is needed.
"""
import argparse
import os
import re
import subprocess
import sys
import tempfile

PROGRESS = "agent/progress.yaml"
LEDGER = "agent/memory/audit-carryovers.md"
LEDGER_ARCHIVE = "agent/memory/archive/audit-carryovers.md"
WORK_ARCHIVE = "agent/memory/archive/recent-work.yaml"
SESSIONS = "agent/memory/sessions.md"
SESSION_ARCHIVE = "agent/memory/archive/sessions.md"
MERGEABLE = [SESSIONS, "agent/memory/lessons.md", LEDGER, LEDGER_ARCHIVE, WORK_ARCHIVE, SESSION_ARCHIVE]

CLOSED = re.compile(r"^(fixed|closed.*|resolved|superseded|accepted|verified|wont[ _-]?fix)$")
DONE = {"completed", "complete", "done"}
NOT_DONE = re.compile(r"\b(not[ _-]started|in[ _-]progress|pending|planned|to[ -]?do|blocked|deferred)\b", re.I)


def read(path):
    try:
        with open(path, encoding="utf-8", newline="") as handle:
            return handle.read()
    except FileNotFoundError:
        return None


def write(path, text):
    """Replace a file in one step, so an interruption never leaves half of it."""
    path = os.path.realpath(path)  # keep a symbolic link a link
    folder = os.path.dirname(path)
    os.makedirs(folder, exist_ok=True)
    fd, temp = tempfile.mkstemp(dir=folder)
    with os.fdopen(fd, "w", encoding="utf-8", newline="") as handle:
        handle.write(text)
    if os.path.exists(path):
        os.chmod(temp, os.stat(path).st_mode & 0o777)
    else:
        os.chmod(temp, 0o644)
    os.replace(temp, path)


def section(text, name):
    """(start, end) of the lines below a top-level key, or None."""
    lines = text.splitlines(keepends=True)
    start = next((i for i, l in enumerate(lines) if re.match(re.escape(name) + r":\s*(#.*)?$", l.rstrip("\r\n"))), None)
    if start is None:
        return None
    end = start + 1
    while end < len(lines) and not re.match(r"[^\s#-]", lines[end]):
        end += 1
    # Comments directly above the next section belong to that section.
    while end > start + 1 and end < len(lines) and re.match(r"#|\s*$", lines[end - 1]):
        end -= 1
    return start + 1, end


def entries(lines):
    """Split the lines of a list or map into (leading lines, [entry, ...])."""
    first = next((l for l in lines if l.strip() and not l.lstrip().startswith("#")), None)
    if first is None:
        return lines, []
    indent = len(first) - len(first.lstrip())
    is_list = first.lstrip().startswith("- ")
    lead, result, pending = [], [], []
    for line in lines:
        depth = len(line) - len(line.lstrip())
        text = line.strip()
        starts = depth == indent and text and not text.startswith("#") and (text.startswith("- ") or not is_list)
        if starts:
            result.append(pending + [line])
            pending = []
        elif depth <= indent and text.startswith("#"):
            pending.append(line)  # a heading above the next entry
        elif result:
            result[-1] += pending + [line]
            pending = []
        else:
            lead.append(line)
    if pending:
        (result[-1] if result else lead).extend(pending)
    return lead, result


def field(entry, *names):
    # Only the entry's own keys count, not a line of text or a nested key that looks the same.
    solid = [l for l in entry if l.strip() and not l.lstrip().startswith("#")]
    if not solid:
        return ""
    head = solid[0].lstrip()
    columns = {len(solid[0]) - len(re.sub(r"^(- +)?", "", head))}
    if re.match(r"[^\s:]+:\s*(#.*)?$", head) and len(solid) > 1:
        columns.add(len(solid[1]) - len(solid[1].lstrip()))
    for line in solid:
        if len(line) - len(re.sub(r"^(- +)?", "", line.lstrip()) if line is solid[0] else line.lstrip()) not in columns:
            continue
        m = re.match(r"\s*(?:- +)?(%s):\s*(.*?)\s*$" % "|".join(names), line.rstrip("\r\n"))
        if m:
            value = m.group(2)
            if value[:1] in "\"'" and value[:1]:
                return value[1:].split(value[0])[0]
            return re.sub(r"\s+#.*$", "", value)
    return ""


def name_of(entry):
    """The key of a map entry, or the id of a list entry."""
    head = next((l for l in entry if l.strip() and not l.lstrip().startswith("#")), "")
    m = re.match(r"\s*([A-Za-z0-9_.-]+):\s*(#.*)?$", head.rstrip("\r\n"))
    return m.group(1) if m else field(entry, "id", "task_id", "finding_id")


def part(text, name):
    span = section(text, name)
    if span is None:
        return []
    return entries(text.splitlines(keepends=True)[span[0]:span[1]])[1]


def all_tasks(text):
    """[(milestone or "", entry)]; tasks are grouped by milestone or in one flat list."""
    found = []
    for entry in part(text, "tasks"):
        head = next((l for l in entry if l.strip() and not l.lstrip().startswith("#")), "")
        if head.lstrip().startswith("- "):
            found.append((field(entry, "milestone", "milestone_id"), entry))
        else:
            at = entry.index(head)
            found += [(name_of(entry), task) for task in entries(entry[at + 1:])[1]]
    return found


def current(_args):
    text = read(PROGRESS)
    if text is None:
        print(f"No {PROGRESS} yet. /acp-plan creates it.")
        return 0
    lines = text.splitlines(keepends=True)
    if not any(section(text, name) for name in ("project", "milestones", "tasks")):
        print(f"[acp.records] ERROR: {PROGRESS} has no project, milestones or tasks section. Compare it with agent/progress.template.yaml.", file=sys.stderr)
        return 1
    span = section(text, "project")
    if span:
        print("project:\n" + "".join(lines[span[0]:span[1]]).rstrip())
    now = field(lines[span[0]:span[1]], "current_milestone") if span else ""
    stones = part(text, "milestones")
    started = [m for m in stones if field(m, "status") == "in_progress"]
    active = [m for m in stones if name_of(m) == now]
    if now and not active:
        print(f"\nWARN: current_milestone is {now}, but the plan has no milestone {now}")
    # Long-running plans keep many old milestones "in progress": name those, print only the current one.
    active = active or started[:3]
    names = {name_of(m) for m in active}
    if active:
        print("\nmilestones:   # only the active ones\n" + "".join(clip(m) for m in active).rstrip())
    others = [name_of(m) for m in started if name_of(m) not in names]
    if others:
        print(f"also in progress ({len(others)}): " + ", ".join(others[-10:]) + (", ..." if len(others) > 10 else ""))
    tasks = [(m, t) for m, t in all_tasks(text) if field(t, "status") not in DONE | {"cancelled", "superseded"}]
    mine = [t for m, t in tasks if m in names or not m]
    print(f"\nopen tasks:   # {len(mine)} in the active milestone(s), {len(tasks) - len(mine)} elsewhere")
    print("".join(clip(t) for t in mine[:10]).rstrip() or "  none")
    for m in active if not mine else []:
        done, total = field(m, "tasks_completed") or "0", field(m, "tasks_total")
        if total.isdigit() and done.isdigit() and int(done) < int(total):
            print(f"  WARN: {name_of(m)} has {done} of {total} tasks done, but its open tasks are not in this plan. Read {field(m, 'file') or 'its milestone document'}")
    if len(mine) > 10:
        print(f"  # and {len(mine) - 10} more: " + ", ".join(name_of(t) for t in mine[10:40]))
    busy = [name_of(t) for m, t in tasks if m and m not in names and field(t, "status") == "in_progress"]
    if busy:
        print(f"  # in progress in other milestones ({len(busy)}): " + ", ".join(busy[-10:]))
    work = part(text, "recent_work")
    if work:
        newest = work[-3:] if oldest_first(work) else work[:3]
        print(f"\nrecent_work:   # the latest {len(newest)} of {len(work)}\n" + "".join(clip(w) for w in newest).rstrip())
    for name in ("next_steps", "current_blockers"):
        items = part(text, name)
        if items:
            more = f"   # the first 10 of {len(items)}" if len(items) > 10 else ""
            print(f"\n{name}:{more}\n" + "".join(clip(i, 400) for i in items[:10]).rstrip())
    print("\nThe complete plan is in agent/progress.yaml. Read a part of it only when this is not enough.")
    return 0


def clip(entry, limit=1500):
    """An entry as text, shortened when it holds very long notes."""
    text = "".join(entry)
    if len(text) <= limit:
        return text
    cut = text[:limit].rsplit("\n", 1)[0]
    return f"{cut}\n    # shortened; read the rest in {PROGRESS}\n"


def oldest_first(work):
    dates = [d for d in (field(w, "date") for w in work) if d]
    return len(dates) > 1 and dates[0] < dates[-1]


def finding_ids(text):
    """[(audit, id)]; two audits may both have a finding with the same id."""
    found = [(field(e, "audit_id"), field(e, "finding_id", "id")) for e in part(text or "", "carryovers")]
    return [f for f in found if f[1]]


def label(finding):
    return f"{finding[1]} (audit {finding[0]})" if finding[0] else finding[1]


def check(args):
    warnings, unchecked = [], []

    text = read(PROGRESS)
    compared = 0
    if text is None:
        unchecked.append(f"task status: no {PROGRESS}")
    else:
        for _, task in all_tasks(text):
            path = field(task, "file")
            body = read(path) if path and os.path.isfile(path) else None
            stated = re.search(r"^\*\*Status(?::\*\*|\*\*:)\s*(.+?)\s*$", body or "", re.M)
            if not stated or "|" in stated.group(1):  # none, or a template never filled in
                continue
            compared += 1
            plan, own = field(task, "status").lower(), stated.group(1)
            own_done = not NOT_DONE.search(own) and re.search(r"complete|done", own, re.I)
            if plan in DONE and NOT_DONE.search(own):
                warnings.append(f"{name_of(task)}: the plan says '{plan}', but its file says '{own}' ({path})")
            elif plan not in DONE and own_done:
                warnings.append(f"{name_of(task)}: its file says '{own}', but the plan says '{plan}' ({path})")

    ledger = read(LEDGER)
    ids = finding_ids(ledger) + finding_ids(read(LEDGER_ARCHIVE))
    if ledger is None and not ids:
        unchecked.append(f"findings: no {LEDGER}")
    seen = set()
    for one in ids:
        if one in seen:
            warnings.append(f"finding {label(one)} is recorded more than once")
        seen.add(one)
    before = []
    try:
        for path in (LEDGER, LEDGER_ARCHIVE):
            shown = subprocess.run(["git", "show", f"{args.since}:{path}"], capture_output=True)
            if shown.returncode == 0:
                before += finding_ids(shown.stdout.decode("utf-8", "replace"))
        known = subprocess.run(["git", "rev-parse", "-q", "--verify", args.since + "^{commit}"], capture_output=True)
        if known.returncode != 0:
            unchecked.append(f"missing findings: Git does not know '{args.since}'")
    except OSError:
        unchecked.append("missing findings: Git is not installed")
    for one in sorted(set(before) - seen):
        warnings.append(f"finding {label(one)} was in {args.since} and is gone, also from the archive")

    for line in warnings:
        print(f"WARN: {line}")
    for line in unchecked:
        print(f"not checked: {line}")
    print(f"[acp.records] {len(warnings)} warning(s) | {compared} task files compared | {len(ids)} findings, {len(set(before))} in {args.since}")
    return 1 if args.strict and (warnings or unchecked) else 0


def plan_move(path, name, archive, header, moves, keep_order):
    """Work out which entries move. Returns (moved, new source text, new archive text)."""
    text = read(path)
    span = section(text, name) if text is not None else None
    if span is None:
        return 0, None, None
    lines = text.splitlines(keepends=True)
    lead, items = entries(lines[span[0]:span[1]])
    chosen = moves(items)
    if not any(chosen):
        return 0, None, None
    moved = ["".join(e) for e, go in zip(items, chosen) if go]
    kept = ["".join(e) for e, go in zip(items, chosen) if not go]
    if moved and not moved[-1].endswith("\n"):
        moved[-1] += "\n"
    if "".join(sorted(moved + kept)).replace("\n", "") != "".join(sorted("".join(e) for e in items)).replace("\n", ""):
        raise SystemExit(f"[acp.records] ERROR: entries of {path} do not add up; nothing was changed")
    eol = "\r\n" if "\r\n" in text else "\n"
    old = read(archive)
    if old is None:
        old = header.replace("\n", eol) + name + ":" + eol
    if not old.endswith("\n"):
        old += eol
    # After an interrupted run an entry can be in both files. Do not add it twice.
    have = {"".join(e).strip() for e in part(old, name)}
    new_archive = old + "".join(m for m in moved if m.strip() not in have)
    start = lines[:span[0]]
    if not kept:
        start[-1] = re.sub(r":\s*(#.*)?(\r?\n)?$", ": []" + eol, start[-1], count=1)
    new_text = "".join(start + lead) + "".join(kept) + "".join(lines[span[1]:])
    return len(moved), new_text, new_archive


def blocks(text):
    """The text cut into pieces: (is an entry, piece). An entry is a list item with its lines."""
    result, column = [], None
    for line in text.splitlines(keepends=True):
        body = line.strip()
        depth = len(line) - len(line.lstrip())
        starts = re.match(r"- +[A-Za-z_]+:", body) and (column is None or depth == column)
        if starts:
            column = depth
            result.append([True, line])
        elif result and (not body or body.startswith("#") or depth > (column or 0) or column is None):
            result[-1][1] += line
        else:
            result.append([False, line])
    return [(entry, piece) for entry, piece in result]


def padded(text):
    """blocks(), with the last entry ending like the others, so another can follow it."""
    pieces = blocks(text)
    if pieces:
        gap = "\n\n" if any(p.endswith("\n\n") for _, p in pieces[:-1]) else "\n"
        entry, last = pieces[-1]
        if not last.endswith(gap):
            pieces[-1] = (entry, last.rstrip("\n") + gap)
    return pieces


def join(pieces, like):
    """The pieces as one text that ends the way `like` ends."""
    return "".join(p for _, p in pieces).rstrip("\n") + like[len(like.rstrip("\n")):]


def merge_entries(base, ours, theirs):
    """Three versions of a file to one. Raises ValueError when a person has to decide."""
    cut = [padded(t) for t in (base, ours, theirs)]
    keys = [[p.strip() for _, p in c] for c in cut]
    other = [[p.strip() for e, p in c if not e] for c in cut]
    if other[1] == other[2] or other[2] == other[0]:
        frame = 1
    elif other[1] == other[0]:
        frame = 2
    else:
        raise ValueError("text outside the entries was changed on both sides")
    if len(set(other[frame])) != len(other[frame]):
        raise ValueError("the file has repeated text between its entries")
    first, second = (1, 2) if frame == 1 else (2, 1)
    result = [b for b in cut[first] if not b[0] or b[1].strip() not in keys[0] or b[1].strip() in keys[second]]
    place = len(result)
    for entry, piece in reversed(cut[second]):
        have = [p.strip() for _, p in result]
        key = piece.strip()
        if key in have:
            place = have.index(key)
        elif entry and key not in keys[0]:
            result.insert(place, (True, piece))
    kept = {p.strip() for _, p in result}
    for side in (1, 2):
        lost = [k for (entry, _), k in zip(cut[side], keys[side]) if entry and k not in keys[0] and k not in kept]
        if lost:
            raise ValueError("an entry would be lost")
    names = [(field(p.splitlines(keepends=True), "audit_id"), n) for entry, p in result if entry
             for n in [field(p.splitlines(keepends=True), "finding_id")] if n]
    double = sorted({n for a, n in names if names.count((a, n)) > 1})
    if double:
        raise ValueError("both sides changed the same finding: " + ", ".join(double))
    return join(result, ours), sum(1 for e, _ in result if e)


def resolve(args):
    shown = subprocess.run(["git", "ls-files", "-u", "-z", "--"] + MERGEABLE + [PROGRESS], capture_output=True)
    if shown.returncode:
        print("[acp.records] ERROR: Git cannot list the conflicts here", file=sys.stderr)
        return 1
    stages = {}
    for line in shown.stdout.decode("utf-8", "replace").split("\0"):
        if line:
            info, path = line.split("\t", 1)
            stages.setdefault(path, {})[info.split()[2]] = info.split()[1]
    if not stages:
        print("No conflicts in the notes.")
        return 0
    left = 0
    for path, versions in sorted(stages.items()):
        try:
            if path not in MERGEABLE:
                raise ValueError("this file is a plan, not a list of notes")
            if "2" not in versions or "3" not in versions:
                raise ValueError("one side deleted it")
            texts = [subprocess.run(["git", "cat-file", "blob", versions[s]], capture_output=True, check=True).stdout.decode("utf-8")
                     if s in versions else "" for s in ("1", "2", "3")]
            text, count = merge_entries(*[t.replace("\r\n", "\n") for t in texts])
        except (ValueError, subprocess.CalledProcessError) as error:
            print(f"{path}: left for you, {error}")
            left += 1
            continue
        print(f"{path}: {'joined' if args.apply else 'can be joined'}, {count} entries, nothing left out")
        if args.apply:
            write(path, text.replace("\n", "\r\n") if "\r\n" in texts[1] else text)
    if not args.apply:
        print("Nothing was changed. Run again with --apply to do it.")
    elif left < len(stages):
        print("Look at the result, then: git add <file>")
    return 1 if left else 0


def archive_sessions(args):
    text = read(SESSIONS)
    whole = (text or "").replace("\r\n", "\n")
    pieces = padded(whole)
    items = [i for i, (entry, _) in enumerate(pieces) if entry]
    if len(items) <= 15:
        print(f"{SESSIONS}: {len(items)} entries, nothing to archive (more than 15 are archived down to 10)")
        return 0
    dates = [d for d in (field(pieces[i][1].splitlines(keepends=True), "date") for i in items) if d]
    old_first = len(dates) > 1 and dates[0] < dates[-1]
    chosen = set(items[:-10] if old_first else items[10:])
    moved = [pieces[i] for i in sorted(chosen)]
    # Comments below an entry can be the heading of what follows: they stay with their entry.
    rest = join([p for i, p in enumerate(pieces) if i not in chosen], whole)
    old = (read(SESSION_ARCHIVE) or "# Older session entries, moved here unchanged from agent/memory/sessions.md.\n\n").replace("\r\n", "\n")
    new = padded(old)
    have = {p.strip() for _, p in new}
    add = [(e, p) for e, p in moved if p.strip() not in have]
    at = len(new) if old_first else next((i for i, (e, _) in enumerate(new) if e), len(new))
    print(f"{SESSIONS}: {'moved' if args.apply else 'would move'} {len(moved)} entries to {SESSION_ARCHIVE}, 10 stay")
    if args.apply:
        eol = "\r\n" if "\r\n" in text else "\n"
        write(SESSION_ARCHIVE, join(new[:at] + add + new[at:], whole).replace("\n", eol))
        write(SESSIONS, rest.replace("\n", eol))
    return len(moved)


def archive(args):
    def closed(items):
        return [bool(CLOSED.match(field(e, "status").lower())) for e in items]

    def old_work(items):
        spare = max(len(items) - args.keep, 0)
        if oldest_first(items):
            return [i < spare for i in range(len(items))]
        return [i >= args.keep for i in range(len(items))]

    jobs = [
        (LEDGER, "carryovers", LEDGER_ARCHIVE, "# Closed audit findings, moved here by acp.records.sh archive.\n# /acp-carryover-query searches this file too.\n\n", closed, "closed findings"),
        (PROGRESS, "recent_work", WORK_ARCHIVE, "# Older work notes from agent/progress.yaml, moved here by acp.records.sh archive.\n\n", old_work, "work notes"),
    ]
    if args.only:
        jobs = [j for j in jobs if j[5].split()[-1] == {"findings": "findings", "work": "notes"}.get(args.only)]
    total = archive_sessions(args) if args.only in (None, "sessions") else 0
    for path, name, target, header, choose, label in jobs:
        before = len(part(read(path) or "", name)) + len(part(read(target) or "", name))
        moved, text, kept = plan_move(path, name, target, header, choose, True)
        total += moved
        if not moved:
            print(f"{path}: no {label} to archive")
            continue
        verb = "moved" if args.apply else "would move"
        size = len(read(path).encode()) // 1024
        print(f"{path}: {verb} {moved} {label} to {target} ({size} KB, then {len(text.encode()) // 1024} KB)")
        if args.apply:
            after = len(part(text, name)) + len(part(kept, name))
            if after > before or after < before - moved:
                raise SystemExit(f"[acp.records] ERROR: {before} entries before, {after} after; {path} was not changed")
            write(target, kept)  # first the copy, then the original
            write(path, text)
    if total and not args.apply:
        print("Nothing was changed. Run again with --apply to do it.")
    return 0


def main():
    for stream in (sys.stdout, sys.stderr):
        if hasattr(stream, "reconfigure"):
            stream.reconfigure(encoding="utf-8", newline="\n")
    parser = argparse.ArgumentParser(prog="acp.records.sh", description="Read, check and archive a project's records.")
    sub = parser.add_subparsers(dest="action", required=True)
    sub.add_parser("current", help="print only what is active in the plan").set_defaults(run=current)
    one = sub.add_parser("check", help="warn about contradicting, duplicate or missing records")
    one.add_argument("--since", default="HEAD", help="commit to compare the findings with (default: HEAD)")
    one.add_argument("--strict", action="store_true", help="exit 1 on a warning, or when something could not be checked")
    one.set_defaults(run=check)
    one = sub.add_parser("archive", help="move closed findings, old work notes and old session entries out of the way")
    one.add_argument("--apply", action="store_true", help="do it; without this, only show what would move")
    one.add_argument("--keep", type=int, default=20, help="work notes to keep in the plan (default: 20)")
    one.add_argument("--only", choices=("findings", "work", "sessions"), help="only this kind")
    one.set_defaults(run=archive)
    one = sub.add_parser("resolve", help="join both sides of a Git conflict in the notes")
    one.add_argument("--apply", action="store_true", help="do it; without this, only show what would happen")
    one.set_defaults(run=resolve)
    args = parser.parse_args()
    if getattr(args, "keep", 0) < 0 or str(getattr(args, "since", "")).startswith("-"):
        parser.error("invalid value")
    return args.run(args)


if __name__ == "__main__":
    sys.exit(main())
