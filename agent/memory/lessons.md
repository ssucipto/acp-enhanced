# Correction Log — Filtered by task_type before loading
# Populated automatically when developer says "log it" or "wrong, log this"
# Max 5 entries loaded per session, filtered to current task_type + priority:high
#
# Optional fields added in v6.8.0:

- date: 2026-12-28
  task_type: all
  trigger: backup
  mistake: "Each history rewrite and project update left its own backups, mirrors, clones and scratch copies (about 2.8 GB, 25+ git copies outside the project); none were ever removed"
  correction: "When a backup or throwaway clone is made, plan its removal in the same task: remove it once the change is verified and the owner agrees, keep at most the newest, and keep local-only files inside the project folder"
  priority: high

- date: 2026-12-27
  task_type: shell-script
  trigger: shell-script
  mistake: "--global install was broken, because its tests wrote the global record by hand and never installed anything"
  correction: "Test every mode of a command from beginning to end with the real commands: install, look, change, update, remove. Check that nothing outside changed"
  priority: high

- date: 2026-12-27
  task_type: code-review
  trigger: code-review
  mistake: "Findings of the own scanner were listed as style points for several releases; six were false, and showed that it stopped reading files partway"
  correction: "Check a sample of every kind of finding against the code before calling it minor. A false alarm is a defect of the tool"
  priority: high

- date: 2026-12-27
  task_type: code-review
  trigger: code-review
  mistake: "A scan of files it has no rules for ended with 'No findings', which reads as 'checked and clean'"
  correction: "A check must name what it did not look at, with numbers. Test it with a folder that contains only unsupported files"
  priority: high

- date: 2026-12-27
  task_type: testing
  trigger: testing
  mistake: "A check could never warn because it read a field from the wrong place, and its test only asserted that the result is a list"
  correction: "Test every check with one input that must be reported and one that must not. When a scan of a real project reports nothing, count what it matched before calling it clean"
  priority: high

- date: 2026-08-29
  task_type: audit-run
  mistake: "M94 v1.1 next_steps still said do not force-push / do not move v6.38.0 while the rewrite requires git push --force origin --tags, so an agent could skip tags and leave IP_REGISTER in history."
  correction: "History rewrite retargets existing tag names to new SHAs. Skipping --tags is not hygiene; inventing v6.38.1 is not a substitute. Phrase includes tags: yes."
  priority: high
  trigger: audit-137

- date: 2026-08-29
  task_type: progress-update
  mistake: "Marked task-369 completed after gh pr create failed, so M92 looked 7/7 done while F-124-02 was still pending."
  correction: "Never stamp a PR/release-ops task completed without the artifact (open or merged PR). Deferral belongs in sessions.md; the task stays not_started and the carryover stays pending."
  priority: high
  trigger: audit-134

- date: 2026-08-29
  task_type: scripts
  mistake: "acp.exec-host-ssh.sh --dry-run with empty HOST used HOST:-windows and exited 0, so missing host looked like a successful windows plan."
  correction: "Empty host selection must fail-closed (FG-7). --dry-run requires --host or ACP_EXEC_HOST. Never default to windows or github."
  priority: high
  trigger: audit-131

- date: 2026-08-28
  task_type: audit-run
  mistake: "Treating force-push develop mainline tags: yes (M87) as consent for M88 history rewrite, and using directory --invert-paths which drops KEEP templates from every tag."
  correction: "M88 requires the exact phrase force-push instance-docs develop mainline tags: yes. Invert PURGE paths only via --paths-from-file. CB-3b git init + identity tag before validate. Never filter-repo in the daily worktree."
  priority: high
  trigger: audit-123

- date: 2026-08-27
  task_type: audit-run
  mistake: "M87 CB-4 used git clone of a local mirror without --no-local, hardcoded git@github.com origin, skipped D10 hashes, and left a consumer FS path plus dual rewrite clones."
  correction: "Clone rewrite with --no-local. Restore origin from daily git remote get-url. Canonical push clone is /tmp/acp-rewrite only. Restamp integrity-manifest after any tracked script edit. Do not treat readiness wording as force-push consent."
  priority: high
  trigger: audit-121

- date: 2026-08-27
  task_type: milestone-planning
  mistake: "After audit-119, M87 still allowed 322/324 to start with no worktree backup, and CB-4 mirrored GitHub instead of this clone (missing untracked audits). CB-1 required age which is not installed."
  correction: "Start with 333 rsync + 334 local --mirror from $(pwd) + 323 gpg. Never treat origin as the only backup. Probe age||gpg before encrypt."
  priority: high
  trigger: audit-120

- date: 2026-08-27
  task_type: milestone-planning
  mistake: "M87 first plan said git rm of reports/feedback without --cached, used reports/* (misses nested files), omitted tag rewrite, and pointed install gitignore at bootstrap.sh."
  correction: "Use design cookbook CB-1..CB-6. git rm --cached only. Gitignore ** with keeper exceptions. filter-repo on a throwaway clone; force-push develop, mainline, and tags only after the exact phrase. Install gitignore lives in acp.install.sh."
  priority: high
  trigger: audit-119

- date: 2026-08-27
  task_type: milestone-planning
  mistake: "audit-118 recommended keeping Class A protocol audits tracked on develop/mainline; that still publishes session internals on a public clone and is hard to police."
  correction: "ADR-27: this public repo must contain zero agent/reports and agent/feedback bodies (keepers only). Local writers stay. Encrypted pack for machine moves. History rewrite + operator-confirmed force-push of develop and mainline is required before calling F-118-01..03 fixed. Do not follow the Class A/B git split."
  priority: high
  trigger: acp-plan-m87

