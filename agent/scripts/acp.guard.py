#!/usr/bin/env python3
"""Checks before the steps that are expensive to get wrong (M104). Run through acp.guard.sh."""
import argparse
import json
import os
import re
import shlex
import shutil
import signal
import subprocess
import sys
import tempfile
import unicodedata

CONFIG = "agent/configurables/guards.local.yml"
IDENTITY = "agent/core/identity.yml"
SETTINGS = ".claude/settings.json"
POINTS = ("merge", "release", "force-push", "deploy")
DEPLOY = ["eas submit", "firebase deploy", "vercel --prod", "netlify deploy --prod", "fly deploy",
          "wrangler deploy", "serverless deploy", "terraform apply"]
TEST_NAMES = ["**/*.test.*", "**/*.spec.*", "**/test_*.*", "**/*_test.*"]
TEST_FILES = TEST_NAMES + ["**/tests/**", "**/test/**", "**/__tests__/**"]
PASSED, BLOCKED, UNCHECKED = "PASSED", "BLOCKED", "NOT CHECKED"


class NotChecked(Exception):
    pass


# ── Settings ────────────────────────────────────────────────────────────────

def parse_config(text):
    """guards.local.yml is written by hand: never ignore a line that is not understood."""
    config = {"mode": "warn", "stop_points": list(POINTS), "deploy_commands": [], "areas": []}
    kinds = {"id": str, "paths": list, "tests": list, "setup": str, "test": str, "timeout": int}
    where = area = None  # the list that "- item" lines belong to, and the current area
    key = None

    def bad(number, why):
        raise NotChecked(f"{CONFIG} line {number}: {why}")

    def scalar(value, number):
        if value[:1] in ("'", '"'):
            m = re.match(r"'((?:[^']|'')*)'\s*(?:#.*)?$" if value[0] == "'" else r'"((?:[^"\\]|\\.)*)"\s*(?:#.*)?$', value)
            if not m:
                bad(number, "text after a closing quote, or no closing quote")
            return m.group(1).replace("''", "'") if value[0] == "'" else re.sub(r'\\(["\\])', r"\1", m.group(1))
        return re.sub(r"(^|\s)#.*$", "", value).strip()

    def inline(value, number):
        m = re.match(r"\[(.*)\]\s*(?:#.*)?$", value)
        if not m:
            bad(number, "write a list as [one, two], or one item per line after '- '")
        return [scalar(x.strip(), number) for x in re.findall(r"\"[^\"]*\"|'[^']*'|[^,]+", m.group(1)) if x.strip()]

    def assign(target, name, value, number):
        nonlocal where
        kind = kinds[name] if target is not config else (str if name == "mode" else list)
        if kind is list:
            target[name] = where = []
            if value and not value.startswith("#"):
                where += inline(value, number)
        else:
            where = None
            target[name] = scalar(value, number)
            if kind is int:
                if not target[name].isdigit():
                    bad(number, f"{name} is a number of seconds")
                target[name] = int(target[name])

    for number, raw in enumerate(text.lstrip("\ufeff").splitlines(), 1):
        body = raw.strip()
        if not body or body.startswith("#") or body == "---":
            continue
        indent = len(raw) - len(raw.lstrip())
        if "\t" in raw[:indent]:
            bad(number, "use spaces, not tabs")
        entry = re.match(r"- +(?:([a-z_]+):(?:\s+(.*))?)$", body)
        if key == "areas" and entry and entry.group(1) in kinds and (area is None or indent <= area["_indent"]):
            area = {"_indent": indent}
            config["areas"].append(area)
            assign(area, entry.group(1), entry.group(2) or "", number)
            continue
        if body.startswith("- "):
            if where is None:
                bad(number, "this item belongs to no list")
            where.append(scalar(body[2:].strip(), number))
            continue
        m = re.match(r"([a-z_]+):(?:\s+(.*))?$", body)
        if not m:
            bad(number, f"not understood: {body}")
        name, value = m.group(1), m.group(2) or ""
        if indent == 0:
            if name not in config:
                bad(number, f"unknown setting '{name}'")
            key, area = name, None
            if name == "areas":
                config["areas"], where = [], None
                if value and value != "[]" and not value.startswith("#"):
                    bad(number, "write each area on its own lines")
            else:
                assign(config, name, value, number)
        elif area is not None and name in kinds:
            assign(area, name, value, number)
        else:
            bad(number, f"unknown setting '{name}'")
    if config["mode"] not in ("off", "warn", "block"):
        raise NotChecked(f"{CONFIG}: mode is off, warn or block")
    for point in config["stop_points"]:
        if point not in POINTS:
            raise NotChecked(f"{CONFIG}: unknown stop point '{point}'; use {', '.join(POINTS)}")
    for one in config["areas"]:
        if not one.get("id") or not one.get("paths"):
            raise NotChecked(f"{CONFIG}: every area needs an id and paths")
    return config


