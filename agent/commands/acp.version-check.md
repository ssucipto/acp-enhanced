# Command: version-check

> **🤖 Agent Directive**: If you are reading this file, the command `/acp-version-check` has been invoked. Follow the steps below to execute this command.

**Namespace**: acp  
**Version**: 1.1.0  
**Created**: 2026-02-16  
**Last Updated**: 2026-12-23  
**Status**: Active  
**Scripts**: acp.version-check.sh  

---

**Purpose**: Display current ACP version and compatibility information  
**Category**: Maintenance  
**Frequency**: As Needed  

---

## What This Command Does

This command displays the current version of ACP installed in the project by running a simple script that reads the installed version from `agent/manifest.yaml`, `AGENTS.md` or legacy `AGENT.md`, in that order. It provides a quick way to check which version you're using without needing to manually open files.

Use this command when you need to verify your ACP version, check compatibility with other tools, or before reporting issues. It's a simple, read-only operation that provides version information at a glance.

Unlike `/acp-version-check-for-updates` which checks for newer versions, this command only shows your current version without making any network requests.

---

## Prerequisites

- [ ] ACP installed in project (`agent/manifest.yaml`, `AGENTS.md` or `AGENT.md` exists)
- [ ] `agent/scripts/acp.version-check.sh` exists (or read the `> vX.Y.Z` line of `AGENTS.md` directly)

---

## Steps

### 0. Display Command Header

Display the following informational header, then continue immediately:

```
⚡ /acp-version-check
  Display current ACP version and compatibility information

  Related:
    /acp-version-check-for-updates   Check if newer version available
    /acp-version-update              Update to latest version
```

### 1. Run Version Script

Execute the version check script.

**Actions**:
- Run `./agent/scripts/acp.version-check.sh`
- Script reads the version; exit code `1` means none was found
- Displays version, created date, and status

**Expected Outcome**: Version information displayed  

**Alternative** (if script doesn't exist):
```bash
# Read the version directly from AGENTS.md
grep -m 1 '^> v' AGENTS.md
```

---

## Verification

- [ ] Version script executed successfully (or `AGENTS.md` read directly)
- [ ] Version number displayed
- [ ] Output is clear and well-formatted
- [ ] No errors encountered

---

## Expected Output

### Files Modified
None - this is a read-only command

### Console Output
```
📦 ACP Version Information

Version: 1.0.3
Created: 2026-02-11
Status: Production Pattern

✓ ACP is installed

To check for updates: ./agent/scripts/acp.version-check-for-updates.sh
To update ACP: ./agent/scripts/acp.version-update.sh
```

### Status Update
No status changes - read-only operation

---

## Examples

### Example 1: Quick Version Check

**Context**: Want to know which ACP version you're using  

**Invocation**: `/acp-version-check`  

**Result**: Shows version 1.0.3, created 2026-02-11, status: Production Pattern  

### Example 2: Before Reporting Issue

**Context**: Need to report a bug and want to include version info  

**Invocation**: `/acp-version-check`  

**Result**: Displays version 1.0.3, helps you provide accurate bug report  

### Example 3: Verifying Installation

**Context**: Just installed ACP, want to confirm it worked  

**Invocation**: `/acp-version-check`  

**Result**: Shows version installed, confirms ACP is working  

---

## Related Commands

- [`/acp-version-check-for-updates`](acp.version-check-for-updates.md) - Check if newer version available
- [`/acp-version-update`](acp.version-update.md) - Update to latest version
- [`/acp-init`](acp.init.md) - Includes version check as part of initialization

---

## Troubleshooting

### Issue 1: No ACP version found

**Symptom**: Error "no ACP version found in agent/manifest.yaml, AGENTS.md or AGENT.md"  

**Cause**: ACP is not installed, or the command was not run from the project root  

**Solution**: Reinstall ACP using the installation script  

### Issue 2: Script not found

**Symptom**: Error "acp.version-check.sh not found"  

**Cause**: Older ACP installation without version script  

**Solution**: Read the version directly from `AGENTS.md` with the grep command shown in the Steps section  

---

## Security Considerations

### File Access
- **Reads**: `agent/manifest.yaml`, `AGENTS.md`, `AGENT.md`
- **Writes**: None (read-only command)
- **Executes**: `./agent/scripts/acp.version-check.sh` (simple grep script)

### Network Access
- **APIs**: None
- **Repositories**: None

### Sensitive Data
- **Secrets**: Does not access any secrets or credentials
- **Credentials**: Does not access any credentials

---

## Notes

- This is a read-only command with no side effects
- No network access required
- Fast operation (runs simple grep command)
- Safe to run anytime
- Useful for troubleshooting and bug reports
- Can be run offline
- Script is simple and safe (it only reads those files)

---

**Namespace**: acp  
**Command**: version-check  
**Version**: 1.1.0  
**Created**: 2026-02-16  
**Last Updated**: 2026-12-23  
**Status**: Active  
**Compatibility**: ACP 1.0.3+  
**Author**: ACP Project  
