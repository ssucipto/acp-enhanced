# Audit Carryover Tracking
# Pending fixes from prior audits that require follow-up action
# Written by: /acp-audit (end of any audit with actionable findings)
# Read by: Step 4.4 of context-loading protocol (session start)
# Update status to 'fixed' when fix is applied; remove entry after re-verified
#
# Protocol:
#   Write  → At end of /acp-audit, append each unresolved finding as status: pending
#   Check  → Step 4.4 reads this file; surfaces all pending items before work begins
#   Update → When fix applied, set status: fixed and fix_applied_date
#   Verify → Set verified_in_audit to the audit ID that confirmed the fix
#   Remove → Safe to delete entry once verified_in_audit is set
#
# Schema:
# - audit_id: [N]
#   finding_id: [e.g. BUG-001]       # finding code from source audit
#   severity: [critical|high|medium|low]
#   file: [path/to/file]             # primary file containing the issue
#   finding: [one-line description of what needs to be fixed]
#   description: [fuller description — added in audit-015 schema enrichment]
#   fix_target: [what specifically to change]
#   status: [pending|in-progress|fixed]
#   fix_applied_date: null            # YYYY-MM-DD when status → fixed
#   verified_in_audit: null           # audit ID that confirmed fix worked
#   escalated_to: null                # e.g. "011-C4" if re-discovered in next audit

carryovers:
- audit_id: "168"
  finding_id: F-168-01
  severity: low
  file: agent/scripts/acp.dependency-diff.sh
  finding: "IG-29 finds require('x') and import 'x', but not import a from 'x'"
  description: "Existing gap, found in the review before v6.46.0. Closing it can fail /acp-ci in monorepos, where packages of the workspace are not in package.json"
  fix_target: "Match 'from', after reading workspaces and tsconfig paths; try it on real projects first"
  status: fixed
  fix_applied_date: 2026-12-27
  verified_in_audit: null
  escalated_to: null
- audit_id: "none"
  finding_id: F-OBS-2026-12-28-01
  severity: low
  file: agent/scripts/acp.package-list.sh
  finding: "/acp-package-list shows 'acp-core (6.47.1) - 0 file(s)' in installed projects"
  description: "Seen after updating three projects to v6.47.1; v6.47.0 was the same. The manifest records no file list for acp-core, so the core package reads as empty"
  fix_target: "Name core differently (for example 'core, files not listed') or count its files; fold into M108 task 1 (shared package file list)"
  status: pending
  fix_applied_date: null
  verified_in_audit: null
  escalated_to: null