def load_config():
    try:
        with open(CONFIG, encoding="utf-8") as handle:
            return parse_config(handle.read())
    except FileNotFoundError:
        return parse_config("")


# ── Helpers ─────────────────────────────────────────────────────────────────

def program(name, windows=os.name == "nt"):
    """The start of a command line. Windows by itself looks in the current folder and in System32
    first, and does not know programs that are shell scripts; this finds what Git Bash would run."""
    bash = os.environ.get("ACP_BASH") or "bash"
    if not windows:
        return [name]
    if name == "bash":
        return [bash]
    for folder in os.environ.get("PATH", "").split(os.pathsep):
        for path in (os.path.join(folder, name + ".exe"), os.path.join(folder, name)):
            if os.path.isabs(folder) and os.path.isfile(path):
                if path.endswith(".exe"):
                    return [path]
                with open(path, "rb") as handle:
                    if handle.read(2) == b"#!":
                        return [bash, path]
    return [name]


def run(*args, timeout=60, cwd=None):
    try:
        done = subprocess.run([*program(args[0]), *args[1:]], capture_output=True, timeout=timeout, cwd=cwd, stdin=subprocess.DEVNULL)
    except FileNotFoundError:
        raise NotChecked(f"{args[0]} is not installed")
    except subprocess.TimeoutExpired:
        raise NotChecked(f"{args[0]} gave no answer within {timeout} seconds")
    return done.returncode, done.stdout.decode("utf-8", "replace"), done.stderr.decode("utf-8", "replace")


def git(*args, cwd=None):
    code, out, err = run("git", *args, cwd=cwd, timeout=300)
    if code:
        raise NotChecked(f"git {args[0]}: {(err or out).strip().splitlines()[-1] if (err or out).strip() else code}")
    return out


def branch_setting(name):
    try:
        with open(IDENTITY, encoding="utf-8") as handle:
            block = re.search(r"(?m)^git_workflow:.*\n((?:[ \t]+.*\n|\s*\n)*)", handle.read() + "\n")
    except OSError:
        return ""
    m = re.search(rf"(?m)^[ \t]+{name}:[ \t]*[\"']?([^\s\"'#]+)", block.group(1)) if block else None
    return m.group(1) if m else ""


def production_branch():
    name = branch_setting("production_branch")
    if not name:
        code, out, _ = run("git", "symbolic-ref", "-q", "--short", "refs/remotes/origin/HEAD")
        name = out.strip().split("/", 1)[-1] if code == 0 else ""
    return name


def plain(text, limit=100):
    """Text written by others, on one line and without control characters."""
    # C: control, invisible and direction-changing characters; Z: every kind of space
    text = " ".join("".join(" " if unicodedata.category(c)[0] in "CZ" else c for c in text).split())
    return text[:limit] + ("..." if len(text) > limit else "")


# ── Before a merge ──────────────────────────────────────────────────────────

