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
  - audit_id: 165
    finding_id: F-165-01
    severity: high
    file: scripts/acp-bootstrap.sh
    finding: "Installed projects get no blocking enforcement; the only git hook copies AGENTS.md"
    fix_target: "one guard script called from agent hooks, git hooks and CI"
    status: pending
    fix_applied_date: null
    verified_in_audit: null
    escalated_to: null
  - audit_id: 165
    finding_id: F-165-07
    severity: medium
    file: agent/progress.yaml
    finding: "Shared record files change in most commits and will conflict in a team"
    fix_target: "one file per session, and generated summaries"
    status: pending
    fix_applied_date: null
    verified_in_audit: null
    escalated_to: null
  - audit_id: 165
    finding_id: F-165-08
    severity: medium
    file: agent/commands/acp.help.md
    finding: "All 77 commands are shown at the same level"
    fix_target: "show 12 core commands first and the rest as advanced"
    status: pending
    fix_applied_date: null
    verified_in_audit: null
    escalated_to: null