- date: 2026-08-27
  task_type: audit-run
  mistake: "D9 'track all reports/feedback' plus M86 port-inbox practice published consumer product specs, $HOME paths, and CodeRabbit org billing JSON onto develop and mainline."
  correction: "Superseded by ADR-27 for this public repo: do not keep Class A audits in git either. Gitignore reports/feedback; ledger finding IDs in audit-carryovers.md + CHANGELOG. Scrub vendor raw JSON before any git add (M82)."
  priority: high
  trigger: audit-118

- date: 2026-08-14
  task_type: bash-script-refactor
  mistake: "Guards certified correlates (node_modules dir exists, status-string agreement, finding_id-only ledger grep) instead of the invariants they were named for — fabricating findings or retracting real carryovers."
  correction: "Assert the invariant, not a proxy. For review-scan: resolve packages for real, match lexical commands not comments, cover all ledger schemas on absence claims. Pattern: agent/patterns/local.rule-verification-discipline.md. New rules require a true-positive fixture."
  priority: high
  trigger: feedback-008

- date: 2026-08-14
  task_type: audit-run
  mistake: "consumer-project upstream-port-guide treated acp-core manifest command-file count (67 vs 75) as proof six commands were missing upstream — integrity/review/sync/etc. were already byte-identical in ACP Enhanced."
  correction: "When auditing fork→upstream ports, compare the working trees (existence + SHA/Version), not package manifest inventory alone. Manifest deltas include local-only packages and can invent false 'unreported' ports. Correct portable gaps were /acp-ci, /acp-pr, upgrade-guard, and cross-cutting false-green rules."
  priority: high
  trigger: consumer-project-port-audit

- date: 2026-07-24
  task_type: audit-run
  mistake: "M81 plan used 'Supersedes (partially) ADR-19' and speculative --pr/API import + invented carryover fields before a real findings fixture existed — would reopen a DO-NOT-re-open ADR and repeat F-098-04 speculative-vendor shortcuts."
  correction: "Narrowing an adoption gate is an ADR carve-out (ADR-21 pattern), never a supersede/reopen of a DO-NOT-re-open decision. Integration parsers must be fixture-first from sanitized live exports; match live carryover ledger shape; read recurring_tasks as the single command: string they actually are."
  priority: high
  trigger: plan-amend

- date: 2026-07-23
  task_type: audit-run
  mistake: "M78 closure (audit-098) declared '8 pre-existing E2E failures, zero regression' based on a FILE-LEVEL baseline comparison. audit-099 found this masked 2 NEW assertion-level failures I introduced: the v6.28.0 bump missed agent/progress.yaml's own version: field, so cross-file version checks in tests/acp.e2e-workflow + tests/acp.security failed — but the FILES were already failing at baseline for other reasons, so the file-level count stayed 8 and hid my regression. acp-validate.ts also passed because it never checks progress.yaml version."
  correction: "Regression comparison after a change MUST be assertion-level, not file-level — a test file already failing can silently absorb a new regression. When bumping a version, enumerate EVERY version-bearing field including agent/progress.yaml project.version (not just the acp-validate-checked set identity/AGENTS/CLAUDE/CHANGELOG/package), and close the loop by running the cross-file E2E version checks, not only acp-validate.ts. When a validator misses a real inconsistency an E2E catches, fix the validator too (add the missed field) so the gap can't recur."
  priority: high

- date: 2026-06-15
  task_type: all
  mistake: "Autonomous mode (M61) took 4 shortcuts: route-172 tests were only return-type checks (not behavioral), tsc --noEmit never ran, Layer 1 token budget unverified, A3.5 full test suite never ran"
  correction: "After audit completion: always run the milestone sweep checklist literally — file existence check is not a substitute for running the test suite. Always write behavioral tests for filter/slice/cap functions, not just type checks. Always run tsc --noEmit on any TypeScript change. Always verify stated budget constraints with actual byte counts."
  priority: high

- date: 2026-06-15
  task_type: all
  mistake: "Autonomous mode (M61) took 6 additional shortcuts: (1) progress.yaml had no recent_work entry for M61+audit-075 completion — the session wasn't recorded in tracking; (2) next_steps stayed stale pointing to M61 instead of M62; (3) milestone-61 doc kept the original planning version v6.16.0 in success criteria instead of the actual shipped v6.20.9; (4) milestone verification gate (npm audit / Windows CI / secret scan) was never explicitly documented — tasks said 'done' but the gate checklist was blank; (5) .gitignore had a blanket `reports/` glob that also matched `agent/reports/`, forcing `-f` on every audit report commit; (6) .ts/.json files had no LF enforcement in .gitattributes despite being cross-platform build artifacts (tsc, vitest, npm)"
  correction: "Always write a recent_work entry in progress.yaml for every milestone completion and audit — they are the primary tracking record. Always update next_steps to reflect the next milestone, not the one just done. Always update the milestone doc's target version in the success criteria block to match the actual shipped version. Always replace 'TBD' verification gate checklists with actual pass/fail/⏳ results — don't leave them blank. If a .gitignore pattern blocks files that command docs say should be committed, whitelist the path explicitly. Add .ts and .json to .gitattributes LF enforcement when setting up TypeScript tooling."
  priority: high