def gh_json(*args, codes=(0,)):
    code, out, err = run("gh", *args)
    if code not in codes or not out.strip():
        raise NotChecked("GitHub: " + (plain(err, 200) or f"gh ended with {code}"))
    try:
        return json.loads(out)
    except ValueError:
        raise NotChecked("GitHub: the answer is not readable")


def pull_request(number):
    if number and not re.match(r"[1-9][0-9]*$", number):
        raise NotChecked(f"'{plain(number, 30)}' is not a pull request number")
    pr = gh_json("pr", "view", *([number] if number else []), "--json", "number,url,headRefOid,state,isDraft")
    m = re.match(r"https?://([^/]+)/([^/]+)/([^/]+)/pull/", pr["url"])
    if not m:
        raise NotChecked("GitHub: unexpected pull request address")
    pr["owner"], pr["repo"] = m.group(2), m.group(3)
    return pr


def review(pr):
    query = """query($owner:String!,$repo:String!,$number:Int!,$after:String){repository(owner:$owner,name:$repo){
      pullRequest(number:$number){reviewDecision reviewThreads(first:100,after:$after){pageInfo{hasNextPage endCursor}
      nodes{isResolved isOutdated path line comments(first:1){nodes{author{login} body}}}}}}}"""
    after, found, decision = None, [], None
    while True:
        extra = ["-f", f"after={after}"] if after else []
        data = gh_json("api", "graphql", "-f", f"query={query}", "-f", f"owner={pr['owner']}", "-f", f"repo={pr['repo']}",
                       "-F", f"number={pr['number']}", *extra)
        try:
            node = data["data"]["repository"]["pullRequest"]
            decision, threads = node["reviewDecision"], node["reviewThreads"]
            found += [t for t in threads["nodes"] if not t["isResolved"]]
            page = threads["pageInfo"]
        except (KeyError, TypeError):
            raise NotChecked("GitHub: the list of review comments is incomplete")
        if not page["hasNextPage"]:
            break
        after = page["endCursor"]
    lines = []
    for thread in found:
        first = (thread["comments"]["nodes"] or [{}])[0]
        who = (first.get("author") or {}).get("login", "someone")
        place = thread["path"] + (f":{thread['line']}" if thread.get("line") else "")
        lines.append(f"{plain(place)} by {plain(who, 40)}{' (on older code)' if thread['isOutdated'] else ''}: {plain(first.get('body', ''))}")
    if decision == "CHANGES_REQUESTED":
        lines.append("a reviewer asked for changes")
    if lines:
        return BLOCKED, [f"{len(found)} open review comment(s). Fix each, or answer it and resolve it on GitHub:"] + lines
    return PASSED, ["no open review comments"]


def github_checks(pr):
    number, codes = str(pr["number"]), (0, 1, 8)
    kind = "required "
    try:
        checks = gh_json("pr", "checks", number, "--required", "--json", "name,bucket", codes=codes)
    except NotChecked as error:
        if "no required checks" not in str(error) and "no checks" not in str(error):
            raise
        checks = []
    if not checks:
        kind = ""
        checks = gh_json("pr", "checks", number, "--json", "name,bucket", codes=codes)
    if not checks:
        return UNCHECKED, ["no check ran on this pull request"]
    waiting = sorted({plain(c["name"]) for c in checks if c["bucket"] == "pending"})
    wrong = sorted({plain(c["name"]) for c in checks if c["bucket"] not in ("pass", "pending", "skipping")})
    if wrong or waiting:
        return BLOCKED, [f"{kind}check not passed: {n}" for n in wrong] + [f"{kind}check still running: {n}" for n in waiting]
    if not any(c["bucket"] == "pass" for c in checks):
        return UNCHECKED, [f"every {kind}check was skipped"]
    note = [] if kind else ["GitHub requires no check here, so a merge with failing tests is possible. See acp.branch-protection-setup.sh"]
    return PASSED, [f"{len(checks)} {kind}check(s) passed on commit {pr['headRefOid'][:8]}"] + note


