- date: 2026-12-26
  executor: claude-code
  branch: chore/records-tidy
  tasks: [acp-validate, acp-update, acp-sync, acp-commit]
  done: [old-sessions-archived-unchanged, next-steps-refreshed, agent-md-counts-corrected]
  deferred: [F-165-01, F-165-07, F-165-08]
  key_fact: "Session entries can be archived word for word like findings; summarising them by hand was skipped for months"

- date: 2026-12-26
  executor: claude-code
  branch: chore/close-m103
  tasks: [task-467]
  done: [v6.45.0-released, three-more-audit-rounds, agents-md-repaired-by-updates, public-installer-tested-on-v6.40.0-v6.43.6-v6.44.0]
  deferred: [F-165-01, F-165-07, F-165-08]
  key_fact: "Passing tests did not find the last nine problems; unusual projects, a real customised project and reading the whole change did"

- date: 2026-12-26
  executor: claude-code
  branch: feature/safe-for-every-project
  tasks: [task-460, task-461, task-462, task-463, task-464, task-465, task-466, task-467]
  done: [audit-166-before-and-after, updates-keep-changed-files, own-standards-and-own-checks, branch-protection-from-real-checks, records-script-and-archive, v6.45.0-prepared]
  deferred: [F-165-01, F-165-07, F-165-08]
  key_fact: "Compare a project's file with every published version, not the newest one; only then can an update tell an edit from an old release"

- date: 2026-12-26
  executor: claude-code
  branch: docs/why-and-when
  tasks: [task-458, task-459]
  done: [v6.44.0-released, executive-summary, when-why-example-for-every-workflow, two-test-collisions-fixed, develop-protected]
  deferred: []
  key_fact: "Tests must not create files in the repository's own folders; suites run in parallel and read them"

- date: 2026-12-26
  executor: claude-code
  branch: fix/setup-and-protocol
  tasks: [task-453, task-454, task-455, task-456, task-457, task-458]
  done: [audit-163-findings-fixed, package-file-name-injection-fixed, first-quarterly-deep-scan, v6.44.0-prepared]
  deferred: []
  key_fact: "Bash runs a command inside x[$(...)] when a variable name is built from outside text, even without eval"
- date: 2026-12-26
  executor: claude-code
  branch: docs/user-guides
  tasks: [task-449, task-450, task-451, task-452]
  done: [audit-163-whole-repository, quick-start-user-guide-and-templates, word-versions-from-markdown, readme-corrected]
  deferred: [audit-163-setup-and-protocol-findings → owner decision, merge-m101 → awaiting approval]
  key_fact: "Follow your own quick start in an empty folder: the old one used files that a normal installation does not contain"
- date: 2026-12-26
  executor: claude-code
  branch: chore/close-m100
  tasks: [task-448]
  done: [v6-43-6-released, m100-closed]
  deferred: [macos-required-check → when runners are reliable]
  key_fact: "grep in Git Bash does not reliably find a carriage return; count with tr instead"
- date: 2026-12-25
  executor: claude-code
  branch: fix/files-on-every-platform
  tasks: [task-443, task-444, task-445, task-446, task-447]
  done: [weekly-review-and-integrity-scan, audit-162-app-wide, yaml-parser-keeps-comments-and-long-text, windows-line-endings, package-entry-lookup, production-branch-guard, missing-option-values]
  deferred: [merge-and-release-v6-43-6 → task-448 awaiting approval, macos-required-check → when runners are reliable]
  key_fact: "Compare a hand-written parser with a real YAML library: the frozen snapshot had recorded the old parser's mistakes as correct"
- date: 2026-12-25
  executor: claude-code
  branch: fix/task-status-check
  tasks: [task-139, task-140, task-141, task-142, task-143, task-144, task-239, task-246]
  done: [task-statuses-corrected, v6-43-4-released, validator-checks-task-status, branch-protection-false-warning-fixed, visualizer-repository-name]
  deferred: [merge-and-release-v6-43-5 → awaiting approval, visualizer-skips-bad-entries → visualizer repository, macos-required-check → when runners are reliable]
  key_fact: "The visualizer refuses the whole progress.yaml if one task has a status outside its list; GitHub answers 404 on /protection to anyone who is not an admin"
