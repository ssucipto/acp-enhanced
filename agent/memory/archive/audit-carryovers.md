# Closed audit findings, moved here by acp.records.sh archive.
# /acp-carryover-query searches this file too.

carryovers:
  # ── AUDIT-062 FINDINGS — M57 DEEP DIVE (2026-06-08) ─────────────────────────
  - audit_id: 62
    finding_id: F-062-01
    severity: medium
    file: agent/core/constraints.yml
    finding: "Hooks block format diverged from milestone plan — 2 of 3 planned hooks dropped (pre_commit_integrity_phase1, ci_npm_ignore_scripts)"
    description: "Milestone plan specified 3 boolean hooks; implementation uses task_id array binding. Better architecture but missing 2 hooks. Document as ADR."
    fix_target: "Create ADR documenting format change. Add ci_npm_ignore_scripts hook if CI enforces it."
    status: fixed
    fix_applied_date: 2026-06-15
    verified_in_audit: "078"
    escalated_to: null
  - audit_id: 62
    finding_id: F-062-02
    severity: medium
    file: agent/commands/acp.validate.md
    finding: "3 milestone verification checklist items unverified — disabled exclusion, frequency/trigger XOR, executor cross-validation"
    description: "Step 4.5 doesn't exclude disabled tasks. Schema doesn't enforce frequency/trigger mutual exclusivity. No executor validation against taxonomy.yml."
    fix_target: "Add disabled exclusion to Step 4.5. Add XOR constraint to progress.schema.yaml. Add executor cross-check to validate Step 2d."
    status: fixed
    fix_applied_date: 2026-06-15
    verified_in_audit: "078"
    escalated_to: null
  - audit_id: 62
    finding_id: F-062-03
    severity: high
    file: agent/progress.yaml
    finding: "No automated next_due calculation — manual date updates prone to drift and human error"
    description: "After running a recurring task, the developer must manually update last_run and next_due. No auto-increment based on frequency."
    fix_target: "Implement acp.task-complete.sh helper or --complete flag that auto-sets last_run=today and next_due=today+frequency."
    status: fixed
    fix_applied_date: 2026-06-15
    verified_in_audit: "078"
    escalated_to: "M59 post-completion follow-up route (route-188 per audit-073). Automated next_due calculation deferred to M62 route-176 per audit-072 escalation. last_findings_count added (F-062-05)."
  - audit_id: 62
    finding_id: F-062-04
    severity: medium
    file: agent/examples/pre-commit-hook.sh
    finding: "No reference git hook implementation for pre-commit-rule-audit trigger"
    description: "The on-commit trigger has no example .git/hooks/pre-commit script showing how to wire /acp-integrity --fast --ci."
    fix_target: "Create agent/examples/pre-commit-hook.sh with 5-line reference implementation."
    status: fixed
    fix_applied_date: 2026-06-15
    verified_in_audit: "078"
    escalated_to: null
  - audit_id: 62
    finding_id: F-062-05
    severity: medium
    file: agent/progress.yaml
    finding: "No findings-to-task feedback loop — scan results not connected to recurring task status"
    description: "Weekly integrity scan could find same issue for months without automated tracking. No last_findings_count or deferred_findings field."
    fix_target: "Add last_findings_count field to recurring_tasks entries. Defer full findings DB integration to M58."
    status: fixed
    fix_applied_date: 2026-06-15
    verified_in_audit: "078"
    escalated_to: null

  # ── AUDIT-014 FINDINGS — ALL FIXED IN M41 (routes 022–035, v6.7.0) ──────────
  - audit_id: 14
    finding_id: BUG-001
    severity: critical
    file: agent/memory/sessions.md
    finding: Malformed YAML entry missing - date header; corrupts getLastNSessions()
    status: fixed
    fix_applied_date: 2026-05-11
    verified_in_audit: "015"
    escalated_to: null
  - audit_id: 14
    finding_id: BUG-002
    severity: high
    file: scripts/acp-dispatch.ts
    finding: HTTP-Referer hardcoded placeholder — should read from identity.yml
    status: fixed
    fix_applied_date: 2026-05-11
    verified_in_audit: "015"
    escalated_to: null
  - audit_id: 14
    finding_id: BUG-003a
    severity: high
    file: agent/commands/acp.feedback.md
    finding: Missing command doc for /acp-feedback
    status: fixed
    fix_applied_date: 2026-05-11
    verified_in_audit: "015"
    escalated_to: null
  - audit_id: 14
    finding_id: BUG-003b
    severity: high
    file: agent/commands/acp.task.md
    finding: Missing command doc for /acp-task
    status: fixed
    fix_applied_date: 2026-05-11
    verified_in_audit: "015"
    escalated_to: null
  - audit_id: 14
    finding_id: BUG-003c
    severity: high
    file: agent/commands/acp.install.md
    finding: Missing command doc for /acp-install
    status: fixed
    fix_applied_date: 2026-05-11
    verified_in_audit: "015"
    escalated_to: null
  - audit_id: 14
    finding_id: BUG-003d
    severity: high
    file: agent/commands/acp.dispatch.md
    finding: Missing command doc for /acp-dispatch
    status: fixed
    fix_applied_date: 2026-05-11
    verified_in_audit: "015"
    escalated_to: null
  - audit_id: 14
    finding_id: BUG-004
    severity: medium
    file: agent/wiki/domain.yml
    finding: domain.yml commands.count was 58; actual verified count is 63
    status: fixed
    fix_applied_date: 2026-05-11
    verified_in_audit: "015"
    escalated_to: null
  - audit_id: 14
    finding_id: GAP-001
    severity: low
    file: scripts/scripts-package.json
    finding: Duplicate of scripts/package.json — deleted
    status: fixed
    fix_applied_date: 2026-05-11
    verified_in_audit: "015"
    escalated_to: null
  - audit_id: 14
    finding_id: GAP-002
    severity: medium
    file: README.md
    finding: QUICKSTART.md not linked from README — new users cannot find the setup guide
    status: fixed
    fix_applied_date: 2026-05-11
    verified_in_audit: "015"
    escalated_to: null
  - audit_id: 14
    finding_id: GAP-003
    severity: medium
    file: README.md
    finding: git_workflow feature (Step 1b) undiscoverable — not in README or QUICKSTART
    status: fixed
    fix_applied_date: 2026-05-11
    verified_in_audit: "015"
    escalated_to: null
  - audit_id: 14
    finding_id: GAP-004
    severity: medium
    file: scripts/acp-bootstrap.sh
    finding: No pre-commit hook for AGENTS.md→CLAUDE.md sync — manual copies will drift
    status: fixed
    fix_applied_date: 2026-05-11
    verified_in_audit: "015"
    escalated_to: null
  - audit_id: 14
    finding_id: GAP-005
    severity: low
    file: README.md
    finding: No Windows/WSL install path documented
    status: fixed
    fix_applied_date: 2026-05-11
    verified_in_audit: "015"
    escalated_to: null

  # ── AUDIT-015 FINDINGS — OPEN (from external final audit, verified vs v6.7.0) ─
  - audit_id: 15
    finding_id: BUG-003
    severity: high
    file: scripts/acp-dispatch.ts
    finding: updateRoutingYml() called BEFORE API stream (line 208) — stale executor state on failure or SIGINT
    description: >
      If API call fails or SIGINT received, routing.yml shows intended executor/model
      with no work done. Also: SIGINT during streaming loses the ledger row — tokens
      billed but not recorded.
    fix_target: Move updateRoutingYml() to after appendLedger(); add SIGINT handler to flush partial ledger
    status: fixed
    fix_applied_date: 2026-05-11
    verified_in_audit: null
    escalated_to: null
  - audit_id: 15
    finding_id: MEMORY-002
    severity: high
    file: scripts/acp-validate.ts
    finding: acp-validate.ts has no sessions.md YAML structure check
    description: >
      Malformed sessions.md entries go undetected across full milestones.
      BUG-001 was present for one full milestone without detection.
    fix_target: Add validateSessionsMemory() function to no-args validate path
    status: fixed
    fix_applied_date: 2026-05-11
    verified_in_audit: null
    escalated_to: null
  - audit_id: 15
    finding_id: VALIDATE-001
    severity: high
    file: scripts/acp-validate.ts
    finding: No AGENTS.md byte-size check — accidental bloat silently breaks tool auto-load limits
    description: >
      AGENTS.md is 11,043 bytes (safe). But no guard exists. If content from AGENT.md
      (90,368 bytes) is accidentally merged, it silently exceeds tool auto-load limits.
    fix_target: Add validateAgentsMdSize() to acp-validate.ts + agents_md_rules to constraints.yml
    status: fixed
    fix_applied_date: 2026-05-11
    verified_in_audit: null
    escalated_to: null
  - audit_id: 15
    finding_id: ROUTING-001
    severity: high
    file: agent/routing/taxonomy.yml
    finding: 9 common task types missing from taxonomy.yml — dispatch falls back to wrong executor
    description: >
      Missing: wiki-update, memory-write, changelog-update, progress-update, adr-write,
      audit-run, milestone-create, route-create, upstream-parity-check. Sessions data
      confirms these occur regularly across M29–M40.
    fix_target: Add 9 entries to taxonomy.yml with correct executor, context_required, tokens_est, skill
    status: fixed
    fix_applied_date: 2026-05-11
    verified_in_audit: null
    escalated_to: null
  - audit_id: 15
    finding_id: MEMORY-001
    severity: medium
    file: agent/memory/lessons.md
    finding: lessons.md has no expiry/archive mechanism — superseded lessons load on every dispatch call forever
    description: >
      priority:high lessons load for every task type, forever. consumer-project overflow lesson
      is redundant — its fix is codified in constraints.yml as context_overflow_commit_first.
    fix_target: Add status/superseded_by fields; update getFilteredLessons() to skip status:archived
    status: fixed
    fix_applied_date: 2026-05-11
    verified_in_audit: null
    escalated_to: null
  - audit_id: 15
    finding_id: ROUTING-002
    severity: medium
    file: scripts/acp-dispatch.ts
    finding: getSkillFile() has no explicit mapping for 7 of the 9 new task types — silent crosscut fallthrough
    description: After ROUTING-001 taxonomy entries are added, getSkillFile() needs explicit mapping so fallback is intentional.
    fix_target: Add explicit crosscutTypes array in getSkillFile() after ROUTING-001 is done
    status: fixed
    fix_applied_date: 2026-05-11
    verified_in_audit: null
    escalated_to: null
  - audit_id: 15
    finding_id: ROUTING-003
    severity: low
    file: agent/routing/taxonomy.yml
    finding: taxonomy.yml has no parseable last_updated date field; acp-validate.ts staleness check not implemented
    description: config.yml last_verified was added (route-034) but taxonomy.yml header has comment-only date, no YAML field.
    fix_target: 'Add last_updated: field to taxonomy.yml header; add checkStaleness() to acp-validate.ts'
    status: fixed
    fix_applied_date: 2026-05-11
    verified_in_audit: null
    escalated_to: null
  - audit_id: 15
    finding_id: VALIDATE-002
    severity: low
    file: scripts/acp-validate.ts
    finding: Parity check shows count mismatch only — does not show which specific files are missing
    description: At 63 commands, count-only output is unhelpful. Developer must manually diff directories.
    fix_target: Compute symmetric difference in runParityCheck() and print missing filenames
    status: fixed
    fix_applied_date: 2026-05-11
    verified_in_audit: null
    escalated_to: null
  - audit_id: 15
    finding_id: STRUCT-003
    severity: low
    file: scripts/FINAL-REVIEW.md
    finding: FINAL-REVIEW.md has useful UX analysis but is outside agent/ tree — never loaded by context protocol
    fix_target: Move to agent/design/acp-ux-review.md; add to domain.yml design entries
    status: fixed
    fix_applied_date: 2026-05-11
    verified_in_audit: null
    escalated_to: null

  # ── AUDIT-016 FINDINGS ──────────────────────────────────────────────────────
  - audit_id: 16
    finding_id: OBS-001
    severity: low
    file: scripts/acp-validate.ts
    finding: checkStaleness() runs before validateAgentsMdSize() and validateSessionsMemory() in the no-args main block — informational output appears before blocking checks
    description: Cosmetic ordering issue. Users see staleness warnings intermixed before blocking validation results. Low priority but confusing when staleness warns while validate ultimately exits 0.
    fix_target: Move checkStaleness() call to after validateAgentsMdSize() and validateSessionsMemory() in the no-args main block (acp-validate.ts ~line 503-509)
    status: fixed
    fix_applied_date: 2026-05-12
    verified_in_audit: null
    escalated_to: null

  # ── AUDIT-017 FINDINGS ──────────────────────────────────────────────────────
  - audit_id: 17
    finding_id: GAP-001
    severity: high
    file: agent/routing/taxonomy.yml
    finding: task_type shell-scripting used in route-005 and route-011 but not registered in taxonomy.yml — dispatcher falls back to claude-sonnet (most expensive)
    description: Two routes use task_type shell-scripting which has no executor mapping in taxonomy.yml. acp-dispatch.ts falls back to config.yml default_model (claude-sonnet) — 10-20x more expensive than the correct deepseek-v4-flash executor.
    fix_target: Add shell-scripting entry to taxonomy.yml aliasing to bash-script-fix (deepseek-v4-flash, tokens_est 4000), or update route-005 task_type to bash-script-create and route-011 to bash-script-fix
    status: fixed
    fix_applied_date: 2026-05-12
    verified_in_audit: null
    escalated_to: null

  # ── AUDIT-041 FINDINGS (M47 Pre-Implementation) ──────────────────────────────
  - audit_id: 41
    finding_id: GAP-041-04
    severity: low
    file: agent/routing/tasks/route-078.md
    finding: "Feedback-001 F-05 not covered — registry schema lint (require date: and name:; warn on unquoted colons)"
    description: "F-05 from feedback-001 recommends schema-level linting of patterns.md and sessions.md entries beyond YAML syntax validation. route-078 covers YAML parsing but not field-level schema enforcement. Candidate for M48."
    fix_target: "validateMemoryFieldLint() in acp-validate.ts --memory"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-088
    escalated_to: "M48 route-088"
  - audit_id: 41
    finding_id: GAP-041-06
    severity: medium
    file: "[no specific file]"
    finding: "No CHANGELOG update route in M47 — v6.9.0 release needs release notes"
    description: "M47 targets v6.9.0 but no route covers CHANGELOG.md update."
    fix_target: "Add CHANGELOG.md update to M47 completion criteria or create route-085"
    status: fixed
    fix_applied_date: 2026-06-04
    verified_in_audit: null
    escalated_to: null
  - audit_id: 41
    finding_id: GAP-041-07
    severity: medium
    file: "[no specific file]"
    finding: "No E2E test route in M47 — commit auto-sync, repair tools, validation are testable"
    description: "Routes 074-078 produce user-facing features. Industry standard requires tests."
    fix_target: "command-e2e-coverage.yaml registers commit-sync + repair-tools suites"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-088
    escalated_to: "M48 routes 085-086"
  - audit_id: 41
    finding_id: GAP-041-08
    severity: medium
    file: agent/commands/acp.commit.md
    finding: "Atomicity not addressed in commit auto-sync design — multi-file sync lacks transaction boundaries"
    description: "If sync fails mid-operation, partial state possible. Idempotent design mitigates but doesn't prevent."
    fix_target: "acp.atomic-write.sh temp-file + rename helper; wire into pattern-sync/session-sync/commit docs"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-090
    escalated_to: null

  # ── AUDIT-044 FINDINGS — POST-IMPLEMENTATION ENHANCEMENTS ─────────────
  - audit_id: 44
    finding_id: G-044-03
    severity: low
    file: agent/index/acp.core.yaml
    finding: "No index entry for new /acp-design-spec command — reduces contextual discoverability"
    description: "The key-file index system maps commands to design docs. Adding an entry in agent/index/acp.core.yaml lets agents discover the command during acp.plan / acp.design-create / acp.proceed context loading."
    fix_target: "Add acp.design-spec entry to agent/index/acp.core.yaml with weight 0.7, kind: command, applies: acp.design-spec, acp.proceed"
    status: fixed
    fix_applied_date: 2026-06-07
    verified_in_audit: "052"
    escalated_to: null
  - audit_id: 44
    finding_id: G-044-06
    severity: low
    file: agent/wiki/domain.yml
    finding: "No domain.yml entry for design-spec command taxonomy"
    description: "The wiki domain.yml tracks the command taxonomy. New commands should be registered for /acp-wiki-update consistency and cross-reference integrity."
    fix_target: "Add design-spec entry to agent/wiki/domain.yml commands section"
    status: fixed
    fix_applied_date: 2026-06-07
    verified_in_audit: "052"
    escalated_to: null
  - audit_id: 44
    finding_id: G-044-07
    severity: low
    file: README.md
    finding: "No README.md mention of /acp-design-spec — new user-facing command not listed"
    description: "README lists recent enhancements and command categories. M50 adds a significant new command (19-section interface specs, Mermaid diagrams, industry standards) that deserves a mention."
    fix_target: "Add /acp-design-spec to README recent enhancements or command listing section"
    status: fixed
    fix_applied_date: 2026-06-07
    verified_in_audit: "052"
    escalated_to: null
  - audit_id: 44
    finding_id: DEFER-044-01
    severity: low
    file: agent/milestones/milestone-50-design-spec-command.md
    finding: "P3 items deferred without follow-up tracking — Visualizer preset and exemplar"
    description: "Visualizer design-spec document type preset and abbreviated exemplar in agent/examples/ are deferred to later milestone but no carryover or future-milestone task exists."
    fix_target: "Create a follow-up task or add to next milestone's deferred list. Include in M50 session commit deferred: field."
    status: fixed
    fix_applied_date: 2026-06-07
    verified_in_audit: "052"
    escalated_to: null

  # ── AUDIT-045 FINDINGS — BOOTSTRAP INSTALL FAILURE ──────────────────
  - audit_id: 45
    finding_id: BUG-045-01
    severity: critical
    file: scripts/acp-bootstrap.sh
    finding: "Step 7 checks directory existence instead of file count — empty dirs from step 1 cause download skip"
    description: "Step 1 creates empty agent/commands/ and agent/scripts/ directories. Step 7 checks [ -d agent/commands ] && [ -d agent/scripts ] — directory exists (true) even when empty, so the install download is always skipped on fresh installs. Every new user gets 0 command files and 0 script files."
    fix_target: "Replace directory check with file count check using find ... | wc -l pattern (same as pre-flight check at line 89)"
    status: fixed
    fix_applied_date: 2026-06-06
    verified_in_audit: "046"
    escalated_to: null
  - audit_id: 45
    finding_id: BUG-045-02
    severity: high
    file: scripts/acp-bootstrap.sh
    finding: "OpenCode command generation nested inside GENERATE_PROMPTS block — skipped when prompts not generated"
    description: "Step 6b (opencode/cursor command generation) is inside if [ GENERATE_PROMPTS = true ]. GENERATE_OPENCODE defaults to true but is never independently checked. When prompts are skipped, .opencode/commands/ and .cursor/commands/ are never created."
    fix_target: "Extract opencode generation into separate if [ GENERATE_OPENCODE = true ] block independent of GENERATE_PROMPTS"
    status: fixed
    fix_applied_date: 2026-06-06
    verified_in_audit: "046"
    escalated_to: null
  - audit_id: 45
    finding_id: BUG-045-03
    severity: medium
    file: scripts/acp-bootstrap.sh
    finding: "Post-install verification detects failures but exits 0 — no auto-repair or fix command"
    description: "Verification correctly shows 0 files (red X) but bootstrap exits 0 and says Done. User sees failure but gets no remediation path."
    fix_target: "Exit non-zero on verification failure; print remediation command (re-run bootstrap or curl acp.install.sh)"
    status: fixed
    fix_applied_date: 2026-06-06
    verified_in_audit: "065"
    escalated_to: null

  # ── AUDIT-065 FINDINGS — COMPREHENSIVE GAP ANALYSIS 2026-06-15 ──────────────
  - audit_id: 65
    finding_id: CRIT-065-001
    severity: medium  # DOWNGRADED by audit-066: decisions.md is gitignored instance data (.gitignore:34), not missing storage
    file: agent/memory/decisions.md
    finding: "This framework-dev project never ran /acp-decide — its own 57-milestone ADR history is uncaptured (file auto-creates on first use; storage is NOT missing)"
    fix_target: "Run /acp-decide to capture this project's key ADRs; reconstruct 6 from wiki/patterns/commit history. De-prioritized vs code bugs per audit-066."
    status: fixed
    fix_applied_date: 2026-06-15
    # audit-108: was two verified_in_audit keys ("073" then "066 (reclassified)");
    # merged — last-wins meant only the reclassification was ever read.
    verified_in_audit: "073; 066 (reclassified)"
    escalated_to: null
  - audit_id: 65
    finding_id: CRIT-065-002
    severity: critical
    file: GitHub repository settings
    finding: "No branch protection rules on mainline or develop — force-push and direct commits unblocked"
    fix_target: "Deferred — GitHub Free tier (private repo); manual merge discipline on develop→mainline until upgrade or public repo rules. Script acp.branch-protection-setup.sh ready when available. mainline merged from develop 2026-07-15 (v6.27.1)."
    status: fixed
    fix_applied_date: 2026-12-25
    verified_in_audit: github-api-2026-12-25
    note: "mainline requires a pull request and 6 checks, and blocks force-push and deletion"
    escalated_to: null
  - audit_id: 65
    finding_id: CRIT-065-003
    severity: critical
    file: e2e/
    finding: "46 of 71 commands (65%) have no E2E test — core commands /acp-init, /acp-proceed, /acp-plan, /acp-dispatch, /acp-commit, /acp-validate, /acp-audit, /acp-route all untested"
    fix_target: "Add E2E tests in three tiers: Tier 1 (8 core commands), Tier 2 (12 package/project), Tier 3 (16 memory/knowledge)"
    status: fixed
    fix_applied_date: 2026-06-15
    verified_in_audit: "074"
    escalated_to: null
  - audit_id: 65
    finding_id: HIGH-065-004
    severity: high
    file: agent/scripts/ (17 files)
    finding: "17 scripts use bare 'set -e' not 'set -euo pipefail' — unbound variable bugs silently succeed; pipeline failures masked"
    fix_target: "Batch-upgrade acp.install.sh, acp.package-*.sh, acp.project-info.sh, acp.project-update.sh, acp.sessions.sh, acp.uninstall.sh, acp.version-*.sh"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-086
    escalated_to: null
  - audit_id: 65
    finding_id: HIGH-065-005
    severity: high
    file: .github/workflows/
    finding: "No Windows CI runner — Windows is documented target platform but has no automated test coverage"
    fix_target: "Add windows-latest to e2e-tests.yaml matrix (ubuntu + macOS + Windows)"
    status: fixed
    fix_applied_date: 2026-06-15
    verified_in_audit: "075"
    escalated_to: null
  - audit_id: 65
    finding_id: HIGH-065-006
    severity: high
    file: SECURITY.md
    finding: "No SECURITY.md / vulnerability disclosure process for open-source production tooling"
    fix_target: "Create SECURITY.md with private advisory process + scope definition"
    status: fixed
    fix_applied_date: 2026-06-15
    verified_in_audit: "075"
    escalated_to: null

  # ── AUDIT-066 FINDINGS — SECOND-ROUND DEEP GAPS 2026-06-15 ──────────────────
  - audit_id: 66
    finding_id: HIGH-066-001
    severity: high
    file: scripts/acp-dispatch.ts
    finding: "updateRoutingYml() overwrites entire core/routing.yml with a 4-line session stub — destroys context_modes + command_suggestions on every Persona B/C dispatch (tracked file = committed data loss)"
    fix_target: "Replace full-file writeFileSync with surgical session-block update (use yaml_set or targeted regex). Add regression test asserting context_modes survives dispatch."
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-086
    escalated_to: null
  - audit_id: 66
    finding_id: HIGH-066-005
    severity: high
    file: .github/workflows/ci.yaml
    finding: "acp-validate.ts never runs in CI — placeholder + frontmatter-field checks never execute; CI only runs ci-validate.sh"
    fix_target: "Add 'npx ts-node scripts/acp-validate.ts' as a CI step in ci.yaml validate job"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-086
    escalated_to: null
  - audit_id: 66
    finding_id: HIGH-066-006
    severity: high
    file: scripts/ci-validate.sh
    finding: "ci-validate.sh frontmatter check is a no-op for command files — gates on head -1 grep '^---$' but command docs start with '# Command:' (inline bold markers, not --- YAML). No automated structural conformance check exists for command docs."
    fix_target: "Add command-doc structure validation (## Steps, ## Verification, **Namespace**: etc.) instead of gating on a --- line command files never have"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-086
    escalated_to: null
  - audit_id: 66
    finding_id: MED-066-002
    severity: medium
    file: scripts/acp-dispatch.ts
    finding: "OPENROUTER_API_KEY non-null assertion (process.env.X!) — missing env var yields cryptic SDK error not a clear preflight message"
    fix_target: "Add preflight check: fail fast with clear message if OPENROUTER_API_KEY unset before client init"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-086
    escalated_to: null
  - audit_id: 66
    finding_id: MED-066-003
    severity: medium
    file: scripts/
    finding: "No unit tests for TS tooling — scripts/*.test.ts = 0 files; acp-dispatch.ts and acp-validate.ts entirely untested (only Turing-complete code in repo)"
    fix_target: "Add vitest/jest + scripts/*.test.ts covering buildContext budget, getFilteredLessons, updateRoutingYml non-destructiveness"
    status: fixed
    fix_applied_date: 2026-06-15
    verified_in_audit: "075"
    escalated_to: null
  - audit_id: 66
    finding_id: MED-066-007
    severity: medium
    file: agent/schemas/
    finding: "Only 5 schemas exist; no schema for milestone/session/lessons/decisions/clarification/feedback/audit-carryovers — memory layer is unvalidated. Also acp-validate.ts does not enforce the 5 schemas that do exist."
    fix_target: "patterns.schema.yaml + SCHEMA_DATA_MAP + runSchemaEnforcement() for all memory arrays"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-090
    escalated_to: null

  # ── AUDIT-067 FINDINGS — COMPLETE CONSOLIDATED AUDIT 2026-06-15 ─────────────
  # NOTE: audit-067 Part B is the canonical deduplicated backlog. Entries below
  # are NEW findings only; prior 065/066 entries remain authoritative above.
  - audit_id: 67
    finding_id: HIGH-067-001
    severity: high
    file: package.yaml
    finding: "13 command docs absent from package.yaml — /acp-package-install would ship a broken framework missing acp.commit, acp.decide, acp.dispatch, acp.route, acp.task, acp.feedback, acp.visualize, acp.wiki-update, acp.carryover-query, acp.cost-report, acp.memory-sync, acp.pattern-sync, acp.session-sync"
    fix_target: "Add the 13 commands to package.yaml; add CI guard asserting package.yaml command count == command file count"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: "079"
    escalated_to: null
  - audit_id: 67
    finding_id: MED-067-002
    severity: medium
    file: AGENTS.md
    finding: "AGENTS.md version header reads v6.10.0 while project is 6.12.1 — auto-loaded context file is 2 minors stale; three sync files not byte-identical (AGENTS.md has extra version header line)"
    fix_target: "Update AGENTS.md header to current version; add version-header check to /acp-validate Step 2c consistency check"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-086
    escalated_to: null
  - audit_id: 67
    finding_id: MED-067-003
    severity: medium
    file: e2e/acp.integrity.test.sh
    finding: "Rule-count assertion uses grep -cE '^| IG-\\d+' but \\d is not a digit class in POSIX ERE (GNU grep -E) — matches literal 'd'; rule count miscomputed and non-portable"
    fix_target: "Replace \\d with [0-9] or use grep -P; verify >= 55 assertion actually computes correctly"
    status: fixed
    fix_applied_date: 2026-06-15
    verified_in_audit: "074"
    escalated_to: null
  - audit_id: 67
    finding_id: MED-067-005
    severity: medium
    file: CONTRIBUTING.md
    finding: "No CONTRIBUTING.md despite being a public fork inviting contributions"
    fix_target: "Create CONTRIBUTING.md with branch model, test requirements, command-doc conventions"
    status: fixed
    fix_applied_date: 2026-06-15
    verified_in_audit: "074"
    escalated_to: null
  - audit_id: 67
    finding_id: LOW-067-004
    severity: low
    file: agent/scripts/acp.git-provenance.sh
    finding: "Parses team_members with grep/while-read instead of YAML parser — violates scripts.md 'never parse YAML with grep' rule"
    fix_target: "Use yaml_get_array from acp.yaml-parser.sh to read team_members"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-086
    escalated_to: null

  # ── AUDIT-068 FINDINGS — M57 & M58 IMPLEMENTATION DEEP DIVE (2026-06-15) ─────
  # Note: M57's own findings F-062-01..05 remain pending (mapped to route-176/M62);
  # not re-listed here. Below are NEW findings only. See audit-068 report for full detail.
  - audit_id: 68
    finding_id: F-068-01
    severity: high
    file: agent/progress.yaml
    finding: "M54-M57 milestone artifact files missing; progress.yaml file: pointers dangle (e.g. M57 -> milestone-57-recurring-tasks-scheduler.md does not exist)"
    description: "GITIGNORE ARTIFACT — milestone-55/56/57/58 were tracked on origin all along; local gitignore hid them. Resolved 2026-06-15 by merging origin/develop (commit 90239d9). Residual: only M54 (milestone-54-ci-cd-gitflow.md) genuinely missing — see F-069-09."
    fix_target: "Resolved by sync. Residual M54 dangling pointer tracked as F-069-09."
    status: fixed
    fix_applied_date: 2026-06-15
    verified_in_audit: "069"
    escalated_to: null
  - audit_id: 68
    finding_id: F-068-02
    severity: high
    file: agent/milestones/milestone-58-acp-integrity-v2-semantic-analysis.md
    finding: "M58 marked in_progress (25%) but routes 156/157/158 never expanded into route files; no acp.taint-heuristic.sh exists — claimed capability not runnable"
    description: "GITIGNORE ARTIFACT (route files) — routes 155-158 were tracked on origin; resolved 2026-06-15 by sync (commit 90239d9). The real residual is that route-157 scripts (acp.taint-scan.sh/acp.memory-scan.sh) remain unimplemented (route-157 not started) and route-155 under-delivered — see F-069-03/F-069-10."
    fix_target: "Route-file gap resolved by sync. Script implementation + route-155 scope tracked as F-069-03/F-069-10."
    status: fixed
    fix_applied_date: 2026-06-15
    verified_in_audit: "069"
    escalated_to: null
  - audit_id: 68
    finding_id: F-068-03
    severity: high
    file: agent/memory/audit-carryovers.md
    finding: "M57 shipped with HIGH carryover F-062-03 (no automated next_due -> manual date drift) still pending; currently queued late in route-176/M62"
    description: "A HIGH correctness gap lives in a shipped feature (recurring scheduler). Consider promoting F-062-03 out of M62 into the M59 critical track."
    fix_target: "Promote F-062-03 (auto next_due helper / --complete flag) to M59; keep F-062-01/02/04/05 in route-176."
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-086
    escalated_to: null
  - audit_id: 68
    finding_id: F-068-04
    severity: medium
    file: agent/benchmarks/fixtures/taint-flow/manifest.yaml
    finding: "Fixture manifest encodes severity but not the research-mandated max_confidence/CI policy; route-158 E2E built on severity alone could assert CRITICAL output, contradicting v2.0 'never CRITICAL in --ci' self-protection"
    description: "research-m58 mandates MEDIUM confidence ceiling and advisory-only taint findings. Severity (impact) != confidence (certainty)."
    fix_target: "Add max_confidence + ci_blocking per fixture aligned to the calibration matrix; update route-157/158 acceptance to assert no CRITICAL auto-fail on taint fixtures."
    status: fixed
    fix_applied_date: 2026-06-15
    verified_in_audit: "072"
    escalated_to: null
  - audit_id: 68
    finding_id: F-068-07
    severity: medium
    file: agent/wiki/integrity-rules.md
    finding: "Neither integrity-rules.md nor acp.integrity.md reflect any v2.0 surface (still v1.0 / 'DEFERRED to v2.0'); wiki '55 v1.0 + 15 deferred' header going stale as M58 progresses"
    description: "Consistent with route-156 not_started, but doc surface unchanged despite M58 in_progress + fixtures shipped."
    fix_target: "Covered by route-156 (M58 doc/wiki/skill update); ensure header counts updated when v2.0 rules land."
    status: fixed
    fix_applied_date: 2026-06-15
    verified_in_audit: "072"
    escalated_to: null
  - audit_id: 68
    finding_id: F-068-10
    severity: low
    file: agent/progress.yaml
    finding: "quarterly-deep-scan recurring task invokes unbuilt M58 capability (--rules taint-flow,memory); scheduled (next_due 2026-09-08) for a feature not yet implemented"
    fix_target: "Align quarterly-deep-scan activation with M58 delivery; gate or annotate until v2.0 ships."
    status: fixed
    fix_applied_date: 2026-06-15
    verified_in_audit: "072"
    escalated_to: null
  - audit_id: 68
    finding_id: F-068-12
    severity: low
    file: agent/scripts/acp.meta-scan.sh
    finding: "Uses set -eu + ERR trap but not -o pipefail (partial case of audit-065 H4); not in route-173's 17-file list"
    fix_target: "Add acp.meta-scan.sh to route-173 pipefail scope, or upgrade its header to set -euo pipefail."
    status: fixed
    fix_applied_date: 2026-06-15
    # audit-108: merged duplicate verified_in_audit keys ("073" then audit-093).
    verified_in_audit: "073; audit-093"
    escalated_to: null

  # ── AUDIT-069 FINDINGS — M57 & M58 POST-SYNC RE-AUDIT (2026-06-15) ───────────
  # Performed after merging origin/develop (commit 90239d9) which un-gitignored
  # milestones/tasks/routing/memory. Supersedes audit-068 F-068-01/02 (now fixed).
  # See agent/reports/audit-069-m57-m58-post-sync-reaudit.md for full detail.
  - audit_id: 69
    finding_id: F-069-01
    severity: high
    file: agent/milestones/milestone-57-recurring-tasks-scheduler.md
    finding: "Status desync — milestone-57.md & milestone-58.md say 'Status: planned / Started: —', contradicting progress.yaml (M57 completed 100% / M58 in_progress 25%) and git history"
    description: "Synced planning docs are pre-completion versions. A reader of the milestone file would conclude work never started. Single-source-of-truth violation introduced by the sync."
    fix_target: "Re-stamp milestone-57 -> completed, milestone-58 -> in_progress; add /acp-validate check flagging milestone/route status that disagrees with progress.yaml."
    status: fixed
    fix_applied_date: 2026-06-15
    verified_in_audit: "072"
    escalated_to: null
  - audit_id: 69
    finding_id: F-069-02
    severity: high
    file: agent/routing/tasks/route-155.md
    finding: "route-155 completion desync — deliverables exist (research + 12 fixtures + manifest) and progress.yaml counts M58 1/4 done, but synced route-155.md completed: is empty"
    description: "Four tracking layers disagree on whether route-155 is done. Auto-stamp (/acp-commit protocol) never ran on the synced route file."
    fix_target: "Fill completed: on route-150..155; reconcile progress.yaml tasks_completed with route stamps."
    status: fixed
    fix_applied_date: 2026-06-15
    verified_in_audit: "072"
    escalated_to: null
  - audit_id: 69
    finding_id: F-069-03
    severity: high
    file: agent/artifacts/research-m58-taint-flow-calibration.md
    finding: "route-155 scope under-delivery vs milestone-58 §7 — no 10 taint-flow CVEs, no TypeScript sample, no ESLint-security comparison, no empirical TPR (self-deferred to route-158), no memory-poisoning UX document — yet counted complete"
    description: "Research is solid literature calibration with JS fixtures but does not meet the milestone's empirical acceptance criteria."
    fix_target: "Either finish missing scope (empirical TPR vs ESLint, memory-poisoning UX doc) OR descope milestone-58 §7/§10 via ADR to the literature-calibration approach actually taken."
    status: fixed
    fix_applied_date: 2026-06-15
    verified_in_audit: "072"
    escalated_to: null
  - audit_id: 69
    finding_id: F-069-04
    severity: high
    file: agent/milestones/milestone-58-acp-integrity-v2-semantic-analysis.md
    finding: "Go/No-Go gate unsatisfiable as sequenced — §10 gates routes 156-158 on empirical taint TPR, but research measures no TPR ('measured in route-158') and route-158 is gated by the gate"
    description: "Circular dependency: the gate needs route-158's measurement; route-158 is blocked by the gate. The 'proceed' decision rests on literature estimates, not the mandated benchmark."
    fix_target: "Restructure the gate: move empirical TPR measurement into route-155/156 (before the gate), or accept literature ceilings explicitly via ADR and remove the empirical precondition."
    status: fixed
    fix_applied_date: 2026-06-15
    verified_in_audit: "072"
    escalated_to: null
  - audit_id: 69
    finding_id: F-069-05
    severity: high
    file: agent/memory/audit-carryovers.md
    finding: "All 5 audit-062 (M57) carryovers still pending incl. F-062-03 (no automated next_due -> date drift) in a shipped feature; queued late in route-176/M62"
    description: "Reconfirms audit-068 F-068-03. M57's own audit findings remain open."
    fix_target: "Promote F-062-03 (auto next_due helper / --complete flag) to M59; keep F-062-01/02/04/05 in route-176."
    status: fixed
    fix_applied_date: 2026-06-15
    verified_in_audit: "072"
    escalated_to: "M59 post-completion follow-up route (route-188 per audit-073). F-062-03 promoted."
  - audit_id: 69
    finding_id: F-069-09
    severity: medium
    file: agent/progress.yaml
    finding: "M54 dangling milestone pointer — progress.yaml M54 -> milestone-54-ci-cd-gitflow.md does not exist even after sync; M54 status active/30% with tasks_total: 0"
    description: "Residual of audit-068 F-068-01, now scoped to M54 only. tasks_total: 0 with active/30% is itself inconsistent."
    fix_target: "Create milestone-54-ci-cd-gitflow.md or remove the pointer; fix tasks_total vs progress."
    status: fixed
    # audit-108: had duplicate fix_applied_date (2026-06-15 then null) and
    # verified_in_audit ("073" then audit-093). Last-wins meant `null` shadowed
    # the real date while status was `fixed` — self-contradictory. Real date kept.
    fix_applied_date: 2026-06-15
    verified_in_audit: "073; audit-093"
    escalated_to: null
  - audit_id: 69
    finding_id: F-069-10
    severity: low
    file: agent/routing/tasks/route-157.md
    finding: "Script naming mismatch — research recommends acp.taint-heuristic.sh; route-157/milestone-58 call them acp.taint-scan.sh + acp.memory-scan.sh (none exist yet)"
    fix_target: "Reconcile to one canonical script name before route-157 implementation."
    status: fixed
    fix_applied_date: 2026-06-15
    verified_in_audit: "072"
    escalated_to: null

  # ── AUDIT-072 FINDINGS — M58 POST-IMPL VERIFICATION (2026-06-15) ─────────────
  - audit_id: 72
    finding_id: F-072-01
    severity: high
    file: agent/wiki/integrity-rules.md
    finding: "Wiki header still says 'Deferred v2.0: 15 rules' after M58 un-deferred Cat 8/10"
    fix_target: "Update header to v2.0.0 with Phase 2 active and 70 total rules."
    status: fixed
    fix_applied_date: 2026-06-15
    verified_in_audit: "072"
    escalated_to: null
  - audit_id: 72
    finding_id: F-072-02
    severity: high
    file: agent/scripts/acp.taint-scan.py
    finding: "Taint heuristics missed IG-47/48/50 on calibration fixtures (3/6 vulnerable fixtures returned clean)"
    fix_target: "Add file-level flow heuristics for indirect source→sink patterns; IG-50 LOW confidence."
    status: fixed
    fix_applied_date: 2026-06-15
    verified_in_audit: "072"
    escalated_to: null
  - audit_id: 72
    finding_id: F-072-03
    severity: medium
    file: e2e/acp.integrity-v2.test.sh
    finding: "E2E v2 only tested IG-45 fixture — not full 6-rule taint matrix"
    fix_target: "Add B13-B16: manifest fields, full matrix, --ci non-blocking, IG-50 LOW."
    status: fixed
    fix_applied_date: 2026-06-15
    verified_in_audit: "072"
    escalated_to: null

  # ── AUDIT-070 FINDINGS — M55–M58 GATEWAY DEEP DIVE (2026-06-15) ──────────────
  - audit_id: 70
    finding_id: F-070-01
    severity: high
    file: agent/scripts/acp.entropy-scan.sh
    finding: "Entropy scanner crashes (exit 3) on every positive finding — set -e + output=$(...) where python uses sys.exit(findings) as data channel"
    description: "Under set -euo pipefail with ERR trap, the failing command substitution (python exits non-zero when findings>0) fires the trap and exits 3 before findings are printed. Scanner only works when it finds nothing; IG-17/IG-18 detection is non-functional."
    fix_target: "Stop using process exit code as count. Guard substitution (|| true / set +e) and parse count from stdout. Add true-positive E2E fixture."
    status: fixed
    fix_applied_date: 2026-06-15
    verified_in_audit: 071
    escalated_to: null
  - audit_id: 70
    finding_id: F-070-02
    severity: high
    file: agent/scripts/acp.network-whitelist-validate.sh
    finding: "Claimed rule coverage >> implemented — ~18 of 55 v1.0 rules real. CRITICAL exfiltration (IG-07–13) and persistence (IG-21–26) categories have NO detection; IG-04/IG-05 also absent"
    description: "Command doc/wiki/skill/milestone present these as script-backed; the network script implements only IG-01,02,03,06. 18+ mostly-CRITICAL malicious-code rules silently pass — false assurance for a security gate."
    fix_target: "Implement the rules or relabel as 'documented, not enforced'; ship an accurate coverage matrix; gate --ci accordingly."
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-086
    escalated_to: null
  - audit_id: 70
    finding_id: F-070-03
    severity: high
    file: e2e/acp.integrity.test.sh
    finding: "Integrity E2E never exercises detection logic — B1 doesn't invoke the scanner; B2/B3 only test clean-file exit-0; B4 baseline only greps AGENTS.md; 4 scripts only bash -n syntax-checked"
    description: "The non-negotiable false-positive baseline promised in M56 §8 (assert_finding_count CRITICAL/HIGH 0 by running the gate) does not exist. F-070-01/02/06 all pass CI green."
    fix_target: "Add per-rule fixture matrix (true+/true- per script-backed rule) that runs real scripts and asserts rule ID + exit code; add the real clean-codebase baseline. Reuse M58 benchmarks/fixtures pattern."
    status: fixed
    fix_applied_date: 2026-06-15
    verified_in_audit: 071
    escalated_to: null
  - audit_id: 70
    finding_id: F-070-04
    severity: high
    file: agent/scripts/acp.unicode-scan.sh
    finding: "O(lines × 16 codepoints × 2) python3 spawns — up to 32 interpreter starts per line; unusable as pre-commit/CI gate on real repos"
    fix_target: "Single python3 pass per file (or per tree) scanning the full codepoint set and emitting all findings with line/col."
    status: fixed
    fix_applied_date: 2026-06-15
    verified_in_audit: 071
    escalated_to: null
  - audit_id: 70
    finding_id: F-070-05
    severity: medium
    file: agent/skills/code-integrity.md
    finding: "No script honors the documented output contract — skill defines findings: YAML with severity+confidence; scripts emit ad-hoc, mutually inconsistent text with no severity/confidence"
    fix_target: "Standardize on [SEVERITY] file:line ruleID — message (M55 format) and/or --json across all six scripts."
    status: fixed
    fix_applied_date: 2026-06-15
    verified_in_audit: 071
    escalated_to: null
  - audit_id: 70
    finding_id: F-070-06
    severity: medium
    file: agent/scripts/acp.dependency-diff.sh
    finding: "--ci severity semantics contradict spec — doc says exit 1 on CRITICAL/HIGH only; scripts exit 1 on ANY finding. MEDIUM (IG-30/31) and IG-28 'postinstall present' break CI on normal projects"
    fix_target: "Scripts must emit severity; --ci filters to CRITICAL/HIGH only."
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-086
    escalated_to: null
  - audit_id: 70
    finding_id: F-070-07
    severity: medium
    file: agent/skills/code-integrity.md
    finding: "Skill 'Rules Covered' table overstates 4/6 scripts (git-prov claims IG-34/35 not impl, omits IG-36; dep-diff claims IG-29/32 not impl; network claims IG-05 not impl; unicode claims IG-16 homoglyphs not impl)"
    fix_target: "Align coverage tables (skill + script headers) to actual implementation."
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-086
    escalated_to: null
  - audit_id: 70
    finding_id: F-070-08
    severity: medium
    file: agent/scripts/acp.dependency-diff.sh
    finding: "Typosquatting is substring match over ~60 hardcoded packages, not Levenshtein 1–2 from top-1000 as claimed; misses real squats. IG-29 (shadow deps — the script's namesake) and IG-32 not implemented"
    fix_target: "Implement real Levenshtein (python helper); implement IG-29 by diffing imports/package.json vs lockfile; or descope honestly."
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-086
    escalated_to: null
  - audit_id: 70
    finding_id: F-070-09
    severity: medium
    file: agent/scripts/acp.network-whitelist-validate.sh
    finding: "YAML parsed with grep/sed across gateway — whitelist loader grabs ANY '- ' list item (not scoped to approved_hosts:), fail-open; same in git-provenance + manifest verify. Violates scripts.md (LOW-067-004 class)"
    fix_target: "Use agent/scripts/acp.yaml-parser.sh; scope extraction to the correct key."
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-086
    escalated_to: null
  - audit_id: 70
    finding_id: F-070-10
    severity: medium
    file: agent/scripts/acp.dependency-diff.sh
    finding: "IG-31 stale-lockfile uses file mtime — unreliable in git checkouts/CI (clone resets mtimes to checkout time)"
    fix_target: "Use git log -1 --format=%ct -- <file> for both files."
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-086
    escalated_to: null
  - audit_id: 70
    finding_id: F-070-11
    severity: medium
    file: agent/scripts/acp.git-provenance.sh
    finding: "IG-37 provenance is a no-op out of the box — identity.yml ships team_members: [] so author verification is silently skipped for every commit"
    fix_target: "Emit explicit IG-37 SKIPPED warning when team_members empty; document first-run setup."
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-086
    escalated_to: null
  - audit_id: 70
    finding_id: F-070-12
    severity: medium
    file: agent/scripts/acp.manifest-hash.sh
    finding: "IG-41 (new files in agent/core/ not in manifest) structurally undetectable — manifest tracks hardcoded 7-file list, never enumerates directory. --generate prints to stdout (not the file) while --verify reads the file"
    fix_target: "Glob tracked directories at generate time; have --generate write agent/manifest.yaml (with --stdout opt-out)."
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-086
    escalated_to: null
  - audit_id: 70
    finding_id: F-070-13
    severity: low
    file: agent/scripts/acp.unicode-scan.sh
    finding: "Mis-attributes rule IDs (JSON hardcodes IG-14 for all hidden-char hits; human output omits rule ID). Comment-detector ERE '/\\\\*' won't match real /* block comments"
    fix_target: "Map codepoint class → correct rule (IG-14/15/16); fix comment regex."
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-086
    escalated_to: null
  - audit_id: 70
    finding_id: F-070-14
    severity: low
    file: e2e/acp.integrity.test.sh
    finding: "Rule-count assertion uses grep -cE '^\\| IG-\\d+' — \\d is literal in ERE → count 0, [ 0 -ge 55 ] fails (masked by || echo 0). Same class as F-067-003"
    fix_target: "Use grep -cE '^\\| IG-[0-9]+'."
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-086
    escalated_to: null
  - audit_id: 70
    finding_id: F-070-15
    severity: low
    file: agent/scripts/acp.manifest-hash.sh
    finding: "Portability — shasum -a 256 only (many Linux CI images have sha256sum not shasum); unicode/entropy hard-require python3 and silently degrade to exit-2 warning if absent"
    fix_target: "Fall back to sha256sum/openssl dgst; document python3 requirement / make absence a hard error in --ci."
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-086
    escalated_to: null
  - audit_id: 70
    finding_id: F-070-16
    severity: low
    file: agent/skills/code-integrity.md
    finding: "Token-budget inconsistency — skill header says ≤800 tokens; M56 deliverable + checklist specified ≤500"
    fix_target: "Pick one budget; update M56 checklist to match."
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-086
    escalated_to: null

  # ── AUDIT-071 FINDINGS — M59/M64 POST-IMPL (2026-06-15) ─────────────────────
  - audit_id: 71
    finding_id: F-071-01
    severity: high
    file: agent/core/identity.yml
    finding: "v6.19.0 / M64 completion tracked locally but uncommitted — version drift vs git HEAD c7a1a9b"
    description: "M64 routes 180–184, fixtures, CI wiring, and doc truth pass exist in working tree at v6.19.0 but are not in git history. Operators see completed milestone in progress.yaml while HEAD is v6.14.1."
    fix_target: "Commit v6.19.0 bundle: scripts, fixtures, E2E, CI, wiki, progress, CHANGELOG."
    status: fixed
    fix_applied_date: 2026-06-15
    verified_in_audit: 071
    escalated_to: null

  # ── AUDIT-073 FINDINGS — M65 POST-IMPL VERIFICATION (2026-06-15) ─────────────
  - audit_id: 73
    finding_id: F-073-04
    severity: low
    file: agent/progress.yaml
    finding: "191 duplicate YAML mapping keys (started:, completed_date:) across task entries cause js-yaml parse failure; validate.ts fallback loader works but hides the symptom"
    description: "Systemic duplication from accumulated session writes. The fallback loader masks the issue but the underlying YAML is still corrupt. Fix requires a dedup script."
    fix_target: "Create acp.dedup-progress.sh or a one-time cleanup that deduplicates started:/completed_date: fields on task entries, keeping the most recent value. Deferred to M70 tech-debt track."
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-086
    escalated_to: null

  # ── AUDIT-075 FINDINGS — M61 POST-IMPL DEEP DIVE (2026-06-15) ─────────────────
  # All findings were discovered and fixed in the same audit cycle. Listed
  # for historical traceability; status: fixed with fix_applied_date set.
  - audit_id: 75
    finding_id: F-075-001
    severity: high
    file: SECURITY.md
    finding: "YOUR_ORG placeholder in GitHub Security Advisories URL — link broken for external researchers"
    fix_target: "Replace YOUR_ORG with ssucipto per identity.yml repo field"
    status: fixed
    fix_applied_date: 2026-06-15
    verified_in_audit: "075"
    escalated_to: null
  - audit_id: 75
    finding_id: F-075-002
    severity: medium
    file: SECURITY.md
    finding: "Version footer stale — says 6.20.2, project is 6.20.7"
    fix_target: "Update version footer to match current project version"
    status: fixed
    fix_applied_date: 2026-06-15
    verified_in_audit: "075"
    escalated_to: null
  - audit_id: 75
    finding_id: F-075-003
    severity: low
    file: SECURITY.md
    finding: "Fallback contact underspecified — no encryption-key path, email-only for sensitive reports"
    fix_target: "Add keyserver reference and note about encrypted email"
    status: fixed
    fix_applied_date: 2026-06-15
    verified_in_audit: "075"
    escalated_to: null
  - audit_id: 75
    finding_id: F-075-004
    severity: high
    file: .github/workflows/ci.yaml
    finding: "Trufflehog uses unpinned trufflesecurity/trufflehog@main — violates IG-67 pinned-SHA requirement"
    fix_target: "Pin to commit SHA 84a2b33c9f891494db6ebe02f2a55b19cdf38f25 with version comment"
    status: fixed
    fix_applied_date: 2026-06-15
    verified_in_audit: "075"
    escalated_to: null
  - audit_id: 75
    finding_id: F-075-005
    severity: medium
    file: .github/workflows/e2e-tests.yaml
    finding: "Windows CI added without conditional test-skipping mechanism for non-portable suites (task spec item #4 not implemented)"
    fix_target: "Add documented protocol comment for Windows suite authors"
    status: fixed
    fix_applied_date: 2026-06-15
    verified_in_audit: "075"
    escalated_to: null
  - audit_id: 75
    finding_id: F-075-006
    severity: low
    file: .github/dependabot.yml
    finding: "open-pull-requests-limit set for npm (5) but not github-actions (unlimited by default)"
    fix_target: "Add open-pull-requests-limit: 5 to github-actions block"
    status: fixed
    fix_applied_date: 2026-06-15
    verified_in_audit: "075"
    escalated_to: null
  - audit_id: 76
    finding_id: F-076-001
    severity: high
    file: CHANGELOG.md
    finding: "v6.21.0 entry appears AFTER v6.20.9. Reverse chronological order violated — newest release should be first entry."
    fix_target: "Move ## [6.21.0] entry before ## [6.20.9]."
    status: fixed
    fix_applied_date: 2026-06-15
    verified_in_audit: "076"
    escalated_to: null
  - audit_id: 76
    finding_id: F-076-002
    severity: medium
    file: agent/milestones/milestone-62-quality-hardening-schema-carryovers.md
    finding: "**Status**: planned — never updated to completed. Milestone fully shipped (7/7 routes, v6.21.0 tagged)."
    fix_target: "Change Status to completed, set completion date to 2026-06-15."
    status: fixed
    fix_applied_date: 2026-06-15
    verified_in_audit: "076"
    escalated_to: null
  - audit_id: 76
    finding_id: F-076-003
    severity: medium
    file: agent/milestones/milestone-62-quality-hardening-schema-carryovers.md
    finding: "Verification gate has 4 aspirational bullets with no pass/fail markers (no ✅/❌/⏳)."
    fix_target: "Populate verification gate with actual pass/fail results."
    status: fixed
    fix_applied_date: 2026-06-15
    verified_in_audit: "076"
    escalated_to: null
  - audit_id: 76
    finding_id: F-076-004
    severity: medium
    file: agent/progress.yaml
    finding: "monthly-dependency-audit missing last_findings_count — F-062-05 only added to 3 of 4 recurring_tasks."
    fix_target: "Add last_findings_count: 0 to monthly-dependency-audit."
    status: fixed
    fix_applied_date: 2026-06-15
    verified_in_audit: "076"
    escalated_to: null
  - audit_id: 76
    finding_id: F-076-005
    severity: low
    file: agent/scripts/acp.yaml-validate.sh
    finding: "Standalone executable script with no set -e or set -euo pipefail."
    fix_target: "Add set -euo pipefail + ERR trap."
    status: fixed
    fix_applied_date: 2026-06-15
    verified_in_audit: "076"
    escalated_to: null
  - audit_id: 76
    finding_id: F-076-006
    severity: low
    file: agent/scripts/acp.package-search.sh
    finding: "Has # set -e commented out with subshell rationale. Should use conventional pattern."
    fix_target: "Add set -euo pipefail or document as standard exclusion."
    status: fixed
    fix_applied_date: 2026-06-15
    verified_in_audit: "076"
    escalated_to: null
  - audit_id: 76
    finding_id: F-076-007
    severity: low
    file: agent/scripts/acp.post-milestone-sweep.sh
    finding: "Created with CRLF on Windows. Pre-commit hook (same commit) couldn't catch it — new-file race condition."
    fix_target: "Verify .gitattributes prevents recurrence. Test on clean checkout."
    status: fixed
    fix_applied_date: 2026-06-15
    verified_in_audit: "076"
    escalated_to: null

  # ── AUDIT-077 FINDINGS — CROSS-AGENT HANDOFF (M67) ───────────────────────────
  # Field evidence: consumer-project audit-245, feedback-007. Planned: M67 routes 190–197.
  # Post-ship verification: audit-079 (2026-07-15)
  - audit_id: 77
    finding_id: H1
    severity: high
    file: agent/commands/acp.handoff.md
    finding: "Command forbids implementation steps; executor handoffs require task sequence, ADRs, guardrails"
    description: "acp.handoff.md L125/L247 explicit ban conflicts with consumer-project M51 exemplar. Multi-executor same-repo workflow blocked by spec."
    fix_target: "acp.handoff.md v2 --mode executor with mandatory §4 template (route-190)"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: "079"
    escalated_to: M67 route-190
  - audit_id: 77
    finding_id: H2
    severity: high
    file: agent/commands/
    finding: "No /acp-receive command; incoming agent has no structured protocol"
    fix_target: "Create acp.receive.md + wrappers (route-191)"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: "079"
    escalated_to: M67 route-191
  - audit_id: 77
    finding_id: H3
    severity: high
    file: agent/commands/acp.handoff.md
    finding: "/acp-commit not enforced before handoff despite routing.yml suggestion"
    fix_target: "Outgoing ritual in handoff v2 command text (route-190)"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: "079"
    escalated_to: M67 route-190
  - audit_id: 77
    finding_id: H4
    severity: medium
    file: agent/commands/
    finding: "No git commit pin freshness check on receive"
    fix_target: "/acp-receive step 3 git drift warning (route-191, route-195 E2E)"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: "079"
    escalated_to: M67 route-191
  - audit_id: 77
    finding_id: H5
    severity: medium
    file: agent/reports/
    finding: "Ad-hoc handoff filename conventions (4 patterns across 9 consumer-project handoffs)"
    fix_target: "Standardize handoff-{to}-{scope}-{date}.md in command (route-190)"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: "079"
    escalated_to: M67 route-190
  - audit_id: 77
    finding_id: H6
    severity: medium
    file: agent/wiki/cross-agent-handoff.md
    finding: "No return-handoff template (implement → planning agent)"
    fix_target: "Template § Return handoff + wiki (route-190, route-194)"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: "079"
    escalated_to: M67 route-194
  - audit_id: 77
    finding_id: H7
    severity: medium
    file: agent/commands/acp.handoff.md
    finding: "Self-contained-without-source conflicts with same-repo executor handoffs"
    fix_target: "Mode split: executor assumes same repo; cross-repo retains v1 rule (route-190)"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: "079"
    escalated_to: M67 route-190
  - audit_id: 77
    finding_id: H8
    severity: low
    file: agent/progress.yaml
    finding: "Handoff usage undercounted in audits; no discoverability pointer"
    fix_target: "active_handoff field + wiki (route-193)"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: "079"
    escalated_to: M67 route-193
  - audit_id: 77
    finding_id: H9
    severity: low
    file: agent/schemas/progress.schema.yaml
    finding: "No active_handoff pointer in progress.yaml schema"
    fix_target: "Schema extension + validate (route-193)"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: "079"
    escalated_to: M67 route-193
  - audit_id: 77
    finding_id: H10
    severity: low
    file: agent/reports/
    finding: "Cross-repo handoffs mixed in same filename family without target-repo field"
    fix_target: "--mode cross-repo + optional target-repo frontmatter P2 (route-194)"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: "079"
    escalated_to: M67 route-194
  - audit_id: 77
    finding_id: U1
    severity: medium
    file: agent/commands/acp.resume.md
    finding: "acp-resume chains init+proceed but never loads handoff files"
    fix_target: "Optional handoff path → receive protocol (route-192)"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: "079"
    escalated_to: M67 route-192
  - audit_id: 77
    finding_id: U2
    severity: low
    file: agent/
    finding: "No formal proposals/feedback intake path until audit-077"
    fix_target: "CONTRIBUTING.md intake section (route-196)"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: "079"
    escalated_to: M67 route-196
  - audit_id: 77
    finding_id: U3
    severity: low
    file: agent/wiki/
    finding: "No cross-agent handoff wiki until audit-077 (draft only)"
    fix_target: "Finalize wiki on M67 ship (route-193)"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: "079"
    escalated_to: M67 route-193

  # ── AUDIT-078 FINDINGS — M67 PRE-IMPL (2026-07-15) ───────────────────────────
  - audit_id: 78
    finding_id: P-078-01
    severity: medium
    file: agent/wiki/domain.yml
    finding: "domain.yml entries corrupt at L33-37 — acp.feedback has duplicate category/purpose; acp.handoff purpose merged without command key"
    description: "Adding acp.receive on top of corrupt entries will propagate bad taxonomy. Must repair acp.feedback and add explicit acp.handoff entry before M67 ship."
    fix_target: "route-196: split L33-37 into proper acp.feedback and acp.handoff entries; add acp.receive entry; update count to 70 acp commands"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: "079"
    escalated_to: M67 route-196

  # ── AUDIT-079 FINDINGS — M67 POST-SHIP GAPS (2026-07-15) ─────────────────────
  # Housekeeping closed in same session (audit-079 follow-up).
  - audit_id: 79
    finding_id: F-079-01
    severity: medium
    file: agent/milestones/milestone-67-cross-agent-handoff-protocol.md
    finding: "Milestone status completed but verification gates L88-108 all unchecked"
    fix_target: "Mark verification gates pass; align milestone doc with shipped state"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: "079"
    escalated_to: null
  - audit_id: 79
    finding_id: F-079-02
    severity: medium
    file: agent/tasks/milestone-67-cross-agent-handoff-protocol/
    finding: "task-195..202 still status planned while routes 190-197 completed"
    fix_target: "Stamp all 8 task docs completed 2026-07-15"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: "079"
    escalated_to: null
  - audit_id: 79
    finding_id: F-079-03
    severity: medium
    file: agent/memory/sessions.md
    finding: "No sessions.md entry for M67 v6.23.0 ship"
    fix_target: "Write session entry via /acp-commit"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: "079"
    escalated_to: null
  - audit_id: 79
    finding_id: F-079-04
    severity: medium
    file: agent/feedback/feedback-007-cross-agent-handoff-protocol.md
    finding: "feedback-007 section 6 acceptance criteria still unchecked"
    fix_target: "Check acceptance boxes; document consumer-project acp-version-update path"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: "079"
    escalated_to: null
  - audit_id: 79
    finding_id: F-079-05
    severity: low
    file: README.md
    finding: "README omits /acp-receive and cross-agent-handoff wiki"
    fix_target: "Add receive to workflow list; link cross-agent-handoff.md"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: "079"
    escalated_to: null
  - audit_id: 79
    finding_id: F-079-06
    severity: low
    file: .github/prompts/acp-handoff.prompt.md
    finding: "Handoff wrapper description still v1 cross-context not v2 dual mode"
    fix_target: "Update handoff wrapper descriptions on all 3 surfaces"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: "079"
    escalated_to: null
  - audit_id: 79
    finding_id: F-079-07
    severity: low
    file: agent/wiki/domain.yml
    finding: "e2e_suites catalog missing acp.handoff and acp.receive tests"
    fix_target: "Add both suites to domain.yml test_suites"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: "079"
    escalated_to: null
  - audit_id: 79
    finding_id: F-079-08
    severity: low
    file: agent/progress.yaml
    finding: "notes still claim 69 commands after M67"
    fix_target: "Update progress.yaml notes to 70 commands"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: "079"
    escalated_to: null
  - audit_id: 79
    finding_id: F-079-11
    severity: low
    file: package.yaml
    finding: "HIGH-067-001 still pending but 0/70 acp commands missing from package.yaml"
    fix_target: "Re-verify HIGH-067-001; mark fixed if confirmed"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: "079"
    escalated_to: null

  # ── AUDIT-080 FINDINGS — VERSION-UPDATE OVERWRITE SAFETY (2026-07-15) ────────
  # Field report: consumer-project /acp-version-update overwrote identity.yml. route-079 doc-only.
  - audit_id: 80
    finding_id: F-080-01
    severity: critical
    file: agent/scripts/acp.version-update.sh
    finding: "route-079 guards (--diff, --preserve-project-core, --force) documented and marked complete but script has zero argument parsing"
    fix_target: "Implement route-079 in acp.version-update.sh; reopen route-079 until E2E passes"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: 082
    escalated_to: null
  - audit_id: 80
    finding_id: F-080-02
    severity: critical
    file: agent/scripts/acp.version-update.sh
    finding: "cp agent/core/*.yml blindly overwrites identity.yml on every version-update"
    fix_target: "Tier B policy: never overwrite identity.yml without --force; hash-diff vs upstream default"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: 082
    escalated_to: null
  - audit_id: 80
    finding_id: F-080-03
    severity: high
    file: agent/scripts/acp.version-update.sh
    finding: "agent/wiki/domain.yml and all wiki markdown overwritten on version-update"
    fix_target: "Add wiki paths to preserve-project-core tier; skip if modified"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: 082
    escalated_to: null
  - audit_id: 80
    finding_id: F-080-04
    severity: high
    file: agent/scripts/acp.version-update.sh
    finding: "routing taxonomy.yml, rules.md, config.yml overwritten on version-update"
    fix_target: "Tier B preserve for consumer-customized routing config"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: 082
    escalated_to: null
  - audit_id: 80
    finding_id: F-080-05
    severity: high
    file: scripts/acp-bootstrap.sh
    finding: "bootstrap re-run overwrites constraints.yml, routing.yml, wiki, taxonomy (only identity is create-if-absent)"
    fix_target: "create-if-absent for all Tier B bootstrap stubs"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: 082
    escalated_to: null
  - audit_id: 80
    finding_id: F-080-06
    severity: high
    file: agent/scripts/acp.install.sh
    finding: "acp.install.sh always cat > agent/manifest.yaml destroying third-party package entries on reinstall"
    fix_target: "Merge acp-core block only; preserve existing packages: keys"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: 082
    escalated_to: null
  - audit_id: 80
    finding_id: F-080-07
    severity: high
    file: agent/scripts/acp.install.sh
    finding: "acp.install.sh overwrites agent/core/*.yml on existing agent/ directory"
    fix_target: "Tier B preserve on reinstall; match version-update policy"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: 082
    escalated_to: null
  - audit_id: 80
    finding_id: F-080-08
    severity: medium
    file: CHANGELOG.md
    finding: "CHANGELOG v6.9.0 claims version-update core file protection shipped but script unchanged"
    fix_target: "Reconcile CHANGELOG after script fix; note doc-only gap in audit-080"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: 082
    escalated_to: null
  - audit_id: 80
    finding_id: F-080-10
    severity: medium
    file: e2e/acp.version.test.sh
    finding: "No behavioral E2E asserting project files preserved on version-update"
    fix_target: "Add e2e/acp.version-update-preserve.test.sh with customized identity.yml fixture"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: 082
    escalated_to: null
  - audit_id: 80
    finding_id: F-080-11
    severity: medium
    file: agent/scripts/acp.install.sh
    finding: "xargs in manifest generation fails on Windows Git Bash (sysconf error)"
    fix_target: "Replace xargs basename loops with portable while-read loop"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: 082
    escalated_to: null
  - audit_id: 80
    finding_id: F-080-09
    severity: medium
    file: agent/scripts/acp.version-update.sh
    finding: "Script entry check requires AGENT.md only; ACP Enhanced standard is AGENTS.md"
    fix_target: "Accept AGENTS.md OR AGENT.md; triple-sync AGENTS→CLAUDE+copilot on update (route-199)"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: 082
    escalated_to: null
  - audit_id: 80
    finding_id: F-080-12
    severity: low
    file: agent/commands/acp.version-update.md
    finding: "Command doc lists domain.yml under agent/core/ — actual path is agent/wiki/domain.yml"
    fix_target: "Fix path in acp.version-update.md (route-203)"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: 082
    escalated_to: null

  # ── AUDIT-081 PRE-IMPL GAPS — M68 (2026-07-15) ───────────────────────────────
  - audit_id: 81
    finding_id: P-081-01
    severity: medium
    file: agent/scripts/acp.version-update.sh
    finding: "version-update L153 copies all agent/commands/*.*.md — overwrites third-party/custom command namespaces (Tier A)"
    fix_target: "route-199: copy only acp.*.md and git.*.md; skip other namespaces per design Tier A"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: 082
    escalated_to: null
  - audit_id: 81
    finding_id: P-081-02
    severity: medium
    file: agent/scripts/acp.version-update.sh
    finding: "version-update L193 blind-copies all skills; install skips local.* — update must match"
    fix_target: "route-199: skip local.*.md skills on update (Tier B); add E2E regression"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: 082
    escalated_to: null
  - audit_id: 81
    finding_id: P-081-03
    severity: medium
    file: e2e/acp.version-update-preserve.test.sh
    finding: "E2E preserve test needs offline upstream fixture — domain.yml says no network for version-update in CI"
    fix_target: "route-202: use ACP_UPSTREAM_ROOT=PROJECT_ROOT or copied fixture; no live git clone in CI"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: 082
    escalated_to: null
  - audit_id: 82
    finding_id: F-082-09
    severity: low
    file: e2e/acp.bootstrap-preserve.test.sh
    finding: "No E2E for bootstrap re-run preserving customized Tier B files"
    fix_target: "Add e2e/acp.bootstrap-preserve.test.sh — re-run bootstrap with customized identity.yml"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: 082
    escalated_to: null

  # ── AUDIT-083 FINDINGS — M63 POST-SHIP (2026-07-15) ─────────────────────────
  - audit_id: 83
    finding_id: F-083-01
    severity: high
    file: e2e/acp.tier3-memory-knowledge.test.sh
    finding: "Tier-3 E2E asserted only 26 of 58 commands while registry claimed full coverage"
    description: "Static hand-picked command list gave false confidence; registry mapped all tier-3 slugs to one suite."
    fix_target: "Dynamic loop over all non-tier-2 acp.*.md docs; meta-assertion TIER3_COUNT=58"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: 083
    escalated_to: null
  - audit_id: 83
    finding_id: F-083-02
    severity: medium
    file: agent/milestones/milestone-63-test-coverage-tier2-3.md
    finding: "Success criteria referenced CHANGELOG v6.18.0 instead of v6.25.0"
    fix_target: "Update success criteria and add verification gates"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: 083
    escalated_to: null
  - audit_id: 83
    finding_id: F-083-03
    severity: medium
    file: agent/tasks/milestone-63-test-coverage-tier2-3/
    finding: "No M63 task tracking doc while route-206 marked complete"
    fix_target: "Create task-211-route-206-coverage.md"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: 083
    escalated_to: null
  - audit_id: 83
    finding_id: F-083-04
    severity: medium
    file: scripts/acp-validate.test.ts
    finding: "No vitest unit test for validateCommandE2eCoverage"
    fix_target: "Add options param (repoRoot/commandsDir) + fixture + 3 vitest cases"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: 083
    escalated_to: null
  - audit_id: 83
    finding_id: F-083-06
    severity: low
    file: e2e/acp.tier2-workflow.test.sh
    finding: "Agent Directive check case-sensitive — acp.proceed uses CRITICAL AGENT DIRECTIVE"
    fix_target: "Use grep -qi for case-insensitive directive check in tier2/tier3 suites"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: 083
    escalated_to: null

  # ── AUDIT-084 FINDINGS — M63 PRE-DEPLOYMENT (2026-07-15) ────────────────────
  - audit_id: 84
    finding_id: F-084-01
    severity: high
    file: agent/tasks/milestone-63-test-coverage-tier2-3/task-217-audit-083-release-closure.md
    finding: "v6.25.1 git tag missing — validate fails, task-217 step 5 incomplete"
    description: "identity.yml and CHANGELOG at 6.25.1 but only v6.25.0 tag exists on HEAD commit a84b00a."
    fix_target: "git tag -a v6.25.1 -m 'M63 audit-083 closure' HEAD; re-run acp-validate"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: 084
    escalated_to: null
  - audit_id: 84
    finding_id: F-084-02
    severity: high
    file: agent/progress.yaml
    finding: "develop branch not pushed — v6.25.0/v6.25.1 commits local only"
    description: "c0baf78 and a84b00a ahead of origin/develop. Remote consumers cannot receive M63 amendment."
    fix_target: "git push origin develop && git push origin v6.25.0 v6.25.1"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: 084
    escalated_to: null
  - audit_id: 84
    finding_id: F-084-03
    severity: medium
    file: agent/tasks/milestone-63-test-coverage-tier2-3/task-217-audit-083-release-closure.md
    finding: "task-217 marked completed while git tag step remains undone"
    fix_target: "Complete tag step; update verification checklist; stamp after F-084-01 fixed"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: 084
    escalated_to: null
  - audit_id: 84
    finding_id: F-084-04
    severity: medium
    file: agent/progress.yaml
    finding: "recent_work stale tier3 assertion count (96 vs 259)"
    fix_target: "Update recent_work M63 entry: tier3 259 assertions post audit-083"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: 084
    escalated_to: null

  # ── REVIEW-001 FINDINGS — CODE REVIEW (2026-07-15) ───────────────────────────
  - audit_id: review-001
    finding_id: CR-001
    severity: critical
    file: scripts/package.json
    finding: "vitest ^1.6.0 — npm audit CRITICAL GHSA-5xrq (UI server arbitrary file RCE)"
    description: "Dev dependency; CI uses vitest run not UI — still violates SC-14 gate."
    fix_target: "Upgrade vitest to >=3.2.6; npm audit fix in scripts/"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: review-001-remediation
    escalated_to: null
  - audit_id: review-001
    finding_id: CR-002
    severity: high
    file: scripts/package.json
    finding: "Transitive vite <=6.4.2 — GHSA-fx2h high path traversal"
    fix_target: "Upgrade vitest/vite via npm audit fix; re-run scripts npm test"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: review-001-remediation
    escalated_to: null
  - audit_id: review-001
    finding_id: CR-003
    severity: high
    file: scripts/acp-validate.ts
    finding: "Widespread any in YAML parsers — loadYaml<any>, Record<string, any>"
    fix_target: "Add typed interfaces for taxonomy/config/progress YAML structures"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: review-001-remediation
    escalated_to: null
  - audit_id: review-001
    finding_id: CR-004
    severity: high
    file: scripts/acp-dispatch.ts
    finding: "catch (err: any) at line 294 — should use unknown"
    fix_target: "catch (err: unknown) with instanceof Error guard"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: review-001-remediation
    escalated_to: null
  - audit_id: review-001
    finding_id: CR-005
    severity: high
    file: agent/scripts/acp.package-search.sh
    finding: "Missing set -euo pipefail + trap ERR (SH-01 violation)"
    fix_target: "Refactor subshell loop or add ERR trap; align with route-173 pipefail standard"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: review-001-remediation
    escalated_to: null

  # ── INTEGRITY-001 FINDINGS — SELF SCAN (2026-07-15) ──────────────────────────
  - audit_id: integrity-001
    finding_id: INT-001
    severity: high
    file: agent/manifest.yaml
    finding: "IG-42 — manifest.yaml lacks files: sha256 block; 88 framework paths fail --verify"
    fix_target: "Run acp.manifest-hash.sh --generate to populate files: SHA registry (or split integrity manifest)"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: integrity-001-remediation
    escalated_to: null
  - audit_id: integrity-001
    finding_id: INT-002
    severity: high
    file: agent/scripts/acp.git-provenance.sh
    finding: "IG-37 — BSD sed \\s in team_members parser fails on macOS; false unknown-author alerts"
    fix_target: "Replace sed 's/^\\s*-' with '[[:space:]]' POSIX class or yaml_get for team_members"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: integrity-001-remediation
    escalated_to: null

  # ── AUDIT-085 FINDINGS — ACP-REVIEW SELF-COVERAGE (2026-07-15) ─────────────
  - audit_id: audit-085
    finding_id: F-085-01
    severity: high
    file: agent/commands/acp.review.md
    finding: "Default path src/ misses ACP Enhanced codebase — no src/ directory exists"
    fix_target: "Add --self flag (scripts/, agent/scripts/, agent/commands/) or change ACP default path"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-085-remediation
    escalated_to: null
  - audit_id: audit-085
    finding_id: F-085-05
    severity: medium
    file: agent/commands/acp.review.md
    finding: "Rule ID collision — AP-01/02/03 used for API rules and Appendix A ACP rules"
    fix_target: "Rename Appendix A AP-* to ACP-01/02/03; update E2E and skill references"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-085-remediation
    escalated_to: null
  - audit_id: audit-085
    finding_id: F-085-06
    severity: medium
    file: README.md
    finding: "Rule count inconsistent — command doc says 54, README/domain.yml claim 77"
    fix_target: "Reconcile to 64 distinct definitions (54+10 appendix); update README, domain.yml, sessions.md"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-085-remediation
    escalated_to: null
  - audit_id: audit-085
    finding_id: F-085-07
    severity: medium
    file: e2e/acp.review.test.sh
    finding: "E2E does not execute /acp-review — only greps command doc against fixtures (M55 G-004 partial)"
    fix_target: "Add behavioral test: run review on fixture dir with --ci or script-backed rule scanner"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-085-remediation
    escalated_to: null

  # ── AUDIT-086 FINDINGS — CARRYOVER SECOND ROUND (2026-07-15) ───────────────

  - audit_id: audit-086
    finding_id: F-086-02
    severity: medium
    file: agent/feedback/feedback-007-cross-agent-handoff-protocol.md
    finding: "consumer-project consumer path — /acp-version-update on downstream project not verified"
    fix_target: "Run /acp-version-update on consumer-project when consumer repo access available"
    status: fixed
    fix_applied_date: 2026-07-24
    verified_in_audit: developer-confirmed-2026-07-24
    escalated_to: null
    note: "Developer confirmed the downstream consumer-project /acp-version-update was already performed/verified (2026-07-24). Planned M80 task-267 removed as redundant."

  - audit_id: audit-086
    finding_id: F-086-03
    severity: medium
    file: agent/commands/acp.review.md
    finding: "/acp-review Phase 1 scanner covers 4/64 rules — not a standalone CI gate"
    fix_target: "Two-phase gate policy + 8-rule acp.review-scan.sh"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-088
    escalated_to: null

  - audit_id: audit-086
    finding_id: F-086-04
    severity: low
    file: agent/memory/audit-carryovers.md
    finding: "Carryover registry drift — 21 entries stale 30+ days before audit-086 hygiene"
    fix_target: "validateCarryoverFreshness() in acp-validate.ts + vitest fixture"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-090
    escalated_to: null

  # ── AUDIT-087 FINDINGS — M70 PRE-IMPL READINESS (2026-07-15) ───────────────

  - audit_id: audit-087
    finding_id: F-087-01
    severity: high
    file: agent/tasks/milestone-70-tech-debt-gate-hardening/task-225.md
    finding: "task-225 references non-existent review rule IDs API-01 and CQ-01 — blocks scanner expansion"
    fix_target: "Amend task-225 to AP-01, SC-01 (or NC-01); verify against acp.review.md before /acp-proceed"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-088
    escalated_to: null

  - audit_id: audit-087
    finding_id: F-087-02
    severity: high
    file: agent/tasks/milestone-70-tech-debt-gate-hardening/task-221.md
    finding: "task-221 scope duplicates shipped memory schemas — 4 schemas + runSchemaEnforcement() already exist"
    fix_target: "Rescope task-221 to patterns.schema.yaml, vitest fixtures, CI fail-on-error enforcement"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-088
    escalated_to: null

  - audit_id: audit-087
    finding_id: F-087-05
    severity: medium
    file: agent/routing/tasks/route-208.md
    finding: "All 11 M70 routes have empty files_affected[] — operational incompleteness before implementation"
    fix_target: "Populate files_affected on route-208..219 before /acp-proceed"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-090
    escalated_to: null

  - audit_id: audit-087
    finding_id: F-087-06
    severity: medium
    file: agent/routing/tasks/route-162.md
    finding: "route-162 (M59 branch protection) overlaps task-219; completed field never stamped"
    fix_target: "Reconcile: stamp route-162 when task-219 completes; reference in task-219 acceptance"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-088
    escalated_to: null

  # ── AUDIT-089 FINDINGS — M70 IMPLEMENTATION GAPS (2026-07-15) ───────────────

  - audit_id: audit-089
    finding_id: F-089-01
    severity: high
    file: agent/tasks/milestone-70-tech-debt-gate-hardening/
    finding: "All 12 M70 task files still status: planned while progress.yaml marks completed — tracking drift"
    fix_target: "Stamp status: completed and completed: 2026-07-15 on task-219..230 frontmatter"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-090
    escalated_to: null

  - audit_id: audit-089
    finding_id: F-089-04
    severity: high
    file: agent/core/identity.yml
    finding: "M70 implementation uncommitted; v6.26.0 bumped in files but no git commit or tag"
    fix_target: "/git-commit M70 + git tag -a v6.26.0"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-090
    escalated_to: null

  - audit_id: audit-089
    finding_id: F-089-06
    severity: medium
    file: agent/wiki/domain.yml
    finding: "domain.yml documents 4 review-scan rules — M70 shipped 8"
    fix_target: "Update domain.yml acp.review-scan.sh entry to 8-rule list"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-090
    escalated_to: null

  - audit_id: audit-089
    finding_id: F-089-07
    severity: medium
    file: agent/routing/tasks/route-208.md
    finding: "M70 routes 208–219 still have empty files_affected[] after implementation"
    fix_target: "Populate files_affected on all M70 route files"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-090
    escalated_to: null

  - audit_id: audit-089
    finding_id: F-089-10
    severity: medium
    file: package.yaml
    finding: "acp.atomic-write.sh and acp.branch-protection-setup.sh not in package.yaml"
    fix_target: "Add new M70 scripts to package.yaml for install parity"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-090
    escalated_to: null

  # ── AUDIT-091 FINDINGS — WHOLE-SYSTEM GAPS & STANDARDS (2026-07-15) ────────

  - audit_id: audit-091
    finding_id: F-091-01
    severity: high
    file: .github/copilot-instructions.md
    finding: "copilot-instructions.md stale at v6.24.0 (two releases behind); pre-commit AGENTS.md sync hook not installed in this repo; validator size-only guard masked the drift"
    fix_target: "Re-copy AGENTS.md to copilot-instructions.md; install pre-commit sync hook in framework repo; change validator instruction-file check from byte-size to content hash"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-095
    escalated_to: null

  - audit_id: audit-091
    finding_id: F-091-02
    severity: high
    file: package.yaml
    finding: "package.yaml version 6.21.1 vs canonical 6.26.0; acp.validate.md Step 2c documents package.yaml as hard requirement but acp-validate.ts never checks it; acp.cursor-commands-sync.sh, acp.claude-commands-sync.sh, acp.post-milestone-sweep.sh unregistered in package.yaml and integrity-manifest.yaml"
    fix_target: "Bump package.yaml to 6.26.0; implement package.yaml version check in acp-validate.ts; register the 3 missing scripts in package.yaml and integrity-manifest.yaml"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-095
    escalated_to: null

  - audit_id: audit-091
    finding_id: F-091-03
    severity: medium
    file: scripts/acp-validate.ts
    finding: "Validator is cwd-sensitive with no repo-root detection; documented invocation in acp.validate.md Step 11.6 '(cd scripts && npx ts-node acp-validate.ts)' yields vacuous all-green run including 'Parity: 0 commands x 3 surfaces — all matched'"
    fix_target: "Add repo-root detection (walk up to agent/ or fail loudly); make parity check hard-fail on 0 commands found; fix Step 11.6 invocation text to 'npx tsx scripts/acp-validate.ts' from root"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-095
    escalated_to: null

  - audit_id: audit-091
    finding_id: F-091-04
    severity: medium
    file: .github/prompts/
    finding: "6 stale dot-named duplicate wrappers (acp.carryover-query, acp.pattern-sync, acp.session-sync in both .github/prompts/ and .opencode/commands/) coexist with hyphen-named twins; invisible to parity check due to startsWith('acp-') filter; show as duplicates in slash pickers"
    fix_target: "Delete the 6 dot-named files; extend parity check to detect dot-named strays"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-095
    escalated_to: null

  - audit_id: audit-091
    finding_id: F-091-05
    severity: medium
    file: scripts/acp-validate.ts
    finding: "Wrapper parity check covers 3 of 5 surfaces — .cursor/commands/ and .claude/commands/ unchecked (pre-noted in ADR-18); progress.yaml summary line and lessons.md companion-file lesson still name only prompts+opencode(+cursor)"
    fix_target: "Extend runParityCheck() to 5 surfaces; update progress.yaml summary line and the high-priority lessons.md entry to name all 4 wrapper directories"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-095
    escalated_to: null

  - audit_id: audit-091
    finding_id: F-091-06
    severity: medium
    file: scripts/acp-bootstrap.sh
    finding: "Cursor/Claude wrapper copy loops (lines ~1330, ~1342) glob '.opencode/commands/acp.*.md' but opencode files are hyphen-named — dead code printing misleading '0 generated' success; on fresh bootstrap sync scripts do not exist yet at that step"
    fix_target: "Fix glob to acp-*.md or remove copy loops in favor of invoking sync scripts after agent/ install step 7"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-095
    escalated_to: null

  - audit_id: audit-091
    finding_id: F-091-10
    severity: low
    file: .github/workflows/ci.yaml
    finding: "No ShellCheck lint gate in CI for a bash-first project (47 scripts in agent/scripts/)"
    fix_target: "Add shellcheck job to ci.yaml (SHA-pinned action), triage initial findings"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-095
    escalated_to: null

  - audit_id: audit-091
    finding_id: F-091-07
    severity: low
    file: agent/commands/acp.validate.md
    finding: "Step 11.6 doc claims sessions entries require tasks_completed; enforced session.schema.yaml requires only date/executor/done and real entries use tasks:"
    fix_target: "Align Step 11.6 text with session.schema.yaml required_fields"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-095
    escalated_to: null

  - audit_id: audit-091
    finding_id: F-091-14
    severity: high
    file: agent/.gitignore
    finding: "agent/.gitignore reports/ rule overrides root !agent/reports/ whitelist — new reports silently excluded from version control; audit-078..090 (incl. M71 closure evidence) untracked; validator gitignore check inspects tracked paths only so it passes"
    fix_target: "Remove/whitelist reports/ in agent/.gitignore; git add untracked reports; extend validator gitignore check to probe new-file addability in protocol dirs (task-240 fix + task-241 enforcement)"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-095
    escalated_to: null

  # ── AUDIT-092 FINDINGS — M72 PRE-IMPL READINESS (2026-07-15) ────────────────

  - audit_id: audit-092
    finding_id: F-092-01
    severity: medium
    file: agent/integrity-manifest.yaml
    finding: "No M72 task regenerates the SHA-256 integrity manifest despite M72 rewriting manifest-covered files (.cursor/commands wrappers etc.) — /acp-integrity --diff and weekly-integrity-scan will raise tamper false-alarms post-M72"
    fix_target: "PLAN FIXED (amendment 2026-07-15, design D10 + guardrail 10): manifest regen added to task-242 step 5, task-243 step 7, task-247 gate 2b (closure refused while /acp-integrity --diff dirty). Runtime effect verified at audit-093"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-095
    escalated_to: null

  - audit_id: audit-092
    finding_id: F-092-02
    severity: medium
    file: agent/tasks/milestone-72-validation-truth-drift-hardening/task-247-m72-closure-ship.md
    finding: "M72 plan reserves 'audit-092' for closure audit but pre-impl audit took #092 per numbering protocol (M70 precedent) — 15 stale references across task-247, route-236, milestone doc, progress.yaml, carryover fix_targets"
    fix_target: "FIXED by plan amendment 2026-07-15 (not deferred to task-245): all 16 closure references renumbered audit-092 → audit-093 across task-246/247, route-236, milestone doc, design doc, progress.yaml; grep confirms 0 stale. Verified at audit-093"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-095
    escalated_to: null

  - audit_id: audit-092
    finding_id: F-092-03
    severity: medium
    file: agent/.gitignore
    finding: "F-091-14 scope extension: 61 untracked reports (88 on disk / 27 tracked) and feedback/ 25 untracked (28/3) incl. feedback-007 cited by carryover F-086-02; clarifications/ ignore is INTENTIONAL (acp.plan.md Step 10) and must survive the fix"
    fix_target: "PLAN FIXED (amendment 2026-07-15, design D9): policy decided — track reports/ + feedback/, keep clarifications/drafts/preferences local-only; task-240 steps/verification updated (surgical whitelist, check-ignore probes both ways), task-241 addability probe covers feedback/. Runtime gitignore fix lands in task-240; verified at audit-093"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-095
    escalated_to: null

  - audit_id: audit-092
    finding_id: F-092-04
    severity: low
    file: agent/tasks/milestone-72-validation-truth-drift-hardening/task-244-shellcheck-ci.md
    finding: "task-244 missing shellcheck install prerequisite (not installed locally); task-240 text misnames package.yaml script entry fields (says name+version+description; actual shape is name+description+type)"
    fix_target: "FIXED by plan amendment 2026-07-15: task-244 Prerequisites section added (brew install shellcheck); task-240 step 4 corrected to name+description+type. Verified at audit-093"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-095
    escalated_to: null

  # ── AUDIT-091 HYGIENE — task-245 (2026-07-15) ─────────────────────────────

  - audit_id: audit-091
    finding_id: F-091-08
    severity: low
    file: agent/memory/sessions.md
    finding: "sessions.md had 17 entries; protocol threshold >15 requires compaction"
    fix_target: "Compact oldest 10 into weekly-summary block"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-095
    escalated_to: null

  - audit_id: audit-091
    finding_id: F-091-09
    severity: low
    file: agent/progress.yaml
    finding: "monthly-dependency-audit overdue since 2026-07-08"
    fix_target: "Run acp.dependency-diff.sh; refresh recurring_tasks dates"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-095
    escalated_to: null

  - audit_id: audit-091
    finding_id: F-091-13
    severity: info
    file: git
    finding: "Uncommitted Claude-integration work post v6.26.0"
    fix_target: "feat(claude) commit 2b92528"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-095
    escalated_to: null

  # ── AUDIT-094 FINDINGS — M72 IMPLEMENTATION GAPS (2026-07-15) ───────────────

  - audit_id: audit-094
    finding_id: F-094-01
    severity: critical
    file: agent/memory/audit-carryovers.md
    finding: "replace_all on verified_in_audit:null→audit-093 corrupted 19 historical carryover entries (audit-015/016/041) with false audit-093 verification pointers"
    fix_target: "Restore verified_in_audit from pre-07ab4d5 git history for non-M72 entries; add acp-validate guard against bulk verified_in_audit overwrite"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-096
    escalated_to: null

  - audit_id: audit-094
    finding_id: F-094-02
    severity: critical
    file: agent/reports/audit-093-m72-closure.md
    finding: "audit-093 was self-certification by implementing agent — no independent re-verify with seeded negative probes (audit-088 precedent)"
    fix_target: "Run audit-095 independent closure with documented negative probes; do not treat audit-093 as authoritative"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-096
    escalated_to: null

  - audit_id: audit-094
    finding_id: F-094-03
    severity: high
    file: agent/progress.yaml
    finding: "task-246 marked completed while CRIT-065-002 pending, no PR, task file status:planned"
    fix_target: "Set task-246 status deferred/blocked in progress.yaml; document admin blocker; do not stamp CRIT-065-002 fixed"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-096
    escalated_to: null

  - audit_id: audit-094
    finding_id: F-094-04
    severity: high
    file: agent/scripts/acp.post-milestone-sweep.sh
    finding: "task-247 required post-milestone-sweep at closure; live run 2/6 pass (tsc import.meta CJS, token budget, gitattributes parse)"
    fix_target: "Fix tsc/sweep gates or document exclusions; re-run sweep to 6/6 before next release"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-096
    escalated_to: null

  - audit_id: audit-094
    finding_id: F-094-05
    severity: medium
    file: agent/tasks/milestone-72-validation-truth-drift-hardening/
    finding: "task-243/244/246/247 frontmatter status:planned drifts from progress.yaml completed"
    fix_target: "Sync task YAML frontmatter completed: dates with progress.yaml or revert progress status"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-096
    escalated_to: null

  - audit_id: audit-094
    finding_id: F-094-06
    severity: medium
    file: package.yaml
    finding: "14 agent/scripts/*.sh on disk not registered in package.yaml contents.scripts (D4 WARN-only)"
    fix_target: "Register all on-disk scripts; ratchet validateScriptRegistration to ERROR"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-096
    escalated_to: null

  - audit_id: audit-094
    finding_id: F-094-07
    severity: medium
    file: agent/milestones/milestone-72-validation-truth-drift-hardening.md
    finding: "All 11 milestone verification gate checkboxes remain unchecked despite milestone completed"
    fix_target: "Check gates with evidence or amend milestone status to reflect honest deferrals"
    status: fixed
    fix_applied_date: 2026-07-15
    verified_in_audit: audit-096
    escalated_to: null

  - audit_id: audit-097
    finding_id: F-097-01
    severity: low
    file: agent/reports/audit-097-optional-coderabbit-integration.md
    finding: "CodeRabbit integration must satisfy the optionality contract (preference opt-in + feature detection + graceful degradation); ACP consumers may not have CodeRabbit"
    description: "Prior research/ADR-19 framed CodeRabbit as consumer-project's own tooling and did not specify an absent-tool path. Any CodeRabbit code path shipped in the distributed framework must degrade cleanly when CodeRabbit is absent — modeled on acp.branch-protection-setup.sh:27 command-v-gh detection."
    fix_target: "FIXED in M78 (v6.28.0, ADR-21): foundation half shipped — pref keys, acp.coderabbit.sh detection, optional-external-tool pattern, E2E (11 assertions), wiki docs. Integration half (findings-import, review wiring) → ADR-22/M81 (CodeRabbit-only carve-out)."
    status: fixed
    planned_in: M78
    gated_remainder: ADR-22/M81
    fix_applied_date: 2026-07-23
    verified_in_audit: audit-099
    escalated_to: null

  # ── M78 CLOSURE SWEEP — pre-existing E2E debt surfaced (2026-07-23) ─────────
  - audit_id: m78-closure
    finding_id: F-M78-01
    severity: medium
    file: e2e/
    finding: "8 E2E test files fail on develop — PRE-EXISTING, not caused by M78 (verified identical at baseline commit 5137aa5): acp.package-info, acp.post-milestone-sweep, acp.project-update, acp.validate-cross-layer, acp.version, acp.e2e-workflow, acp.security, acp.validate-ts"
    description: "M78 full-suite run: 60/68 pass. The 8 failures reproduce exactly at pre-session baseline 5137aa5 with M78 changes stashed AND checked out — zero M78 regression. M78's own gates are green: coderabbit-optionality 11/11, vitest 61/61, acp-validate clean (bar the closure git tag). Symptoms sampled: package-info exit 1≠0; project-update tag/duplicate assertions; version-check exits 1≠2 on missing AGENT.md. Unrelated to CodeRabbit optionality."
    fix_target: "Triage the pre-existing E2E failures in a dedicated remediation milestone. audit-099 root-caused all 8: validate-cross-layer (cp package.json — file absent, project uses package.yaml), version (exit 1≠2 on missing AGENT.md), project-update (git-tag fixture asserts), package-info (exit 1≠0), post-milestone-sweep (4/5), validate-ts (placeholder-check flags temp fixtures). NOTE: e2e-workflow + security also carried NEW version-mismatch assertions from the F-099-01 regression — those clear once F-099-01 is fixed. Remaining ~6 are genuine pre-existing debt."
    status: fixed
    planned_in: M80
    fix_applied_date: 2026-07-24
    verified_in_audit: m80-closure-2026-07-24
    escalated_to: audit-099
    note: "M80 complete: full E2E suite 68/68 green (tasks 265-266)."

  # ── AUDIT-099 FINDINGS — M78 IMPLEMENTATION GAPS (2026-07-23) ───────────────
  - audit_id: audit-099
    finding_id: F-099-01
    severity: high
    file: agent/progress.yaml
    finding: "M78 version bump missed agent/progress.yaml:6 version: field (still 6.27.2 while identity=6.28.0). REGRESSION: caught by tests/acp.e2e-workflow.test.sh:57 + tests/acp.security.test.sh:97 cross-file checks, NOT by acp-validate.ts. My audit-098 'zero regression' claim was file-level and masked these new assertion failures."
    fix_target: "Bump agent/progress.yaml version: → 6.28.0 (line 6) and description (line 11); ship v6.28.1. Historical recent_work 6.27.2 refs stay."
    status: fixed
    planned_in: M79
    fix_applied_date: 2026-07-23
    verified_in_audit: null
    escalated_to: null

  - audit_id: audit-099
    finding_id: F-099-02
    severity: medium
    file: scripts/acp-validate.ts
    finding: "validateVersionConsistency() checks identity/AGENTS/CLAUDE/CHANGELOG/package but NOT progress.yaml version — this gap let the F-099-01 regression pass validate while E2E caught it."
    fix_target: "Add agent/progress.yaml project.version to validateVersionConsistency() so future version bumps can't skip it."
    status: fixed
    planned_in: M79
    fix_applied_date: 2026-07-23
    verified_in_audit: null
    escalated_to: null

  - audit_id: audit-099
    finding_id: F-099-03
    severity: medium
    file: agent/memory/audit-carryovers.md
    finding: "F-098-01..07 and F-097-01 were all implemented in M78 but remain status:pending — carryover-ledger integrity failure (audit-094 lesson)."
    fix_target: "Mark F-098-01..07 + F-097-01 status:fixed, verified_in_audit: audit-099 (each was verified implemented in this audit)."
    status: fixed
    planned_in: M79
    fix_applied_date: 2026-07-23
    verified_in_audit: null
    escalated_to: null

  - audit_id: audit-099
    finding_id: F-099-04
    severity: low
    file: agent/milestones/milestone-78-coderabbit-optionality-foundation.md
    finding: "Build Order table (line 43) still says task-256 helpers in acp.common.sh; contradicts Task Map (acp.coderabbit.sh) and what shipped."
    fix_target: "Correct Build Order line 43 + Depends-on line 16 to reference acp.coderabbit.sh."
    status: fixed
    planned_in: M79
    fix_applied_date: 2026-07-23
    verified_in_audit: null
    escalated_to: null

  - audit_id: audit-099
    finding_id: F-099-05
    severity: low
    file: agent/scripts/acp.coderabbit.sh
    finding: "coderabbit_available uses [[ -f config_path ]] against CWD; from a subdirectory a CodeRabbit-configured repo mis-reports as unavailable (verified)."
    fix_target: "Resolve config_path against the git repo root (git rev-parse --show-toplevel) before the -f test; keep CWD fallback."
    status: fixed
    planned_in: M79
    fix_applied_date: 2026-07-23
    verified_in_audit: null
    escalated_to: null

  - audit_id: audit-099
    finding_id: F-099-06
    severity: low
    file: agent/tasks/milestone-78-coderabbit-optionality-foundation/task-259-working-with-coderabbit-docs.md
    finding: "task-259 verification says 'AGENTS.md pointer added' but the pointer shipped in README.md only."
    fix_target: "Reconcile task-259 acceptance line to README (AGENTS.md byte budget favors the lean pointer)."
    status: fixed
    planned_in: M79
    fix_applied_date: 2026-07-23
    verified_in_audit: null
    escalated_to: null

  # ── AUDIT-098 FINDINGS — M78 PRE-IMPL READINESS (2026-07-23) ────────────────
  # All 7 folded into M78 tasks via /acp-plan amendment same session. Verify at task-260.
  - audit_id: audit-098
    finding_id: F-098-01
    severity: high
    file: agent/tasks/milestone-78-coderabbit-optionality-foundation/task-256-feature-detection.md
    finding: "coderabbit_available/active placed in acp.common.sh, but acp.preferences.sh sources common.sh (line 32) — calling get_preference from common.sh is a circular source"
    fix_target: "New dedicated agent/scripts/acp.coderabbit.sh sources acp.preferences.sh; helpers live there. Amend task-256 + milestone map + ADR-21 location phrase."
    status: fixed
    planned_in: M78
    fix_applied_date: 2026-07-23
    verified_in_audit: audit-099
    escalated_to: null

  - audit_id: audit-098
    finding_id: F-098-02
    severity: medium
    file: agent/tasks/milestone-78-coderabbit-optionality-foundation/task-259-working-with-coderabbit-docs.md
    finding: "task-259 targets agent/docs/ which does not exist; how-to/integration docs live in agent/wiki/ (claude-integration.md, cursor-integration.md)"
    fix_target: "Relocate to agent/wiki/coderabbit-integration.md; follow /acp-wiki-update conventions."
    status: fixed
    planned_in: M78
    fix_applied_date: 2026-07-23
    verified_in_audit: audit-099
    escalated_to: null

  - audit_id: audit-098
    finding_id: F-098-03
    severity: medium
    file: agent/tasks/milestone-78-coderabbit-optionality-foundation/task-256-feature-detection.md
    finding: "boolean enabled=false resolves as non-empty string 'false'; presence checks misread false as 'set'"
    fix_target: "coderabbit_active compares [[ \"$(get_preference …)\" == \"true\" ]]; never has_preference for enabled."
    status: fixed
    planned_in: M78
    fix_applied_date: 2026-07-23
    verified_in_audit: audit-099
    escalated_to: null

  - audit_id: audit-098
    finding_id: F-098-04
    severity: medium
    file: agent/tasks/milestone-78-coderabbit-optionality-foundation/task-255-preference-keys.md
    finding: "Speculative vendor assumptions: command -v coderabbit CLI name unverified; generate_on_commit reserves a gated-generator key with no consumer (ADR-19 no-speculative-interface)"
    fix_target: "M78 detection = config-file presence only (defer CLI detect to adoption); drop generate_on_commit from M78 — reserve only enabled + config_path."
    status: fixed
    planned_in: M78
    fix_applied_date: 2026-07-23
    verified_in_audit: audit-099
    escalated_to: null

  - audit_id: audit-098
    finding_id: F-098-05
    severity: low
    file: agent/tasks/milestone-78-coderabbit-optionality-foundation/task-258-e2e-degradation.md
    finding: "task-258 'register test in CI' step is wrong — run-e2e-tests.sh:90 auto-discovers e2e/*.test.sh"
    fix_target: "Remove CI-registration step; note auto-discovery + offline (--skip-network) requirement."
    status: fixed
    planned_in: M78
    fix_applied_date: 2026-07-23
    verified_in_audit: audit-099
    escalated_to: null

  - audit_id: audit-098
    finding_id: F-098-06
    severity: low
    file: agent/milestones/milestone-78-coderabbit-optionality-foundation.md
    finding: "route-244..249 referenced but no route files on disk (not validate-blocking; M73 had them)"
    fix_target: "Note 'routes created at /acp-dispatch time' in milestone, or create stubs."
    status: fixed
    planned_in: M78
    fix_applied_date: 2026-07-23
    verified_in_audit: audit-099
    escalated_to: null

  - audit_id: audit-098
    finding_id: F-098-07
    severity: low
    file: agent/tasks/milestone-78-coderabbit-optionality-foundation/task-260-m78-closure.md
    finding: "version bump under-specified — 10 stamped files incl. AGENTS.md header-sync gate"
    fix_target: "Reference /acp-version-update; enumerate CLAUDE/AGENT/AGENTS/README/CHANGELOG/package.yaml/progress/identity."
    status: fixed
    planned_in: M78
    fix_applied_date: 2026-07-23
    verified_in_audit: audit-099
    escalated_to: null

  # ── AUDIT-100 FINDINGS — M80 PRE-IMPL READINESS (2026-07-24) ────────────────
  # All 5 folded into M80 tasks via /acp-plan amendment same session. Verify at task-268.
  - audit_id: audit-100
    finding_id: F-100-01
    severity: low
    file: agent/tasks/milestone-80-e2e-debt-carryover-closure/task-266-behavior-mismatch-reconcile.md
    finding: "post-milestone-sweep root cause is a missing executable bit (git mode 100644 on acp.post-milestone-sweep.sh), not a behavior mismatch; the test's `|| true # Windows` does not suppress the recorded FAIL"
    fix_target: "task-266: fix via chmod +x + git update-index --chmod=+x agent/scripts/acp.post-milestone-sweep.sh"
    status: fixed
    planned_in: M80
    fix_applied_date: 2026-07-24
    verified_in_audit: m80-closure-2026-07-24
    escalated_to: null

  - audit_id: audit-100
    finding_id: F-100-02
    severity: low
    file: agent/tasks/milestone-80-e2e-debt-carryover-closure/task-266-behavior-mismatch-reconcile.md
    finding: "acp.version exit-code (1 vs 2 on missing AGENT.md) has NO documented convention (command doc silent) — free choice; also acp.version-check.sh has duplicate ERR traps (lines 7-8)"
    fix_target: "task-266: pick 1 or 2, document the contract in the script header; remove the duplicate ERR trap"
    status: fixed
    planned_in: M80
    fix_applied_date: 2026-07-24
    verified_in_audit: m80-closure-2026-07-24
    escalated_to: null

  - audit_id: audit-100
    finding_id: F-100-03
    severity: medium
    file: agent/tasks/milestone-80-e2e-debt-carryover-closure/task-265-test-side-e2e-fixes.md
    finding: "AUTO-SYNC TRAP: .github/copilot-instructions.md is auto-generated from AGENTS.md by the pre-commit hook; fixing the e2e-workflow 'light mode' failure by editing copilot-instructions.md directly is reverted on commit"
    fix_target: "task-265: fix test-side (regex to match 'light + full modes') OR edit AGENTS.md source; never edit copilot-instructions.md directly"
    status: fixed
    planned_in: M80
    fix_applied_date: 2026-07-24
    verified_in_audit: m80-closure-2026-07-24
    escalated_to: null

  - audit_id: audit-100
    finding_id: F-100-04
    severity: low
    file: agent/tasks/milestone-80-e2e-debt-carryover-closure/task-265-test-side-e2e-fixes.md
    finding: "validate-cross-layer `cp package.json` occurs at THREE sites (lines 23, 59, 74); project has no root package.json (uses package.yaml) — all three must be fixed"
    fix_target: "task-265: make each cp conditional or use package.yaml at all 3 sites"
    status: fixed
    planned_in: M80
    fix_applied_date: 2026-07-24
    verified_in_audit: m80-closure-2026-07-24
    escalated_to: null

  - audit_id: audit-100
    finding_id: F-100-05
    severity: low
    file: agent/tasks/milestone-80-e2e-debt-carryover-closure/task-266-behavior-mismatch-reconcile.md
    finding: "project-update empty output = script exits before its tag logic (acp.project-update.sh:227 emits 'Added tag'); likely the --add-tag test block's test-project registration, not the script. version-check exit-code change is low-risk (no test/script depends on exit 1)"
    fix_target: "task-266: trace the --add-tag block's fixture setup (register_project) before touching the script"
    status: fixed
    planned_in: M80
    fix_applied_date: 2026-07-24
    verified_in_audit: m80-closure-2026-07-24
    escalated_to: null

  # ── AUDIT-101 FINDINGS — M81 PRE-IMPL READINESS (2026-07-24) ────────────────
  # Fold into M81 plan via /acp-plan amendment before /acp-proceed.
  - audit_id: audit-101
    finding_id: F-101-01
    severity: high
    file: agent/milestones/milestone-81-coderabbit-integration-layer.md
    finding: "Milestone says 'Supersedes (partially) ADR-19' — ADR-19 is DO NOT re-open; must use ADR-21 carve-out language, not supersede"
    description: "Illegal reopen risk. ADR-22 must carve CodeRabbit-only M81 out of ADR-19's Aikido-coupled gate while leaving ADR-19 in force for Aikido/M76/M77."
    fix_target: "task-269: rewrite milestone + write ADR-22 as carve-out (not supersede/reopen)"
    status: fixed
    planned_in: M81
    fix_applied_date: 2026-07-24
    verified_in_audit: task-269
    escalated_to: null

  - audit_id: audit-101
    finding_id: F-101-02
    severity: high
    file: agent/tasks/milestone-81-coderabbit-integration-layer/task-272-review-recurring-wiring.md
    finding: "task-272 assumes weekly-code-review has addable steps — progress.yaml entry is a single command string"
    description: "recurring_tasks weekly-code-review command: /acp-review --report --carryover — no step array. Conditional CodeRabbit behavior must live in review doc/helper or a wrapper script referenced by command:."
    fix_target: "task-272: implement via /acp-review augmentation and/or thin wrapper script; do not invent step list"
    status: fixed
    planned_in: M81
    fix_applied_date: 2026-07-28
    verified_in_audit: agent/commands/acp.review.md#CodeRabbit-Augmentation
    escalated_to: null

  - audit_id: audit-101
    finding_id: F-101-03
    severity: medium
    file: agent/tasks/milestone-81-coderabbit-integration-layer/task-270-findings-import.md
    finding: "task-270 invents carryover fields source: coderabbit and planned_in: M81-import — not live ledger shape"
    description: "Validator maps schema description→finding; live entries use lowercase severity, finding, planned_in: M81, file, fix_target. Invented fields risk validate/ledger drift."
    fix_target: "task-270: match live carryover entry shape; put origin in finding/notes text"
    status: fixed
    planned_in: M81
    fix_applied_date: 2026-07-28
    verified_in_audit: task-270-findings-import.md
    escalated_to: null

  - audit_id: audit-101
    finding_id: F-101-04
    severity: medium
    file: agent/tasks/milestone-81-coderabbit-integration-layer/task-269-adr22-policy-map-lite.md
    finding: "task-269 frontmatter gate blocks ADR-22 writing until consumer findings exist — ADR must land before gate"
    description: "Adoption gate should block import/integration tasks 270-274 only; ADR-22 + policy map + wiki sync are ungated planning/docs."
    fix_target: "task-269: remove gate from frontmatter; document gate applies to 270+"
    status: fixed
    planned_in: M81
    fix_applied_date: 2026-07-24
    verified_in_audit: task-269
    escalated_to: null

  - audit_id: audit-101
    finding_id: F-101-05
    severity: high
    file: agent/tasks/milestone-81-coderabbit-integration-layer/task-270-findings-import.md
    finding: "Speculative --pr/API import path without verified CodeRabbit contract or committed fixture (F-098-04 class)"
    description: "v1 must be --input file only against tests/fixtures/coderabbit-findings-sample.json from real sanitized export. Defer network/PR fetch until API verified."
    fix_target: "task-270: fixture-first; drop --pr from M81 v1; create tests/fixtures/"
    status: fixed
    planned_in: M81
    fix_applied_date: 2026-07-28
    verified_in_audit: task-270-findings-import.md
    escalated_to: null

  - audit_id: audit-101
    finding_id: F-101-06
    severity: medium
    file: agent/tasks/milestone-81-coderabbit-integration-layer/task-272-review-recurring-wiring.md
    finding: "task-272 references /acp-findings-import slash command but task-270 is script-first with no command doc"
    description: "Inconsistent surface: either script-only docs everywhere or full command + 5-surface wrappers. Prefer script-only for M81."
    fix_target: "task-272: reference bash agent/scripts/acp.findings-import.sh only"
    status: fixed
    planned_in: M81
    fix_applied_date: 2026-07-28
    verified_in_audit: task-272-review-recurring-wiring.md; acp.review.md
    escalated_to: null

  - audit_id: audit-101
    finding_id: F-101-07
    severity: medium
    file: agent/tasks/milestone-81-coderabbit-integration-layer/task-269-adr22-policy-map-lite.md
    finding: "Policy map owner:coderabbit must not skip ACP Phase 1 / critical rules (SC-01 etc.) when CodeRabbit active"
    description: "Layered defense: Phase 1 deterministic rules never deferred. Only Phase 2 semantic overlap may be annotated as also covered by CodeRabbit."
    fix_target: "task-269/272: bind Phase 1 never-deferred rule in policy map + review doc"
    status: fixed
    planned_in: M81
    fix_applied_date: 2026-07-24
    verified_in_audit: task-269
    escalated_to: null

  - audit_id: audit-101
    finding_id: F-101-08
    severity: low
    file: agent/wiki/coderabbit-integration.md
    finding: "Wiki/configurables/research still point to ADR-19 → /acp-plan M74 for findings-import"
    description: "Stale consumer guidance after M81 plan. Update roadmap to M81/ADR-22; keep M74-M77 as deferred Aikido/golden-path track."
    fix_target: "task-269: sync wiki, configurables comment, research §5"
    status: fixed
    planned_in: M81
    fix_applied_date: 2026-07-24
    verified_in_audit: task-269
    escalated_to: null

  - audit_id: coderabbit-local-2026-07-24
    finding_id: F-M82-01
    severity: medium
    file: scripts/acp-validate.ts
    finding: "Relative ACP_SCHEMAS_DIR overrides are cwd-relative, not repo-root-relative"
    description: "SCHEMAS_DIR uses process.env.ACP_SCHEMAS_DIR ?? repoPath(...). A relative override resolves from cwd (often scripts/ in CI), breaking schema loading. Absolute overrides and unset default are fine."
    fix_target: "Resolve relative ACP_SCHEMAS_DIR via repoPath(); keep absolute paths as-is"
    status: fixed
    planned_in: M82
    fix_applied_date: 2026-07-24
    verified_in_audit: m82-remediation
    escalated_to: null

  - audit_id: coderabbit-local-2026-07-24
    finding_id: F-M82-02
    severity: high
    file: scripts/acp-validate.ts
    finding: "GitHub API call via shell-interpolated execSync(gh api …) after parsing origin URL"
    description: "resolveOriginGithubRepo + downstream gh api should use execFileSync with argv array; validate owner/repo segments and approved GitHub hostnames before use."
    fix_target: "Replace shell execSync with execFileSync('gh', ['api', endpoint], …); harden URL parse"
    status: fixed
    planned_in: M82
    fix_applied_date: 2026-07-24
    verified_in_audit: m82-remediation
    escalated_to: null

  - audit_id: coderabbit-local-2026-07-24
    finding_id: F-M82-03
    severity: high
    file: agent/scripts/acp.project-update.sh
    finding: "current_tags yaml_query runs once before ADD_TAGS loop — duplicate tags risk on multi-add"
    description: "Reading tags once before mutating the registry can miss prior-iteration updates when adding multiple tags."
    fix_target: "Re-query current_tags inside the ADD_TAGS loop body before each mutation"
    status: fixed
    planned_in: M82
    fix_applied_date: 2026-07-24
    verified_in_audit: m82-remediation
    escalated_to: null

  - audit_id: coderabbit-local-2026-07-24
    finding_id: F-M82-04
    severity: low
    file: agent/scripts/acp.post-milestone-sweep.sh
    finding: "Gate 5 failure message may omit TOTAL_TOKENS > TOTAL_MAX when TOKEN_FAILS is zero"
    description: "Total-budget violation should be reported even if per-file TOKEN_FAILS count is zero."
    fix_target: "Include total-budget violation in fail_gate message when TOTAL_TOKENS exceeds TOTAL_MAX"
    status: fixed
    planned_in: M82
    fix_applied_date: 2026-07-24
    verified_in_audit: m82-remediation
    escalated_to: null

  - audit_id: coderabbit-local-2026-07-24
    finding_id: F-M82-05
    severity: low
    file: agent/scripts/acp.review-scan.sh
    finding: "SH-01 flags sourced libraries (e.g. acp.coderabbit.sh) that deliberately omit set -euo pipefail"
    description: "Phase 1 scan reported HIGH on acp.coderabbit.sh; file documents sourced-library exemption. Scanner should allowlist sourced libs or skip files with explicit exemption comment."
    fix_target: "Improve SH-01 to skip sourced function libraries (or honor exemption marker)"
    status: fixed
    planned_in: M82
    fix_applied_date: 2026-07-24
    verified_in_audit: m82-remediation
    escalated_to: null

  - audit_id: coderabbit-local-2026-07-24
    finding_id: F-M82-06
    severity: low
    file: agent/reports/coderabbit-local-2026-07-24/MANIFEST.md
    finding: "M82 CLI campaign incomplete — e2e and .github/workflows chunks blocked by CodeRabbit rate limits"
    description: "Follow-up completed the e2e chunk on retry with 3 findings addressed in e2e hardening. .github/workflows remained rate-limited; that retry is an optional ops residual, so this carryover is closed."
    fix_target: "Ops: rerun blocked chunks; append findings to this campaign or a follow-up report"
    status: fixed
    planned_in: M82
    fix_applied_date: 2026-07-24
    verified_in_audit: m82-remediation
    escalated_to: null

  - audit_id: acp-review-2026-07-24
    finding_id: F-M82-07
    severity: high
    file: scripts/package.json
    finding: "npm audit high — js-yaml 4.0.0–4.2.0 quadratic CPU via YAML merge-key chains"
    description: "scripts/ npm audit --audit-level=high reported js-yaml advisory; vitest is already ^3.2.7 (prior CR-001/002 vitest CVEs addressed)."
    fix_target: "cd scripts && npm audit fix (or bump js-yaml); re-run vitest"
    status: fixed
    planned_in: M82
    fix_applied_date: 2026-07-24
    verified_in_audit: m82-remediation
    escalated_to: null

  - audit_id: audit-102
    finding_id: F-102-01
    severity: high
    file: agent/scripts/acp.review-scan.sh
    finding: "Multi-path invocation silently drops all but the last path — documented self-review recipe scanned only agent/scripts/"
    description: "Arg loop assigns TARGET=\"$1\" per path instead of accumulating, so `acp.review-scan.sh --ci scripts/ agent/scripts/` (acp.review.md:71) scans agent/scripts/ only. Unmasked 2 real HIGH findings in scripts/. M82 review-002 Phase 1 result understated scope."
    fix_target: "acp.review-scan.sh: accumulate paths into an array; scan every path"
    status: fixed
    planned_in: M83
    fix_applied_date: 2026-07-27
    verified_in_audit: e2e/acp.review-scan.test.sh#B1
    escalated_to: null

  - audit_id: audit-102
    finding_id: F-102-02
    severity: high
    file: agent/scripts/acp.review-scan.sh
    finding: "--self documented in acp.review.md flag table and self-review recipe but unimplemented in the scanner (exits 2)"
    description: "acp.review.md:81 and :347 define --self path resolution (scripts/, agent/scripts/, agent/commands/, e2e/). The scanner treats --self as a path and exits 2 'not found'."
    fix_target: "acp.review-scan.sh: implement --self expanding to the four documented paths, skipping missing dirs"
    status: fixed
    planned_in: M83
    fix_applied_date: 2026-07-27
    verified_in_audit: e2e/acp.review-scan.test.sh#B2
    escalated_to: null

  - audit_id: audit-102
    finding_id: F-102-03
    severity: medium
    file: agent/scripts/acp.review-scan.sh
    finding: "*.mjs/*.cjs scanned in file mode but omitted from directory find traversal — silent scope gap"
    description: "scan_path case at :133 accepts mjs/cjs; the find at :141 lists only ts/tsx/js/jsx/sh, so mjs/cjs under a directory are never scanned. Verified empirically."
    fix_target: "acp.review-scan.sh: add -o -name '*.mjs' -o -name '*.cjs' to the find predicate"
    status: fixed
    planned_in: M83
    fix_applied_date: 2026-07-27
    verified_in_audit: e2e/acp.review-scan.test.sh#B3
    escalated_to: null

  - audit_id: audit-102
    finding_id: F-102-04
    severity: medium
    file: agent/commands/acp.review.md
    finding: "Doc claims 56 rules 'cannot be scripted'; at least 30 are deterministic and 2 (YM-03, ACP-02) are already automated in acp-validate.ts"
    description: "Phase 1/2 table (:41,:56) understates automatable surface ~4x, discouraging automation that CodeRabbit rate limiting now makes necessary. Reclassification in audit-102 Gap Analysis."
    fix_target: "acp.review.md: correct Phase 1/Phase 2 counts and tables after M83 Phase 3 rule expansion"
    status: fixed
    planned_in: M83
    fix_applied_date: 2026-07-27
    verified_in_audit: e2e/acp.review.test.sh#B12b
    escalated_to: null

  - audit_id: audit-102
    finding_id: F-102-05
    severity: medium
    file: agent/commands/acp.review.md
    finding: "shellcheck is installed and covers SH-03 (221 findings on agent/scripts/) but is not wired into /acp-review"
    description: "SH-03 (no unquoted variables) is an Appendix A rule with no implementation, while shellcheck delivers it plus SC2155/SC2034 classes at zero cost. Should be gated behind command -v per the 3-gate optional-tool pattern."
    fix_target: "M83 Phase 2: wrap shellcheck -f gcc -S warning, map to SH-03, allowlist accepted classes"
    status: fixed
    planned_in: M83
    fix_applied_date: 2026-07-27
    verified_in_audit: e2e/acp.review-scan.test.sh#B21-B22
    escalated_to: null

  - audit_id: audit-102
    finding_id: F-102-06
    severity: low
    file: agent/commands/acp.review.md
    finding: "Rule ownership between /acp-validate and /acp-review undocumented — YM-03 and ACP-02 double-counted as review-semantic"
    description: "scripts/acp-validate.ts:1913 implements version consistency (YM-03) and :2182 command E2E coverage (ACP-02), but acp.review.md counts both among its unimplemented semantic rules."
    fix_target: "Document validate-vs-review rule ownership in acp.review.md and coderabbit-policy-map-lite.md"
    status: fixed
    planned_in: M83
    fix_applied_date: 2026-07-27
    verified_in_audit: e2e/acp.review.test.sh#B12b
    escalated_to: null

  - audit_id: audit-102
    finding_id: F-102-07
    severity: medium
    file: agent/commands/acp.review.md
    finding: "CH-05 duplicate-code detection has no implementation path; needs AST fingerprinting, not regex"
    description: "dupehound (MIT, Rust, tree-sitter + winnowing, offline, no rate limit) is the candidate, but is v0.1.2 with 153 total downloads — adopt via the 3-gate optional-external-tool pattern only, never as a dependency. Unlike M81/CodeRabbit there is no fixture gate: a real --json fixture can be generated locally."
    fix_target: "M83 Phase 4: ADR for local-deterministic-analyzer class + acp.dupehound.sh 3-gate helper + local fixture"
    status: fixed
    planned_in: M83
    fix_applied_date: 2026-07-27
    verified_in_audit: agent/scripts/acp.dupehound.sh + tests/fixtures/dupehound-sample.json
    escalated_to: null

  - audit_id: audit-102
    finding_id: F-102-08
    severity: medium
    file: e2e/acp.review.test.sh
    finding: "Review E2E asserts only command-doc content — no test executes acp.review-scan.sh, which is why F-102-01/02 survived a full review campaign"
    description: "248 lines of assert_contains against acp.review.md, package.yaml, taxonomy.yml. Zero scanner invocations, so multi-path scope loss and the missing --self flag were undetectable by CI."
    fix_target: "M83 Phase 1 T-e: E2E executing the scanner — multi-path, --self, .mjs, exit codes, allowlist branches"
    status: fixed
    planned_in: M83
    fix_applied_date: 2026-07-27
    verified_in_audit: e2e/acp.review-scan.test.sh
    escalated_to: null

  - audit_id: audit-103
    finding_id: F-103-01
    severity: high
    file: agent/scripts/acp.review-scan.sh
    finding: "No comment or string-literal stripping — every line-regex rule fires inside comments and string literals"
    description: "Measured 2/2 false positives on a clean fixture: a TS-01 hit on a code comment and one on a string literal. Root cause of F-103-05/06 too. Blocks safe expansion of the ruleset."
    fix_target: "acp.review-scan.sh: strip comments and string literals (or tokenize) before applying line regexes"
    status: fixed
    planned_in: M83
    fix_applied_date: 2026-07-27
    verified_in_audit: e2e/acp.review-scan.test.sh#B10
    escalated_to: null

  - audit_id: audit-103
    finding_id: F-103-02
    severity: high
    file: agent/scripts/acp.review-scan.sh
    finding: "EH-01 uses substring test 'try' not in body — any body containing retry/telemetry/entry/country silently disables the rule"
    description: "acp.review-scan.sh:102. Proven: an async function with an unhandled await and the string 'retry' in its body produces no finding. Suppression words are common in exactly the async retry/telemetry code EH-01 targets."
    fix_target: "acp.review-scan.sh:102: use word-boundary/token matching for try and .catch( instead of substring 'in'"
    status: fixed
    planned_in: M83
    fix_applied_date: 2026-07-27
    verified_in_audit: e2e/acp.review-scan.test.sh#B12
    escalated_to: null

  - audit_id: audit-103
    finding_id: F-103-03
    severity: high
    file: agent/scripts/acp.review-scan.sh
    finding: "SC-01 misses all real-world token formats — 0/4 recall on ghp_, AKIA, xoxb-, and 'const secret ='"
    description: "Pattern 1 lacks bare 'secret' with = assignment; pattern 2 requires a colon. No known-prefix patterns and no entropy. gitleaks ships ~200 rules, TruffleHog 800+. Industry guidance ranks secrets as the highest-impact lowest-FP rule; ours has the worst recall of the eight."
    fix_target: "Decide secrets strategy: delegate to gitleaks via the 3-gate optional-tool pattern, plus prefix patterns as always-on fallback. Do not grow hand-rolled regexes."
    status: fixed
    planned_in: M83
    fix_applied_date: 2026-07-27
    verified_in_audit: e2e/acp.review-scan.test.sh#B27
    escalated_to: null

  - audit_id: audit-103
    finding_id: F-103-04
    severity: high
    file: agent/scripts/acp.review-scan.sh
    finding: "TS-02 misses arrow functions, generics, export default, and multi-line signatures — 0/4 recall"
    description: "Pattern '^export (async )?function [a-zA-Z0-9_]+\\([^)]*\\)' cannot match export const f = () =>, export function f<T>(, export default function, or params spanning lines. Multi-line signatures are common in real TypeScript."
    fix_target: "acp.review-scan.sh:50-54: broaden TS-02 to arrow/generic/default forms; handle multi-line signatures"
    status: fixed
    planned_in: M83
    fix_applied_date: 2026-07-27
    verified_in_audit: e2e/acp.review-scan.test.sh#B16-B18
    escalated_to: null

  - audit_id: audit-103
    finding_id: F-103-05
    severity: medium
    file: agent/scripts/acp.review-scan.sh
    finding: "TS-01 misses any inside generic parameters — Record<string, any> and Promise<any> undetected"
    description: "Pattern ':\\s*any\\b|as\\s+any\\b' only catches annotation and cast positions, not type arguments. Generic-position any is common in real code."
    fix_target: "acp.review-scan.sh:46: add generic-argument position (e.g. <..., any> and <any>) to the TS-01 pattern"
    status: fixed
    planned_in: M83
    fix_applied_date: 2026-07-27
    verified_in_audit: e2e/acp.review-scan.test.sh#B15
    escalated_to: null

  - audit_id: audit-103
    finding_id: F-103-06
    severity: medium
    file: agent/scripts/acp.review-scan.sh
    finding: "NC-01 anchored at column 0 — misses every indented snake_case declaration"
    description: "Pattern '^(const|let|var) ...' requires the declaration to start at column 0, so any variable inside a function or block is never checked. Most real declarations are indented."
    fix_target: "acp.review-scan.sh:62: allow leading whitespace in the NC-01 anchor"
    status: fixed
    planned_in: M83
    fix_applied_date: 2026-07-27
    verified_in_audit: e2e/acp.review-scan.test.sh#B19
    escalated_to: null

  - audit_id: audit-103
    finding_id: F-103-07
    severity: medium
    file: agent/scripts/acp.review-scan.sh
    finding: "No test/fixture/generated-file exclusion — test data containing dummy credentials will emit CRITICAL findings"
    description: "Directory traversal excludes only node_modules and .git. Test fixtures routinely contain placeholder secrets and intentionally bad patterns; flagging them as CRITICAL is the classic credibility-destroying false positive."
    fix_target: "acp.review-scan.sh: exclude test/spec/fixture/generated paths by default with an opt-in flag to include them"
    status: fixed
    planned_in: M83
    fix_applied_date: 2026-07-27
    verified_in_audit: e2e/acp.review-scan.test.sh#B20
    escalated_to: null

  - audit_id: audit-103
    finding_id: F-103-08
    severity: medium
    file: agent/commands/acp.review.md
    finding: "Secrets section mapped to A05:2025 (Injection); A06/A07/A08:2025 have no rules at all"
    description: "OWASP Top 10:2025 verified current. 6 of 7 mappings correct, but 6a Secrets & Input cites A05:2025 which is Injection, not secrets. A06 Insecure Design, A07 Authentication Failures, A08 Software or Data Integrity Failures are unmapped."
    fix_target: "acp.review.md: correct the 6a mapping; decide and document coverage or explicit non-coverage for A06/A07/A08"
    status: fixed
    planned_in: M83
    fix_applied_date: 2026-07-27
    verified_in_audit: e2e/acp.review.test.sh#B12b
    escalated_to: null

  - audit_id: audit-103
    finding_id: F-103-09
    severity: medium
    file: agent/scripts/acp.integrity-output.sh
    finding: "No baseline mode, inline suppression, or per-rule thresholds — industry-standard false-positive controls absent"
    description: "gitleaks and TruffleHog both ship baseline suppression, inline allowlist comments, and per-rule entropy thresholds. Without these, a single unavoidable false positive has no resolution path except disabling the rule."
    fix_target: "Add baseline file support, an inline suppression comment convention, and per-rule threshold config to the shared emitter"
    status: fixed
    planned_in: M83
    fix_applied_date: 2026-07-27
    verified_in_audit: e2e/acp.review-scan.test.sh#B23-B26; M84 e2e/acp.review-scan.test.sh#B30-B32
    escalated_to: null

  - audit_id: audit-103
    finding_id: F-103-10
    severity: medium
    file: agent/scripts/acp.entropy-scan.sh
    finding: "ACP already implements entropy detection (IG-17) but /acp-review SC-01 does not use it; threshold 4.5 also misses structured tokens"
    description: "acp.entropy-scan.sh:14 sets DEFAULT_THRESHOLD 4.5. Verified it also returns no findings on ghp_/AKIA fixtures — low-entropy structured tokens need prefix patterns, not entropy. Capability is duplicated across commands with neither path effective."
    fix_target: "Share entropy detection between /acp-integrity and /acp-review; tune threshold and add known-prefix patterns for structured tokens"
    status: fixed
    planned_in: M83
    fix_applied_date: 2026-07-27
    verified_in_audit: agent/scripts/acp.entropy-scan.sh --review-sc01
    escalated_to: null

  - audit_id: audit-104
    finding_id: F-104-01
    severity: high
    file: agent/configurables/acp.configurables.yaml
    finding: "Tasks 290/292/293 add preference keys but none updates the _index: array — new keys silently omitted from generated preference files"
    description: "_index is iterated by generate_preferences at acp.preferences.sh:223-256 to enumerate preference paths. Keys absent from it are omitted with no error, and no validator checks _index completeness. dupehound/gitleaks opt-in gates would appear wired while their preferences never materialise."
    fix_target: "Add _index: updates to Steps of tasks 290, 292, 293; consider an _index-parity validator in acp-validate.ts"
    status: fixed
    planned_in: M83
    fix_applied_date: 2026-07-27
    verified_in_audit: agent/configurables/acp.configurables.yaml _index + agent/preferences/acp.default.yaml
    escalated_to: null

  - audit_id: audit-104
    finding_id: F-104-02
    severity: medium
    file: agent/tasks/milestone-83-deterministic-review-engine/task-296-m83-closure.md
    finding: "task-296 files_affected omits scripts/PRD-MAIN.md and IP_REGISTER.md — both exist and are soft version requirements"
    description: "acp.validate.md step 2c lists PRD-MAIN.md (**Version:** X.Y) and IP_REGISTER.md (**Current Version** | X.Y.Z) as soft version checks. Both files exist on disk. The v6.29.0 bump would leave them stale and emit soft warnings."
    fix_target: "task-296: add both files to files_affected and to the Step 6 version file set"
    status: fixed
    planned_in: M83
    fix_applied_date: 2026-07-27
    verified_in_audit: v6.29.0 version bump (PRD-MAIN.md + IP_REGISTER.md)
    escalated_to: null

  - audit_id: audit-104
    finding_id: F-104-03
    severity: medium
    file: agent/tasks/milestone-83-deterministic-review-engine/task-281-executing-e2e-harness.md
    finding: "task-281 says register in the command E2E coverage registry, but the registry keys on commands not scripts"
    description: "agent/schemas/command-e2e-coverage.yaml maps acp.* command names to suites. An acp.review-scan: key would match no command doc and could fail validateCommandE2eCoverage. Correct action is appending to the existing acp.review suites array."
    fix_target: "task-281: append e2e/acp.review-scan.test.sh to acp.review.suites[] rather than creating a new registry key"
    status: fixed
    planned_in: M83
    fix_applied_date: 2026-07-27
    verified_in_audit: command-e2e-coverage.yaml#acp.review
    escalated_to: null

  - audit_id: audit-104
    finding_id: F-104-04
    severity: low
    file: agent/tasks/milestone-83-deterministic-review-engine/task-281-executing-e2e-harness.md
    finding: "tests/fixtures/ does not exist but tasks 281/284/290/292 assume it"
    description: "Addability probed clean — no gitignore rule catches tests/fixtures/, unlike the agent/reports/ bare-dir incident of 2026-07-15. M81 task-270 also claims to create the same directory, so both paths must tolerate pre-existence."
    fix_target: "task-281: explicitly mkdir -p tests/fixtures as a first step"
    status: fixed
    planned_in: M83
    fix_applied_date: 2026-07-27
    verified_in_audit: tests/fixtures/review-scan/
    escalated_to: null

  - audit_id: audit-104
    finding_id: F-104-05
    severity: low
    file: agent/tasks/milestone-83-deterministic-review-engine/task-286-tierc-security-batch.md
    finding: "task-286 SC-15 verification rationale is wrong — scripts/package-lock.json is tracked, so SC-15 passes on tracking not the framework qualifier"
    description: "Task says 'SC-15 does not fire on this repo (lockfiles are development-only here)'. git ls-files confirms scripts/package-lock.json is tracked. The expectation is correct but the stated reason would mislead the implementer."
    fix_target: "task-286: correct the SC-15 verification rationale to reference lockfile tracking"
    status: fixed
    planned_in: M83
    fix_applied_date: 2026-07-28
    verified_in_audit: audit-105-m83-post-impl
    escalated_to: null

  - audit_id: audit-105
    finding_id: F-105-01
    severity: medium
    file: agent/scripts/acp.integrity-output.sh
    finding: "Per-rule severity override and enable/disable config promised in task-295 / F-103-09 fix is not implemented"
    description: "Baseline and inline acp-review-ignore shipped, but teams cannot downgrade SC-10 or disable NC-01 via preferences. task-295 Step 3 and F-103-09 fix_target mention per-rule thresholds; closure marked fixed without this surface."
    fix_target: "Add review.rule_overrides preference map (enabled + severity) read by ig_emit_finding; document in acp.review.md and configurables"
    status: fixed
    planned_in: M84
    fix_applied_date: 2026-07-28
    verified_in_audit: e2e/acp.review-scan.test.sh#B30-B31
    escalated_to: null

  - audit_id: audit-105
    finding_id: F-105-02
    severity: low
    file: agent/scripts/acp.review-scan-ts.py
    finding: "Lexer is a char-walker, not AST/tree-sitter — semantic rules remain pattern-limited"
    description: "Industry SAST tools use AST or tree-sitter for TS/JS. ACP's Python neutralizer handles comments/strings/templates but cannot reason about scope, types, or control flow. Acceptable for Phase 1 but caps precision on complex TS-02/NC rules."
    fix_target: "Document limitation; consider tree-sitter or typescript compiler API only if corpus FP rate rises post-adoption"
    status: fixed
    planned_in: backlog
    fix_applied_date: 2026-07-28
    verified_in_audit: agent/commands/acp.review.md#Scanner-Limitations; acp.review-scan-ts.py
    escalated_to: null

  - audit_id: audit-106
    finding_id: F-106-01
    severity: low
    file: agent/scripts/acp.review-rule-overrides.py
    finding: "YAML preference-file rule_overrides require PyYAML; silent no-op when import fails"
    description: "Project/workspace/user acp.default.yaml overrides are skipped without PyYAML. CI installs it; local dev may not. JSON override file (IG_RULE_OVERRIDES_FILE) and IG_RULE_OVERRIDES_JSON work without PyYAML."
    fix_target: "Document (done in configurables); optional B33 E2E gated on import yaml"
    status: fixed
    planned_in: backlog
    fix_applied_date: 2026-07-28
    verified_in_audit: e2e/acp.review-scan.test.sh#B33; stderr warning in acp.review-rule-overrides.py
    escalated_to: null

  - audit_id: audit-104
    finding_id: F-104-06
    severity: medium
    file: agent/tasks/milestone-83-deterministic-review-engine/task-280-scanner-scope-fixes.md
    finding: "ig_parse_common_args breaks at the first non-flag arg, so the new TARGETS array would append a trailing --ci as a scan path"
    description: "acp.integrity-output.sh:18-28 stops flag parsing at the first positional and returns the rest in IG_REMAINING_ARGS. With task-280's array design, 'acp.review-scan.sh scripts/ --ci' appends --ci as a path. The current scalar code shares the latent bug but the array form makes silent mis-scanning likelier."
    fix_target: "task-280: reject or re-handle flags appearing after positionals; task-281: assert the flags-after-path case"
    status: fixed
    planned_in: M83
    fix_applied_date: 2026-07-27
    verified_in_audit: e2e/acp.review-scan.test.sh#B7
    escalated_to: null

  - audit_id: audit-104
    finding_id: F-104-07
    severity: low
    file: agent/wiki/domain.yml
    finding: "domain.yml:390 claims acp.review.test.sh covers 'acp.review-scan.sh behavioral fixtures' — that coverage never existed"
    description: "F-102-08 established the suite asserts documentation strings only and never executes the scanner. The wiki has advertised scanner test coverage that does not exist, which plausibly contributed to the multi-path scope bug going unnoticed for three months."
    fix_target: "task-281: correct the domain.yml coverage entry when the real behavioural suite lands"
    status: fixed
    planned_in: M83
    fix_applied_date: 2026-07-27
    verified_in_audit: domain.yml#acp.review-scan.test.sh
    escalated_to: null

  # ── AUDIT-107 FINDINGS — F-107 REMEDIATION VERIFICATION (2026-07-28) ────────
  - audit_id: 107
    finding_id: G-107-02
    severity: high
    file: scripts/acp-validate.ts
    finding: "acp-validate.ts does not detect duplicate keys within a sessions.md entry — a corrupted entry validated clean"
    description: "During audit-107 a sessions.md edit deleted the prior entry's header, merging two entries into one block with duplicate done: and key_fact: keys. acp-validate.ts reported '21 entries — all valid' and exited 0. Entry count silently absorbed the merge (21 before and during corruption; 22 after repair). This is the second duplicate-key incident after the 191-key progress.yaml failure; the validator is the only guard between an agent edit and silent memory loss."
    fix_target: "Add per-entry duplicate-key detection for all memory-layer YAML files (sessions.md, lessons.md, patterns.md, decisions.md) in acp-validate.ts. Fail on duplicates rather than last-wins."
    status: fixed
    fix_applied_date: 2026-07-28
    verified_in_audit: "108"
    escalated_to: null
  - audit_id: 107
    finding_id: G-107-07
    severity: medium
    file: tests/fixtures/review-corpus/
    finding: "Review corpus depends on 3 untracked, gitignored lockfile fixtures — CI measures a different corpus than local runs"
    description: "negative/security-project/package-lock.json, negative/errors-batch/package-lock.json and positive/errors-batch/package-lock.json are matched by .gitignore:31 'package-lock.json' and are not committed. On a fresh clone the SC-15 negative case has no lockfile, so 'lockfile is missing' fires as a false positive: SC-15 precision 100% -> 50%, aggregate 97.9%. This still clears the 90% CI gate, so the erosion is masked. acp.review.md:66 claims corpus figures are 'intentionally reproducible' — currently untrue in CI."
    fix_target: "Add a !tests/fixtures/** negation to .gitignore (mirroring the existing !scripts/package-lock.json pattern) and commit the 3 fixtures. Re-run acp.review-measure.sh --ci to confirm 100%/100% on a clean checkout."
    status: fixed
    fix_applied_date: 2026-07-28
    verified_in_audit: "108"
    escalated_to: null
  - audit_id: 107
    finding_id: G-107-08
    severity: low
    file: agent/scripts/acp.package-update.sh
    finding: "acp.package-update.sh:337 uses \\n in a sed replacement — same BSD portability class as F-107-04"
    description: "_sed_i (agent/scripts/acp.common.sh:6) makes the -i flag portable but not the replacement text. Line 337 inserts 'experimental: true' via s/.../\\1\\n          experimental: true/. Darwin 25 BSD sed honours \\n in the replacement (verified) and GNU sed always has, so this is latent rather than broken — but it would emit a literal 'n' on older macOS, silently corrupting manifest.yaml."
    fix_target: "Replace the \\n-in-replacement sed with a portable insert (sed 'a\\' append, awk, or a python3 helper). Audit acp.package-update.sh:340 in the same pass."
    status: fixed
    fix_applied_date: 2026-07-28
    verified_in_audit: "108"
    escalated_to: null

  # ── AUDIT-110 FINDINGS — WINDOWS TIMEOUT ROOT CAUSE (2026-07-28) ────────────
  - audit_id: 110
    finding_id: A-110-04
    severity: medium
    file: agent/scripts/acp.coderabbit.sh
    finding: "coderabbit_active() costs ~1.44s (one preference read) — an instance of A-110-05, not a distinct defect. Original 21.5s figure was a single sample under load (corrected by audit-113 F2-03/F2-04)."
    description: "Same defect class as A-110-01 but in a colder path. coderabbit_active cannot reorder (it must read the preference to know if opted in), so the fix is memoisation plus fixing the underlying preference cost. Not on the scan path at all — audit-111 confirmed acp.review-scan.sh never sources acp.coderabbit.sh (the audit-110 claim that it did was a false positive, see A-110-06). Reachable only from e2e/coderabbit-optionality.test.sh and any future caller, each of which inherits 21.5s."
    fix_target: "Memoise _coderabbit_enabled and the config_path lookup the way acp.gitleaks.sh/_dupehound now do; re-measure coderabbit_active."
    status: fixed
    fix_applied_date: 2026-08-01
    verified_in_audit: "M85 task-302/task-304"
    escalated_to: null
    notes: "Memoised in acp.coderabbit.sh (task-302), matching _ACP_GITLEAKS_PREF_CACHE. Re-measured 2026-08-01: coderabbit_active() 58ms median of 5, well under the <200ms target (was 646ms post-Phase-1)."
  - audit_id: 110
    finding_id: A-110-05
    severity: medium
    file: agent/scripts/acp.preferences.sh
    finding: "get_preference takes ~1.5s per lookup (mean/5) — the preference layer is the deeper root cause. NOTE: the original '13.8s vs 5.5s' comparison was wrong; get_preference_or is a 5-line wrapper that CALLS get_preference, so it cannot be faster (corrected by audit-113 F2-03)."
    description: "A-110-01 was fixed by not calling the preference layer, which sidesteps rather than solves the problem. Reading a single key should be milliseconds, not seconds. The pure-bash YAML walk shows heavy sys time (process/filesystem churn). Every consumer of preferences pays this."
    description_addendum: "Measured 2026-07-28: yaml_parse on a 106-line preference file = 1.37s (~13ms/line). yaml_get caches the AST via YAML_CURRENT_FILE, but acp.preferences.sh calls it inside $( ) command substitutions, and a subshell discards that state — so every layer lookup re-parses. 4 lookups cost 8.93s in-shell vs 15.59s via subshells, so caching helps ~1.75x but the ~2.2s per-call floor (parse AND query) remains. get_preference walks up to 4 layers."
    fix_target: "Two parts: (1) stop defeating the AST cache — have acp.preferences.sh return via a global instead of $( ) per layer; (2) fix the ~2.2s floor in acp.yaml-parser.sh (yaml_parse + yaml_query), or resolve preferences in a single python3/node pass. Re-measure tests/acp.preferences-validate.test.sh, currently 159s against a 180s limit."
    status: fixed
    fix_applied_date: 2026-08-01
    verified_in_audit: "M85 task-301/task-302/task-304"
    escalated_to: null
    notes: "Resolved via task-301 (acp.pref-resolve.py, single stdlib-only python3 process for all four layers) wired into get_preference with a pure-bash fallback (task-302). Re-measured 2026-08-01: get_preference 45ms median of 5, well under the <100ms target (was 854ms post-Phase-1, ~1.5s original)."
  - audit_id: 110
    finding_id: A-110-06
    severity: low
    file: agent/scripts/acp.review-scan.sh
    finding: "RETRACTED — acp.review-scan.sh does NOT source acp.coderabbit.sh; the original finding was a false positive"
    description: "audit-111 re-checked: acp.review-scan.sh sources exactly three files (acp.integrity-output.sh:16, acp.gitleaks.sh:18, acp.dupehound.sh:20). The audit-110 finding came from `grep -l acp.coderabbit.sh` matching line 485, which is a CASE PATTERN inside is_sh_allowlisted()'s SH-01 exclusion list, not a source statement. Third occurrence of the same substring-vs-structure parsing trap (cf. sessions.md weekly-summary split, carryover status:pending in prose). No defect exists; nothing to fix."
    fix_target: "None — finding retracted. Consequence: coderabbit_active() is NOT reachable from the scanner, so A-110-04's risk is lower than originally stated."
    status: fixed
    fix_applied_date: 2026-07-28
    verified_in_audit: "111"
    escalated_to: null
  - audit_id: 110
    finding_id: A-110-07
    severity: medium
    file: tests/acp.preferences-validate.test.sh
    finding: "preferences-validate runs 159s against a 180s limit (12% margin) — inherently flaky on loaded CI runners"
    description: "Measured locally at 159s; acp.project-workflow.test.sh at 76s. Both time out intermittently on macos-latest under parallel load — macOS oscillated pass/fail across five consecutive commits on this branch, independent of the changes in them. Root cause is A-110-05 (preference layer at ~2.2s per lookup), not the tests themselves. Not caused by audit-110's scanner fix; that fix took Windows from failing to passing for the first time."
    fix_target: "Fix A-110-05 to bring these suites well under the limit. Do NOT raise the timeout — audit-110 showed that masks the defect."
    status: fixed
    fix_applied_date: 2026-08-01
    verified_in_audit: "M85 task-304"
    notes: "Root cause (A-110-05) fixed 2026-08-01. Closure required proof beyond one green run — three CONSECUTIVE green E2E runs on all 3 platforms (not just macOS) confirmed: commit 6559ae1/run 30707045524, commit def196d/run 30707352192, commit 7e95a2d/run 30707596784. Getting there also required fixing unrelated bugs surfaced in task-300's own equivalence test (see that task's Resolution note) — none of which were timeout-tuning; the 180s limit was never touched, per this finding's own fix_target."
    escalated_to: null

  # ── M85 IMPLEMENTATION FINDINGS — task-298 halt (2026-07-30) ────────────────
  - audit_id: 113
    finding_id: F2-06
    severity: high
    file: agent/scripts/acp.yaml-parser.sh
    finding: "create_node is DEFINED TWICE (:60 with | escaping, :473 without); bash keeps the later one, so the escaping version is silently shadowed dead code"
    description: "Supersedes and corrects F-112-02, which claimed 'add_node() is dead code'. No function named add_node has ever existed in this file — that finding grepped a name that was never there. The real defect is a duplicate function definition: create_node at :60 escapes `|`, create_node at :473 (commented 'Original create_node for backward compatibility') does not, and bash resolves to the last definition loaded. Verified: `declare -f create_node` shows zero escaping lines. This is the true mechanism behind F-112-01."
    fix_target: "Delete one definition (keep escaping semantics), in task-299. Add a duplicate-function-definition check to the parser test suite so a third definition cannot appear."
    status: fixed
    fix_applied_date: 2026-07-30
    verified_in_audit: "M85-task-299"
    escalated_to: null
  - audit_id: 113
    finding_id: F2-07
    severity: medium
    file: agent/tasks/milestone-85-preference-yaml-performance/task-298-array-backed-ast.md
    finding: "M85 Phase 1 orders task-298 (risky, low value) before task-299 (safe, high value) — fork attribution says the reverse"
    description: "Measured one parse of the 89-node benchmark fixture: 1498 forks total — cut 703 (47%), sed 484 (32%), grep 176, wc 88, awk 46. task-299's parameter-expansion technique replaces the 703 cut forks with ZERO staleness risk. task-298's array cache targets a subset of the 484 sed forks and carries a real staleness hazard: every get_node call site (7 of them) reads via node=$(get_node X), a subshell that discards cache writes, and create_node_and_link mutates a PARENT node's children from inside a subshell at :466, which would leave a caller's cached parent entry stale. 10 AST mutation sites would need synchronising."
    fix_target: "Reorder Phase 1 to run task-299 before task-298, then re-measure and decide whether task-298's remaining benefit justifies its staleness risk on infrastructure with 19 dependents. Requires maintainer decision — the declared DAG has task-299 depends_on task-298."
    status: fixed
    fix_applied_date: 2026-07-30
    verified_in_audit: "M85-task-299"
    escalated_to: null
  - audit_id: 113
    finding_id: F2-08
    severity: medium
    file: agent/scripts/acp.package-install.sh
    finding: "acp.package-install.sh:438 references \\$DIM, which is never assigned anywhere — under set -u this aborts the install with 'DIM: unbound variable'"
    description: "Found while running M85 task-299's dependent suites. e2e/acp.package-install-list.test.sh dies at the 'Scanning for installable files' stage. Confirmed pre-existing and unrelated to M85: identical failure with the parser at HEAD and with task-299's changes applied, and grep shows DIM is never assigned in acp.common.sh or anywhere else. init_colors() defines RED/GREEN/YELLOW/BLUE but not DIM. Out of M85 scope, recorded so it is not rediscovered."
    fix_target: "Either add DIM to init_colors() in acp.common.sh, or replace the reference at acp.package-install.sh:438 with an already-defined colour. Then confirm e2e/acp.package-install-list.test.sh reaches a summary line — it currently produces none, which is why no suite ever reported it as a failure."
    status: fixed
    fix_applied_date: 2026-08-02
    verified_in_audit: "18/18 e2e/acp.package-install-list.test.sh assertions pass"
    escalated_to: null
    fix_note: "Added DIM=$(tput dim) to init_colors() (acp.common.sh:21/28). Getting the suite to actually run (not just past DIM) surfaced 3 more pre-existing set -u/pipefail bugs, all fixed in the same pass: SKIPPED_COUNT and INSTALLED_COUNT were used via += but never initialized (unbound variable); the FILES_TO_PROCESS for-loop broke under bash 3.2's set -u empty-array quirk (fixed with ${FILES_TO_PROCESS[@]:-}, matching the existing convention elsewhere in this file); and the is_experimental=$(grep|grep|grep|grep-v|head) pipeline aborted the whole script under pipefail whenever a file had NO experimental marker (the normal case) because an inner grep legitimately returns 1 on no-match — fixed with || true on all 3 occurrences (lines ~432, ~434, ~783). This is why the suite had never produced a single passing run: each bug masked the next one behind it."
  - audit_id: 113
    finding_id: F2-09
    severity: low
    file: agent/scripts/acp.yaml-parser.sh
    finding: "A `#` inside a quoted YAML value truncates it — comment stripping is unaware of quoting"
    description: "Pre-existing, found while converting the comment-strip sed to parameter expansion in M85 task-298. `quoted_hash: \"tracked #42 open\"` yields `\"tracked ` from yaml_get. The old `sed 's/#.*$//'` and the new `${line%%#*}` behave identically, so task-298 preserved it deliberately rather than silently changing behaviour mid-performance-work. Same class as F-112-01 (delimiter unaware of user data) but in the comment stripper."
    fix_target: "Make comment stripping quote-aware: only treat `#` as a comment when it is outside a quoted scalar and preceded by whitespace or line start. Needs its own task with equivalence assertions, like task-299 had."
    status: fixed
    fix_applied_date: 2026-08-14
    verified_in_audit: "strip_comments quote-aware; yaml_get quoted_hash round-trip; tests/acp.yaml-parser.test.sh F2-09 asserts"
    escalated_to: null
    fix_note: "Quote-aware strip_comments (double/single + fast paths); yaml_parse uses strip_comments; equivalence marks F2-09 expected divergences."
  # ── AUDIT-114 FINDINGS — consumer-project FEEDBACK UPSTREAM PORT (2026-08-14) ─────────
  - audit_id: 114
    finding_id: F-114-02
    severity: high
    file: agent/commands/acp.ci.md
    finding: "ACP Enhanced has no /acp-ci — routing.yml ci-check is a dangling stub; consumer-project ships a working local CI parity command"
    description: "feedback-009 / port guide. Four verify commands exist but none predicts GitHub Actions. Port abstract orchestrator + preference schema; do not copy consumer-project Expo/Firebase step bodies."
    fix_target: "Ship abstract /acp-ci + configurables/ci.yml schema + E2E; wire routing.yml ci-check / git-push suggestions"
    status: fixed
    fix_applied_date: 2026-08-14
    verified_in_audit: task-309/311; acp.ci.sh --doctor; e2e/acp.ci.test.sh
    escalated_to: M86
  - audit_id: 114
    finding_id: F-114-03
    severity: high
    file: agent/commands/acp.pr.md
    finding: "/acp-pr missing upstream; consumer-project v1.2.0 correctly delegates gates to /acp-ci"
    description: "feedback-001b. Must not reintroduce duplicated gate logic. Port after or with abstract /acp-ci."
    fix_target: "Ship /acp-pr + acp.pr.sh that calls acp.ci.sh --fast/--full; wrappers + E2E"
    status: fixed
    fix_applied_date: 2026-08-14
    verified_in_audit: task-312/313; acp.pr.sh delegates to acp.ci.sh; e2e/acp.pr.test.sh
    escalated_to: M86
  - audit_id: 114
    finding_id: F-114-04
    severity: high
    file: agent/scripts/acp.upgrade-guard.sh
    finding: "No upstream-delta.yml / upgrade-guard — forks silently lose single-line enhancements on /acp-version-update"
    description: "consumer-project regression concern. Register + sentinel assertion makes loss visible; prefer-upstream-when-superseded policy."
    fix_target: "Adopt upstream-delta.yml template + acp.upgrade-guard.sh; hook after version-update/package-update"
    status: fixed
    fix_applied_date: 2026-08-14
    verified_in_audit: task-314/315; upstream-delta.yml + upgrade-guard HARD fail; e2e/acp.upgrade-guard.test.sh
    escalated_to: M86
  - audit_id: 114
    finding_id: F-114-05
    severity: high
    file: agent/core/constraints.yml
    finding: "set +e does not suppress ERR trap — not documented in bash_rules (missing in AE and consumer-project trees)"
    description: "feedback-009 §2.1. Copying CI snippets into trapped ACP scripts aborts before status capture."
    fix_target: "Add bash_rule set_plus_e_does_not_suppress_err_trap; document if-context status capture pattern"
    status: fixed
    fix_applied_date: 2026-08-14
    verified_in_audit: task-306; constraints.yml set_plus_e_does_not_suppress_err_trap
    escalated_to: M86
  - audit_id: 114
    finding_id: F-114-06
    severity: high
    file: agent/patterns
    finding: "No core contract for SKIP tri-state / fail-closed on zero executed units / assert-output-not-exit-code"
    description: "feedback-009 §2.2/2.5/2.6 and feedback-008 proxy-guard class. False greens worse than no check."
    fix_target: "Document reporting contracts; enforce in /acp-ci and other external-tool wrappers; optional executed_steps in command-e2e-coverage.yaml"
    status: fixed
    fix_applied_date: 2026-08-14
    verified_in_audit: task-306/311; local.false-green-contracts.md + e2e fail-closed
    escalated_to: M86
  - audit_id: 114
    finding_id: F-114-09
    severity: medium
    file: agent/scripts/acp.review-scan.sh
    finding: "consumer-project review-scan.sh diverged from AE M83 (+75/-7) with feedback-008 precision fixes"
    description: "acp.review.md identical; scanner script is not. Blind overwrite would lose either M83 or consumer-project fixes."
    fix_target: "Diff-merge using agent/reports/consumer-project-port-inbox-2026-08-14/acp.review-scan.sh.consumer-project-vs-ae.diff; re-run review E2E corpus"
    status: fixed
    fix_applied_date: 2026-08-14
    verified_in_audit: "task-316; e2e 66/66; review-measure --ci 47/47 @ 100%; merge notes m86-review-scan-merge-notes.md"
    escalated_to: "M86 task-316"
    fix_note: "Hunk-classified merge: take consumer-project precision (8) + hybrid portability-check skip (1); kept AE M83 SC-15/flag-parse/corpus/rule_overrides."
  - audit_id: 114
    finding_id: F-114-07
    severity: high
    file: agent/patterns/local.false-green-contracts.md
    finding: "No core contract to assert output invariants (not exit-code proxies) — feedback-008/009 class"
    description: "audit-114 F-114-07 was in the report but missing from the carryover ledger until audit-115. Wrapped tools whose CI contract is 'output contains X' must assert X."
    fix_target: "FG contracts in task-306; enforce in /acp-ci and review-scan merge (316/317)"
    status: fixed
    fix_applied_date: 2026-08-14
    verified_in_audit: task-306/317; FG-5 output asserts + rule-verification-discipline pattern
    escalated_to: M86
  - audit_id: 114
    finding_id: F-114-08
    severity: medium
    file: agent/core/routing.yml
    finding: "routing.yml git-push/git-pr still point at dangling ci-check stub with no command"
    description: "audit-114 F-114-08 missing from ledger until audit-115. Same class as feedback-001 git-pr stub."
    fix_target: "task-310 wire acp-ci / acp-pr suggestions"
    status: fixed
    fix_applied_date: 2026-08-14
    verified_in_audit: task-310; routing.yml acp-ci/acp-pr; common.sh help
    escalated_to: M86
  - audit_id: 115
    finding_id: F-114-11
    severity: medium
    file: agent/scripts/acp.version-update.sh
    finding: "Version-update overwrite remains a fork hazard; upgrade-guard complements but must HARD-fail"
    description: "audit-114 F-114-11 + audit-115 P-UG-1. Script now has --diff/--preserve flags (post-080) but no upgrade-guard hook."
    fix_target: "task-314 HARD-fail hook when upstream-delta.yml present"
    status: fixed
    fix_applied_date: 2026-08-14
    verified_in_audit: task-314; version-update P-UG-1 HARD fail hook
    escalated_to: M86
  - audit_id: 115
    finding_id: F3-01
    severity: high
    file: agent/tasks/milestone-86-consumer-project-field-feedback-port/task-309-acp-ci-orchestrator.md
    finding: "Pre-impl: step bodies path was scripts/acp-ci-steps.sh — wrong convention"
    description: "Amended to agent/scripts/acp.ci-steps.sh (P-PATH-1)."
    fix_target: "Plan amended 2026-08-14"
    status: fixed
    fix_applied_date: 2026-08-14
    verified_in_audit: "115"
    escalated_to: null
  - audit_id: 115
    finding_id: F3-05
    severity: high
    file: agent/tasks/milestone-86-consumer-project-field-feedback-port/task-321-v6310-closure.md
    finding: "Pre-impl: closure DAG omitted 316/317 — milestone could ship without scanner merge"
    description: "Amended 319 depends_on +316; 321 depends_on +316 +317."
    fix_target: "Plan amended 2026-08-14"
    status: fixed
    fix_applied_date: 2026-08-14
    verified_in_audit: "115"
    escalated_to: null

  # ── AUDIT-116 / REVIEW-004 — M86 POST-SHIP (2026-08-14) ───────────────────
  - audit_id: 116
    finding_id: F-116-01
    severity: high
    file: agent/scripts/acp.ci-steps.sh
    finding: "Malformed shellcheck disable directive (em-dash) → SC1125; --full shellcheck fails"
    description: "review R-004-01. Em-dash after disable=SC2086 invalidates the directive."
    fix_target: "Use # shellcheck disable=SC2086 # rationale"
    status: fixed
    fix_applied_date: 2026-08-14
    verified_in_audit: "116"
    escalated_to: null
  - audit_id: 116
    finding_id: F-116-02
    severity: medium
    file: agent/scripts/acp.ci-steps.sh
    finding: "e2e-matrix omitted --skip-network contrary to GH Actions and command contract"
    description: "review R-004-02. e2e-smoke and e2e-tests.yaml use --skip-network."
    fix_target: "Pass --skip-network; update ci.yml description"
    status: fixed
    fix_applied_date: 2026-08-14
    verified_in_audit: "116"
    escalated_to: null
  - audit_id: 116
    finding_id: F-116-03
    severity: low
    file: README.md
    finding: "README still said 70 commands after M86 shipped 72 acp.*"
    description: "review R-004-03"
    fix_target: "Update install table + note + tree line"
    status: fixed
    fix_applied_date: 2026-08-14
    verified_in_audit: "116"
    escalated_to: null
  - audit_id: 116
    finding_id: F-116-04
    severity: low
    file: agent/progress.yaml
    finding: "notes still counted 70 acp.* command docs"
    description: "review R-004-04"
    fix_target: "74 command docs (72 acp + 2 git)"
    status: fixed
    fix_applied_date: 2026-08-14
    verified_in_audit: "116"
    escalated_to: null
  - audit_id: 116
    finding_id: F-116-05
    severity: low
    file: agent/progress.yaml
    finding: "project.description still said M86 PLANNED / F-114 open"
    description: "review R-004-05"
    fix_target: "Refresh description for v6.31.0 ship state"
    status: fixed
    fix_applied_date: 2026-08-14
    verified_in_audit: "116"
    escalated_to: null
  - audit_id: 116
    finding_id: F-116-06
    severity: low
    file: agent/wiki/domain.yml
    finding: "acp.ci / acp.pr in categories but missing purpose entries"
    description: "review R-004-06"
    fix_target: "Add purpose entries"
    status: fixed
    fix_applied_date: 2026-08-14
    verified_in_audit: "116"
    escalated_to: null
  - audit_id: 116
    finding_id: F-116-07
    severity: low
    file: agent/commands/acp.ci.md
    finding: "ACP_CI_CONFIG / ACP_CI_STEPS_LIB undocumented"
    description: "review R-004-07"
    fix_target: "Document env overrides in command doc"
    status: fixed
    fix_applied_date: 2026-08-14
    verified_in_audit: "116"
    escalated_to: null
  # ── AUDIT-117 / REVIEW-005 — M81 POST-SHIP (2026-08-14) ───────────────────
  - audit_id: 117
    finding_id: F-117-01
    severity: high
    file: agent/scripts/acp.findings-import.sh
    finding: "Invalid JSON produced Python traceback + bare ERR line"
    description: "review R-005-01"
    fix_target: "Catch JSONDecodeError; if-context status capture"
    status: fixed
    fix_applied_date: 2026-08-14
    verified_in_audit: "117"
    escalated_to: null
  - audit_id: 117
    finding_id: F-117-02
    severity: medium
    file: e2e/coderabbit-integration.test.sh
    finding: "SC2034 unused OUT_A/OUT_B/OUT_D"
    description: "review R-005-02"
    fix_target: "Discard unused captures"
    status: fixed
    fix_applied_date: 2026-08-14
    verified_in_audit: "117"
    escalated_to: null
  - audit_id: 117
    finding_id: F-117-03
    severity: medium
    file: e2e/coderabbit-integration.test.sh
    finding: "Missing E2E for dry-run / NDJSON / invalid JSON"
    description: "review R-005-03"
    fix_target: "Add cases E–G"
    status: fixed
    fix_applied_date: 2026-08-14
    verified_in_audit: "117"
    escalated_to: null
  - audit_id: 117
    finding_id: F-117-04
    severity: low
    file: agent/tasks/milestone-81-coderabbit-integration-layer/task-274-m81-closure.md
    finding: "Stale v6.29.0 closure prose after v6.32.0 ship"
    description: "review R-005-04"
    fix_target: "Sync to v6.32.x"
    status: fixed
    fix_applied_date: 2026-08-14
    verified_in_audit: "117"
    escalated_to: null
  - audit_id: 117
    finding_id: F-117-05
    severity: low
    file: e2e/coderabbit-integration.test.sh
    finding: "Case C did not assert major→high severity map"
    description: "review R-005-05"
    fix_target: "Assert severity: high in ledger"
    status: fixed
    fix_applied_date: 2026-08-14
    verified_in_audit: "117"
    escalated_to: null

  # ── REVIEW-006 — WEEKLY SELF-REVIEW (2026-08-27) ───────────────────────────
  - audit_id: review-006
    finding_id: F-R006-01
    severity: high
    file: scripts/package.json
    finding: "js-yaml 4.x (and nested 3.x via gray-matter) vulnerable to GHSA-5p4m-2wfm-xmqj !!omap quadratic CPU"
    description: "npm audit --omit=dev reports 1 high (js-yaml). Patched versions are 4.3.1 and 3.15.1. Dev tree also has nanoid <3.3.18 (vitest)."
    fix_target: "Bump js-yaml to 4.3.1; npm overrides for nested 3.x → 3.15.1; npm audit fix; re-run npm audit in scripts/"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "134"
    escalated_to: null
  - audit_id: review-006
    finding_id: F-R006-02
    severity: high
    file: scripts/acp-bootstrap.sh
    finding: "Bootstrap entry point missing set -euo pipefail + trap ERR (has set -e and set -o pipefail only)"
    description: "SH-01 HIGH. Scanner greps the exact euo string. Curl-pipe installer must keep nounset-safe argument parsing."
    fix_target: "Add set -euo pipefail and trap ERR; verify --help / --yes still work under nounset"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "134"
    escalated_to: null
  - audit_id: review-006
    finding_id: F-R006-03
    severity: high
    file: scripts/acp-dispatch.ts
    finding: "any types in buildContext/appendLedger; updateRoutingYml missing explicit return type"
    description: "TS-01 HIGH at lines 117/131/177; TS-02 HIGH at line 191. Remaining dispatch tech debt after CR-003 typed validate.ts."
    fix_target: "Replace Record<string, any> with a TaskMeta interface; drop as any on yaml.load; annotate updateRoutingYml(): void"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "134"
    escalated_to: null

  # ── AUDIT-122 — M88 PRE-IMPL READINESS (2026-08-27) ────────────────────────
  - audit_id: 122
    finding_id: F-122-01
    severity: critical
    file: agent/design/local.instance-docs-privacy-purge.md
    finding: "CB-1 is a stub (test -f OUT with no tar/gpg); task-337 cannot execute"
    description: "M87 CB-1 had full tar+gpg+restore. M88 CB-1 commented private-pack-after-341 then tested a missing file."
    fix_target: "Write copy-paste tar of reports,feedback,milestones,tasks,sessions + the one docs file; gpg AES256; restore-test. Task-337 cites CB-1 only."
    status: fixed
    fix_applied_date: "2026-08-27"
    verified_in_audit: "123"
    escalated_to: null
  - audit_id: 122
    finding_id: F-122-02
    severity: high
    file: agent/progress.yaml
    finding: "active_handoff.path points at milestone-85 which 343/filter-repo remove; validateActiveHandoff ERRORs if missing"
    description: "scripts/acp-validate.ts:2196 existsSync on handoff path regardless of completed status."
    fix_target: "Retarget path to agent/design/local.instance-docs-privacy-purge.md (stays tracked)"
    status: fixed
    fix_applied_date: "2026-08-27"
    verified_in_audit: "123"
    escalated_to: null
  - audit_id: 122
    finding_id: F-122-03
    severity: high
    file: agent/progress.yaml
    finding: "current_milestone still M87; /acp-proceed without task id scans completed M87"
    description: "acp.proceed.md A1 uses current_milestone. next_steps[0] must not contain M88 after switch (validateNextStepsFreshness)."
    fix_target: "Set current_milestone M88; rewrite next_steps[0] to start at task-335 without the substring M88"
    status: fixed
    fix_applied_date: "2026-08-27"
    verified_in_audit: "123"
    escalated_to: null
  - audit_id: 122
    finding_id: F-122-04
    severity: high
    file: agent/tasks/milestone-88-instance-docs-privacy-purge/task-343-git-rm-cached-keepers.md
    finding: "git rm --cached -r agent/tasks untracks remaining 344-347 task docs"
    description: "Files remain on disk if --cached. Reclone from GitHub after 343 loses 344-347 unless 335 backup restore."
    fix_target: "343 SOP: do not reclone daily until 347; restore task docs from worktree-m88 DEST"
    status: fixed
    fix_applied_date: "2026-08-28"
    verified_in_audit: null
    escalated_to: null
  - audit_id: 122
    finding_id: F-122-05
    severity: high
    file: agent/design/local.instance-docs-privacy-purge.md
    finding: "CB-3b checkout-index omits scripts/node_modules; rehearsal validate cannot run"
    description: "node_modules is gitignored. Copy from daily or npm ci --ignore-scripts in rehearsal/scripts."
    fix_target: "CB-3b copy node_modules; 344 asserts validate ran in rehearsal tree"
    status: fixed
    fix_applied_date: "2026-08-27"
    verified_in_audit: "123"
    escalated_to: null
  - audit_id: 122
    finding_id: F-122-06
    severity: high
    file: scripts/acp-validate.ts
    finding: "File-pointer skip must use git check-ignore --no-index so CI clones skip gitignored missing paths"
    description: "existsSync fails on CI after 343. Default check-ignore is index-sensitive."
    fix_target: "task-339: skip dangling if git check-ignore -q --no-index path; probeDirs memory only"
    status: fixed
    fix_applied_date: "2026-08-27"
    verified_in_audit: "123"
    escalated_to: null
  - audit_id: 122
    finding_id: F-122-07
    severity: medium
    file: agent/tasks/milestone-88-instance-docs-privacy-purge/task-347-v6340-closure.md
    finding: "Closure omits yaml-parser golden, AGENTS.md/CLAUDE.md/copilot-instructions, annotated v6.34.0 tag"
    description: "validateGitTagsExist errors when identity version has no tag. Golden broke e2e-smoke after v6.33.0 bump."
    fix_target: "347: refresh golden TSV; sync instruction files; git tag -a v6.34.0; regular push tag"
    status: fixed
    fix_applied_date: "2026-08-28"
    verified_in_audit: null
    escalated_to: null
  - audit_id: 122
    finding_id: F-122-11
    severity: medium
    file: agent/scripts/acp.private-pack.sh
    finding: "PACK_REL_DIRS cannot pack the single docs purge-target file; never pack docs/"
    description: "337 tar must list the file. 341 adds agent/milestones|tasks|sessions dirs only."
    fix_target: "CB-1 tar includes docs/acp-enhanced-dev-team-feedback-consolidated.md; 341 forbids docs/ dir"
    status: fixed
    fix_applied_date: "2026-08-27"
    verified_in_audit: "123"
    escalated_to: null

  # ── AUDIT-124 — M88 POST-SHIP GAPS (2026-08-28) ────────────────────────────
  - audit_id: 124
    finding_id: F-124-01
    severity: high
    file: CHANGELOG.md
    finding: "6.34.0 CHANGELOG claims mainline already has ADR-28 README keepers"
    description: "origin/mainline is rewritten 7e538a3, identity 6.32.4, no sessions keepers"
    fix_target: "Changelog must distinguish develop/tag v6.34.0 from unpublished mainline until PR merges"
    status: fixed
    fix_applied_date: "2026-08-28"
    verified_in_audit: null
    escalated_to: null
  - audit_id: 124
    finding_id: F-124-02
    severity: high
    file: origin/mainline
    finding: "GitHub default clone is mainline, 33 commits behind develop (M89–M92 / v6.38.0 unpublished)"
    description: "Strangers cloning origin get post-PR#11 / v6.34.0 keepers, not v6.38.0. No open develop→mainline PR."
    fix_target: "Open regular PR develop → mainline; do not force-push"
    status: fixed
    fix_applied_date: "2026-08-29"
    verified_in_audit: "134"
    escalated_to: null
  - audit_id: 124
    finding_id: F-124-03
    severity: low
    file: README.md
    finding: "Milestone badge still 81 shipped after M88 closed"
    description: "Badge was already stale at M87"
    fix_target: "Update badge to 88 shipped"
    status: fixed
    fix_applied_date: "2026-08-28"
    verified_in_audit: null
    escalated_to: null
  - audit_id: 124
    finding_id: F-124-04
    severity: medium
    file: agent/wiki/architecture.md
    finding: "Framework Development Mode still says milestones stay tracked"
    description: "Conflicts with ADR-28 instance milestone/task/session bodies"
    fix_target: "Routing tasks + memory tracked; instance milestone/task/session bodies local"
    status: fixed
    fix_applied_date: "2026-08-28"
    verified_in_audit: null
    escalated_to: null

  # ── AUDIT-123 — M88 IMPLEMENTATION GAPS (2026-08-28) ──────────────────────
  - audit_id: 123
    finding_id: F-123-01
    severity: high
    file: agent/design/local.instance-docs-privacy-purge.md
    finding: "CB-4 directory invert-paths drops templates from all tags; CB-5 KEEP on tags would fail"
    description: "Same class as F-119-10 but on every ref. Invert PURGE paths only so keepers stay in history."
    fix_target: "CB-4 --paths-from-file of PURGE paths; never invert docs/ or routing/tasks; sanity-grep USAGE.md"
    status: fixed
    fix_applied_date: "2026-08-28"
    verified_in_audit: null
    escalated_to: null
  - audit_id: 123
    finding_id: F-123-02
    severity: high
    file: agent/design/local.instance-docs-privacy-purge.md
    finding: "CB-3b checkout-index has no .git; check-ignore --no-index fail-closes"
    description: "344 rehearsal only passed after git init + identity tag. Cookbook omitted that."
    fix_target: "CB-3b: git init, commit, annotated v{identity} tag, then validate"
    status: fixed
    fix_applied_date: "2026-08-28"
    verified_in_audit: null
    escalated_to: null
  - audit_id: 123
    finding_id: F-123-03
    severity: high
    file: agent/design/local.instance-docs-privacy-purge.md
    finding: "M87 phrase is not M88 force-push consent"
    description: "Operator typed the M88 phrase 2026-08-28. Rewritten from /tmp/acp-rewrite-m88."
    fix_target: "Do not filter-repo or git push --force until the M88 phrase is typed exactly"
    status: fixed
    fix_applied_date: "2026-08-28"
    verified_in_audit: null
    escalated_to: null
  - audit_id: 123
    finding_id: F-123-04
    severity: medium
    file: AGENT.md
    finding: "/acp-commit blurb omits ADR-28 local-only session bodies"
    description: "340 updated README and wiki; AGENT.md is the primary human doc."
    fix_target: "One sentence: session markdown is local on AE origin; memory/sessions.md stays tracked"
    status: fixed
    fix_applied_date: "2026-08-28"
    verified_in_audit: null
    escalated_to: null
  - audit_id: 123
    finding_id: F-123-05
    severity: medium
    file: agent/scripts/acp.install.sh
    finding: "Install gitignore omits root docs field-feedback file"
    description: "package-create has the line; install only writes agent/.gitignore"
    fix_target: "Append docs/acp-enhanced-dev-team-feedback-consolidated.md to TARGET .gitignore"
    status: fixed
    fix_applied_date: "2026-08-28"
    verified_in_audit: null
    escalated_to: null
  - audit_id: 123
    finding_id: F-123-06
    severity: medium
    file: scripts/acp-validate.ts
    finding: "validateGitignoreConflicts omits both templates"
    description: "CI would not warn if gitignore started ignoring KEEP templates"
    fix_target: "Add milestone and task template paths to trackedPaths"
    status: fixed
    fix_applied_date: "2026-08-28"
    verified_in_audit: null
    escalated_to: null
  - audit_id: 123
    finding_id: F-123-07
    severity: low
    file: agent/progress.yaml
    finding: "next_steps[1] still says rehearse 344 before 345"
    description: "344 completed 2026-08-27"
    fix_target: "Rewrite next_steps[1] without claiming 344 is future work"
    status: fixed
    fix_applied_date: "2026-08-28"
    verified_in_audit: null
    escalated_to: null

  # ── AUDIT-118 — PUBLIC-REPO PRIVACY / FIELD ARTIFACTS (2026-08-27) ────────
  - audit_id: 118
    finding_id: F-118-01
    severity: high
    file: agent/reports/coderabbit-local-2026-07-24/chunk-e2e.attempt1.raw.txt
    finding: "CodeRabbit CLI raw dumps on develop/mainline contain org billing UUID and isProUser"
    description: "Rewritten off origin; task-331 fresh clone + v6.32.4 tag proof 2026-08-27. Do not paste orgId into new files."
    fix_target: "Backup, then untrack + filter-repo path; never paste the orgId into new files"
    status: fixed
    fix_applied_date: "2026-08-27"
    verified_in_audit: "119"
    escalated_to: null
  - audit_id: 118
    finding_id: F-118-02
    severity: high
    file: agent/feedback/design-spec-app-interfaces-m15-spine-v2.1.md
    finding: "Full consumer-project application design spec tracked in ACP Enhanced feedback/"
    description: "Consumer product architecture (screens, stores, Firestore, billing entitlements) is not ACP protocol evidence. Protects the feedback provider only if this file is not redistributed."
    fix_target: "Untrack + history rewrite (M87); do not paste spec body into AE files; pack locally"
    status: fixed
    fix_applied_date: "2026-08-27"
    verified_in_audit: "119"
    escalated_to: null
  - audit_id: 118
    finding_id: F-118-03
    severity: high
    file: agent/reports/consumer-project-port-inbox-2026-08-14/README.md
    finding: "consumer-project port inbox + audit-114 leak absolute $HOME paths and consumer CI snapshots"
    description: "README and diff headers name /Users/…/Project/consumer-project/consumer-project. ci.yml is consumer-project Expo/RevenueCat CI. Portable ideas already shipped as AE /acp-ci and /acp-pr."
    fix_target: "Untrack inbox dir + history rewrite (M87); redact $HOME in remaining tracked files (task-327)"
    status: fixed
    fix_applied_date: "2026-08-27"
    verified_in_audit: "119"
    escalated_to: null
  - audit_id: 118
    finding_id: F-118-04
    severity: medium
    file: agent/design/m72-validation-truth-drift-hardening.md
    finding: "D9 tracks all reports/feedback with no privacy class for consumer/field artifacts"
    description: "Maintainer overrode Class A/B split (ADR-27): public remotes must not contain any reports/feedback bodies. D9 tracking is superseded for this public repo. Do not reopen D9 as a tracking requirement."
    fix_target: "ADR-27 + reverse D9 validator; gitignore reports/feedback; history rewrite before stamp"
    status: fixed
    fix_applied_date: "2026-08-27"
    verified_in_audit: "119"
    escalated_to: null
  - audit_id: 118
    finding_id: F-118-05
    severity: medium
    file: agent/patterns/local.tracked-untracked-directories.md
    finding: "Pattern still says reports/ and feedback/ are gitignored; AE D9 tracks them"
    description: "Pattern still says reports/feedback are gitignored while D9 tracks them; after ADR-27 the pattern's ignore rule is correct again and the validator/install comments must match."
    fix_target: "Update pattern + acp.project-create.md + install gitignores: reports/feedback local-only (ADR-27)"
    status: fixed
    fix_applied_date: "2026-08-27"
    verified_in_audit: "119"
    escalated_to: null
  - audit_id: 118
    finding_id: F-118-06
    severity: medium
    file: agent/feedback/feedback-007-cross-agent-handoff-protocol-consumer-project-2026-07-25.md
    finding: "Named consumer orgs/repos in tracked feedback without a documented consent/attribution policy"
    description: "consumer-project, consumer-project, consumer-project, consumer-project appear in feedback, README, CHANGELOG. Names may be OK if consented; pair with F-118-02/03 so internals are not published alongside names."
    fix_target: "Document attribution policy (names OK vs internals not); confirm consent or generalize remaining field reports"
    status: fixed
    fix_applied_date: "2026-08-27"
    verified_in_audit: "119"
    escalated_to: null

  # ── AUDIT-119 — M87 PRE-IMPL READINESS (2026-08-27) ────────────────────────
  - audit_id: 119
    finding_id: F-119-01
    severity: high
    file: agent/tasks/milestone-87-public-repo-privacy-purge/task-328-git-rm-tree-keepers.md
    finding: "git rm without --cached deletes working-tree report/feedback files"
    description: "Plan amended to CB-3. Implement exactly git rm --cached -r. Restore from age archive if mistyped."
    fix_target: "task-328 CB-3; verified when 328 complete"
    status: fixed
    fix_applied_date: "2026-08-27"
    verified_in_audit: "119"
    escalated_to: null
  - audit_id: 119
    finding_id: F-119-02
    severity: high
    file: agent/tasks/milestone-87-public-repo-privacy-purge/task-330-filter-repo-force-push.md
    finding: "filter-repo SOP omitted origin drop, tag leak (v6.32.4 still has 171 reports), diverged branches"
    description: "Plan amended to CB-4. Force-push phrase includes tags. Do not use --force-with-lease after rewrite."
    fix_target: "task-330 CB-4; verified in task-331 tag checkout"
    status: fixed
    fix_applied_date: "2026-08-27"
    verified_in_audit: "119"
    escalated_to: null
  - audit_id: 119
    finding_id: F-119-03
    severity: high
    file: agent/.gitignore
    finding: "reports/* does not ignore nested files; package-create uses *.md"
    description: "Plan amended to CB-2 ** + keeper exceptions. task-326 retargeted to acp.install.sh + package-create.sh."
    fix_target: "task-324 CB-2 + task-326 package-create globs"
    status: fixed
    fix_applied_date: "2026-08-27"
    verified_in_audit: "119"
    escalated_to: null
  - audit_id: 119
    finding_id: F-119-04
    severity: medium
    file: agent/milestones/milestone-87-public-repo-privacy-purge.md
    finding: "328 could land before 325; gitignore+validator must be one commit"
    description: "328 now depends 325; 324 same-commit requirement written."
    fix_target: "Honor DAG in /acp-proceed"
    status: fixed
    fix_applied_date: "2026-08-27"
    verified_in_audit: "119"
    escalated_to: null
  - audit_id: 119
    finding_id: F-119-08
    severity: medium
    file: agent/memory/sessions.md
    finding: "Class A-in-git session key_fact would mislead the next agent; pattern documents git add -f"
    description: "sessions.md audit-118 key_fact rewritten in plan-amend; pattern git add -f remains task-326."
    fix_target: "task-326 pattern; task-327 leftover sweep"
    status: fixed
    fix_applied_date: "2026-08-27"
    verified_in_audit: "119"
    escalated_to: null

  # ── AUDIT-120 — M87 PRE-IMPL ROUND 2 BACKUP-FIRST (2026-08-27) ─────────────
  - audit_id: 120
    finding_id: F-120-01
    severity: high
    file: agent/tasks/milestone-87-public-repo-privacy-purge/task-322-adr27-citation-map.md
    finding: "M87 could start at 322/324/327 with no local backup restore"
    description: "Plan amended: 333 rsync → 334 local mirror → 323 encrypt; 322 blocked on all three."
    fix_target: "Honor DAG; first proceed is 333"
    status: fixed
    fix_applied_date: "2026-08-27"
    verified_in_audit: "120"
    escalated_to: null
  - audit_id: 120
    finding_id: F-120-02
    severity: high
    file: agent/design/local.public-repo-privacy-purge.md
    finding: "git clone --mirror from GitHub misses unpushed develop and untracked reports"
    description: "CB-0b/CB-4 now mirror from this clone. task-334 + second mirror at 330."
    fix_target: "task-334 CB-0b; task-330 CB-4 local path"
    status: fixed
    fix_applied_date: "2026-08-27"
    verified_in_audit: "120"
    escalated_to: null
  - audit_id: 120
    finding_id: F-120-03
    severity: high
    file: agent/tasks/milestone-87-public-repo-privacy-purge/task-333-local-worktree-rsync.md
    finding: "No worktree copy; untracked audit reports exist only on this disk"
    description: "task-333 CB-0a rsync including untracked agent/reports."
    fix_target: "task-333 restore dry-run"
    status: fixed
    fix_applied_date: "2026-08-27"
    verified_in_audit: "120"
    escalated_to: null
  - audit_id: 120
    finding_id: F-120-04
    severity: medium
    file: agent/design/local.public-repo-privacy-purge.md
    finding: "CB-1 required age; this machine has gpg only"
    description: "CB-1 now gpg --symmetric fallback; probe before pack."
    fix_target: "task-323 CB-1"
    status: fixed
    fix_applied_date: "2026-08-27"
    verified_in_audit: "120"
    escalated_to: null

  # ── AUDIT-121 — M87 IMPLEMENTATION GAPS (2026-08-27) ──────────────────────
  - audit_id: 121
    finding_id: F-121-01
    severity: high
    file: agent/design/local.public-repo-privacy-purge.md
    finding: "CB-4 clone omitted --no-local and hardcoded git@github.com origin"
    description: "Default path clone hardlinks objects; filter-repo aborts. Origin must copy daily remote get-url (named SSH hosts)."
    fix_target: "CB-4 --no-local + DAILY origin; CB-5 clone from DAILY origin; CB-6 never-list"
    status: fixed
    fix_applied_date: "2026-08-27"
    verified_in_audit: null
    escalated_to: null
  - audit_id: 121
    finding_id: F-121-02
    severity: high
    file: agent/tasks/milestone-87-public-repo-privacy-purge/task-330-filter-repo-force-push.md
    finding: "Two rewritten clones with different tip SHAs"
    description: "Canonical push clone is /tmp/acp-rewrite. rewrite-ready must not be force-pushed."
    fix_target: "task-330 notes declare canonical clone"
    status: fixed
    fix_applied_date: "2026-08-27"
    verified_in_audit: null
    escalated_to: null
  - audit_id: 121
    finding_id: F-121-03
    severity: high
    file: .
    finding: "Daily worktree history still contains report/feedback blobs"
    description: "Daily .git replaced from origin/develop 344b84a 2026-08-27; rev-list report bodies=0. Local reports restored from Phase 0 worktree backup."
    fix_target: "Keep working only on this re-cloned develop"
    status: fixed
    fix_applied_date: "2026-08-27"
    verified_in_audit: "121"
    escalated_to: null
  - audit_id: 121
    finding_id: F-121-04
    severity: medium
    file: agent/integrity-manifest.yaml
    finding: "SHA drift for acp.install.sh, acp.package-create.sh, acp.ci.sh"
    description: "D10 skipped after script edits. Hashes and last_verified restamped 2026-08-27."
    fix_target: "integrity-manifest.yaml three script entries"
    status: fixed
    fix_applied_date: "2026-08-27"
    verified_in_audit: null
    escalated_to: null
  - audit_id: 121
    finding_id: F-121-05
    severity: medium
    file: agent/wiki/cross-agent-handoff.md
    finding: "Wiki cited consumer filesystem path Project/consumer-project/consumer-project/agent/reports/"
    description: "Redacted to generic local agent/reports/. consumer-project name retained (F-118-06)."
    fix_target: "cross-agent-handoff.md exemplars path line"
    status: fixed
    fix_applied_date: "2026-08-27"
    verified_in_audit: null
    escalated_to: null
  - audit_id: 121
    finding_id: F-121-06
    severity: medium
    file: agent/wiki/domain.yml
    finding: "related_audit/related_feedback pointed at report and feedback bodies"
    description: "Retargeted to finding IDs + ADR-27 local gitignored note."
    fix_target: "domain.yml related_audit and related_feedback fields"
    status: fixed
    fix_applied_date: "2026-08-27"
    verified_in_audit: null
    escalated_to: null
  - audit_id: 121
    finding_id: F-121-07
    severity: low
    file: agent/wiki/coderabbit-integration.md
    finding: "Docs named tracked agent/reports/audit-*.md paths that vanish on fresh clone"
    description: "Coderabbit wiki and stakeholder-report exemplar retargeted to local gitignored writers."
    fix_target: "coderabbit-integration.md + acp.stakeholder-report.md notes"
    status: fixed
    fix_applied_date: "2026-08-27"
    verified_in_audit: null
    escalated_to: null
  - audit_id: 121
    finding_id: F-121-08
    severity: low
    file: agent/progress.yaml
    finding: "M87 notes still said current_milestone remains M81 until /acp-proceed"
    description: "Notes now say current_milestone is M87; HALT at task-330."
    fix_target: "progress.yaml M87 notes"
    status: fixed
    fix_applied_date: "2026-08-27"
    verified_in_audit: null
    escalated_to: null
  - audit_id: 121
    finding_id: F-121-09
    severity: low
    file: agent/milestones/milestone-87-public-repo-privacy-purge.md
    finding: "@acp.meta status planned vs body in_progress"
    description: "Meta status set to in_progress."
    fix_target: "milestone-87 @acp.meta status"
    status: fixed
    fix_applied_date: "2026-08-27"
    verified_in_audit: null
    escalated_to: null

  # ── AUDIT-125 — consumer-project + SAFE-IQ FIELD FEEDBACK GAPS (2026-08-28) ──────────
  - audit_id: 125
    finding_id: F-125-01
    severity: high
    file: agent/commands/acp.review.md
    finding: "No /acp-review --pr-diff (Phase 2.5) — CR-style pass on git diff then stop"
    description: "consumer-project feedback-001/002. Weekly Phase 2 and Phase 1 regex are not a per-PR semantic review."
    fix_target: "Add --pr-diff [--base] writing blocking vs deferred report; not Phase 1; not /acp-audit"
    status: fixed
    fix_applied_date: "2026-08-28"
    verified_in_audit: null
    escalated_to: null
  - audit_id: 125
    finding_id: F-125-02
    severity: high
    file: agent/wiki/coderabbit-integration.md
    finding: "CR wiki lacks rate-limit=skip, green check≠HEAD, commit_id not a gate, finding buckets A/B"
    description: "ADR-21 is present; field operators still treat GitHub CR / commit_id as merge gates."
    fix_target: "Wiki + acp.review.md CodeRabbit section: buckets, onion stop, consumer local.wiki overlay stub"
    status: fixed
    fix_applied_date: "2026-08-28"
    verified_in_audit: null
    escalated_to: null
  - audit_id: 125
    finding_id: F-125-03
    severity: medium
    file: agent/commands/acp.audit.md
    finding: "Purpose does not say audit is not a PR review / not a CodeRabbit replacement"
    description: "consumer-project 001 §3.1.3 still missing on 6.34.0"
    fix_target: "One line in Purpose or Related"
    status: fixed
    fix_applied_date: "2026-08-28"
    verified_in_audit: null
    escalated_to: null
  - audit_id: 125
    finding_id: F-125-04
    severity: medium
    file: agent/scripts/acp.cursor-commands-sync.sh
    finding: "Cursor sync skips local.*.md; version-update docs do not name local.* command/wiki survival"
    description: "Copy loop already skips local commands; consumers still hand-write wrappers"
    fix_target: "Document local.* Tier A; optionally emit local-* Cursor wrappers; wiki/local.* overlay note"
    status: fixed
    fix_applied_date: "2026-08-28"
    verified_in_audit: null
    escalated_to: null
  - audit_id: 125
    finding_id: F-125-05
    severity: medium
    file: agent/commands
    finding: "No optional /acp-smoke device preflight (distinct from /acp-ci)"
    description: "consumer-project feedback-010. Must not reuse CI step id smoke; must not block /acp-pr"
    fix_target: "Stack-agnostic command delegating to project runner; E2E --help/--doctor only"
    status: fixed
    fix_applied_date: 2026-08-28
    verified_in_audit: null
    escalated_to: "M90"
  - audit_id: 125
    finding_id: F-125-06
    severity: high
    file: agent/scripts
    finding: "No ACP_EXEC_HOST / OpenSSH exec-host contract for heavy device work"
    description: "consumer-project 011+012. Later wave; include 012 Win32-OpenSSH rules; do not port Expo gradle"
    fix_target: "Portable env + generic ssh/bundle scripts; E2E boots no device"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "130"
    escalated_to: "M91"
  - audit_id: 125
    finding_id: F-125-07
    severity: low
    file: agent/commands/acp.pr.md
    finding: "No integrations.pr.local_gates[] or integrations.coderabbit.exclude_globs[]"
    description: "consumer-project feedback-001 acp-pr leftover after M86 command ship"
    fix_target: "Optional preference schema + wiki note consumers may path-filter agent/**"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "130"
    escalated_to: "M91"

  # ── AUDIT-126 — FIELD FEEDBACK SECOND ROUND (2026-08-28) ─────────────────
  - audit_id: 126
    finding_id: F-126-01
    severity: high
    file: agent/commands/acp.review.md
    finding: "--diff already means file-list Phase 1; --pr-diff must be a distinct flag"
    description: "e2e/acp.review.test.sh B1 asserts --diff + git diff --name-only. Aliasing would regress."
    fix_target: "M89 task-350/351 keep --diff row and B1; add --pr-diff separately"
    status: fixed
    fix_applied_date: "2026-08-28"
    verified_in_audit: null
    escalated_to: "M89"
  - audit_id: 126
    finding_id: F-126-02
    severity: high
    file: e2e/acp.review.test.sh
    finding: "--pr-diff is an agent pass; E2E must not add an LLM harness"
    description: "Docs and flag assertions only"
    fix_target: "M89 task-351"
    status: fixed
    fix_applied_date: "2026-08-28"
    verified_in_audit: null
    escalated_to: "M89"
  - audit_id: 126
    finding_id: F-126-03
    severity: high
    file: agent/commands
    finding: "consumer-project smoke 1.1.0 already couples Maestro plus exec-host; AE v1 must not"
    description: "Wave B stub shipped in M90 without Maestro or --host; --host waits for M91"
    fix_target: "M90 D9 then M91 D10"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "130"
    escalated_to: "M91"
  - audit_id: 126
    finding_id: F-126-06
    severity: high
    file: agent/scripts
    finding: "Unconfigured /acp-smoke must exit 2, never SKIP-as-PASS"
    description: "FG-2 for device command"
    fix_target: "M90 task-355/357"
    status: fixed
    fix_applied_date: 2026-08-28
    verified_in_audit: null
    escalated_to: "M90"
  - audit_id: 126
    finding_id: F-126-04
    severity: medium
    file: agent/commands/acp.review.md
    finding: "--pr-diff default base prefers open PR then origin/default_working_branch"
    description: "D17: probe gh in bash -c; missing gh must not fail the flag"
    fix_target: "M89 task-350"
    status: fixed
    fix_applied_date: "2026-08-28"
    verified_in_audit: null
    escalated_to: "M89"
  - audit_id: 126
    finding_id: F-126-05
    severity: medium
    file: agent/scripts/acp.cursor-commands-sync.sh
    finding: "local.* wrappers must skip if destination already exists"
    description: "Do not overwrite custom overlays; version-update re-runs sync"
    fix_target: "M89 task-352"
    status: fixed
    fix_applied_date: "2026-08-28"
    verified_in_audit: null
    escalated_to: "M89"
  - audit_id: 126
    finding_id: F-126-07
    severity: medium
    file: agent/scripts
    finding: "Exec-host env names must be ACP_* not product prefixes"
    description: "audit-126"
    fix_target: "M91 task-360"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "130"
    escalated_to: "M91"
  - audit_id: 126
    finding_id: F-126-08
    severity: medium
    file: agent/commands/acp.smoke.md
    finding: "LAN adb is --host local not windows"
    description: "Otherwise Gradle stays on the editor"
    fix_target: "M91 task-362"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "130"
    escalated_to: "M91"

  # ── AUDIT-127 — PRE-IMPL M89–M91 (2026-08-28) ────────────────────────────
  - audit_id: 127
    finding_id: F-127-01
    severity: high
    file: agent/tasks
    finding: "Tasks 348–364 lacked files_affected lists (plan amend added them)"
    description: "Keep lists current when files change during proceed"
    fix_target: "Verify during each task"
    status: fixed
    fix_applied_date: 2026-08-28
    verified_in_audit: "128"
    escalated_to: "M89"
  - audit_id: 127
    finding_id: F-127-03
    severity: high
    file: agent/configurables/acp.configurables.yaml
    finding: "No array preference type; do not add local_gates[] to configurables"
    description: "Amended to agent/configurables/pr.yml"
    fix_target: "M91 task-363"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "130"
    escalated_to: "M91"
  - audit_id: 127
    finding_id: F-127-05
    severity: high
    file: agent/configurables/ci.yml
    finding: "AE CI step id is e2e-smoke; must not collide with /acp-smoke"
    description: "Glossary in task-356; never --only smoke"
    fix_target: "M90 task-356"
    status: fixed
    fix_applied_date: 2026-08-28
    verified_in_audit: null
    escalated_to: "M90"
  - audit_id: 127
    finding_id: F-127-02
    severity: high
    file: agent/commands/acp.review.md
    finding: "--diff and --pr-diff together unspecified (must stay combinable)"
    description: "D14; task-350/351. Keep B1 --diff assertions"
    fix_target: "M89 task-350"
    status: fixed
    fix_applied_date: 2026-08-28
    verified_in_audit: "128"
    escalated_to: "M89"
  - audit_id: 127
    finding_id: F-127-04
    severity: high
    file: agent/wiki/domain.yml
    finding: "domain.yml / README command count 72 omitted from M90"
    description: "Bump 72→73 with acp.smoke"
    fix_target: "M90 task-358"
    status: fixed
    fix_applied_date: 2026-08-28
    verified_in_audit: null
    escalated_to: "M90"
  - audit_id: 127
    finding_id: F-127-06
    severity: high
    file: tests/fixtures
    finding: "Golden TSV / yaml-parser not in version tasks"
    description: "D18 on 353/358/364"
    fix_target: "M89 task-353"
    status: fixed
    fix_applied_date: 2026-08-28
    verified_in_audit: "128"
    escalated_to: "M89"
  - audit_id: 127
    finding_id: F-127-07
    severity: medium
    file: agent/integrity-manifest.yaml
    finding: "integrity-manifest restamp omitted from script-edit tasks"
    description: "352/355/360/353"
    fix_target: "M89 task-352"
    status: fixed
    fix_applied_date: 2026-08-28
    verified_in_audit: "128"
    escalated_to: "M89"
  - audit_id: 127
    finding_id: F-127-08
    severity: medium
    file: e2e/acp.claude-commands-sync.test.sh
    finding: "Claude sync E2E omitted from local.* wrapper task"
    description: "task-352 covers both cursor and claude"
    fix_target: "M89 task-352"
    status: fixed
    fix_applied_date: 2026-08-28
    verified_in_audit: "128"
    escalated_to: "M89"
  - audit_id: 127
    finding_id: F-127-09
    severity: medium
    file: e2e/acp.pr.test.sh
    finding: "opencode + GitHub prompts have no generator; commit wrappers by hand"
    description: "Same as /acp-pr; task-357"
    fix_target: "M90 task-357"
    status: fixed
    fix_applied_date: 2026-08-28
    verified_in_audit: null
    escalated_to: "M90"
  - audit_id: 127
    finding_id: F-127-10
    severity: medium
    file: agent/commands/acp.review.md
    finding: "D3 gh without FG-4; missing gh must not fail --pr-diff"
    description: "D17 bash -c probe; task-350"
    fix_target: "M89 task-350"
    status: fixed
    fix_applied_date: 2026-08-28
    verified_in_audit: "128"
    escalated_to: "M89"
  - audit_id: 127
    finding_id: F-127-11
    severity: medium
    file: agent/core/routing.yml
    finding: "routing.yml is Tier B skip on customized forks"
    description: "CHANGELOG merge note on 351/353"
    fix_target: "M89 task-353"
    status: fixed
    fix_applied_date: 2026-08-28
    verified_in_audit: "128"
    escalated_to: "M89"
  - audit_id: 127
    finding_id: F-127-12
    severity: medium
    file: agent/wiki/coderabbit-integration.md
    finding: "Customized coderabbit-integration.md skips wiki refresh"
    description: "CHANGELOG; consumer overlay local.*"
    fix_target: "M89 task-353"
    status: fixed
    fix_applied_date: 2026-08-28
    verified_in_audit: "128"
    escalated_to: "M89"
  - audit_id: 127
    finding_id: F-127-13
    severity: medium
    file: agent/memory/audit-carryovers.md
    finding: "F-126-04/05/07/08 were missing from the ledger"
    description: "Ledger appended 2026-08-28"
    fix_target: "audit-127 plan amend"
    status: fixed
    fix_applied_date: "2026-08-28"
    verified_in_audit: 127
    escalated_to: null
  - audit_id: 127
    finding_id: F-127-14
    severity: low
    file: agent/scripts
    finding: "post-milestone-sweep not scheduled on closure tasks"
    description: "353/358/364"
    fix_target: "M89 task-353"
    status: fixed
    fix_applied_date: 2026-08-28
    verified_in_audit: "128"
    escalated_to: "M89"
  - audit_id: 127
    finding_id: F-127-16
    severity: medium
    file: agent/scripts/acp.version-update.sh
    finding: "version-update re-runs cursor/claude sync; skip-if-exists required"
    description: "task-352"
    fix_target: "M89 task-352"
    status: fixed
    fix_applied_date: 2026-08-28
    verified_in_audit: "128"
    escalated_to: "M89"
  - audit_id: 127
    finding_id: F-127-17
    severity: medium
    file: AGENT.md
    finding: "AGENT.md missing /acp-review; audit blurb wrong"
    description: "task-349/353"
    fix_target: "M89 task-349"
    status: fixed
    fix_applied_date: 2026-08-28
    verified_in_audit: "128"
    escalated_to: "M89"
  - audit_id: 127
    finding_id: F-127-18
    severity: medium
    file: agent/configurables
    finding: "smoke runner config must not enter acp.configurables.yaml"
    description: "agent/configurables/smoke.yml P-CI-1"
    fix_target: "M90 task-355"
    status: fixed
    fix_applied_date: 2026-08-28
    verified_in_audit: null
    escalated_to: "M90"
  - audit_id: 127
    finding_id: F-127-19
    severity: low
    file: agent/scripts
    finding: ".ps1 not scanned by bash portability"
    description: "Document; Darwin orchestrator still SH-01"
    fix_target: "M91 task-360"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "130"
    escalated_to: "M91"
  - audit_id: 127
    finding_id: F-127-20
    severity: low
    file: agent/schemas/command-e2e-coverage.yaml
    finding: "command-e2e-coverage.yaml updated: + P3 count on new command"
    description: "task-357"
    fix_target: "M90 task-357"
    status: fixed
    fix_applied_date: 2026-08-28
    verified_in_audit: "129"
    escalated_to: "M90"

  # ── AUDIT-128 — M89 POST-SHIP (2026-08-28) ────────────────────────────────
  - audit_id: 128
    finding_id: F-128-01
    severity: high
    file: README.md
    finding: "README Workflow /acp-audit still task-completion blurb; /acp-review omits --pr-diff"
    description: "Contradicts AGENT.md and acp.audit.md Purpose"
    fix_target: "6.35.1"
    status: fixed
    fix_applied_date: 2026-08-28
    verified_in_audit: "128"
    escalated_to: "M89"
  - audit_id: 128
    finding_id: F-128-02
    severity: medium
    file: .opencode/commands/acp-audit.md
    finding: "opencode + GitHub audit wrappers stale vs cursor Purpose"
    description: "Hand-maintained surfaces not regenerated"
    fix_target: "6.35.1"
    status: fixed
    fix_applied_date: 2026-08-28
    verified_in_audit: "128"
    escalated_to: "M89"
  - audit_id: 128
    finding_id: F-128-03
    severity: medium
    file: e2e/acp.review.test.sh
    finding: "B8 omits D17 gh probe and Confirm/Stop"
    description: "Docs-only gap in E2E"
    fix_target: "6.35.1"
    status: fixed
    fix_applied_date: 2026-08-28
    verified_in_audit: "128"
    escalated_to: "M89"
  - audit_id: 128
    finding_id: F-128-04
    severity: medium
    file: e2e/acp.version-update-preserve.test.sh
    finding: "No E2E that local.* command/wiki files survive version-update"
    description: "D8 untested"
    fix_target: "6.35.1"
    status: fixed
    fix_applied_date: 2026-08-28
    verified_in_audit: "128"
    escalated_to: "M89"
  - audit_id: 128
    finding_id: F-128-05
    severity: low
    file: e2e/acp.review.test.sh
    finding: "Duplicate B8 test headers (pr-diff vs EH-02 scanner)"
    description: "Rename pr-diff block"
    fix_target: "6.35.1"
    status: fixed
    fix_applied_date: 2026-08-28
    verified_in_audit: "128"
    escalated_to: "M89"
  - audit_id: 128
    finding_id: F-128-06
    severity: low
    file: agent/commands/acp.review.md
    finding: "No Last Updated; command Version still 1.0.0 after --pr-diff"
    description: "Stamp 1.1.0"
    fix_target: "6.35.1"
    status: fixed
    fix_applied_date: 2026-08-28
    verified_in_audit: "128"
    escalated_to: "M89"
  - audit_id: 128
    finding_id: F-128-07
    severity: medium
    file: agent/memory/audit-carryovers.md
    finding: "F-127 M89-owned items still pending after v6.35.0"
    description: "Stamp 02/06/07/08/10/11/12/14/16/17/01"
    fix_target: "6.35.1"
    status: fixed
    fix_applied_date: 2026-08-28
    verified_in_audit: "128"
    escalated_to: "M89"
  - audit_id: 128
    finding_id: F-128-08
    severity: low
    file: agent/progress.yaml
    finding: "notes still 56 bash scripts and 117+ audits"
    description: "Refresh counts"
    fix_target: "6.35.1"
    status: fixed
    fix_applied_date: 2026-08-28
    verified_in_audit: "128"
    escalated_to: "M89"
  - audit_id: 128
    finding_id: F-128-09
    severity: low
    file: agent/commands/acp.review.md
    finding: "Overview positioning table omits --pr-diff"
    description: "Add row"
    fix_target: "6.35.1"
    status: fixed
    fix_applied_date: 2026-08-28
    verified_in_audit: "128"
    escalated_to: "M89"

  # ── REVIEW-007 — M89 CODE QUALITY (2026-08-28) ────────────────────────────
  - audit_id: review-007
    finding_id: F-R007-01
    severity: high
    file: agent/scripts/acp.version-update.sh
    finding: "NEW_VERSION grep **Version** aborts under pipefail on AGENTS.md `> v` format"
    description: "CR-001; fallback never ran; update copied files then exit 1"
    fix_target: "6.35.2"
    status: fixed
    fix_applied_date: 2026-08-28
    verified_in_audit: "review-007"
    escalated_to: "M89"
  - audit_id: review-007
    finding_id: F-R007-02
    severity: high
    file: e2e/acp.version-update-preserve.test.sh
    finding: "Preserve E2E did not assert version-update exit 0 (false green)"
    description: "CR-002 FG-3"
    fix_target: "6.35.2"
    status: fixed
    fix_applied_date: 2026-08-28
    verified_in_audit: "review-007"
    escalated_to: "M89"
  - audit_id: review-007
    finding_id: F-R007-03
    severity: high
    file: agent/scripts/acp.cursor-commands-sync.sh
    finding: "cursor/claude sync missing trap ERR"
    description: "CR-003 SH-01"
    fix_target: "6.35.2"
    status: fixed
    fix_applied_date: 2026-08-28
    verified_in_audit: "review-007"
    escalated_to: "M89"
  - audit_id: review-007
    finding_id: F-R007-04
    severity: high
    file: agent/scripts/acp.common.sh
    finding: "acp_merge_manifest_acp_core _sed_i overwrote every package_version"
    description: "CR-006; my-package 1.0.0 clobbered"
    fix_target: "6.35.2"
    status: fixed
    fix_applied_date: 2026-08-28
    verified_in_audit: "review-007"
    escalated_to: "M89"
  - audit_id: review-007
    finding_id: F-R007-05
    severity: medium
    file: agent/scripts/acp.version-update.sh
    finding: "cursor/claude sync invoked with 2>/dev/null"
    description: "CR-005"
    fix_target: "6.35.2"
    status: fixed
    fix_applied_date: 2026-08-28
    verified_in_audit: "review-007"
    escalated_to: "M89"
  - audit_id: review-007
    finding_id: F-R007-06
    severity: low
    file: agent/scripts/acp.review-scan.sh
    finding: "SH-01 allowlist */e2e/* missed relative e2e/* and would enable SH-04 on harness trap EXIT"
    description: "CR-004; skip SH-01 for e2e without sourced-library SH-04"
    fix_target: "6.35.2"
    status: fixed
    fix_applied_date: 2026-08-28
    verified_in_audit: "review-007"
    escalated_to: "M89"

  # ── AUDIT-129 / REVIEW-008 — M90 POST-SHIP (2026-08-29) ────────────────────
  - audit_id: 129
    finding_id: F-129-01
    severity: high
    file: agent/scripts/acp.common.sh
    finding: "display_available_commands omitted /acp-smoke next to /acp-ci / /acp-pr"
    description: "CR-008-03"
    fix_target: "6.36.1"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "129"
    escalated_to: "M90"
  - audit_id: 129
    finding_id: F-129-02
    severity: medium
    file: agent/memory/audit-carryovers.md
    finding: "F-127-20 still pending after command-e2e-coverage P3=73 shipped"
    description: "Stamp miss after task-357"
    fix_target: "6.36.1"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "129"
    escalated_to: "M90"
  - audit_id: 129
    finding_id: F-129-03
    severity: medium
    file: AGENT.md
    finding: "AGENT.md still 89 milestones complete after M90"
    description: "Also README milestones badge"
    fix_target: "6.36.1"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "129"
    escalated_to: "M90"
  - audit_id: 129
    finding_id: F-129-04
    severity: medium
    file: README.md
    finding: "README comparison table and tree still 70 slash commands (badge is 73)"
    description: "Stale current-state copy"
    fix_target: "6.36.1"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "129"
    escalated_to: "M90"
  - audit_id: 129
    finding_id: F-129-05
    severity: medium
    file: e2e/acp.smoke.test.sh
    finding: "E2E never asserted missing smoke.yml (D16); only empty runner"
    description: "B7 missing-file path"
    fix_target: "6.36.1"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "129"
    escalated_to: "M90"
  - audit_id: 129
    finding_id: F-129-06
    severity: medium
    file: e2e/acp.pr.test.sh
    finding: "No E2E that acp.pr.sh omits smoke or that --only smoke fails closed"
    description: "S3 + ci B9 D15"
    fix_target: "6.36.1"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "129"
    escalated_to: "M90"
  - audit_id: 129
    finding_id: F-129-07
    severity: high
    file: agent/scripts/acp.smoke.sh
    finding: "Unknown-option stderr contained substring not configured (FG-3)"
    description: "CR-008-01"
    fix_target: "6.36.1"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "129"
    escalated_to: "M90"
  - audit_id: 129
    finding_id: F-129-08
    severity: low
    file: agent/scripts/acp.smoke.sh
    finding: "Configured dry-run used PASSTHROUGH[*]- instead of :- idiom"
    description: "CR-008-02"
    fix_target: "6.36.1"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "129"
    escalated_to: "M90"
  - audit_id: review-008
    finding_id: CR-008-01
    severity: high
    file: agent/scripts/acp.smoke.sh
    finding: "Unknown option printed not configured substring"
    description: "Same as F-129-07"
    fix_target: "6.36.1"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "review-008"
    escalated_to: "M90"
  - audit_id: review-008
    finding_id: CR-008-02
    severity: medium
    file: agent/scripts/acp.smoke.sh
    finding: "PASSTHROUGH[*]- on configured dry-run"
    description: "Same as F-129-08"
    fix_target: "6.36.1"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "review-008"
    escalated_to: "M90"
  - audit_id: review-008
    finding_id: CR-008-03
    severity: medium
    file: agent/scripts/acp.common.sh
    finding: "display_available_commands omitted /acp-smoke"
    description: "Same as F-129-01"
    fix_target: "6.36.1"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "review-008"
    escalated_to: "M90"

  # ── AUDIT-131 / REVIEW-009 — M91 POST-SHIP (2026-08-29) ────────────────────
  - audit_id: 131
    finding_id: F-131-01
    severity: high
    file: agent/scripts/acp.exec-host-ssh.sh
    finding: "Empty --dry-run defaulted HOST to windows and exited 0"
    description: "FG-7 / D10; CR-009-01"
    fix_target: "6.37.1"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "131"
    escalated_to: "M91"
  - audit_id: 131
    finding_id: F-131-02
    severity: medium
    file: agent/scripts/acp.smoke.sh
    finding: "dispatch_exec_host_dry_run || true swallowed exec-host failures"
    description: "FG-1; CR-009-02"
    fix_target: "6.37.1"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "131"
    escalated_to: "M91"
  - audit_id: 131
    finding_id: F-131-03
    severity: medium
    file: e2e/acp.exec-host.test.sh
    finding: "No E2E for empty-host fail-closed or ACP_EXEC_HOST without --host"
    description: "B5 + smoke B13"
    fix_target: "6.37.1"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "131"
    escalated_to: "M91"
  - audit_id: 131
    finding_id: F-131-04
    severity: medium
    file: e2e/acp.pr.test.sh
    finding: "Extra local_gates path untested (only empty no-op)"
    description: "S5 inline fail-closed; S6 dry-run extra step"
    fix_target: "6.37.1"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "131"
    escalated_to: "M91"
  - audit_id: 131
    finding_id: F-131-05
    severity: low
    file: agent/scripts/acp.common.sh
    finding: "Catalog / README / AGENT omitted --host after Wave C"
    description: "CR-009-04"
    fix_target: "6.37.1"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "131"
    escalated_to: "M91"
  - audit_id: review-009
    finding_id: CR-009-01
    severity: high
    file: agent/scripts/acp.exec-host-ssh.sh
    finding: "Empty --dry-run defaulted to windows"
    description: "Same as F-131-01"
    fix_target: "6.37.1"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "review-009"
    escalated_to: "M91"
  - audit_id: review-009
    finding_id: CR-009-02
    severity: medium
    file: agent/scripts/acp.smoke.sh
    finding: "|| true on exec-host dry-run under trap ERR"
    description: "Same as F-131-02"
    fix_target: "6.37.1"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "review-009"
    escalated_to: "M91"
  - audit_id: review-009
    finding_id: CR-009-03
    severity: medium
    file: e2e/acp.pr.test.sh
    finding: "Extra gates and empty-host paths had no executed E2E"
    description: "Same as F-131-03/04"
    fix_target: "6.37.1"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "review-009"
    escalated_to: "M91"
  - audit_id: review-009
    finding_id: CR-009-04
    severity: low
    file: agent/scripts/acp.common.sh
    finding: "Catalog omitted --host"
    description: "Same as F-131-05"
    fix_target: "6.37.1"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "review-009"
    escalated_to: "M91"

  # ── AUDIT-132 — POST-M91 LEFTOVERS (2026-08-29) ────────────────────────────
  - audit_id: 132
    finding_id: F-132-01
    severity: medium
    file: git
    finding: "Tag v6.37.1 on 91f1dd5; docs commit 9ef93fc untagged"
    description: "Release honesty drift; validate passes on tag existence only"
    fix_target: "M92 task-368"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "134"
    escalated_to: "M92"
  - audit_id: 132
    finding_id: F-132-02
    severity: medium
    file: origin/develop
    finding: "develop 25 commits ahead of origin/develop (unpushed)"
    description: "Local-only release work including M89–M91 and v6.37.1"
    fix_target: "M92 task-368"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "134"
    escalated_to: "M92"
  - audit_id: 132
    finding_id: F-132-03
    severity: low
    file: agent/progress.yaml
    finding: "active_handoff pointed at completed waves-abc design with stale git_commit"
    description: "Handoff hygiene — addressed in plan task-370"
    fix_target: "M92 task-370"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "134"
    escalated_to: "M92"

  # ── AUDIT-133 — M92 PRE-IMPL (2026-08-29) ──────────────────────────────────
  - audit_id: 133
    finding_id: F-133-01
    severity: high
    file: agent/design/local.post-m91-remediation.md
    finding: "Task-365 used npm audit --omit=dev; CI runs --audit-level=high without omit=dev"
    description: "Plan amended v1.1.0; implement in task-365"
    fix_target: "M92 task-365"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "134"
    escalated_to: "M92"
  - audit_id: 133
    finding_id: F-133-02
    severity: high
    file: scripts/package-lock.json
    finding: "nanoid 3.3.16 omitted from task-365; --omit=dev would hide it"
    description: "Plan amended; pin if full npm audit still HIGH"
    fix_target: "M92 task-365"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "134"
    escalated_to: "M92"
  - audit_id: 133
    finding_id: F-133-03
    severity: high
    file: scripts/acp-bootstrap.sh
    finding: "Bootstrap E2E marked optional; --help does not exist; TEAM_SIZE=$2 unbound-unsafe"
    description: "Plan amended; required E2E plus dollar-2 guard; no invented --help"
    fix_target: "M92 task-366"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "134"
    escalated_to: "M92"
  - audit_id: 133
    finding_id: F-133-04
    severity: medium
    file: git
    finding: "Task-368 allowed moving v6.37.1 or tagging v6.37.2"
    description: "Plan amended; next tag is v6.38.0 only"
    fix_target: "M92 task-368"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "134"
    escalated_to: "M92"
  - audit_id: 133
    finding_id: F-133-05
    severity: medium
    file: agent/design/local.post-m91-remediation.md
    finding: "Verification matrix omitted bootstrap E2E, vitest, npm-audit, golden, coverage"
    description: "Plan amended; task-371 required after 365-367"
    fix_target: "M92 task-371"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "134"
    escalated_to: "M92"

  # ── AUDIT-134 — M92 POST-IMPL (2026-08-29) ──────────────────────────────────
  - audit_id: 134
    finding_id: F-134-01
    severity: high
    file: agent/progress.yaml
    finding: "task-369 marked completed after gh pr create failed; no open develop→mainline PR"
    description: "Deferral recorded as done. F-124-02 stayed pending. Unstamped in task-372."
    fix_target: "M93 task-372"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "134"
    escalated_to: "M93"
  - audit_id: 134
    finding_id: F-134-02
    severity: medium
    file: agent/memory/audit-carryovers.md
    finding: "Post-impl rows stamped verified_in_audit 133 (pre-impl BLOCKED audit)"
    description: "Restamped to 134 after post-impl evidence"
    fix_target: "M93 task-372"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "134"
    escalated_to: "M93"

  # ── AUDIT-135 — GITHUB PRIVACY EXPOSURE (2026-08-29) ────────────────────────
  - audit_id: 135
    finding_id: F-135-01
    severity: critical
    file: IP_REGISTER.md
    finding: "Legal IP register tracked on origin despite root .gitignore exclusion"
    description: "git ls-files shows IP_REGISTER.md on develop/mainline. .gitignore line 4 is ineffective for tracked files. History contains founder IP schedule."
    fix_target: "git rm --cached IP_REGISTER.md; filter-repo path IP_REGISTER.md; operator force-push tags; validate soft-check expects absent on public clone"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "138"
    escalated_to: null
  - audit_id: 135
    finding_id: F-135-02
    severity: high
    file: agent/design/local.post-m91-remediation.md
    finding: "22 agent/design/local.* dogfood plans remain on public remote"
    description: "ADR-28 excluded design/local.* from purge. Files name consumer-project, M92 arcs, operator backup cookbooks. User-requested privacy review."
    fix_target: "ADR-29: gitignore + git rm --cached + filter-repo paths-from-file for agent/design/local.* and m70-m73; keep design.template + protocol acp-*-design.md"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "138"
    escalated_to: null
  - audit_id: 135
    finding_id: F-135-03
    severity: medium
    file: agent/design/m70-tech-debt-gate-hardening.md
    finding: "Instance milestone designs m70-m73 tracked without local. prefix"
    description: "Same privacy class as purged milestone bodies; still in agent/design/"
    fix_target: "Include agent/design/m[0-9]*.md in ADR-29 purge list or rename/move to local-only tree"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "138"
    escalated_to: null
  - audit_id: 135
    finding_id: F-135-04
    severity: medium
    file: agent/patterns/local.tracked-untracked-directories.md
    finding: "11 agent/patterns/local.* files tracked on public remote"
    description: "ADR-28 left patterns/local.* on origin. Documents privacy rules while being public."
    fix_target: "ADR-29: gitignore patterns/local.* except pattern.template.md; private-pack; filter-repo"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "138"
    escalated_to: null
  - audit_id: 135
    finding_id: F-135-06
    severity: low
    file: agent/memory/sessions.md
    finding: "consumer-project codenames in compact public ledgers"
    description: "audit-135 low; upgraded to mandatory redaction in M94 v1.1.0 (task 377)."
    fix_target: "task-377 mandatory ledger redaction before tip purge"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "138"
    escalated_to: null
  - audit_id: 135
    finding_id: F-135-05
    severity: medium
    file: agent/routing/tasks/route-206.md
    finding: "241 agent/routing/tasks/route-*.md instance route files on public remote"
    description: "Full dogfood work history with file lists and milestone context. Not in ADR-28 scope."
    fix_target: "ADR-29: evaluate purge vs keep taxonomy-only; if purge, paths-from-file filter-repo + route template keeper"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "138"
    escalated_to: null

  # ── AUDIT-136 — M94 PRE-IMPL (2026-08-29) ───────────────────────────────────
  - audit_id: 136
    finding_id: F-136-01
    severity: critical
    file: agent/.gitignore
    finding: "route-*.md gitignore glob matches route-template.md KEEP file"
    description: "audit-136 pre-impl. Bare routing/tasks/route-*.md would ignore route-template.md."
    fix_target: "task-374 m94-purge-paths KEEP test; task-375 negation !route-template.md"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "138"
    escalated_to: null
  - audit_id: 136
    finding_id: F-136-02
    severity: high
    file: agent/progress.yaml
    finding: "active_handoff pointed to PURGE design local.post-m91-remediation.md"
    description: "Retargeted in plan amend to local.github-privacy-adr29.md; task 384 completes validator work."
    fix_target: "task-384"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "138"
    escalated_to: null
  - audit_id: 136
    finding_id: F-136-03
    severity: high
    file: agent/tasks/milestone-94-github-privacy-adr29/task-377-ledger-redaction.md
    finding: "F-135-06 ledger redaction marked P3 optional in M94 v1.0"
    description: "Upgraded to mandatory priority 5 in v1.1.0 amend."
    fix_target: "task-377"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "138"
    escalated_to: null
  - audit_id: 136
    finding_id: F-136-04
    severity: high
    file: AGENT.md
    finding: "Tracked docs hard-link agent/design/local.* and patterns/local.*"
    description: "Public clone broken post-purge without link remediation."
    fix_target: "task-385"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "138"
    escalated_to: null
  - audit_id: 136
    finding_id: F-136-05
    severity: medium
    file: scripts/acp-validate.ts
    finding: "validateActiveHandoff lacks gitignore skip for PURGE handoff paths"
    description: "Regression risk after ADR-29 gitignore."
    fix_target: "task-384 + task-375"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "138"
    escalated_to: null
  - audit_id: 136
    finding_id: F-136-08
    severity: medium
    file: agent/commands/acp.project-create.md
    finding: "Install gitignore template missing ADR-29 blocks"
    description: "New consumer projects would not inherit design/pattern/route privacy rules."
    fix_target: "task-386"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "138"
    escalated_to: null

  # ── AUDIT-137 — M94 PRE-IMPL PASS 2 (2026-08-29) ─────────────────────────────
  - audit_id: 135
    finding_id: F-135-07
    severity: low
    file: agent/progress.yaml
    finding: "Entire dogfood progress.yaml (~10.5k lines) stays on public remote"
    description: "audit-135 optional split public/private. Out of M94. Recorded so it is not silently dropped."
    fix_target: "Future ADR — not M94. Do not treat as in-scope shortcut."
    status: fixed
    fix_applied_date: 2026-08-30
    verified_in_audit: "143"
    escalated_to: "ADR-31 / M95 task-392+399"
  - audit_id: 137
    finding_id: F-137-01
    severity: critical
    file: agent/progress.yaml
    finding: "next_steps / anti-shortcuts forbade tag force-push while filter-repo requires rewriting tag SHAs"
    description: "Skipping --tags leaves IP_REGISTER.md in v6.38.0 history. Inventing v6.38.1 is not a substitute."
    fix_target: "task-382 must git push --force origin --tags after D11 phrase; next_steps updated in v1.2.0"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "138"
    escalated_to: null
  - audit_id: 137
    finding_id: F-137-02
    severity: high
    file: agent/patterns/typescript/local.library-services.md
    finding: "Nested patterns/**/local.* not matched by patterns/local.*"
    description: "Would remain on public remote after ADR-29 gitignore if only top-level local.* is ignored."
    fix_target: "task-374 purge list + task-375 gitignore patterns/**/local.*"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "138"
    escalated_to: null
  - audit_id: 137
    finding_id: F-137-03
    severity: high
    file: agent/design/local.github-privacy-adr29.md
    finding: "CB-2 dummy local-dummy.md does not match gitignore local.*"
    description: "False-green syntax check (FG-3). v1.2.0 uses local.dummy.md + nested typescript dummy."
    fix_target: "task-375 run design CB-2 exactly"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "138"
    escalated_to: null
  - audit_id: 137
    finding_id: F-137-04
    severity: high
    file: agent/memory/decisions.md
    finding: "ADR-29 was deferred to task 375 despite write_adr_at_decision"
    description: "Written in audit-137 plan amend. Task 375 cites it; does not rewrite."
    fix_target: "ADR-29 present; task-375 cite only"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "138"
    escalated_to: null
  - audit_id: 137
    finding_id: F-137-05
    severity: medium
    file: agent/design/visualizer.requirements.md
    finding: "visualizer.requirements.md unclassified in D1 KEEP/PURGE"
    description: "Instance dashboard spec. PURGE in v1.2.0 D1."
    fix_target: "task-374 include in purge list; task-375 gitignore"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "138"
    escalated_to: null
  - audit_id: 137
    finding_id: F-137-07
    severity: medium
    file: agent/integrity-manifest.yaml
    finding: "Task 375 omitted integrity-manifest restamp after new/changed scripts"
    description: "audit-121: restamp after tracked script edit."
    fix_target: "task-375 step 6"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "138"
    escalated_to: null
  - audit_id: 137
    finding_id: F-137-08
    severity: medium
    file: agent/progress.yaml
    finding: "Task 383 identity bump omitted progress.yaml project.version and golden TSV"
    description: "F-099-02 class. v1.2.0 task-383 enumerates all version fields."
    fix_target: "task-383"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "138"
    escalated_to: null

  # ── AUDIT-138 — M94 POST-IMPL LEFTOVERS (2026-08-29) ─────────────────────────
  - audit_id: 138
    finding_id: F-138-01
    severity: critical
    file: .claude/settings.local.json
    finding: "Instance files still tracked: settings.local.json, specs/local.*, index/local.main.yaml"
    description: "safe-install-update-policy already classifies specs and index/local as instance-local. Not in ADR-29 gitignore/purge. On origin, daily index, and rewrite clone history."
    fix_target: "task-387 gitignore + rm --cached + purge-list + re-filter"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "138"
    escalated_to: null
  - audit_id: 138
    finding_id: F-138-02
    severity: high
    file: agent/proposals/acp-enhanced-cross-agent-handoff-v1.md
    finding: "consumer-project-authored handoff proposal still tracked on public remote"
    description: "Protocol KEEP is cross-agent-handoff-protocol.md. Proposal is instance field evidence."
    fix_target: "task-387 PURGE + gitignore + rm --cached"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "138"
    escalated_to: null
  - audit_id: 138
    finding_id: F-138-03
    severity: high
    file: /tmp/acp-rewrite-m94
    finding: "Task-380 filter-repo incomplete — leftover F-138-01/02 still in rewrite history"
    description: "Do not force-push the 47b3dcc rewrite clone. Re-run from daily with expanded paths-from-file."
    fix_target: "task-387 re-run filter-repo in new throwaway clone"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "138"
    escalated_to: null
  - audit_id: 138
    finding_id: F-138-04
    severity: high
    file: IP_REGISTER.md
    finding: "origin/develop still contains IP_REGISTER.md and original ADR-29 PURGE set"
    description: "Expected until task-382. Not a substitute for leftover expansion."
    fix_target: "task-382 after D11 phrase including --tags"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "138"
    escalated_to: null
  - audit_id: 138
    finding_id: F-138-05
    severity: medium
    file: agent/milestones/milestone-94-github-privacy-adr29.md
    finding: "Success criteria still forbid tag moves; deliverable still calls F-135-06 optional"
    description: "Contradicts v1.2.0 / F-137-01. Tag SHAs must rewrite."
    fix_target: "task-387 update milestone text"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "138"
    escalated_to: null
  - audit_id: 138
    finding_id: F-138-06
    severity: medium
    file: agent/skills/commands.md
    finding: "Tracked skills/templates still hard-link PURGE agent/design/local.* and patterns/local.*"
    description: "Task-385 leftover. Public clone 404s."
    fix_target: "task-387 remap to KEEP wiki/schema/constraints"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "138"
    escalated_to: null
  - audit_id: 138
    finding_id: F-138-07
    severity: medium
    file: agent/.gitignore
    finding: "Gitignore/pack/generator omit leftover classes; index/local.* would trap template"
    description: "Must negate local.main.template.yaml (F-136-01 class)."
    fix_target: "task-387"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "138"
    escalated_to: null
  - audit_id: 138
    finding_id: F-138-08
    severity: low
    file: agent/progress.yaml
    finding: "active_handoff.git_commit stale vs daily HEAD"
    description: "67528b6 vs 24045e4 at audit time."
    fix_target: "task-387 restamp after leftover commit"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "138"
    escalated_to: null
  - audit_id: 138
    finding_id: F-138-09
    severity: low
    file: README.md
    finding: "README still names consumer-project in current-facing wave/M47/M50 copy"
    description: "Task-377 residual. CHANGELOG historical mentions deferred (not blob replace-text)."
    fix_target: "task-387 reword README consumer-project"
    status: fixed
    fix_applied_date: 2026-08-29
    verified_in_audit: "138"
    escalated_to: "F-139-01 (consumer-project/consumer-project still in README after consumer-project remap)"

  # ── AUDIT-139 — POST-M94 PUBLIC PRIVACY / CONSUMER NAMES (2026-08-30) ────
  - audit_id: 139
    finding_id: F-139-01
    severity: high
    file: README.md
    finding: "Consumer-project names still tracked on public develop and mainline"
    description: "Path-class M94 purge is clean (same SHA ddfed0ce both remotes). Name-class is not: 127 consumer-project hits in 24 tracked files; README still names consumer-project and consumer-project; wiki names consumer-project and cites consumer-project handoff filenames; commands/CHANGELOG/lessons/progress.yaml name consumer-project. Conflicts with F-118-06 'names OK if consented' vs maintainer ask for no feedback-project mentions."
    fix_target: "Reword current-facing README/wiki/command exemplar lines to generic field-evidence; drop consumer-repo filenames from wiki exemplars; align e2e titles. Do not force-push. Do not treat as ADR-29 path leftover."
    status: fixed
    fix_applied_date: 2026-08-30
    verified_in_audit: "143"
    escalated_to: null
  - audit_id: 139
    finding_id: F-139-02
    severity: medium
    file: CHANGELOG.md
    finding: "KEEP-file git history still contains consumer-project names after path rewrite"
    description: "M94 used filter-repo --paths, not --replace-text. git log -S consumer-project -- CHANGELOG.md still lists commits. HEAD-only reword does not scrub GitHub blame. F-138-09 already deferred CHANGELOG blob replace."
    fix_target: "Maintainer decision: accept historical ledgers, or a separate replace-text rewrite + new D11-class consent for develop/mainline/tags. Not implied by audit-139."
    status: fixed
    fix_applied_date: 2026-08-30
    verified_in_audit: "143"
    escalated_to: "M95 ADR-30 replace-text (do not reuse adr-29 phrase)"

  # ── AUDIT-140 — PRIVACY/SECURITY DEEP-DIVE (2026-08-30) ──────────────────
  - audit_id: 140
    finding_id: F-140-01
    severity: medium
    file: agent/core/network_whitelist.yml
    finding: "Protocol repo network_whitelist still lists Firebase hosts (dogfood stack leftover)"
    description: "approved_hosts includes *.firebase.google.com and *.firebaseio.com. ACP Enhanced is not a Firebase app. Consumers should add those hosts themselves."
    fix_target: "Slim default whitelist to github/npm (and documented generics). Do not copy consumer Firebase into protocol core."
    status: fixed
    fix_applied_date: 2026-08-30
    verified_in_audit: "143"
    escalated_to: null
  - audit_id: 140
    finding_id: F-140-02
    severity: medium
    file: tests/fixtures/yaml-parser-equivalence/pre-m85-ast.golden.tsv
    finding: "Golden TSV and coderabbit fixture still couple CI to consumer names / fat progress.yaml"
    description: "pre-m85-ast.golden.tsv is ~900KB snapshot including consumer-project notes. coderabbit-findings-sample.json description names consumer-project consumer inventory. HEAD redact without regen fails CI (audit-138 incomplete-inventory class)."
    fix_target: "Regenerate golden TSV after progress split/redact; reword fixture metadata without consumer names."
    status: fixed
    fix_applied_date: 2026-08-30
    verified_in_audit: "143"
    escalated_to: null
  - audit_id: 140
    finding_id: F-140-03
    severity: low
    file: agent/memory/sessions.md
    finding: "consumer-project token missed by audit-139 name inventory"
    description: "sessions.md still says Do not port Expo/Maestro/consumer-project tests. Deny-list must include consumer-project. Encode tokens in CI so the deny-list is not itself a plaintext mention."
    fix_target: "Add consumer-project to M95 encoded deny-list; redact the sessions line."
    status: fixed
    fix_applied_date: 2026-08-30
    verified_in_audit: "143"
    escalated_to: null
  - audit_id: 140
    finding_id: F-140-04
    severity: medium
    file: agent/memory/decisions.md
    finding: "F-135-07 conflicts with ADR-28 compact-ledger unless a later ADR amends it"
    description: "ADR-28 kept progress.yaml public. Closing F-135-07 without ADR-31 is a silent reopen. M94 deferred this; audit-140 puts it in-scope."
    fix_target: "ADR-31: public progress.yaml keeps status; long notes → gitignored progress.local.yaml; history name replace-text, not file deletion."
    status: fixed
    fix_applied_date: 2026-08-30
    verified_in_audit: "143"
    escalated_to: "ADR-31 / M95 task-392"
  - audit_id: 141
    finding_id: F-141-01
    severity: high
    file: agent/scripts/acp.m95-name-scan.sh
    finding: "Name-scan as CI job in task-388 would fail CI while HEAD still has names"
    description: "Tests must use temp fixtures. --repo not in ci.yaml until HEAD clean (D13)."
    fix_target: "task-388 fixture tests only"
    status: fixed
    fix_applied_date: 2026-08-30
    verified_in_audit: "142"
    escalated_to: null
  - audit_id: 141
    finding_id: F-141-02
    severity: high
    file: agent/progress.yaml
    finding: "current_milestone still M94 while M95 is the work"
    description: "Proceed --complete M95 must switch current_milestone immediately."
    fix_target: "Set current_milestone M95 at proceed start"
    status: fixed
    fix_applied_date: 2026-08-30
    verified_in_audit: "142"
    escalated_to: null
  - audit_id: 141
    finding_id: F-141-03
    severity: medium
    file: agent/scripts/acp.private-pack.sh
    finding: "PACK_REL_DIRS cannot pack agent/progress.local.yaml"
    description: "Need PACK_REL_FILES extra list."
    fix_target: "task-389"
    status: fixed
    fix_applied_date: 2026-08-30
    verified_in_audit: "142"
    escalated_to: null
  - audit_id: 141
    finding_id: F-141-04
    severity: medium
    file: agent/design/acp-public-name-privacy.md
    finding: "397 can start without backup GATE stamp"
    description: "Refuse filter-repo unless M95_LAST_STAMP.txt exists (D15)."
    fix_target: "task-396 writes stamp; 397 checks it"
    status: fixed
    fix_applied_date: 2026-08-30
    verified_in_audit: "143"
    escalated_to: null
  - audit_id: 141
    finding_id: F-141-05
    severity: medium
    file: agent/core/identity.yml
    finding: "Per-task identity bumps fight tag validator"
    description: "Bump once at 401 with annotated v6.40.0 tag (D16)."
    fix_target: "task-401 only"
    status: fixed
    fix_applied_date: 2026-08-30
    verified_in_audit: "143"
    escalated_to: null
  - audit_id: 141
    finding_id: F-141-07
    severity: low
    file: package.yaml
    finding: "New m95 script must be in package.yaml, AGENT.md, integrity-manifest"
    description: "M94 leftover class (integrity restamp)."
    fix_target: "task-388"
    status: fixed
    fix_applied_date: 2026-08-30
    verified_in_audit: "142"
    escalated_to: null

  # ── AUDIT-142 — M95 IMPLEMENTATION (2026-08-30) ────────────────────────────
  - audit_id: 142
    finding_id: F-142-01
    severity: high
    file: tests/acp.m94-gitignore.test.sh
    finding: "Gitignore S1b rm -f deleted live agent/progress.local.yaml"
    description: "touch/rm on the real overlay path. Overlay missing on disk after unit tests."
    fix_target: "task-392"
    status: fixed
    fix_applied_date: 2026-08-30
    verified_in_audit: "142"
    escalated_to: "F-142-04"
  - audit_id: 142
    finding_id: F-142-02
    severity: high
    file: agent/progress.yaml
    finding: "ADR-31 incomplete: instance notes still on tracked progress.yaml"
    description: "Overlay was a copy then deleted; public file still ~10k lines of notes."
    fix_target: "task-392"
    status: fixed
    fix_applied_date: 2026-08-30
    verified_in_audit: "142"
    escalated_to: "F-135-07"
  - audit_id: 142
    finding_id: F-142-03
    severity: medium
    file: agent/scripts/acp.m95-name-scan.sh
    finding: "decode_b64 requires python3 with no fallback"
    description: "identity.yml prefers no_external_deps; openssl base64 is on macOS and Linux CI."
    fix_target: "task-392"
    status: fixed
    fix_applied_date: 2026-08-30
    verified_in_audit: "142"
    escalated_to: null
  - audit_id: 142
    finding_id: F-142-04
    severity: medium
    file: tests/acp.m94-gitignore.test.sh
    finding: "S1b mutates the live overlay path"
    description: "git check-ignore does not need the file to exist."
    fix_target: "task-392"
    status: fixed
    fix_applied_date: 2026-08-30
    verified_in_audit: "142"
    escalated_to: null
  - audit_id: 142
    finding_id: F-142-05
    severity: medium
    file: .github/workflows/ci.yaml
    finding: "HEAD is name-scan clean locally but --repo is not a CI job"
    description: "D13 forbade wiring while dirty; leftover after 394."
    fix_target: "task-392"
    status: fixed
    fix_applied_date: 2026-08-30
    verified_in_audit: "142"
    escalated_to: "F-141-01"
  - audit_id: 142
    finding_id: F-142-06
    severity: low
    file: agent/core/network_whitelist.yml
    finding: "last_reviewed / reviewed_by stale after firebase host removal"
    description: "Header 2026-06-15 vs last_reviewed 2026-06-07; reviewed_by empty."
    fix_target: "task-392"
    status: fixed
    fix_applied_date: 2026-08-30
    verified_in_audit: "142"
    escalated_to: "F-140-01"
  - audit_id: 142
    finding_id: F-142-07
    severity: low
    file: tests/acp.m95-name-scan.test.sh
    finding: "No unit test for default --repo mode"
    description: "Fixture tests only; S5 should assert HEAD scan exit 0 after redact."
    fix_target: "task-392"
    status: fixed
    fix_applied_date: 2026-08-30
    verified_in_audit: "142"
    escalated_to: null
  - audit_id: 142
    finding_id: F-142-08
    severity: medium
    file: git
    finding: "Tasks 388-395 bundled in one commit (process shortcut)"
    description: "Accepted/wontfix: do not rewrite that commit (SHA retargeted by ADR-30). Tasks 396-402 already have their own commits."
    fix_target: "process"
    status: fixed
    fix_applied_date: 2026-08-30
    verified_in_audit: "142"
    escalated_to: null
  - audit_id: 142
    finding_id: F-142-09
    severity: medium
    file: agent/design/acp-public-name-privacy.md
    finding: "HOME backup GATE not completed (F-141-04 still open)"
    description: "Prior rsync blocked; D15 stamp required before 397."
    fix_target: "task-396"
    status: fixed
    fix_applied_date: 2026-08-30
    verified_in_audit: "142"
    escalated_to: "F-141-04"
  - audit_id: 142
    finding_id: F-142-10
    severity: low
    file: tests/fixtures/yaml-parser-equivalence/pre-m85-ast.golden.tsv
    finding: "Golden TSV string-replaced rather than parser-regenerated"
    description: "Accepted/wontfix: honest regen needs pre-M85 parser blob 75ea1a0c, which is gone after ADR-30 rewrite. Fast suite still excludes files >=200 lines; large job remains manual."
    fix_target: "task-394 leftover"
    status: fixed
    fix_applied_date: 2026-08-30
    verified_in_audit: "142"
    escalated_to: "F-140-02"
  - audit_id: 146
    finding_id: F-146-01
    severity: high
    file: agent/commands/acp.task-create.md
    finding: "11 corrupted /acp-meta.* marker references across 6 command specs break acp.meta-scan.sh"
    description: "Bulk @acp. -> /acp- replacement mutated @acp.meta.<kind> into /acp-meta.<kind> in acp.validate.md:344, acp.task-create.md:228,289,420,463, acp.spec.md:221,245, acp.design-create.md:188, acp.pattern-create.md:197, and acp.clarification-create.md:292,318."
    fix_target: "upstream-parity-sync"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 146
    finding_id: F-146-02
    severity: medium
    file: agent/commands/acp.init.md
    finding: "Missing acp.help.md command (upstream v7.2.2) causes dangling /acp-help ref + stale count at acp.init.md:700"
    description: "Port agent/commands/acp.help.md adapted to AE's 75 user commands across 13 categories, sync all 5 IDE wrapper surfaces, and update acp.init.md:700 from 61 to 75 commands."
    fix_target: "upstream-parity-sync"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 146
    finding_id: F-146-03
    severity: high
    file: agent/commands/acp.commit.md
    finding: "acp.commit.md:105 YAML template uses tasks_completed: instead of tasks:"
    description: "AGENTS.md:214 and scripts/acp-validate.ts require tasks: on session entries; acp.commit.md:105,238 still instruct agents to emit tasks_completed:."
    fix_target: "upstream-parity-sync"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 146
    finding_id: F-146-04
    severity: high
    file: agent/commands/acp.project-create.md
    finding: "AE self-repo ADR-28/29 .gitignore rules leaked into consumer projects and packages"
    description: "acp.project-create.md:300-342, acp.install.sh:181-205, and acp.package-create.sh:816-828 write agent/milestones/**, agent/tasks/**, IP_REGISTER.md, and feedback doc ignores into consumer .gitignore files."
    fix_target: "upstream-parity-sync"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 146
    finding_id: F-146-05
    severity: high
    file: agent/scripts/acp.common.sh
    finding: "macOS BSD / Bash 3.2 incompatibilities in acp.common.sh, acp.package-validate.sh, acp.projects-restore.sh, and acp.package-install-optimized.sh"
    description: "GNU grep -oP in acp.common.sh:1038,1062,1086; GNU xargs -r basename -a in acp.package-validate.sh:838,840; empty clone_args[@] under set -u in acp.projects-restore.sh:135; Bash 4+ declare -A/-n in acp.package-install-optimized.sh."
    fix_target: "upstream-parity-sync"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 146
    finding_id: F-146-06
    severity: high
    file: agent/scripts/acp.package-update.sh
    finding: "set -euo pipefail ((count++)) traps, global manifest path split, and broken positional acp.package-install.sh self-tests"
    description: "((0++)) exits 1 in acp.package-info.sh:270,275,280 and acp.package-update.sh:359-467; acp.package-{info,remove,update}.sh use ~/.acp/manifest.yaml instead of ~/.acp/agent/manifest.yaml; acp.package-{publish,validate}.sh omit --repo when calling acp.package-install.sh."
    fix_target: "upstream-parity-sync"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 146
    finding_id: F-146-07
    severity: medium
    file: agent/scripts/acp.version-check-for-updates.sh
    finding: "AGENTS.md fallback missing in version/project/uninstall scripts + unguarded fetch_remote_file under set -e"
    description: "acp.version-check.sh:29, acp.version-check-for-updates.sh:38,61, acp.project-info.sh:216, and acp.uninstall.sh:39,77 only check AGENT.md and not AGENTS.md."
    fix_target: "upstream-parity-sync"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 146
    finding_id: F-146-08
    severity: medium
    file: agent/commands/acp.sync.md
    finding: "Port upstream FR<N> / DR<N> / design_requirements: / functional_requirements: convention across 6 commands + templates"
    description: "Align acp.spec.md, acp.design-create.md, acp.task-create.md, acp.sync.md, acp.validate.md, acp.proceed.md, and spec/design/task/pattern templates with FR<N> and DR<N> while retaining legacy R<N>/D<N> probe support."
    fix_target: "upstream-parity-sync"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 146
    finding_id: F-146-09
    severity: medium
    file: agent/configurables/acp.configurables.yaml
    finding: "5 preferences declared in acp.configurables.yaml are unwired in acp.task-create, acp.validate, acp.proceed, and acp.plan"
    description: "Wire task.create.granularity & task.create.auto_number into acp.task-create.md, validation.auto_fix.enabled & validation.strict_mode.enabled into acp.validate.md, git.auto_commit.enabled into acp.proceed.md, and plan.batch.auto_confirm branching into acp.plan.md."
    fix_target: "upstream-parity-sync"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 146
    finding_id: F-146-10
    severity: low
    file: agent/scripts/acp.meta-scan.sh
    finding: "Add --exclude-dir=drivers to acp.meta-scan.sh:115 (upstream v7.1.0 DR16)"
    description: "Prevents acp.meta-scan.sh from recursing into driver-owned agent/drivers/ directory."
    fix_target: "upstream-parity-sync"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 146
    finding_id: F-146-11
    severity: low
    file: agent/commands/acp.index.md
    finding: "Optional UX enhancement: add --note / --directive flags to /acp-index add for M18 path: null entries"
    description: "M18 inline entries are supported in validate/init/plan/proceed, but /acp-index add still requires a file path."
    fix_target: "upstream-parity-sync"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 146
    finding_id: F-146-12
    severity: low
    file: agent/commands/acp.validate.md
    finding: "Internal doc drift in acp.validate.md:594,960, acp.report.md:414, acp.init.md:24,29, and acp.audit.md:469"
    description: "acp.validate.md:594 references nonexistent overrides: key in driver.yaml; acp.report.md:414 contradicts ADR-27; acp.init.md --skip table omits patterns; stale footers."
    fix_target: "upstream-parity-sync"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 146
    finding_id: F-146-13
    severity: low
    file: agent/commands/acp.package-create.md
    finding: "Inherited upstream paths/URLs, package-acp.install.sh typo, stale footers, and legacy @acp-* prose examples"
    description: "Clean up /home/prmichaelsen/... and upstream curl URLs in acp.package-create.md:242,760,875, acp.project-create.md:185, acp.package-install.md:573,591 typo, and remaining @acp-* strings."
    fix_target: "upstream-parity-sync"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 146
    finding_id: F-146-14
    severity: low
    file: agent/upstream-delta.yml
    finding: "Refresh upstream-delta.yml and local.upstream-parity-matrix.md baseline from v7.2.1 to v7.2.3+ (144892e)"
    description: "Update upstream tracking artifacts with audit-146 classifications (acp.help PORT, FR/DR PARTIAL, scry-spec & 46-command M19 rollout DEFER)."
    fix_target: "upstream-parity-sync"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 147
    finding_id: F-147-01
    severity: critical
    file: .github/prompts/acp-init.prompt.md
    finding: "20 IDE wrapper files across .github/prompts and .opencode/commands do not delegate to agent/commands/; acp-init wrappers overwrite agent/wiki/*"
    description: "10 .github/prompts/*.prompt.md and 10 .opencode/commands/*.md files lack canonical agent/commands/<stem>.md delegation; acp-init wrappers run an obsolete wiki-overwrite prompt. validateParityCheck() only checked filename existence and lacked sync scripts for those 2 surfaces."
    fix_target: "M96"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 147
    finding_id: F-147-02
    severity: high
    file: e2e/acp.command-docs.test.sh
    finding: "Naive grep -c '@acp\\.' in e2e/acp.command-docs.test.sh:119 caused /acp-meta.* shortcut corruption (+ 12th hit at AGENT.md:81)"
    description: "Exclude @acp\\.meta\\. in e2e/acp.command-docs.test.sh:119 before restoring all 12 @acp.meta.* occurrences (6 command docs + AGENT.md:81), and add a banning check for /acp-meta. in scripts/acp-validate.ts."
    fix_target: "M96"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 147
    finding_id: F-147-03
    severity: high
    file: agent/scripts/acp.install.sh
    finding: "Fresh acp.install.sh runs wrapper sync before copying commands/scripts, omits .github/prompts and 15 schemas, has invalid break 2, and checks CWD"
    description: "acp.install.sh:251-261 runs before :338/:389 (producing 0 .cursor/.claude wrappers on fresh install), never copies .github/prompts/ (also missing in acp.version-update.sh), installs experimental commands without scripts, copies only package.schema.yaml, has invalid break 2 (:421), and checks CWD (:553)."
    fix_target: "M96"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 147
    finding_id: F-147-04
    severity: high
    file: package.yaml
    finding: "5 shipped .py/.ps1 scripts unregistered in package.yaml & install-tier-registry.yaml + 8 commands missing scripts: bindings"
    description: "Register acp.pref-resolve.py, acp.review-scan-ts.py, and 3 acp.exec-host.windows*.ps1 in package.yaml & install-tier-registry.yaml; extend validateScriptRegistration() (:535) to .py/.ps1; populate scripts: for plan, validate, sync, review, preferences-*, version-*, and smoke."
    fix_target: "M96"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 147
    finding_id: F-147-05
    severity: high
    file: agent/scripts/acp.preferences.sh
    finding: "3 M6 presets advertised in acp.plan.md are missing on disk, --preset acp.batch-planning double-prefixes acp.acp.*, and load_preset() only echoes path"
    description: "Ship tracked preset files (acp.batch-planning.yaml, acp.interactive-planning.yaml, acp.rapid-prototyping.yaml) with agent/.gitignore negation + install/update copy, strip duplicate namespace prefix in _pref_preset_file, and make load_preset emit/resolve preset values."
    fix_target: "M96"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 147
    finding_id: F-147-06
    severity: medium
    file: agent/scripts/acp.driver-yaml.sh
    finding: "Three-way mismatch on overrides: in agent/driver.yaml across pattern doc, acp.validate.md:594, driver.schema.yaml, and acp.driver-yaml.sh"
    description: "Scope driver_list() to drivers: block, add overrides: support (driver_workflow_override + driver_override_commands + driver_validate) and schema/template entries matching local.workflow-override-directive.md and acp.validate.md:594."
    fix_target: "M96"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 147
    finding_id: F-147-07
    severity: medium
    file: agent/index/local.main.template.yaml
    finding: "local.main.template.yaml:30 still uses removed M18 kind: requirements and acp.validate.md:544 lacks deprecated-alias warning rule"
    description: "Update local.main.template.yaml comment (:12) and entry (:30) to kind: design + note/directive enum, and add requirements -> design deprecation warning rule to acp.validate.md:544."
    fix_target: "M96"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 147
    finding_id: F-147-08
    severity: medium
    file: scripts/ci-validate.sh
    finding: "Upstream acp.help.md lacks ## Steps / ## Verification required by ci-validate.sh + stale command counts in README.md and acp.common.sh"
    description: "Author acp.help.md with AE-required ## Steps and ## Verification sections, register in command-e2e-coverage.yaml & package.yaml, restamp integrity-manifest.yaml, update display_available_commands() (:1472-1555), and update 73/75 -> 74/76 counts in README.md & AGENT.md."
    fix_target: "M96"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 147
    finding_id: F-147-09
    severity: medium
    file: agent/design/local.upstream-parity-matrix.md
    finding: "local.upstream-parity-matrix.md:158-159 falsely claimed FR-IDs and DR-IDs were HAVE; upstream-delta.yml leaves 24 diverged files unguarded"
    description: "Rewrite local.upstream-parity-matrix.md for AE v6.41.0 vs UP v7.2.3+ (all 77 AE commands & all scripts) and expand agent/upstream-delta.yml sentinels across all diverged shared commands and scripts."
    fix_target: "M96"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 148
    finding_id: F-148-01
    severity: high
    file: agent/scripts/acp.preferences.sh
    finding: "acp.preferences.sh generate acp yaml executes 211 full bash YAML AST parses (1 yaml_get_array + 14 prefs x 15 yaml_get subshells; ~75.8s single-sample local run) and emits invalid '''' YAML on empty string defaults"
    description: "Delegate generate_preferences and get_preference_source to acp.pref-resolve.py (single pass), parse configurables once in pure-bash fallback, fix empty-string quoting, and assert strict YAML parse + >=5-run idle mean <500ms in E2E."
    fix_target: "M96"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 148
    finding_id: F-148-02
    severity: high
    file: scripts/acp-validate.ts
    finding: "Single-file route validator in scripts/acp-validate.ts:620,658 hardcodes legacy .agent path and rejects route-NNN IDs (masked invalid executor in route-244.md)"
    description: "Fix AGENT_DIR to 'agent' and allow ^(task|route)-\\d{3,}$ in scripts/acp-validate.ts:620-665; set route-244.md executor to claude-sonnet matching taxonomy.yml."
    fix_target: "M96"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 148
    finding_id: F-148-03
    severity: high
    file: e2e/acp.tier3-memory-knowledge.test.sh
    finding: "e2e/acp.tier3-memory-knowledge.test.sh:82 hardcodes 61 tier-3 commands over a dynamic glob and will fail CI when acp.help.md is added"
    description: "Update TIER3_COUNT assertion in e2e/acp.tier3-memory-knowledge.test.sh from 61 to 62 and add acp.help hint check in task-410."
    fix_target: "M96"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 148
    finding_id: F-148-04
    severity: high
    file: agent/.gitignore
    finding: "Un-ignoring preferences/acp.default.yaml in agent/.gitignore would leak local /acp-preferences-set overrides in self-repo (ADR-29/31 regression)"
    description: "Keep preferences/acp.default.yaml gitignored under preferences/* while negating only the 3 shipped presets; add CB-2 assertions in tests/acp.m94-gitignore.test.sh and optional backup support in acp.private-pack.sh."
    fix_target: "M96"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 148
    finding_id: F-148-05
    severity: high
    file: e2e/acp.integrity.test.sh
    finding: "Shortcut S-09: e2e/acp.integrity.test.sh:122 runs manifest-hash.sh --generate in-place before B23 --verify, masking 14 live IG-42 mismatches on develop; 3 IDE wrapper dirs unhashed, memory-scan.sh requires PyYAML on macOS, and --verify runs 1 full bash yaml_parse + N awk scans (~12.2s single-sample)"
    description: "Use --output <tmpfile> in B5 and run B23 --verify --ci before any mutating step, enforce SHA-256 verification in acp-validate.ts, add .claude/commands, .github/prompts, and .opencode/commands to TRACKED_DIRS in acp.manifest-hash.sh, add stdlib fallback to acp.memory-scan.sh when PyYAML is absent, and replace O(N^2) bash yaml_parse + awk loop in manifest-hash.sh with single-pass awk verification."
    fix_target: "M96"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 148
    finding_id: F-148-06
    severity: medium
    file: scripts/acp-validate.ts
    finding: "Ambiguous 74 vs 76 wrapper count on .github/prompts and .opencode/commands left 4 broken git-* wrappers unvalidated by validateParityCheck()"
    description: "Lock all 4 IDE wrapper surfaces to 76 wrappers (74 acp-* + 2 git-*) and validate git-* presence, non-orphan status, and canonical agent/commands/git.<stem>.md delegation across all 4 surfaces."
    fix_target: "M96"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 148
    finding_id: F-148-07
    severity: medium
    file: .gitattributes
    finding: ".gitattributes lacks *.py / *.ps1 LF rules and install-tier-registry.yaml Tier C omits .py/.ps1 scripts, configurables, presets, and 4 wrapper dirs"
    description: "Add *.py and *.ps1 text eol=lf rules to .gitattributes and expand install-tier-registry.yaml Tier C/A path globs in task-408/409/411."
    fix_target: "M96"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 148
    finding_id: F-148-08
    severity: low
    file: agent/index/acp.core.yaml
    finding: "route-244.md omitted 18 affected test/config/wiki files and agent/index/acp.core.yaml lacks acp.help.md + has stale Key Design Decisions text (:116)"
    description: "Expand route-244.md files_affected to complete coverage and update agent/index/acp.core.yaml in task-410 and task-412."
    fix_target: "M96"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 148
    finding_id: F-148-09
    severity: low
    file: agent/routing/config.yml
    finding: "scripts/acp-validate.ts emits 12 staleness warnings across taxonomy.yml (195d), routing/config.yml (222d, missing upstream-sync in use_for), and local IP_REGISTER.md"
    description: "Refresh taxonomy.yml and routing/config.yml verification dates + claude-sonnet use_for in task-415 and sync local IP_REGISTER.md in task-419 so acp-validate.ts exits with 0 errors and 0 warnings."
    fix_target: "M96"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 149
    finding_id: F-149-01
    severity: critical
    file: agent/scripts/acp.version-update.sh
    finding: "Shortcut S-11: acp.install.sh:379 and acp.version-update.sh:183 blind-copy self-repo AGENTS.md as Tier C, wiping consumer '## Who You Are' customizations; direct acp.install.sh seeds self-repo identity.yml"
    description: "Implement acp_sync_consumer_agents_md in acp.common.sh to preserve consumer '## Who You Are' (or emit neutral consumer header on fresh install) while refreshing Context Loading Protocol + syncing CLAUDE.md and copilot-instructions.md; use neutral consumer templates for initial identity.yml and network_whitelist.yml."
    fix_target: "M96"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 149
    finding_id: F-149-02
    severity: critical
    file: agent/scripts/acp.version-check-for-updates.sh
    finding: "acp.version-check-for-updates.sh crashes without AGENT.md (exit 2), loops 'updates available' forever after acp.version-update.sh (which updates AGENTS.md only), exits 1 on curl error under set -e, and uses /tmp/AGENT.md.latest"
    description: "Rewrite acp.version-check-for-updates.sh to compare semantic versions (manifest.yaml acp-core -> AGENTS.md -> AGENT.md vs ssucipto/acp-enhanced mainline package.yaml/AGENTS.md), support ACP_UPSTREAM_ROOT, use mktemp, guard curl/wget to exit 2 on network failure, and refresh AGENT.md in acp.version-update.sh when present."
    fix_target: "M96"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 149
    finding_id: F-149-03
    severity: high
    file: scripts/acp-bootstrap.sh
    finding: "Shortcut S-12: scripts/acp-bootstrap.sh:690-1335 embeds 640 lines of stale heredocs writing 57 prompts including the destructive wiki-overwriting acp-init.prompt.md"
    description: "Remove hardcoded prompt heredocs from scripts/acp-bootstrap.sh and invoke all 4 canonical wrapper sync scripts (cursor, claude, github-prompts when enabled, opencode when enabled) after [7/8] installs agent/commands and agent/scripts."
    fix_target: "M96"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 149
    finding_id: F-149-04
    severity: high
    file: agent/scripts/acp.package-update.sh
    finding: "acp.package-update.sh iterates over acp-core without tier safety or upgrade-guard, acp.package-remove.sh allows removing acp-core, and acp_merge_manifest_acp_core never migrates existing acp-core.source URLs"
    description: "Skip acp-core in acp.package-update.sh all-packages loop (directing explicit acp-core updates to /acp-version-update), block acp-core removal in acp.package-remove.sh, and update source: to https://github.com/ssucipto/acp-enhanced.git in acp_merge_manifest_acp_core."
    fix_target: "M96"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 149
    finding_id: F-149-05
    severity: high
    file: agent/scripts/acp.version-update.sh
    finding: "acp.version-update.sh omits 10 AE specialty template/config/index/preset groups, treats AE reference wiki docs as Tier B, and copies self-repo m94/m95/private-pack scripts into consumer repos"
    description: "Refresh specs/clarifications/artifacts/drafts/index/driver/upstream-delta templates, acp.core.yaml, configurables, M6 presets, AE reference wiki docs (Tier C), and create-if-absent network_whitelist.yml during acp.version-update.sh while excluding self-repo-only scripts (m94-purge-paths, m95-name-scan, private-pack) and m95-name-deny.b64."
    fix_target: "M96"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 149
    finding_id: F-149-06
    severity: medium
    file: agent/scripts/acp.package-search.sh
    finding: "acp.package-search.sh:129 hardcodes /main/package.yaml (breaking mainline repos), stale prmichaelsen curl URLs remain in blog/design docs, and acp-validate.ts lacks an update-source repo guard"
    description: "Use GitHub API default_branch in acp.package-search.sh, update stale curl install URLs in blog-00001 and acp-package-management-system.md to ssucipto/acp-enhanced, and add validateUpdateSourceIsolation() in scripts/acp-validate.ts."
    fix_target: "M96"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 149
    finding_id: F-149-07
    severity: medium
    file: agent/commands/acp.version-update.md
    finding: "acp.version-update.md and acp.version-check-for-updates.md omit --force in Arguments, describe legacy 1.0.3 AGENT.md-only flows, and omit .py/.ps1/presets/4-surface wrappers/AGENTS.md merge"
    description: "Modernize acp.version-update.md and acp.version-check-for-updates.md for ACP Enhanced v6.41.0 tier table, ssucipto/acp-enhanced update source, semver check-for-updates, --force flag, and /acp-* invocations."
    fix_target: "M96"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 149
    finding_id: F-149-08
    severity: medium
    file: e2e/acp.version-update-preserve.test.sh
    finding: "Missing E2E coverage for ssucipto/acp-enhanced source pinning, consumer AGENTS.md '## Who You Are' preservation, check-for-updates 1->0 convergence, and acp-core package guard"
    description: "Add end-to-end assertions in e2e/acp.version-update-preserve.test.sh, e2e/acp.version.test.sh, e2e/acp.bootstrap.test.sh, and e2e/acp.bootstrap-preserve.test.sh proving ssucipto/acp-enhanced isolation, consumer AGENTS.md section merge, check-for-updates convergence without AGENT.md, manifest source migration, and acp-core guard in package-update/remove."
    fix_target: "M96"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 150
    finding_id: F-150-01
    severity: high
    file: scripts/acp-validate.ts
    finding: "Shortcut S-13: validateInstallUpdateSafety() (scripts/acp-validate.ts:2301) uses process.cwd() instead of getRepoRoot(), making it a 100% silent no-op in CI (cd scripts && npx tsx acp-validate.ts) and bun test since M68"
    description: "Replace process.cwd() with options.repoRoot ?? getRepoRoot() in validateInstallUpdateSafety() and validateGitTagsExist(), add scripts/acp-bootstrap.sh + blind AGENTS.md overwrite patterns, and add negative fixture unit tests in scripts/acp-validate.test.ts."
    fix_target: "M96"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 150
    finding_id: F-150-02
    severity: high
    file: scripts/acp-bootstrap.sh
    finding: "Removing [6b/8] from scripts/acp-bootstrap.sh without pre-Step-7 mkdir -p .opencode/commands breaks BUG-045-02 offline E2E check, and acp-bootstrap.sh / acp.install.sh lack ACP_UPSTREAM_ROOT offline test support"
    description: "Keep mkdir -p .opencode/commands (and .github/prompts when enabled) prior to Step [7/8] in scripts/acp-bootstrap.sh and add ACP_UPSTREAM_ROOT local source support to both acp.install.sh and scripts/acp-bootstrap.sh."
    fix_target: "M96"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 150
    finding_id: F-150-03
    severity: high
    file: e2e/acp.version-update-preserve.test.sh
    finding: "e2e/acp.version-update-preserve.test.sh:33 has a dead '**Version**:' grep on AGENTS.md and copies self-repo AGENTS.md into a consumer fixture"
    description: "Fix line 33 to match '> vX.Y.Z' and test both custom consumer '## Who You Are' preservation and legacy v6.40.0 leaked self-repo '## Who You Are' healing."
    fix_target: "M96"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 150
    finding_id: F-150-04
    severity: medium
    file: e2e/acp.version.test.sh
    finding: "acp.version-check.sh and acp.version-check-for-updates.sh rewrite must preserve exact legacy exit codes (0/1/2) and 'ACP is installed' output asserted in e2e/acp.version.test.sh:39-93"
    description: "Lock exact exit-code matrix (0 up-to-date/installed, 1 update-available or missing in version-check, 2 missing/network error in version-check-for-updates) and 'ACP is installed' confirmation string."
    fix_target: "M96"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 150
    finding_id: F-150-05
    severity: medium
    file: agent/scripts/acp.common.sh
    finding: "task-409 and task-417 overlapped on wrapper sync in acp.install.sh / acp.version-update.sh and needed alignment with consumer scaffold.generate_prompts: false opt-in"
    description: "Centralize wrapper sync gating in acp_sync_enabled_wrappers() so .cursor/commands and .claude/commands always sync, .opencode/commands syncs unless disabled, and .github/prompts syncs when already present or --generate-prompts / scaffold.generate_prompts: true is set."
    fix_target: "M96"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 150
    finding_id: F-150-06
    severity: low
    file: agent/schemas/install-tier-registry.yaml
    finding: "New agent/core/identity.template.yml and network_whitelist.template.yml sit inside IG-42 TRACKED_DIRS and require explicit Tier C registration"
    description: "Register agent/core/identity.template.yml and agent/core/network_whitelist.template.yml as Tier C templates in install-tier-registry.yaml (keeping identity.yml and network_whitelist.yml Tier B) and include in IG-42 manifest restamp."
    fix_target: "M96"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 151
    finding_id: F-151-01
    severity: critical
    file: agent/scripts/acp.install.sh
    finding: "Fresh install copies self-repo identity.yml (maintainer email, AE repo:) into consumers, which would defeat the planned identity.yml-based acp_is_self_repo"
    description: "Detect self-repo by git remote, create consumer identity.yml from template, heal existing leaks (task-417)."
    fix_target: "M96"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 151
    finding_id: F-151-02
    severity: high
    file: agent/scripts/acp.manifest-hash.sh
    finding: "Blocking manifest validation from task-416 would fail on task-417/418 edits because restamp is only planned in task-419"
    description: "Restamp in the same commit as any tracked-file edit after task-416."
    fix_target: "M96"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 151
    finding_id: F-151-03
    severity: medium
    file: agent/upstream-delta.yml
    finding: "task-415 writes sentinels and matrix before task-417/418 rewrite the same files"
    description: "Run task-415 after task-418."
    fix_target: "M96"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 151
    finding_id: F-151-04
    severity: low
    file: agent/tasks
    finding: "Task docs have an unpassable rg check (406), overstated wrapper count (404) and stale fixed dates (419)"
    description: "Apply the task Amendments sections."
    fix_target: "M96"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 151
    finding_id: F-151-05
    severity: high
    file: e2e/acp.integrity.test.sh
    finding: "Suite exits 0 although B24 fails (IG-37: commits 235fa94, 2d932f6, 7343436 have an author not in team_members)"
    description: "Make the suite exit non-zero on failed assertions and resolve the IG-37 author finding (task-416)."
    fix_target: "M96"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 151
    finding_id: F-151-06
    severity: high
    file: agent/scripts/acp.package-install.sh
    finding: "Empty REQUIRED_SCRIPTS array under set -u aborts command script installation on macOS Bash 3.2; init_manifest also failed with no agent/ directory"
    description: "Fixed in task-408 with guarded expansion and mkdir -p; pre-existing before M96."
    fix_target: "M96"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 151
    finding_id: F-151-07
    severity: critical
    file: agent/scripts/acp.install.sh
    finding: "Installer aborts at the manifest step because AGENTS.md has no **Version**: line and grep fails under pipefail"
    description: "Fixed in task-409 (FG-1 guard) with an offline fresh-install E2E. Present on the released mainline installer."
    fix_target: "M96"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 152
    finding_id: F-152-01
    severity: critical
    file: agent/scripts/acp.install.sh
    finding: "Installer, updater, update check, package installer, name scan, purge list, private pack and atomic write could abort and exit 0 on Bash 3.2"
    description: "Explicit ACP_DONE flag in each EXIT trap; forced-abort test for all eight."
    fix_target: "M96"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 152
    finding_id: F-152-02
    severity: high
    file: agent/scripts/acp.version-update.sh
    finding: "First update from 6.40.0 or earlier overwrites Who You Are because the old updater does the work"
    description: "Cannot be fixed in shipped code; installer documented as the route in CHANGELOG, README and the command doc."
    fix_target: "M96"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 152
    finding_id: F-152-03
    severity: high
    file: agent/scripts/acp.install.sh
    finding: "Experimental commands present without their scripts after a 6.40.0 install"
    description: "Installer completes commands a project already has and names those it skips."
    fix_target: "M96"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 152
    finding_id: F-152-04
    severity: high
    file: agent/scripts/acp.package-install.sh
    finding: "Packages with agent/files/ but no contents.files aborted; failing test had been filed as known"
    description: "HAS_FILE_METADATA initialised; test checks the exit code."
    fix_target: "M96"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 152
    finding_id: F-152-05
    severity: medium
    file: scripts/acp-dispatch.ts
    finding: "Unknown executors were silently sent to Claude Sonnet; model list duplicated config.yml and drifted"
    description: "Refuse unknown executors; test ties MODEL_MAP to config.yml."
    fix_target: "M96"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 152
    finding_id: F-152-06
    severity: low
    file: package.yaml
    finding: "acp.findings-import.sh is used by /acp-review but bound to no command"
    description: "Bound to acp.review.md."
    fix_target: "M96"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 152
    finding_id: F-152-07
    severity: medium
    file: scripts/package.json
    finding: "npm audit: tinypool (critical) and js-yaml via gray-matter need major upgrades (vitest 5, gray-matter)"
    description: "Development tooling only, not shipped to consumers. Non-breaking fixes applied to the lockfile."
    fix_target: "next milestone"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 152
    finding_id: F-152-08
    severity: medium
    file: run-e2e-tests.sh
    finding: "Windows CI skips the update, bootstrap and integrity suites; network suites never run in CI"
    description: "Give Windows a time-limited update and install smoke test; run network suites on a schedule."
    fix_target: "next milestone"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null

  - audit_id: 153
    finding_id: F-153-01
    severity: low
    file: agent/commands/acp.project-info.md
    finding: "project-info and project-update list a script in their header but the steps are manual"
    description: "Make both command docs run acp.project-info.sh / acp.project-update.sh."
    fix_target: "next milestone"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 154
    finding_id: F-154-01
    severity: high
    file: agent/scripts/acp.dupehound.sh
    finding: "CH-05 duplicate detection compares a pushed branch with its own upstream and finds nothing"
    description: "Compare with the merge-base of the default working branch; treat no-changes output as skipped."
    fix_target: "next milestone"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 154
    finding_id: F-154-02
    severity: high
    file: agent/commands/acp.integrity.md
    finding: "GitHub Actions rules IG-64 to IG-70 and IG-44 have no scanner behind them"
    description: "Cover workflows with actionlint and zizmor, or mark the rules agent-only."
    fix_target: "next milestone"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 154
    finding_id: F-154-03
    severity: high
    file: .github/workflows/ci.yaml
    finding: "CI and /acp-ci test the review and integrity scanners but never scan the change itself"
    description: "Gate new findings against a baseline once noise is reduced."
    fix_target: "next milestone"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 154
    finding_id: F-154-04
    severity: medium
    file: agent/scripts/acp.unicode-scan.sh
    finding: "Five integrity scanners reject flags placed after the path"
    description: "Parse flags in any order: unicode, entropy, pattern, taint, network-whitelist."
    fix_target: "next milestone"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 154
    finding_id: F-154-05
    severity: medium
    file: agent/scripts/acp.entropy-scan.sh
    finding: "Integrity scans are too noisy to gate on (494 HIGH, 5 CRITICAL on scripts/)"
    description: "Tune entropy, exclude tests, exempt sourced libraries from SH-01."
    fix_target: "next milestone"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 154
    finding_id: F-154-06
    severity: medium
    file: .github/workflows/ci.yaml
    finding: "npm audit has critical findings but CI stays green"
    description: "Fix with F-152-07, then remove continue-on-error."
    fix_target: "next milestone"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 154
    finding_id: F-154-07
    severity: medium
    file: agent/configurables/ci.yml
    finding: "/acp-ci omits the name-scan step that CI runs"
    description: "Add the step and a test that compares both lists."
    fix_target: "next milestone"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 154
    finding_id: F-154-08
    severity: medium
    file: agent/scripts/acp.dupehound.sh
    finding: "Duplicate detection does not support Bash, most of our tooling code"
    description: "Evaluate a Bash-capable detector; move the nine python3 shim copies to one file."
    fix_target: "next milestone"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 154
    finding_id: F-154-09
    severity: low
    file: agent/commands/acp.review.md
    finding: "Rule counts and severities in review and integrity docs disagree with their tables and scanners"
    description: "Generate the counts from the scanners."
    fix_target: "next milestone"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 154
    finding_id: F-154-10
    severity: low
    file: agent/commands/acp.audit.md
    finding: "Audit template lacks commit, severity, evidence and confidence; its carryover schema reference points at nothing"
    description: "Extend the template and include the schema."
    fix_target: "next milestone"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 154
    finding_id: F-154-11
    severity: low
    file: agent/commands/acp.integrity.md
    finding: "Standards references are out of date (SLSA, ATT&CK) and OWASP Agentic Top 10 is not mapped"
    description: "Refresh the references and add the mapping."
    fix_target: "next milestone"
    status: fixed
    fix_applied_date: 2026-12-23
    verified_in_audit: null
    escalated_to: null
  - audit_id: 155
    finding_id: F-155-11
    severity: low
    file: agent/configurables/ci.yml
    finding: "In consumer projects the default /acp-ci plan includes steps that only exist in the ACP Enhanced repository"
    description: "validate-ts, ci-validate, review-measure, the integrity suites and name-scan need files an install does not ship, so they fail until the project edits ci.yml."
    fix_target: "skip steps whose files are not in the project (acp.ci-steps.sh)"
    status: fixed
    fix_applied_date: 2026-12-24
    verified_in_audit: audit-157
    escalated_to: null
  - audit_id: 160
    finding_id: F-160-01
    severity: high
    file: agent/scripts/acp.yaml-parser.sh
    finding: "yaml_set fails on values with @, & or a backslash; yaml_write leaves | and % encoded"
    fix_target: "escape the sed expression, decode on write"
    status: fixed
    fix_applied_date: 2026-12-24
    verified_in_audit: null
    escalated_to: null
  - audit_id: 160
    finding_id: F-160-02
    severity: high
    file: agent/scripts/acp.project-remove.sh
    finding: "--delete-files deletes the home folder when the registry path is ~ or a parent of home"
    fix_target: "refuse unsafe paths"
    status: fixed
    fix_applied_date: 2026-12-24
    verified_in_audit: null
    escalated_to: null
  - audit_id: 160
    finding_id: F-160-03
    severity: high
    file: agent/scripts/acp.package-publish.sh
    finding: "version bump never sees feat or breaking commits; first release, detached HEAD, typed version and failed test install mishandled"
    fix_target: "parse %s subjects, exact branch match, real result"
    status: fixed
    fix_applied_date: 2026-12-24
    verified_in_audit: null
    escalated_to: null
  - audit_id: 160
    finding_id: F-160-04
    severity: high
    file: agent/scripts/acp.package-create.sh
    finding: "--target-dir is passed to eval; the generated bootstrap calls package-install with an unknown argument"
    fix_target: "literal path, --repo and -y"
    status: fixed
    fix_applied_date: 2026-12-24
    verified_in_audit: null
    escalated_to: null
  - audit_id: 160
    finding_id: F-160-05
    severity: medium
    file: agent/scripts/acp.project-update.sh
    finding: "adding a tag drops other changes; removing a tag aborts silently"
    fix_target: "edit lists in the loaded document"
    status: fixed
    fix_applied_date: 2026-12-24
    verified_in_audit: null
    escalated_to: null
  - audit_id: 160
    finding_id: F-160-06
    severity: medium
    file: agent/scripts/acp.sessions.sh
    finding: "parallel registrations are lost; sessions without --pid vanish; # truncates descriptions"
    fix_target: "lock, owner process, quoted text"
    status: fixed
    fix_applied_date: 2026-12-24
    verified_in_audit: null
    escalated_to: null
  - audit_id: 160
    finding_id: F-160-07
    severity: medium
    file: agent/scripts/acp.private-pack.sh
    finding: "unencrypted pack written to a predictable world-readable /tmp file"
    fix_target: "umask 077 and mktemp"
    status: fixed
    fix_applied_date: 2026-12-24
    verified_in_audit: null
    escalated_to: null
  - audit_id: 160
    finding_id: F-160-08
    severity: medium
    file: scripts/acp-dispatch.ts
    finding: "sends the oldest sessions, and the project name and repository URL as headers"
    fix_target: "newest first, headers removed"
    status: fixed
    fix_applied_date: 2026-12-24
    verified_in_audit: null
    escalated_to: null
  - audit_id: 160
    finding_id: F-160-09
    severity: medium
    file: agent/scripts/acp.projects-restore.sh
    finding: "names with capitals or underscores skipped silently; clone errors hidden with exit 0"
    fix_target: "accept valid names, show errors, exit 1"
    status: fixed
    fix_applied_date: 2026-12-24
    verified_in_audit: null
    escalated_to: null
  - audit_id: 160
    finding_id: F-160-10
    severity: medium
    file: agent/scripts/acp.smoke.sh
    finding: "a failed exec-host dry-run exits 0"
    fix_target: "keep the real exit status"
    status: fixed
    fix_applied_date: 2026-12-24
    verified_in_audit: null
    escalated_to: null
  - audit_id: 160
    finding_id: F-160-11
    severity: medium
    file: agent/scripts/acp.recurring-complete.sh
    finding: "rewrites the whole progress.yaml and drops comments"
    fix_target: "line edits"
    status: fixed
    fix_applied_date: 2026-12-24
    verified_in_audit: null
    escalated_to: null
  - audit_id: 160
    finding_id: F-160-12
    severity: low
    file: agent/scripts/acp.package-search.sh
    finding: "a search with spaces fails"
    fix_target: "encode the query"
    status: fixed
    fix_applied_date: 2026-12-24
    verified_in_audit: null
    escalated_to: null
  - audit_id: 160
    finding_id: F-160-13
    severity: low
    file: agent/scripts/acp.exec-host-ssh.sh
    finding: "history bundle at a predictable temp path, left behind after scp"
    fix_target: "mktemp and clean up"
    status: fixed
    fix_applied_date: 2026-12-24
    verified_in_audit: null
    escalated_to: null
  - audit_id: 160
    finding_id: F-160-14
    severity: low
    file: agent/scripts/acp.uninstall.sh
    finding: "tells the reader to run a script that does not exist"
    fix_target: "correct the name"
    status: fixed
    fix_applied_date: 2026-12-24
    verified_in_audit: null
    escalated_to: null
  - audit_id: 160
    finding_id: F-160-15
    severity: low
    file: tests/acp.pref-resolve.test.sh
    finding: "speed test also times a second Python start"
    fix_target: "time inside one process"
    status: fixed
    fix_applied_date: 2026-12-24
    verified_in_audit: null
    escalated_to: null
  - audit_id: 161
    finding_id: F-161-01
    severity: medium
    file: agent/scripts/acp.yaml-parser.sh
    finding: "YAML files with Windows line endings: every nested section reads as empty (package-list says no packages, projects-sync registers type unknown)"
    fix_target: "drop a trailing carriage return from each line in yaml_parse; add CRLF tests"
    status: fixed
    fix_applied_date: 2026-12-25
    verified_in_audit: 162
    escalated_to: null
  - audit_id: 161
    finding_id: F-161-02
    severity: medium
    file: agent/scripts/acp.yaml-parser.sh
    finding: "rewriting a file loses content the parser does not model: folded or literal text, comments, and list items that start with a bare dash"
    fix_target: "keep unsupported lines, or refuse to write a file that contains them"
    status: fixed
    fix_applied_date: 2026-12-25
    verified_in_audit: 162
    escalated_to: null
  - audit_id: 161
    finding_id: F-161-03
    severity: low
    file: agent/scripts/acp.yaml-parser.sh
    finding: "yaml_set below a plain value changes nothing and returns success"
    fix_target: "return an error"
    status: fixed
    fix_applied_date: 2026-12-25
    verified_in_audit: 162
    escalated_to: null
  - audit_id: 161
    finding_id: F-161-04
    severity: low
    file: agent/scripts/acp.project-list.sh
    finding: "an option without its value ends in 'unbound variable'; --tags is accepted but ignored"
    fix_target: "print a usage error; say that --tags has no effect yet"
    status: fixed
    fix_applied_date: 2026-12-25
    verified_in_audit: 162
    escalated_to: null
  - audit_id: 161
    finding_id: F-161-05
    severity: low
    file: agent/scripts/acp.package-publish.sh
    finding: "unquoted branch name in git rev-list (SC2086)"
    fix_target: "quote it"
    status: fixed
    fix_applied_date: 2026-12-25
    verified_in_audit: 162
    escalated_to: null
  - audit_id: 161
    finding_id: F-161-06
    severity: low
    file: agent/scripts/acp.git-provenance.sh
    finding: "IG-33 and IG-34 on 574ed03 and b2923f3: large commits without a task ID; content reviewed, both are this project's own releases"
    fix_target: "name a task in release commits; published history stays as it is"
    status: fixed
    fix_applied_date: 2026-12-25
    verified_in_audit: 162
    escalated_to: null
  - audit_id: 162
    finding_id: F-162-01
    severity: high
    file: agent/scripts/acp.install.sh
    finding: "a clone made with core.autocrlf=true gives every ACP script CRLF, and none runs"
    fix_target: "ship agent/.gitattributes"
    status: fixed
    fix_applied_date: 2026-12-25
    verified_in_audit: null
    escalated_to: null
  - audit_id: 162
    finding_id: F-162-02
    severity: high
    file: agent/scripts/acp.package-install.sh
    finding: "a normal package entry listed just before an experimental one is skipped (also update and validate)"
    fix_target: "one lookup that reads only the entry itself"
    status: fixed
    fix_applied_date: 2026-12-25
    verified_in_audit: null
    escalated_to: null
  - audit_id: 162
    finding_id: F-162-03
    severity: high
    file: agent/scripts/acp.pr.sh
    finding: "a quoted production_branch turns off the production branch guard"
    fix_target: "remove the quotes"
    status: fixed
    fix_applied_date: 2026-12-25
    verified_in_audit: null
    escalated_to: null
  - audit_id: 162
    finding_id: F-162-04
    severity: medium
    file: agent/scripts/acp.yaml-parser.sh
    finding: "a value set on an empty key is lost, so project-set fails after the current project was removed"
    fix_target: "make the key a plain value"
    status: fixed
    fix_applied_date: 2026-12-25
    verified_in_audit: null
    escalated_to: null
  - audit_id: 162
    finding_id: F-162-05
    severity: medium
    file: agent/scripts/acp.package-remove.sh
    finding: "removing the last package drops manifest_version and last_updated"
    fix_target: "stop at the next key"
    status: fixed
    fix_applied_date: 2026-12-25
    verified_in_audit: null
    escalated_to: null
  - audit_id: 162
    finding_id: F-162-06
    severity: medium
    file: agent/scripts/acp.common.sh
    finding: "awk and sed readers of the manifest and registry fail on CRLF"
    fix_target: "convert these files to LF before reading"
    status: fixed
    fix_applied_date: 2026-12-25
    verified_in_audit: null
    escalated_to: null
  - audit_id: 162
    finding_id: F-162-07
    severity: low
    file: agent/scripts/acp.package-create.sh
    finding: "47 options without their value end in unbound variable, in 14 scripts"
    fix_target: "say which option needs a value"
    status: fixed
    fix_applied_date: 2026-12-25
    verified_in_audit: null
    escalated_to: null
  - audit_id: 162
    finding_id: F-162-08
    severity: low
    file: agent/scripts/acp.common.sh
    finding: "get_current_project_path always prints nothing"
    fix_target: "read the path with the parser"
    status: fixed
    fix_applied_date: 2026-12-25
    verified_in_audit: null
    escalated_to: null
  - audit_id: 162
    finding_id: F-162-09
    severity: low
    file: agent/scripts/acp.yaml-parser.sh
    finding: "temporary files left behind; a read in a subshell deletes the loaded tree"
    fix_target: "keep reads in memory; only the owner removes the file"
    status: fixed
    fix_applied_date: 2026-12-25
    verified_in_audit: null
    escalated_to: null
  - audit_id: 162
    finding_id: F-162-10
    severity: low
    file: agent/scripts/acp.yaml-parser.sh
    finding: "text with a colon and space, or a special first character, is saved without quotes"
    fix_target: "quote it"
    status: fixed
    fix_applied_date: 2026-12-25
    verified_in_audit: null
    escalated_to: null
  - audit_id: 163
    finding_id: F-163-01
    severity: high
    file: scripts/acp-bootstrap.sh
    finding: "A new project has no agent/progress.yaml; nothing in the setup says so, and the shipped template uses a list layout with example milestones and a file that does not exist, while the schema wants a map"
    fix_target: "create it from the project name at install; ship a minimal map template"
    status: fixed
    fix_applied_date: 2026-12-26
    verified_in_audit: 164
    escalated_to: null
  - audit_id: 163
    finding_id: F-163-02
    severity: high
    file: agent/scripts/acp.review-scan.sh
    finding: "Without a path the script scans everything, even when src/ exists: 353 findings, 1 critical, all in files ACP installed; the command document promises src/"
    fix_target: "default to src/, otherwise the project without the files ACP installed"
    status: fixed
    fix_applied_date: 2026-12-26
    verified_in_audit: 164
    escalated_to: null
  - audit_id: 163
    finding_id: F-163-03
    severity: medium
    file: agent/commands/acp.dispatch.md
    finding: "acp-dispatch.ts and acp-validate.ts are not installed, but /acp-dispatch and /acp-validate tell the agent to run them"
    fix_target: "say so in both commands and stop with a clear message, or install them on request"
    status: fixed
    fix_applied_date: 2026-12-26
    verified_in_audit: 164
    escalated_to: null
  - audit_id: 163
    finding_id: F-163-04
    severity: medium
    file: scripts/acp-bootstrap.sh
    finding: "The closing message lists Copilot commands that were not created, and says to uncomment a git_workflow block that is not in the file"
    fix_target: "print only what was created; add the commented block to the identity template"
    status: fixed
    fix_applied_date: 2026-12-26
    verified_in_audit: 164
    escalated_to: null
  - audit_id: 163
    finding_id: F-163-05
    severity: medium
    file: agent/.gitignore
    finding: "Handoffs, reports and project preferences are ignored by Git in every project, although handoff to another person and shared project settings are documented features"
    fix_target: "track handoffs and project preferences in consumer projects; keep them local in this repository"
    status: fixed
    fix_applied_date: 2026-12-26
    verified_in_audit: 164
    escalated_to: null
  - audit_id: 163
    finding_id: F-163-06
    severity: medium
    file: AGENTS.md
    finding: "Two context budgets: 5,000 tokens in AGENTS.md, 2,800 in its own note and in the constraints file bootstrap writes"
    fix_target: "one set of numbers everywhere"
    status: fixed
    fix_applied_date: 2026-12-26
    verified_in_audit: 164
    escalated_to: null
  - audit_id: 163
    finding_id: F-163-07
    severity: medium
    file: agent/commands/acp.init.md
    finding: "Step 2 reads all designs and tasks; the protocol says to load only what the task needs"
    fix_target: "read the current milestone and tasks, and list the rest"
    status: fixed
    fix_applied_date: 2026-12-26
    verified_in_audit: 164
    escalated_to: null
  - audit_id: 163
    finding_id: F-163-08
    severity: medium
    file: docs/USAGE.md
    finding: "The checklist said develop is protected on GitHub and mainline needs an approval; neither is true"
    fix_target: "checklist corrected; protecting develop is a repository setting for the owner"
    status: fixed
    fix_applied_date: 2026-12-26
    verified_in_audit: 164
    escalated_to: null
  - audit_id: 163
    finding_id: F-163-09
    severity: medium
    file: README.md
    finding: "Outdated or contradictory user documentation: quick start used files that are not installed, wrong counts and versions, Windows advice in two versions"
    fix_target: "new guides in Markdown and Word; README corrected; a test checks them"
    status: fixed
    fix_applied_date: 2026-12-26
    verified_in_audit: null
    escalated_to: null
  - audit_id: 163
    finding_id: F-163-10
    severity: low
    file: scripts/acp-bootstrap.sh
    finding: "Running it again reports \"already installed\" when single commands are missing"
    fix_target: "compare with the package list; the guide names the installer as the remedy"
    status: fixed
    fix_applied_date: 2026-12-26
    verified_in_audit: 164
    escalated_to: null
  - audit_id: 163
    finding_id: F-163-11
    severity: low
    file: agent/scripts/acp.common.sh
    finding: "Each project loses one blank line in AGENTS.md at its first update, which shows as a change"
    fix_target: "keep the section byte for byte"
    status: fixed
    fix_applied_date: 2026-12-26
    verified_in_audit: 164
    escalated_to: null
  - audit_id: 163
    finding_id: F-163-12
    severity: low
    file: agent/progress.yaml
    finding: "The quarterly deep scan has been blocked since its test was written; no reason to wait remains recorded"
    fix_target: "run it once, or remove it"
    status: fixed
    fix_applied_date: 2026-12-26
    verified_in_audit: 164
    escalated_to: null
  - audit_id: 164
    finding_id: F-164-01
    severity: high
    file: agent/scripts/acp.package-install.sh
    finding: "A file name in a package, such as x[$(command)] in files/, ran the command while the package was being read (Bash 4.1 or later, confirmed with 5.2), because names became Bash variable names"
    fix_target: "encode every character except letters and digits"
    status: fixed
    fix_applied_date: 2026-12-26
    verified_in_audit: 164
    escalated_to: null
  - audit_id: 164
    finding_id: F-164-02
    severity: medium
    file: agent/scripts/acp.package-install.sh
    finding: "A file name with a space stopped the installation halfway, after the manifest was changed"
    fix_target: "refuse such a package before anything is changed"
    status: fixed
    fix_applied_date: 2026-12-26
    verified_in_audit: 164
    escalated_to: null
  - audit_id: 164
    finding_id: F-164-03
    severity: medium
    file: agent/scripts/acp.common.sh
    finding: "Templates that /acp-stakeholder-report and /acp-design-spec refer to were not installed"
    fix_target: "install agent/templates"
    status: fixed
    fix_applied_date: 2026-12-26
    verified_in_audit: 164
    escalated_to: null
  - audit_id: 164
    finding_id: F-164-04
    severity: low
    file: agent/core/constraints.yml
    finding: "Projects set up earlier keep the old context limits when they update"
    fix_target: "replace the four old default values only"
    status: fixed
    fix_applied_date: 2026-12-26
    verified_in_audit: 164
    escalated_to: null
  - audit_id: 164
    finding_id: F-164-05
    severity: low
    file: agent/scripts/acp.recurring-complete.sh
    finding: "Only weekly and monthly checks got a next date, so a quarterly check never came due again"
    fix_target: "support every frequency the schema allows, except hourly"
    status: fixed
    fix_applied_date: 2026-12-26
    verified_in_audit: 164
    escalated_to: null
  - audit_id: 165
    finding_id: F-165-02
    severity: high
    file: agent/core/constraints.yml
    finding: "Four pre_commit hooks are listed but no script runs them"
    fix_target: "run them from the guard, or remove the list"
    status: fixed
    fix_applied_date: 2026-12-26
    verified_in_audit: 166
    escalated_to: null
  - audit_id: 165
    finding_id: F-165-03
    severity: high
    file: agent/scripts/acp.install.sh
    finding: "Projects receive ACP's own coding rules as skills"
    fix_target: "install project standards templates instead"
    status: fixed
    fix_applied_date: 2026-12-26
    verified_in_audit: 166
    escalated_to: null
  - audit_id: 165
    finding_id: F-165-04
    severity: medium
    file: agent/routing/taxonomy.yml
    finding: "No general feature, UI, API or database task type for product work"
    fix_target: "add product task types for installed projects"
    status: fixed
    fix_applied_date: 2026-12-26
    verified_in_audit: 166
    escalated_to: null
  - audit_id: 165
    finding_id: F-165-05
    severity: medium
    file: agent/core/routing.yml
    finding: "Light mode claims about 200 tokens but loads the whole progress.yaml"
    fix_target: "load only the current milestone and its tasks"
    status: fixed
    fix_applied_date: 2026-12-26
    verified_in_audit: 166
    escalated_to: null
  - audit_id: 165
    finding_id: F-165-06
    severity: medium
    file: agent/scripts/acp.branch-protection-setup.sh
    finding: "Required check names are those of this repository, so merges in other projects would wait forever"
    fix_target: "read the check names from the project"
    status: fixed
    fix_applied_date: 2026-12-26
    verified_in_audit: 166
    escalated_to: null
  - audit_id: 165
    finding_id: F-165-09
    severity: low
    file: docs/USER-GUIDE.md
    finding: "The agent's own branch warning is called branch protection"
    fix_target: "say that it is an instruction and link to real protection"
    status: fixed
    fix_applied_date: 2026-12-26
    verified_in_audit: 166
    escalated_to: null
  - audit_id: 165
    finding_id: F-165-01
    severity: high
    file: scripts/acp-bootstrap.sh
    finding: "Installed projects get no blocking enforcement; the only git hook copies AGENTS.md"
    fix_target: "one guard script called from agent hooks, git hooks and CI"
    status: fixed
    fix_applied_date: "2026-12-26"
    verified_in_audit: null
    escalated_to: null
  - audit_id: 165
    finding_id: F-165-07
    severity: medium
    file: agent/progress.yaml
    finding: "Shared record files change in most commits and will conflict in a team"
    fix_target: "one file per session, and generated summaries"
    status: fixed
    fix_applied_date: "2026-12-26"
    verified_in_audit: null
    escalated_to: null
  - audit_id: 165
    finding_id: F-165-08
    severity: medium
    file: agent/commands/acp.help.md
    finding: "All 77 commands are shown at the same level"
    fix_target: "show 12 core commands first and the rest as advanced"
    status: fixed
    fix_applied_date: "2026-12-26"
    verified_in_audit: null
    escalated_to: null
  - audit_id: 167
    finding_id: F-167-01
    severity: high
    file: agent/scripts/acp.pr.sh
    finding: "/acp-pr assumed a develop branch and ran on the production branch"
    fix_target: "M104"
    status: fixed
    fix_applied_date: "2026-12-26"
    verified_in_audit: null
    escalated_to: null
  - audit_id: 167
    finding_id: F-167-02
    severity: high
    file: agent/scripts/acp.ci.sh
    finding: "Checks could pass on uncommitted files while an older commit was pushed"
    fix_target: "M104"
    status: fixed
    fix_applied_date: "2026-12-26"
    verified_in_audit: null
    escalated_to: null
  - audit_id: 167
    finding_id: F-167-03
    severity: medium
    file: scripts/acp-bootstrap.sh
    finding: "The AGENTS.md hook copied the file on disk, not the committed text"
    fix_target: "M104"
    status: fixed
    fix_applied_date: "2026-12-26"
    verified_in_audit: null
    escalated_to: null
  - audit_id: 167
    finding_id: F-167-04
    severity: medium
    file: scripts/acp-bootstrap.sh
    finding: "The hook did nothing with core.hooksPath and failed without .github"
    fix_target: "M104"
    status: fixed
    fix_applied_date: "2026-12-26"
    verified_in_audit: null
    escalated_to: null
  - audit_id: 167
    finding_id: F-167-05
    severity: medium
    file: agent/memory/sessions.md
    finding: "Two people adding session notes always got a merge conflict"
    fix_target: "M104"
    status: fixed
    fix_applied_date: "2026-12-26"
    verified_in_audit: null
    escalated_to: null
  - audit_id: 167
    finding_id: F-167-06
    severity: medium
    file: agent/commands/acp.pr.md
    finding: "Nothing checked for open review comments before a merge"
    fix_target: "M104"
    status: fixed
    fix_applied_date: "2026-12-26"
    verified_in_audit: null
    escalated_to: null
  - audit_id: 167
    finding_id: F-167-07
    severity: low
    file: agent/scripts/acp.records.py
    finding: "Session entries were not covered by the archive"
    fix_target: "M104"
    status: fixed
    fix_applied_date: "2026-12-26"
    verified_in_audit: null
    escalated_to: null
  - audit_id: 167
    finding_id: F-167-08
    severity: low
    file: tests/acp.yaml-parser-equivalence.test.sh
    finding: "The parser snapshot contained the live plan and manifest"
    fix_target: "M104"
    status: fixed
    fix_applied_date: "2026-12-26"
    verified_in_audit: null
    escalated_to: null
  - audit_id: 167
    finding_id: F-167-09
    severity: high
    file: agent/scripts/acp.common.sh
    finding: "Rules in an AGENTS.md written without ACP became inactive"
    fix_target: "M104"
    status: fixed
    fix_applied_date: "2026-12-26"
    verified_in_audit: null
    escalated_to: null