def combine(results):
    order = [BLOCKED, UNCHECKED, PASSED]
    return min((r[0] for r in results), key=order.index), [line for r in results for line in r[1]]


def attempt(check, *args):
    try:
        return check(*args)
    except NotChecked as error:
        return UNCHECKED, [str(error)]


def do_review(args, _config):
    return review(pull_request(args.pr))


def do_merge(args, _config):
    pr = pull_request(args.pr)
    if pr["state"] != "OPEN":
        return BLOCKED, [f"pull request {pr['number']} is {pr['state'].lower()}"]
    first = [(BLOCKED, ["the pull request is a draft"])] if pr["isDraft"] else []
    return combine(first + [attempt(github_checks, pr), attempt(review, pr)])


def do_tested(_args, _config):
    head = git("rev-parse", "HEAD").strip()
    if git("status", "--porcelain").strip():
        return BLOCKED, ["there are uncommitted files, so no commit holds what you have now"]
    try:
        with open(git("rev-parse", "--git-path", "acp-ci-passed").strip(), encoding="utf-8") as handle:
            commit, tier = handle.read().split()[:2]
    except (OSError, ValueError):
        return UNCHECKED, ["/acp-ci has not passed here yet, or it skipped steps"]
    if commit != head:
        return BLOCKED, [f"/acp-ci passed on {commit[:8]}, but this is {head[:8]}. Run it again"]
    return PASSED, [f"/acp-ci --{tier} passed on {head[:8]}"]


# ── Proof for high-risk areas ───────────────────────────────────────────────

def matcher(patterns):
    parts = []
    for pattern in patterns:
        out, i = "", 0
        while i < len(pattern):
            if pattern.startswith("**/", i):
                out, i = out + "(?:.*/)?", i + 3
            elif pattern.startswith("**", i):
                out, i = out + ".*", i + 2
            elif pattern[i] == "*":
                out, i = out + "[^/]*", i + 1
            elif pattern[i] == "?":
                out, i = out + "[^/]", i + 1
            else:
                out, i = out + re.escape(pattern[i]), i + 1
        parts.append(out + (".*" if pattern.endswith("/") else ""))
    rule = re.compile("(?:" + "|".join(parts) + r")\Z")
    return lambda path: bool(rule.match(path))


def shell(command, cwd, timeout):
    """(exit code, last lines of the output)"""
    with tempfile.TemporaryFile() as output:
        group = {} if os.name == "nt" else {"start_new_session": True}
        try:
            process = subprocess.Popen([*program("bash"), "-eo", "pipefail", "-c", command], cwd=cwd, stdout=output,
                                       stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL, **group)
        except FileNotFoundError:
            raise NotChecked("bash is not installed")
        try:
            code = process.wait(timeout)
        except subprocess.TimeoutExpired:
            if group:
                os.killpg(process.pid, signal.SIGKILL)
            else:
                process.kill()
            process.wait()
            raise NotChecked(f"no result within {timeout} seconds: {command}")
        output.seek(0)
        lines = output.read().decode("utf-8", "replace").splitlines()
    return code, ["    | " + plain(line, 200) for line in lines if line.strip()][-12:]


def proof_settings(args, config):
    """A change must not switch off its own check: the settings from before the change count."""
    base = args.base
    if not base:
        name = branch_setting("default_working_branch") or production_branch()
        if not name:
            raise NotChecked("cannot tell which branch to compare with; use --base")
        base = f"origin/{name}"
    if base.startswith("-"):
        raise NotChecked("invalid --base")
    args.start, args.notes = git("merge-base", base, "HEAD").strip(), []
    code, old_text, _ = run("git", "show", f"{args.start}:{CONFIG}")
    if code:
        return config
    before = parse_config(old_text)
    if before != config:
        args.notes.append(f"note: {CONFIG} was changed; the version before the change was used")
    return before