- date: 2026-06-15
  task_type: all
  mistake: "Autonomous mode (M61) took 5 more shortcuts in Round 3: (1) None of the 7 version bumps (v6.20.3–v6.20.9) had git tags created — `git tag --list` was empty; (2) progress.yaml M61 master entry still used planning version v6.16.0 instead of shipped v6.20.9; (3) sessions.md M61 entry was frozen after Round 1, missing Round 2 fixes; (4) CHANGELOG v6.20.9 was frozen after Round 1, missing Round 2+3 fixes; (5) M62 target version mismatch — milestone doc/progress.yaml said v6.17.0 but next_steps said v6.21.0"
  correction: "Always create an annotated git tag as part of every version bump — it is the primary artifact connecting CHANGELOG to commit. If missed, create retroactive tags immediately. Keep progress.yaml master entries synced to actual shipped versions, not planning estimates. Expand sessions.md key_fact when post-entry fixes occur. Extend CHANGELOG entries for post-bump commits — do not leave them frozen. Ensure milestone doc, progress.yaml, and next_steps all agree on target version."
  priority: high
#   status: active       # Default if absent. active = load normally
#   status: archived     # Archived lessons are skipped by getFilteredLessons()
#   superseded_by: "constraints.yml:key"  # Reference to what now encodes this knowledge

- date: 2026-06-15
  scope: backend-bash
  task_type: audit
  lesson: |
    Taint-flow heuristics that only match direct sink calls (e.g. redirect(req.query))
    miss indirect flows (target = req.query.url; redirect(target)). Always add
    file-level fallbacks with sanitization negation (ALLOWED, path.resolve, isAllowedWebhook).
    Also: IG-49 file-level env+fetch heuristic must skip files with URL validation helpers.
  priority: high

- date: 2026-06-15
  scope: cross-cutting
  task_type: audit
  lesson: |
    When auditing a framework that splits tracked framework-data from
    gitignored instance-data, ALWAYS cross-check .gitignore (or run
    git check-ignore) before reporting a file as "missing". Audit-065
    flagged decisions.md and reports 052-064 as critical structural gaps;
    both are gitignored instance data (agent/.gitignore:5,34) that auto-create
    on first use. Second rule: ALWAYS open the source files you cite as code
    pointers — audit-065 cited acp-dispatch.ts:191 and package.json without
    reading them, missing a routing.yml data-loss bug (updateRoutingYml full
    overwrite) and an orphaned CI validator. A pointer without a read is a guess.
  priority: high

- date: 2026-06-07
  scope: backend-bash
  task_type: ci-cd-setup
  lesson: |
    YAML parser EXIT traps delete AST_FILE in subshells. Both
    init_ast() and the script-footer set 'trap cleanup_ast EXIT'.
    When yaml_query/yaml_set ran inside $(...) subshells, the
    subshell inherited the EXIT trap. On subshell exit, cleanup_ast
    deleted AST_FILE — in the parent process. All subsequent YAML
    operations failed with "No such file or directory". Fix: remove
    ALL EXIT traps. Cleanup happens in init_ast() before each new
    yaml_parse call. The final temp file leak is acceptable (OS
    cleans /tmp/). This was macOS-specific (bash subshell trap
    inheritance differs from GNU bash on Linux).
  priority: high