- date: 2026-12-25
  executor: claude-code
  branch: fix/quoted-descriptions
  tasks: []
  done: [v6-43-3-released, quoted-description-fix, documentation-links-and-parser-description, sessions-compacted]
  deferred: [macos-required-check → when runners are reliable]
  key_fact: "Bash 3.2 keeps the backslash of an escaped quote inside a quoted parameter expansion; put the quote in a variable"
- date: 2026-12-25
  executor: claude-code
  branch: feature/faster-project-registry
  tasks: []
  done: [v6-43-2-released, yaml-parser-in-memory, project-list-name-fix, large-file-snapshots-refreshed]
  deferred: [merge-and-release-v6-43-3 → awaiting approval, macos-required-check → when runners are reliable]
  key_fact: "An update is run by the updater already in the project, so a fix to it only works from the update after"
- date: 2026-12-24
  executor: claude-code
  branch: fix/update-experimental-and-windows-suites
  tasks: [task-441, task-442]
  done: [v6-43-1-released, session-lock-race-fixed, sessions-file-without-yaml-parser, update-keeps-experimental-optional, windows-suite-skips-removed]
  deferred: [merge-and-release-v6-43-2 → awaiting approval]
  key_fact: "mkdir from uutils coreutils (Ubuntu 26.04) is not a safe lock; GitHub merges use the account e-mail unless it is set to private"
- date: 2026-12-24
  executor: claude-code
  branch: feature/m99-maintenance
  tasks: [task-439, task-440, task-441, task-442]
  done: [v6-42-0-v6-43-0-released, history-rewrite, preference-speed-test, audit-160-15-findings-fixed, recurring-reviews-run]
  deferred: [merge-and-release → task-442, seven-windows-skipped-suites → next milestone]
  key_fact: "yaml_set could not save a value containing @, and yaml_write re-encoded | and % on every save"
- date: 2026-12-24
  executor: claude-code
  branch: feature/m98-usage-insights
  tasks: [task-434, task-435, task-436, task-437]
  done: [audit-158-159, acp-insights-with-permission, one-time-question-in-init, parallel-chat-advice, personal-data-removed-from-files, adr-33-34, private-vulnerability-reporting-on]
  deferred: [history-rewrite → adr-34-phrase, release → task-438]
  key_fact: "A fresh install copies only scripts listed under a command in package.yaml; tests/acp.test-quality.test.sh now checks this"
- date: 2026-12-24
  executor: claude-code
  branch: feature/m97-enforcement-hardening
  tasks: [task-432, task-433]
  done: [full-diff-review-fixes, tests-for-every-script, wider-ig-20-wording, audit-157-second-round, ci-works-in-other-projects]
  deferred: [release-and-tag → task-432, seven-windows-skipped-suites → next milestone, usage-insights-proposal → awaiting approval]
  key_fact: "Running the released upgrade path in a separate project finds failures that this repository's own suites cannot"
- date: 2026-12-23
  executor: claude-code
  branch: feature/m97-enforcement-hardening
  tasks: [task-421, task-422, task-423, task-424, task-425, task-426, task-427, task-428, task-429, task-430, task-431]
  done: [audit-155-156, combined-integrity-scan, workflow-scan, ci-scans-repository, documented-rule-ids, sarif-output, zero-npm-audit-findings, adr-32]
  deferred: [release-and-tag → task-432]
  key_fact: "CI now blocks new CRITICAL and HIGH findings; agent/integrity-baseline.json holds only deliberate test samples"

- type: weekly-summary
  week: 2026-06-08-to-2026-12-23
  key_facts:
    - "The 77 older entries are in agent/memory/archive/sessions.md, word for word"
    - "M85 to M99: fast YAML parser, local CI (/acp-ci, /acp-pr), upgrade guard, scanners, /acp-insights, safe project commands (v6.28.0 to v6.43.1)"
    - "Lasting lessons are in lessons.md, choices in decisions.md"
  tasks: 77