def do_proof(args, config):
    start, notes = args.start, args.notes
    head = git("rev-parse", "HEAD").strip()
    if not config["areas"]:
        return UNCHECKED, [f"no high-risk areas are listed in {CONFIG}"] + notes
    if git("status", "--porcelain").strip():
        notes.append("note: uncommitted files are not part of this check")

    fields = git("-c", "core.quotepath=off", "diff", "--name-status", "--no-renames", "-z", start, head).split("\0")
    changed = [(fields[i], fields[i + 1]) for i in range(0, len(fields) - 1, 2)]
    subjects = git("log", "--format=%s", f"{start}..{head}").splitlines()
    branch = run("git", "branch", "--show-current")[1].strip() or os.environ.get("GITHUB_HEAD_REF", "")
    is_fix = args.fix or (not args.feature and any(
        re.match(r"(fix|hotfix|bugfix)\b", s, re.I) for s in subjects + [branch]))

    results = []
    for area in config["areas"]:
        is_test = matcher(area.get("tests") or TEST_FILES)
        code_changed = [p for s, p in changed if matcher(area["paths"])(p) and not is_test(p)]
        if code_changed:
            results.append(attempt(prove, area, code_changed, changed, is_test, is_fix, start, head))
    if not results:
        return PASSED, ["this change touches no high-risk area"] + notes
    answer, lines = combine(results)
    return answer, lines + notes


def prove(area, code_changed, changed, is_test, is_fix, start, head):
    name = area["id"]
    lines = [f"{name}: {len(code_changed)} changed file(s), first {plain(code_changed[0])}"]
    if not area.get("test"):
        return UNCHECKED, lines + [f"{name}: no test command in {CONFIG}"]
    tests = [p for s, p in changed if is_test(p) and s != "D"]
    if not tests:
        return BLOCKED, lines + [f"{name}: no test was added or changed. Add one that shows this change works"]
    named = [p for p in tests if matcher(area.get("tests") or TEST_NAMES)(p)] or tests
    command = area["test"].replace("{tests}", " ".join(shlex.quote(p) for p in named))
    timeout = area.get("timeout") or 900
    folder = tempfile.mkdtemp(prefix="acp-proof-")
    copy = os.path.join(folder, "copy")
    quiet = ("-c", "core.hooksPath=/dev/null")

    def prepare():
        if area.get("setup"):
            code, tail = shell(area["setup"], copy, timeout)
            if code:
                raise NotChecked("\n".join([f"{name}: the setup command failed"] + tail))

    try:
        git(*quiet, "worktree", "add", "-q", "--detach", copy, head)
        prepare()
        code, tail = shell(command, copy, timeout)
        if code:
            hint = [] if area.get("setup") else [f"{name}: the tests run in a clean copy. If they need installed packages, add setup: to the area"]
            return (UNCHECKED if code in (126, 127) else BLOCKED), lines + [f"{name}: the tests fail on the new code (exit {code}): {command}"] + tail + hint
        lines.append(f"{name}: the tests pass on the new code")
        if not is_fix:
            return PASSED, lines + [f"{name}: not marked as a bug fix, so the old code was not tried (use --fix to do it)"]
        # The same copy with the old code and the new tests: only the code differs. Files that the
        # first run made, such as compiled code, must not be used again.
        git(*quiet, "clean", "-ffdxq", cwd=copy)
        for status, path in changed:
            if is_test(path):
                continue
            if status == "A":
                os.remove(os.path.join(copy, path))
            else:
                git(*quiet, "checkout", "-q", start, "--", ":(literal)" + path, cwd=copy)
        prepare()
        code, tail = shell(command, copy, timeout)
        if code == 0:
            return BLOCKED, lines + [f"{name}: the tests also pass on the old code, so they do not show the bug"]
        if code in (126, 127):
            return UNCHECKED, lines + [f"{name}: the test command could not run on the old code"] + tail
        return PASSED, lines + [f"{name}: the tests fail on the old code (exit {code}). Check that it is for the right reason:"] + tail
    finally:
        run("git", "worktree", "remove", "--force", copy, timeout=300)
        shutil.rmtree(folder, ignore_errors=True)
        run("git", "worktree", "prune")