- date: 2026-06-07
  scope: testing
  task_type: ci-cd-setup
  lesson: |
    Shared fixture directories cause parallel E2E race conditions.
    Tests writing to tests/fixtures/* subdirs corrupt each other's
    data when run in parallel. Fix: use mktemp -d per test run,
    not hardcoded paths. Four tests had this issue.
  priority: high

- date: 2026-06-07
  scope: testing
  task_type: ci-cd-setup
  lesson: |
    $$ (parent PID) is NOT unique across parallel workers. All
    workers share the same parent PID. Tests using
    HOME="/tmp/acp-test-$$-$RANDOM" could collide when $RANDOM
    matched. Fix: use HOME="$(mktemp -d)/test-name" for truly
    unique isolation. Four tests needed this fix.
  priority: high

- date: 2026-06-07
  scope: testing
  task_type: ci-cd-setup
  lesson: |
    Generated files (manifest.yaml, node_modules/) missing in CI
    cause test failures. Add CI setup steps to generate them
    (cp template → manifest, npm install) before running E2E.
  priority: normal

- date: 2026-06-15
  scope: code-integrity
  task_type: audit-run
  lesson: "Audit-070 proved /acp-integrity v1.0 gives false assurance (~18/55 rules implemented, entropy scanner crashes on findings). Ship M64 gateway truth/test before M58 v2.0 semantic analysis — Phase 2 on an untested v1 gateway compounds false confidence."
  priority: high
  source: session-key-fact

# Restored 2026-07-28 (audit-108): this entry had lost its `- date:` header and
# was merged into the audit-070 lesson above, where YAML last-wins silently
# shadowed that lesson. Date inherited from the block it was merged into.
- date: 2026-06-15
  task_type: version-bump
  scope: cross-cutting
  lesson: |
    Version bumps MUST update 8 files: AGENT.md, identity.yml, package.yaml,
    progress.yaml, CHANGELOG.md, README.md, PRD-MAIN.md, IP_REGISTER.md. No
    automated consistency check existed — 3 stale files found at 6.8.2 post-M48.
    Fix: added Step 2c Version Consistency Check to acp.validate.md v2.3.0.
    Hard requirements (AGENT, identity, package) fail on mismatch. Soft
    requirements (README, CHANGELOG, PRD, IP_REGISTER) warn. Rule: always
    run /acp-validate after version bumps.
  priority: high
  status: active

- date: 2026-05-09
  task_type: all
  status: archived
  superseded_by: "constraints.yml:context_overflow_commit_first"
  mistake: >
    Multiple sessions of knowledge (audit reports, ADRs, bug fix docs, patterns) were
    permanently lost when context window overflow terminated sessions before /acp-commit
    could be run. The consumer-project project (feedback-001) lost 3 sessions of work:
    audit-40 (14 findings), audit-41 (19 findings), 6 ADRs, 8 patterns, and a Firestore
    index bug fix. Retroactive reconstruction took a full additional session with permanent
    nuance loss. Root cause: /acp-commit was framed as a passive end-of-session act, with
    no proactive triggers for mid-session knowledge events.
  correction: >
    ACP commits must be PROACTIVE, not reactive. Write session entries, lessons, and
    patterns at the moment of discovery — not at session end. Specific triggers:
      1. After every audit report is created → write session entry + lessons to .md files
      2. After every git commit with >5 files → treat as phase boundary → write session entry
      3. When a correction is given → write lesson IMMEDIATELY, acknowledge in response
      4. When a new pattern emerges → append to patterns.md before continuing
      5. When context window approaches capacity → write all pending ACP entries FIRST
    The /acp-commit command should be used to FINALIZE a session that already has most
    of its entries written, not as the sole moment of capture.
    Updated files: AGENTS.md + CLAUDE.md (Mid-Session Commit Triggers table + Step 4
    gap-check), constraints.yml (6 new knowledge-preservation rules),
    acp.commit.md v1.1.0. See audit-008 for full analysis.
  priority: high

- date: 2026-05-05
  task_type: upstream-sync
  mistake: >
    When writing task-155 (upstream feature parity matrix), the initial Implementation
    section only referenced the upstream CHANGELOG as the source of truth. This risks
    the executing agent assigning HAVE/PARTIAL/PORT/DEFER from high-level CHANGELOG
    summaries instead of reading actual command docs, script code, and milestone files.
    For macOS compat (task-156), the original step said "does it use bash 4+ features?"
    without mandating that the agent read and cite the actual script source.
  correction: >
    For any upstream sync task: read actual upstream source files first — in priority
    order: AGENT.md → agent/commands/*.md → agent/scripts/*.sh → agent/milestones/*.md
    → sampled agent/tasks/ → agent/design/*.md — then use CHANGELOG only as a
    cross-reference for version numbers. For macOS compat checks: read the actual script
    source and cite the specific bash 4+ construct (mapfile, readarray, declare -A, etc.)
    by line — never guess from feature names. See agent/skills/upstream-sync.md for
    the full encoded methodology.
  priority: high

- date: 2026-05-01
  task_type: command-doc-writing
  mistake: >
    When creating command files from command.template.md, the @{namespace}-{command-name}
    placeholder in the pretend-context line (line 4) was never replaced with the actual
    command name in 9 command files (acp.plan, acp.proceed, acp.package-create, etc.).
    The main directive line (line 3) was correctly filled in, but not line 4.
  correction: >
    When authoring or reviewing a command file, check BOTH line 3 (main directive)
    AND line 4 (pretend-context) for template placeholders. Both must have the actual
    command name (e.g. @acp.plan), not @{namespace}-{command-name}.
  priority: high

- date: 2026-05-01
  task_type: shell-scripting
  mistake: >
    M19 fixed yaml_get API misuse in acp.preferences.sh (read path) but did NOT fix
    set_preference() write path — it still writes flat-dot keys (e.g. "  plan.draft.create_mode: val")
    which yaml_get cannot traverse. Also, the production preference files (acp.default.yaml,
    preset files) were left in flat-dot format; only test fixtures were migrated to nested YAML.
  correction: >
    Added _flat_dot_get() fallback to get_preference, get_preference_source, and
    get_preference_with_preset so BOTH flat-dot and nested YAML preference files work.
    Future task (M20 candidate): rewrite set_preference() to write nested YAML so
    round-trip set→get works with yaml_get alone.
  priority: high

- date: 2026-05-01
  task_type: shell-scripting
  mistake: >
    When fixing yaml_query → yaml_get in acp.preferences.sh (M19), only migrated
    test FIXTURE files to nested YAML. Did not migrate production preference files
    in agent/preferences/ (acp.default.yaml and 3 preset files). Both must be in sync.
  correction: >
    Always update BOTH test fixtures AND production data files when changing YAML format
    expectations. Production pref files are at agent/preferences/<ns>.*.yaml — check them
    every time the yaml_get path traversal semantics change.
  priority: high

- date: 2026-05-01
  task_type: command-doc-writing
  mistake: >
    The agent/skills/commands.md canonical pattern used "@acp-foo" (dash) instead of
    "@acp.foo" (dot) in the directive block example — the wrong separator for the ACP
    dot-notation command naming convention.
  correction: >
    Commands always use dot notation: @namespace.command-name. Dash is never used
    between namespace and command name. Verified correct: @acp.init, @acp.proceed, etc.
    Skill file now corrected; check this whenever reading the commands skill.
    See agent/patterns/local.command-naming-convention.md for the full reference.
  priority: high

- date: 2026-05-01
  task_type: e2e-test-write
  mistake: >
    37 out of 52 commands have no E2E test file. The constraint says every command
    needs an E2E test. Many are pure-LLM commands with no script binding (so
    automated testing is hard), but 8 commands with real script bindings
    (package-create, package-install, package-publish, package-validate,
    preferences-create/set/show/validate) also lack E2E coverage.
  correction: >
    When creating a command that has a Scripts: binding, immediately create an
    e2e/<command-name>.test.sh as part of the same task. Pure-LLM commands
    (Scripts: None) should at minimum have a smoke test that checks the command
    doc is well-formed and the directive header is correct.
  priority: normal

- date: 2026-05-11
  task_type: command-doc-update
  mistake: >
    During M39 acp-commit, routes 014-017 were force-added to git before their
    `completed:` field was stamped. The stamp step in /acp-commit auto-stamps
    routing task files, but the git add had already captured the unstamped state.
    Routes 018-021 (M40) were correctly stamped before commit.
  correction: >
    Always stamp `completed: [date]` in all route files BEFORE running `git add`.
    The correct order: (1) fill in `completed:` in each route-NNN.md, (2) git add -f,
    (3) git commit. Never add route files to staging before stamps are applied.
    Verify with: grep "^completed:" agent/routing/tasks/route-*.md before committing.
  priority: high

- date: 2026-05-11
  task_type: command-doc-update
  mistake: >
    When implementing acp.audit.md v1.1.0 --pre-impl mode (route-019), the
    "Phase Summary" table (finding counts per phase) was omitted from the report
    format template in Step 3b. The route-019 acceptance criteria explicitly required
    "--pre-impl report format adds 'Phase Summary' table (finding counts per phase)".
    This was only caught by the pre-push audit (#12).
  correction: >
    When implementing a command doc that specifies a report format, read ALL
    acceptance criteria line-by-line and verify each table/section mentioned is
    present in the implementation before closing the route. For --pre-impl mode:
    Phase Summary table must appear after Phase 4 and before Readiness Verdict.
  priority: normal

- date: 2026-05-11
  task_type: command-doc-update
  mistake: >
    acp.visualize.md was added to agent/commands/ but no corresponding
    .github/prompts/acp-visualize.prompt.md or .opencode/commands/acp-visualize.md
    was created. The command was therefore invisible to VS Code Copilot and opencode
    users. Caught during audit-013 milestone completion check.
  correction: >
    Every new command doc in agent/commands/*.md MUST have matching wrapper files in
    all four surfaces: .github/prompts/acp-{name}.prompt.md, .opencode/commands/acp-{name}.md,
    .cursor/commands/acp-{name}.md, .claude/commands/acp-{name}.md (run acp.cursor-commands-sync.sh
    and acp.claude-commands-sync.sh after edits). git.* commands need cursor + claude only.
    Verify with: npx tsx scripts/acp-validate.ts (parity check).
  priority: high

- date: 2026-07-15
  task_type: memory-write
  mistake: >
    New agent/memory/sessions.md entries were appended near the tail of the file
    (after existing compacted blocks) instead of prepended to the top, as
    acp.commit.md Step 2 requires ("Prepend a YAML entry"). This left the file in
    non-chronological order — a 2026-07-15 entry sat below 2026-06-15 entries —
    and wasn't caught until the next /acp-commit inspected the full file (audit-091
    session). Also surfaced: agent/.gitignore's bare `reports/` rule (not `reports/**`
    + `!agent/reports/`) silently overrides the root .gitignore whitelist — 61 of 88
    audit reports were never version-controlled, undetected because the validator's
    gitignore-conflict check only inspects already-tracked paths, never probes
    addability of new files in protocol directories.
  correction: >
    Always prepend new sessions.md entries immediately after the header comment
    block (top of file), never append near existing entries or compacted blocks.
    Separately: when fixing a gitignore bare-dir bug for one directory, grep the
    WHOLE file for other bare `dir/` rules sitting above a `!whitelist` line —
    they silently block it too (see patterns.md: install-script-gitignore-heredoc-sync,
    extended 2026-07-15 with the agent/.gitignore reports/ instance).
  priority: high

- date: 2026-07-28
  task_type: bug-fix
  mistake: >
    Four bugs shipped in v6.29.2 framework scripts, all found downstream by
    CodeRabbit on a consumer repo's PR (#13) rather than by ACP's own review or
    E2E suites. (1) Eight scanners restored positional args with
    `set -- "${IG_REMAINING_ARGS[@]:-}"`; for an EMPTY array that expands to one
    empty-string argument, not zero, so `$1=""` reached the target loop. Six of
    eight scanners were therefore completely broken when invoked with no path
    argument, exiting 2 with "Error:  not found" — a total-failure bug that 59
    passing review-scan E2E assertions never caught, because every test passed an
    explicit path. (2) SC-15's lockfile-tracking check had `return 0` on BOTH
    branches, making the entire `git ls-files` half dead code: an untracked
    lockfile passed silently. (3) JSON output was assembled with
    `sed 's/},{/},\n{/g'` — BSD sed (macOS before Darwin 25) emits a literal `n`,
    AND on every platform the pattern also matches `},{` occurring inside a
    finding message, injecting a raw newline into a JSON string literal and
    producing invalid JSON. (4) `ig_emit_finding` called `ig_baseline_add_entry`
    BEFORE the inline-suppression check, so findings silenced by an
    `acp-review-ignore` comment still entered a `--write-baseline` baseline;
    deleting the comment later would not re-surface them.
  correction: >
    Never restore positionals with `"${arr[@]:-}"` — guard on
    `${#arr[@]} -gt 0` and use a bare `set --` otherwise. Never assemble or
    reformat JSON with sed; parse it (python3) so delimiter sequences inside
    string values cannot be matched. Order suppression checks BEFORE baseline
    capture — a baseline must record only findings that are still active, or
    suppression becomes permanent and invisible. When a rule has an early
    `return 0` on every branch, the check above it is dead code: assert the
    NEGATIVE case in tests (untracked lockfile MUST fire), not just the positive.
    Above all: every scanner E2E suite must include a no-argument invocation case
    — "runs with default target" is the single most common real-world invocation
    and was untested for all eight scanners.
  priority: high

- date: 2026-07-28
  task_type: memory-write
  scope: cross-cutting
  mistake: >
    Duplicate YAML keys inside a memory entry are invisible to every check the
    repo had. An edit that deletes the FOLLOWING entry's `- date:` header merges
    two entries; `entry.includes("done:")` still passes, the entry count absorbs
    the merge, and YAML last-wins silently shadows the earlier entry's values.
    audit-108 shipped a detector and it immediately found FOUR pre-existing
    corruptions that had survived every prior /acp-validate run: a lessons.md
    entry where the audit-070 "false assurance" lesson was shadowed by a
    version-bump lesson, and three audit-carryovers entries with duplicate stamp
    keys — including one where `fix_applied_date: null` overrode a real date
    while `status: fixed`. Related failure: the first version of the detector
    itself was wrong, splitting entries on `- date:` and false-positiving on
    sessions.md's legitimate `- type: weekly-summary` compaction blocks.
  correction: >
    Treat a duplicate key as a hard failure, never a warning — silent shadowing
    is how memory actually gets lost (this is the second incident after the
    191-key progress.yaml failure). When splitting a YAML list into entries,
    split on ANY list marker (`^- [a-z_]+:`) rather than a known first key: a
    file may legitimately contain more than one entry shape. After appending to
    any memory file, verify the diff shows insertions and ZERO deletions —
    deletions mean a neighbouring entry's header was consumed.
  priority: high

- date: 2026-07-28
  task_type: audit-run
  scope: tooling
  mistake: >
    Scanning the carryover ledger with an unanchored regex
    (`re.search(r'status:\s*(\S+)', block)`) reported two false pending items.
    It matched `status:pending` occurring inside a finding's PROSE — F-099-03's
    own description reads "…remain status:pending — carryover-ledger integrity
    failure" — rather than the entry's `status:` key. Key-anchored parsing
    (`^    status:\s*(\S+)$` with re.M) gives the correct count: 0 pending.
    This is the second false positive of the same class in two audits; the first
    was the duplicate-key validator splitting sessions.md on `- date:` and
    folding legitimate `- type: weekly-summary` blocks into the prior entry.
  correction: >
    When parsing structured YAML-ish memory files, always anchor on the key at
    its exact indentation and never match bare substrings against block text —
    these files quote other entries' field names in their own prose constantly.
    Corollary for verification harnesses: do not wrap greps containing `${...}`
    or `\$` in `eval`, which expands them before grep sees them and produces
    false ❌ results. Four checks in audit-109 failed this way and had to be
    re-verified directly.
  priority: high

- date: 2026-07-28
  task_type: audit-run
  scope: cross-cutting
  mistake: >
    ADR-20 states that `hooks.<phase>[].task_id` MUST resolve to a
    `recurring_tasks[].id` and that "validation (acp-validate) can enforce that
    every hook task_id resolves to a real recurring_task". Nobody ever wrote that
    check, so 3 of 4 pre_commit hooks (pre-commit-integrity-phase1,
    ci-npm-ignore-scripts, post-milestone-sweep) pointed at ids that were never
    created — the hooks silently fired nothing from M62 until audit-110, while
    /acp-validate reported a fully clean run.
  correction: >
    An ADR that DESCRIBES an enforcement mechanism is not enforcement. When an
    ADR says a validator "can" or "will" check something, grep the validator for
    the check before treating the decision as in force; if absent, implement it
    in the same change that discovers the gap. Corollary: a clean validator run
    proves only that the implemented checks passed — it never proves the
    documented invariants hold. Cross-check ADR consequences against code
    periodically.
  priority: high

- date: 2026-07-28
  task_type: bug-fix
  scope: performance
  mistake: >
    Raised the Windows E2E per-test timeout from 180s to 600s to "fix" a suite
    that kept timing out, without first asking why a 72-assertion suite needed
    more than three minutes. It still timed out at 600s. The real cause was that
    gitleaks_active() and dupehound_active() each resolved a ~1.5s preference
    BEFORE the microsecond `command -v` availability check, so every scanner
    invocation on every platform paid ~3s for two questions whose answers could
    not change the outcome when the tools were absent. Reordering gave 18x on a
    single scan and 22x on the suite; the timeout bump was pure symptom-masking
    and would have permanently hidden the defect.
  correction: >
    Never raise a timeout before root-causing what consumes it — a timeout bump
    deletes the only signal you have. Order guard clauses cheapest-first:
    `command -v` before any preference/config/network lookup, and confirm the
    expensive call cannot change the result (here, absent tool => inactive for
    every preference value, so the reorder was provably equivalent — verified
    across all 6 states). Diagnostic: high `sys` time relative to `user` in
    /usr/bin/time -p means process/filesystem churn, not computation — profile
    subprocess calls, not algorithms. Finally, correctness gates cannot see
    performance regressions: the corpus scored 100%/100% throughout while the
    scanner was 18x slower than necessary. Add a wall-clock assertion if speed
    matters.
  priority: high

- date: 2026-07-28
  task_type: audit-run
  scope: tooling
  mistake: >
    Filed carryover A-110-06 claiming acp.review-scan.sh sources
    acp.coderabbit.sh without using it. It never sourced it. `grep -l
    acp.coderabbit.sh` matched line 485 — a CASE PATTERN inside
    is_sh_allowlisted()'s SH-01 exclusion list. The scanner sources exactly three
    files. This is the THIRD instance of the same class in three audits: the
    duplicate-key validator splitting sessions.md on `- date:` and folding
    `- type: weekly-summary` blocks into the prior entry; the carryover ledger
    scan matching `status:pending` inside a finding's prose; and now a source
    check matching a case pattern.
  correction: >
    `grep -l <filename>` answers "is this string present", never "is this file
    used". For structural questions use a structural pattern anchored to the
    construct — `^\s*(source|\.)\s+` for imports, `^    status:` for a YAML key
    at its indent, `^- ` for a list item. Before filing any finding whose claim
    is structural ("X sources Y", "X is unused", "N entries pending"), re-verify
    with an anchored pattern and read the matched line in context. A wrong
    finding in the carryover ledger is worse than no finding: it sends the next
    session to fix something that was never broken.
  priority: high

- date: 2026-07-30
  task_type: audit-run
  scope: measurement
  mistake: >
    Recorded single-sample performance measurements as facts in planning
    documents while full E2E sweeps were running on the same machine. Three
    figures were wrong: "get_preference strict 13.8s vs get_preference_or 5.5s"
    (actual 1521ms vs 1545ms — and structurally impossible, since
    get_preference_or is a 5-line wrapper that CALLS get_preference), and
    "coderabbit_active 21.5s" (actual 1439ms, wrong by ~15x, and its claimed
    13.8+5.5 decomposition was invented by the noise — the function
    short-circuits when CodeRabbit is disabled and makes ONE preference call).
    Those numbers propagated into a milestone doc, a carryover ledger entry, and
    two audit reports, and one of them was used to file a carryover as HIGH.
  correction: >
    Any performance figure that enters a planning document, carryover, or report
    must be a mean over >=5 runs on an otherwise idle machine — never a single
    sample, and never taken while other suites are running. Read the function
    before recording its cost: a wrapper cannot be slower than what it wraps, and
    that was disprovable from five lines of source. Prefer load-independent
    metrics where they exist — the ~900-fork count survived scrutiny unchanged
    while every timing around it drifted, because a count cannot be skewed by
    machine load. When correcting a propagated figure, fix every document it
    reached and annotate the original rather than silently rewriting it.
  priority: high

- date: 2026-07-31
  task_type: memory-write
  scope: tooling
  mistake: >
    Used python `t.replace(old, new, 1)` to amend the M85 notes block in
    progress.yaml across two separate turns without asserting the anchor matched.
    Both replacements silently no-opped — the anchor text had already drifted —
    and both times I reported "progress.yaml notes updated" to the user. The
    stale text (coderabbit_active 21.5s, get_preference ~2.2s) survived in the
    tracking file while I believed it had been corrected. A third attempt using a
    greedy regex with a lookahead also failed to match, again silently.
  correction: >
    Every scripted edit to a tracked file must assert its anchor matched
    (`assert t.count(old) == 1`) before writing, and must verify the result
    afterwards by grepping for a string unique to the NEW text. `.replace()` and
    `re.sub()` both return the input unchanged when nothing matches, so an
    unasserted edit is indistinguishable from a successful one — and the commit
    message then documents work that did not happen. Prefer a short unique anchor
    over a long multi-line block, since long blocks drift. Never report a file as
    updated without reading back evidence of the new content.
  priority: high

- date: 2026-12-19
  task_type: upstream-sync
  scope: testing
  mistake: >
    Two past E2E test shortcuts silently damaged or masked production integrity:
    (1) e2e/acp.command-docs.test.sh:119 used naive grep -c '@acp\.' without
    excluding '@acp.meta.*', causing a prior author to corrupt 12 valid
    @acp.meta.* markers into '/acp-meta.*' (breaking acp.meta-scan.sh), and
    (2) e2e/acp.integrity.test.sh:122 (B5) ran acp.manifest-hash.sh --generate
    without --output <tmpfile>, overwriting agent/integrity-manifest.yaml right
    before B23 (:258) ran --verify and masking 14 live IG-42 hash mismatches.
  correction: >
    Never mutate tracked repository files inside an E2E test (always pass
    --output "$TMP_FILE" and assert git diff --quiet afterwards), and never
    satisfy an overly broad test regex by corrupting valid protocol syntax —
    fix the test regex first with both positive and negative assertions.
    Similarly, validate wrapper file delegation content across all 4 IDE
    surfaces, not filename existence alone.
  priority: high

- date: 2026-12-19
  task_type: upstream-sync
  scope: validation
  mistake: >
    validateInstallUpdateSafety() (scripts/acp-validate.ts:2301) used
    path.join(process.cwd(), rel) with `if (!existsSync(full)) continue;`, while
    GitHub Actions CI (.github/workflows/ci.yaml:41) and unit tests run from
    `cd scripts` — making the entire M68 install/update safety validator a 100%
    silent 0-file no-op in CI and `bun test`. Meanwhile, acp.install.sh and
    acp.version-update.sh blind-copied self-repo AGENTS.md over consumer
    projects' customized `## Who You Are` section.
  correction: >
    Never use `process.cwd()` for repository-relative paths in
    `scripts/acp-validate.ts`; always resolve against `options.repoRoot ??
    getRepoRoot()`, and always include at least one negative fixture unit test
    proving the validator catches an injected violation when executed from
    `cd scripts`. For `AGENTS.md` updates in consumer repos, preserve the
    consumer's `## Who You Are` section while updating the version banner and
    `## Context Loading Protocol`..EOF.
  priority: high

- date: 2026-12-23
  task_type: bash-script-fix
  trigger: bash-script-create, bash-script-fix
  mistake: >
    acp.package-install.sh aborted on an unset variable but exited 0, and its
    failing test was filed as "known, predates M96" instead of being diagnosed.
  correction: >
    On Bash 3.2, `$?` is 0 inside an EXIT trap after a `set -u` abort. Scripts
    with an EXIT trap need an explicit finished flag. Diagnose a failing test
    before calling it known.
  priority: high

- date: 2026-12-23
  task_type: test-writing
  trigger: e2e-test-create, bash-script-fix, bash-script-create
  mistake: >
    Suites passed on macOS and failed on Linux CI: `\d` in `grep -E` works only
    in BSD grep, and a test hid a tool by dropping its directory from PATH.
  correction: >
    Use [0-9]. Never pair `grep -c` with `|| echo 0` (prints two lines) and do not
    pipe into `grep -q` under pipefail. tests/acp.m96-pipefail.test.sh checks the first two.
  priority: high

- date: 2026-12-23
  task_type: code-review-full
  trigger: code-review-full, code-review-targeted
  mistake: "Ran the CodeRabbit CLI when the developer asked for a CodeRabbit-style review."
  correction: "CodeRabbit-style means the agent's own review (/acp-review --pr-diff). Do not run the CodeRabbit service unless the developer asks for the service itself."
  priority: high

- date: 2026-12-23
  task_type: script-write
  mistake: "A bulk edit script read shell files with newline translation and turned a raw carriage return inside a $'...' string into a newline, so two scanners merged all findings into one line"
  correction: "Open files with newline='' when editing them from Python, write $'\\r' instead of a raw carriage return, and test scanners with two findings, not one"
  priority: high
- date: 2026-12-23
  task_type: test-write
  mistake: "Audit rules were documented and assumed to work; running them against known attack samples showed several detected nothing"
  correction: "Every scripted rule needs a sample it must catch and ordinary text it must ignore"
  priority: high
- date: 2026-12-23
  task_type: script-write
  mistake: "Moved file lists from environment variables to stdin; Git Bash converts the former for Windows Python but not the latter, so two scanners read nothing and reported clean"
  correction: "Pipe path lists through acp_native_paths, print paths with as_posix(), and never put a shell path inside Python source text"
  priority: high
- date: 2026-12-24
  task_type: code-review
  mistake: "Called PR 23 ready after tests passed, without finishing the line-by-line review the user had asked for; the review then found 12 defects, one a regression from the same change"
  correction: "Finish the full-diff review and fix its findings before calling a PR ready, and say plainly which files were not reviewed"
  priority: high
- date: 2026-12-24
  task_type: test-write
  mistake: "The sessions suite backed up ~/.acp/sessions.yaml before every test, so later backups overwrote the first and the real file was replaced by test data"
  correction: "Give every suite a private HOME; never back up and restore real user files. tests/acp.test-quality.test.sh enforces it"
  priority: high
- date: 2026-12-24
  task_type: audit-run
  mistake: "Rated F-155-11 low and deferred it, although it made /acp-ci fail in every other project; tests ran only inside this repository"
  correction: "Before a release, upgrade a real project from the last version and run its commands there; rate findings by their effect on that project"
  priority: high
- date: 2026-12-24
  task_type: bash-script-fix
  mistake: "A regex with a lookahead before a repeated class made the hidden-character scan hang on one long line"
  correction: "Time every scanner on 60,000-character repeated lines; search ordered parts one after another instead of joining them with .*"
  priority: high
- date: 2026-12-24
  task_type: test-run
  mistake: "Waiting loops that used pgrep matched their own command line, never ended, and one later started a second full test run"
  correction: "Wait on a result file, not on pgrep -f with a pattern that the waiting command also contains"
  priority: normal
- date: 2026-12-24
  task_type: test-run
  mistake: "Ran a test that lists tracked files before staging its own new file, so it passed here and failed on GitHub; and called a Windows timeout a slow machine after one good rerun"
  correction: "Stage new files before the final regression; when a suite nears its time limit, count the programs it starts and fix the cause"
  priority: high
- date: 2026-12-24
  task_type: code-review
  mistake: "Helper scripts passed their suites while saving any git@ address failed, because the tests used only simple values"
  correction: "Test every writer with @ & | % # and a backslash, save twice, and combine two options in one command"
  priority: high
- date: 2026-12-24
  task_type: bash-scripting
  mistake: "Used mkdir as a lock and blamed a short timeout when a session was lost, before the failure had been observed"
  correction: "Lock with noclobber (set -C; echo $$ > lockfile), not mkdir; for a race, log who holds the lock and save the file after each writer before changing code"
  priority: high

- date: 2026-12-26
  task_type: bash-scripting
  trigger: bash-scripting
  mistake: "Package file names were turned into Bash variable names after replacing only three characters"
  correction: "Encode every character except letters and digits before using outside text in printf -v or an indirect expansion; both can run commands inside square brackets. Prove such a bug with a current Bash too: the 3.2 of macOS hides it"
  priority: high

- date: 2026-12-27
  task_type: testing
  trigger: testing
  mistake: "Scanners were tested on small samples, so false alarms in ordinary projects (file names, worktrees, sample folders) went unnoticed"
  correction: "Before a release, run the scans on copies of real projects, with their uncommitted files, and explain every finding: the project's own, or a scanner error"
  priority: high
