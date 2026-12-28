- date: 2026-12-28
  executor: cursor
  branch: develop
  tasks: [acp-receive, acp-proceed]
  done: [handoff-received, owner-approved-four-questions, fix-package-design-changes-deleted-local-and-github, three-projects-updated-to-v6.47.1-with-backup, records-updated, local-remote-develop-mainline-in-sync, extra-acp-copies-removed-one-project-folder-left, package-list-finding-logged]
  deferred: [weekly-review-and-integrity-scan → due 2027-01-01, m108-cleanup-two-releases → after the weekly review]
  key_fact: "The handoff's full git_commit pin was not a real object; only its 8-character prefix matched HEAD. Check a pin with git rev-parse --verify, not by eye"

- date: 2026-12-28
  executor: claude-code
  branch: develop
  tasks: [acp-handoff]
  done: [v6.47.1-released, public-installer-and-update-verified, handoff-to-cursor]
  deferred: [delete-fix-package-design-changes-branch → needs a yes, update-three-projects-to-v6.47.1 → needs a yes, cleanup-of-43-medium-findings → plan waits for approval, weekly-review-and-integrity-scan → due 2027-01-01]
  key_fact: "v6.47.1 is released and tagged; all required checks passed on mainline; macOS gave no result there"

- date: 2026-12-27
  executor: claude-code
  branch: fix/package-design-changes
  tasks: [task-491, task-492]
  done: [v6.47.0-released, projects-on-v6.47.0, changed-package-files-noticed, global-mode-fixed, cleanup-planned]
  deferred: [release-v6.47.1 → approved for when all required checks pass]
  key_fact: "Copied code drifts: five scripts read the package record in their own way, and two of them wrongly"

- date: 2026-12-27
  executor: claude-code
  branch: feature/powershell-review
  tasks: [task-484, task-485, task-486, task-487, task-488, task-489, task-490]
  done: [v6.46.1-released, audit-169, powershell-rules, psscriptanalyzer-optional, integrity-reads-powershell-and-utf16, unchecked-languages-named, own-scripts-start-in-5.1]
  deferred: [release-v6.47.0 → approved, when all required checks pass]
  key_fact: "Compare a hand-written lexer with the real parser on public code: 841 files showed what own samples did not"

- date: 2026-12-27
  executor: claude-code
  branch: fix/dependency-imports
  tasks: [task-480, task-481, task-482, task-483]
  done: [v6.46.0-released, validation-findings-fixed, import-check-sees-import-from, new-projects-complete, quoted-packages-install, v6.46.1-prepared]
  deferred: [release-v6.46.1 → when all required checks pass]
  key_fact: "A scan that reports nothing may have matched nothing; count what it saw before trusting a clean result"

- date: 2026-12-27
  executor: claude-code
  branch: feature/proof-and-guards
  tasks: [task-478]
  done: [second-review-of-the-whole-change, trial-on-three-consumer-projects, early-files-recognised, integrity-scan-false-alarms-fixed, full-regression, ci-review-integrity]
  deferred: [release-v6.46.0]
  key_fact: "A trial in real project folders found six problems that 116 passing suites did not: old files taken for changes, and scans reporting code that is not the project's"

- date: 2026-12-26
  executor: claude-code
  branch: feature/proof-and-guards
  tasks: [task-468, task-469, task-470, task-471, task-472, task-473, task-474, task-475, task-476, task-477, task-479]
  done: [audit-167, pr-branches-and-tested-commits, agents-hook, guards, notes-joined-after-conflicts, core-commands, cline-on-request, setup-check-after-updates]
  deferred: [task-478]
  key_fact: "After an update, tell a project what to decide and change nothing; people prefer to choose themselves"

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