# ── Stop points ─────────────────────────────────────────────────────────────

SHELLS = {"bash", "sh", "zsh", "dash"}
WRAPPERS = {"sudo", "env", "command", "time", "nohup", "exec", "npx", "bunx"}


def simple_commands(text):
    """Split a shell line into lists of words. Good enough to notice a command, not to hide from it."""
    # The body of a here-document is text, unless a shell reads it.
    def body(m):
        return m.group(0) if re.search(r"\b(ba|z|da)?sh\b[^|;&\n]*$", text[:m.start()].rsplit("\n", 1)[-1]) else "\n"
    text = re.sub(r"<<-?\s*(['\"]?)(\w+)\1[^\n]*\n.*?^\s*\2\s*$", body, text, flags=re.S | re.M)
    text = text.replace("\\\n", " ")
    lexer = shlex.shlex(text, posix=True, punctuation_chars=";&|()\n")
    lexer.whitespace, lexer.whitespace_split, lexer.commenters = " \t\r", True, ""
    try:
        tokens = list(lexer)
    except ValueError:  # unbalanced quotes
        tokens = re.findall(r"[;&|()\n]+|[^\s;&|()]+", text)
    current, found = [], []
    for token in tokens + [";"]:
        if re.fullmatch(r"[;&|()\n]+", token):
            if current:
                found.append(current)
            current = []
        else:
            current.append(token)
    return found


def stop_point(text, config, production, on_branch, depth=0):
    """(point, reason) of the first command that needs a person's yes, or None."""
    wanted = config["stop_points"]
    for words in simple_commands(text):
        if depth < 3:
            for inner in [a or b for w in words for a, b in re.findall(r"\$\(([^()]*)\)|`([^`]*)`", w)]:
                found = stop_point(inner, config, production, on_branch, depth + 1)
                if found:
                    return found
        words = [w for w in words if w not in ("{", "}", "!", "then", "do", "else", "if", "while", "until")]
        while words and (re.match(r"[A-Za-z_]\w*=", words[0]) or os.path.basename(words[0]) in WRAPPERS):
            wrapper = "=" not in words[0]
            words = words[1:]
            while wrapper and words and words[0].startswith("-"):
                words = words[1:]
        if not words:
            continue
        name, rest = os.path.basename(words[0].replace("\\", "/")), words[1:]
        name = re.sub(r"\.(exe|cmd)$", "", name)
        if name in SHELLS or name == "eval":
            script = " ".join(rest) if name == "eval" else next(
                (rest[i + 1] for i, w in enumerate(rest[:-1]) if re.match(r"-[a-z]*c$", w)), "")
            found = stop_point(script, config, production, on_branch, depth + 1) if script and depth < 3 else None
        else:
            found = classify([name] + rest, config, production, on_branch)
        if found and found[0] in wanted:
            return found
    return None


def classify(words, config, production, on_branch):
    name, rest = words[0], words[1:]
    if name == "git":
        while rest and rest[0].startswith("-"):
            rest = rest[2:] if rest[0] in ("-C", "-c", "--git-dir", "--work-tree", "--namespace") else rest[1:]
        if rest[:1] != ["push"]:
            return None
        flags = [w for w in rest[1:] if w.startswith("-")]
        plain_words, skip = [], False
        for word in rest[1:]:
            if skip:
                skip = False
            elif word in ("-o", "--push-option", "--repo", "--receive-pack", "--exec"):
                skip = True
            elif not word.startswith("-"):
                plain_words.append(word)
        refs = plain_words[1:]
        if any(re.match(r"--(force|mirror|delete|prune)|-[a-z]*[fd]", f) for f in flags) or any(r[:1] in "+:" for r in refs):
            return "force-push", "this push can overwrite or delete work on the remote"
        targets = [r.rsplit(":", 1)[-1] for r in refs]
        if any(f in ("--tags", "--follow-tags") for f in flags) or "tag" in refs \
                or any(t.startswith("refs/tags/") or re.match(r"v?\d+\.\d+", t) for t in targets):
            return "release", "this pushes a version tag"
        targets = [on_branch if t in ("HEAD", "@") else re.sub(r"^refs/heads/", "", t) for t in targets] or [on_branch]
        if production and (production in targets or "--all" in flags):
            return "merge", f"this pushes directly to the production branch '{production}'"
        return None
    if name == "gh":
        while rest and rest[0].startswith("-"):
            rest = rest[2:] if rest[0] in ("-R", "--repo") else rest[1:]
        if rest[:2] == ["pr", "merge"]:
            return "merge", "this merges a pull request"
        if rest[:2] == ["release", "create"]:
            return "release", "this publishes a release"
        if rest[:1] == ["api"] and any(re.search(r"/(pulls/\d+/merge|merges)$", w) for w in rest) \
                or rest[:1] == ["api"] and any("mergePullRequest" in w for w in rest):
            return "merge", "this merges through GitHub's API"
        return None
    if (name in ("npm", "pnpm", "yarn", "cargo") and "publish" in rest[:3] and "--dry-run" not in rest) \
            or [name] + rest[:1] in (["twine", "upload"], ["gem", "push"]):
        return "release", "this publishes a package"
    for pattern in DEPLOY + config["deploy_commands"]:
        wanted = pattern.split()
        if wanted and os.path.basename(wanted[0]) == name and all(w in rest for w in wanted[1:]):
            return "deploy", f"this looks like a deployment ({pattern})"
    return None


def do_hook():
    """Claude Code runs this before a shell command. No output means: go on as usual."""
    try:
        data = json.loads(sys.stdin.buffer.read().decode("utf-8", "replace"))  # not the code page of Windows
        command = data.get("tool_input", {}).get("command", "")
        config = load_config()
        if config["mode"] == "off" or not command:
            return 0
        found = stop_point(command, config, production_branch(), run("git", "branch", "--show-current")[1].strip())
    except (ValueError, AttributeError, NotChecked) as error:
        # Exit 1 shows the message and does not stop the command.
        print(f"[acp.guard] NOT CHECKED: {error}", file=sys.stderr)
        return 1
    if found:
        point, reason = found
        advice = " Run 'bash agent/scripts/acp.guard.sh merge' first and show its answer." if point == "merge" else ""
        print(json.dumps({"hookSpecificOutput": {"hookEventName": "PreToolUse", "permissionDecision": "ask",
              "permissionDecisionReason": f"ACP stop point '{point}': {reason}. A person decides.{advice}"}}))
    return 0


def change_hook(add, apply):
    try:
        with open(SETTINGS, encoding="utf-8") as handle:
            text = handle.read()
        settings = json.loads(text)
        if not isinstance(settings, dict):
            raise ValueError("not a JSON object")
    except FileNotFoundError:
        text, settings = "", {}
    except ValueError as error:
        print(f"[acp.guard] {SETTINGS} is not valid JSON ({error}); nothing was changed", file=sys.stderr)
        return 2
    hooks = settings.get("hooks", {})
    entries = hooks.get("PreToolUse", []) if isinstance(hooks, dict) else None
    if not isinstance(entries, list) or not all(isinstance(e, dict) for e in entries):
        print(f"[acp.guard] {SETTINGS}: hooks have an unexpected form; nothing was changed", file=sys.stderr)
        return 2
    ours = [e for e in entries if any("acp.guard.sh" in str(h.get("command", "")) for h in e.get("hooks", []) if isinstance(h, dict))]
    if bool(ours) == add:
        print("The hook is already there." if add else "The hook is not there.")
        return 0
    entry = {"matcher": "Bash|PowerShell", "hooks": [
        {"type": "command", "command": 'bash "$CLAUDE_PROJECT_DIR/agent/scripts/acp.guard.sh" hook', "timeout": 20}]}
    if add:
        settings.setdefault("hooks", {}).setdefault("PreToolUse", []).append(entry)
    else:
        for one in ours:
            one["hooks"] = [h for h in one["hooks"] if "acp.guard.sh" not in str(h.get("command", ""))]
        hooks["PreToolUse"] = [e for e in entries if e not in ours or e["hooks"]]
        if not hooks["PreToolUse"]:
            del hooks["PreToolUse"]
        if not hooks:
            del settings["hooks"]
    print(f"{SETTINGS}: {'add' if add else 'take out'} this entry under hooks, PreToolUse. Everything else stays:")
    print(json.dumps(entry if add else ours, indent=2))
    if not apply:
        print("Nothing was changed. Run again with --apply to do it.")
        return 0
    os.makedirs(os.path.dirname(SETTINGS), exist_ok=True)
    with open(SETTINGS, "w", encoding="utf-8", newline="\n") as handle:
        handle.write(json.dumps(settings, indent=2, ensure_ascii=False) + "\n")
    print("Done. Restart Claude Code, or check it there with /hooks.")
    return 0


def main():
    for stream in (sys.stdout, sys.stderr):
        if hasattr(stream, "reconfigure"):
            stream.reconfigure(encoding="utf-8", newline="\n")
    parser = argparse.ArgumentParser(prog="acp.guard.sh", description="Checks before a merge, release or deploy.")
    sub = parser.add_subparsers(dest="action", required=True)
    for action, function in (("merge", do_merge), ("review", do_review), ("proof", do_proof), ("tested", do_tested)):
        one = sub.add_parser(action)
        one.add_argument("--strict", action="store_true", help="use the real exit code, also in mode warn")
        one.set_defaults(check=function)
        if action in ("merge", "review"):
            one.add_argument("pr", nargs="?", default="", help="number; default: the one of this branch")
        if action == "proof":
            one.add_argument("--base", default="", help="commit or branch to compare with")
            kind = one.add_mutually_exclusive_group()
            kind.add_argument("--fix", action="store_true", help="this is a bug fix")
            kind.add_argument("--feature", action="store_true", help="this is not a bug fix")
    sub.add_parser("hook")
    for action in ("install-hook", "remove-hook"):
        sub.add_parser(action).add_argument("--apply", action="store_true")
    args = parser.parse_args()
    if args.action == "hook":
        return do_hook()
    if args.action.endswith("-hook"):
        return change_hook(args.action == "install-hook", args.apply)

    mode = "block"  # when the settings cannot be read, do not fall back to something milder
    try:
        config = load_config()
        if args.action == "proof":
            config = proof_settings(args, config)
        mode = config["mode"]
        if mode == "off":
            answer, lines = UNCHECKED, ["guards are switched off"]
        else:
            answer, lines = args.check(args, config)
    except NotChecked as error:
        answer, lines = UNCHECKED, [str(error)]
    except Exception as error:  # a fault in the guard says nothing about the change
        answer, lines = UNCHECKED, [f"the guard failed: {type(error).__name__}: {error}"]
    for line in lines:
        print(f"  {line}")
    code = {PASSED: 0, BLOCKED: 1, UNCHECKED: 2}[answer]
    soft = code and mode != "block" and not args.strict
    print(f"[acp.guard] {args.action}: {answer}" + (f" (mode {mode}: a warning only)" if soft else ""))
    return 0 if soft else code


if __name__ == "__main__":
    sys.exit(main())
