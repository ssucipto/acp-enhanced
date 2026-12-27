# Command: version-update

> **🤖 Agent Directive**: If you are reading this file, the command `/acp-version-update` has been invoked. Follow the steps below to execute this command.

**Namespace**: acp  
**Version**: 1.4.1  
**Created**: 2026-02-16  
**Last Updated**: 2026-12-27  
**Status**: Active  
**Scripts**: acp.version-update.sh, acp.setup-check.sh, acp.common.sh, acp.upgrade-guard.sh, acp.dupehound.sh, acp.atomic-write.sh, acp.cursor-commands-sync.sh, acp.claude-commands-sync.sh, acp.github-prompts-sync.sh, acp.opencode-commands-sync.sh, acp.cline-workflows-sync.sh  

---

**Purpose**: Update ACP files (AGENTS.md, commands, templates, scripts) to the latest version  
**Category**: Maintenance  
**Frequency**: When Updates Available  

---

## Arguments

| Flag | Description |
|------|-------------|
| `--diff` | Show what files would change without applying any updates |
| `--preserve-project-core` | Skip overwriting project-specific core files (identity.yml, domain.yml, taxonomy.yml) |
| `--experimental` | Also add experimental commands the project does not have yet, with their scripts (those it has are always refreshed) |
| `--force` | Replace files your project changed too, after saving your version in `agent/.acp-backup/` (never `identity.yml`, `network_whitelist.yml` or your own `project.md`) |
| `--yes` / `-y` | Auto-confirm prompts (CI / agent runs) |

**Default behavior (v6.24.0+)**: Tier-aware safe update — files your project changed are **kept**, all others are refreshed (Tier C since v6.45.0). Requires `AGENTS.md` or `AGENT.md` at project root.

---

## File tier policy (authoritative)

| Tier | Behavior | Examples |
|------|----------|----------|
| **A — Never overwrite** | Create-if-absent only | `agent/progress.yaml`, `agent/upstream-delta.yml`, `agent/preferences/acp.default.yaml`, `agent/memory/*`, `agent/routing/tasks/route-*.md`, third-party `agent/commands/{ns}.*.md` (ns ≠ acp, git), `agent/commands/local.*.md`, `agent/wiki/local.*.md` |
| **B — Preserve if customized** | Kept when you edited it; an unedited copy from an older release is refreshed | `agent/core/identity.yml`, `agent/wiki/domain.yml`, `agent/routing/taxonomy.yml`, `agent/skills/local.*.md`, `agent/configurables/{ci,pr,smoke}.yml` |
| **C — Refresh unless changed** | Kept when you edited it, with the new version beside it as `<file>.acp-new` | `agent/commands/acp.*.md`, `agent/scripts/*.sh`, `AGENTS.md`, `agent/schemas/*` — **not** `local.*` commands or wiki |
| **D — Merge only** | acp-core block in manifest | `agent/manifest.yaml` — other packages untouched |

**Your project's identity is yours**: in `AGENTS.md` only the protocol text is refreshed; your `## Who You Are` section is kept, and `CLAUDE.md` / `.github/copilot-instructions.md` become identical copies where they exist. `identity.yml` and `network_whitelist.yml` are created from neutral templates when absent and never replaced, not even with `--force`. Older installers copied ACP Enhanced's own identity into projects: an untouched copy is replaced with the template, an edited one is reported.

An update adds the scripts that a new installation would have, and restores missing ones. It creates `agent/memory/audit-carryovers.md`, the list of findings, when it is absent.

### Files your project changed (v6.45.0+)

A file counts as changed when it matches no version ACP ever published. The updater reads that from ACP's Git history.

- **Kept:** your file stays. The new version is saved beside it as `<file>.acp-new`, once per new version. Compare the two, merge what you want and delete the `.acp-new` file. Until then that file stays on its old version.
- **Replaced after a backup:** helper scripts that other scripts load, such as `acp.common.sh`, because an old helper breaks new scripts. Your version is in `agent/.acp-backup/`, which stays out of Git.
- **Always regenerated:** the short wrapper files for each AI tool, such as `.claude/commands/acp-*.md`. Change the command in `agent/commands/` instead. Wrappers with other names are not touched.
- **`AGENTS.md` and its copies:** only `## Who You Are` stays where it is. Rules you added elsewhere move there, under `### Rules of this project`, and the old files are backed up. Lines you removed from ACP's text come back.
- **A wrong `## Who You Are`:** if an older update replaced yours with ACP's own, it is restored from the copies or from your Git history. Without one, it is written from `agent/core/identity.yml`. Check the result once.
- **No history available** (for example without network access to it): everything that differs is backed up, then replaced.
- `--diff` lists all of this without changing anything.

> **Updating from v6.44.0 or earlier with changed ACP files**: run the current installer once instead. The updater already in your project does the first update, and it still overwrites changed files.

> **Updating from v6.40.0 or earlier**: run the current installer once instead. The updater already in your project does the first update, and it overwrites `## Who You Are`. On macOS, older installers could also stop partway and still report success; the installer completes such a project.
>
> ```bash
> curl -fsSL https://raw.githubusercontent.com/ssucipto/acp-enhanced/mainline/agent/scripts/acp.install.sh | bash
> ```

> **Pre-v6.24.0**: Commit before updating. Older scripts blind-overwrote core files.

---

## What This Command Does

This command updates your ACP Enhanced installation using **tier-aware** copy logic in `acp.version-update.sh`. Framework files refresh; project-owned configuration is preserved by default.

Use when `/acp-version-check-for-updates` reports updates available. Git commit before updating is still recommended.

**Removed**: Contradictory overwrite lists — use the tier table above.

---

## Legacy note (v1.1.0 doc-only — fixed v6.24.0)

Project core paths: `agent/wiki/domain.yml` (not `agent/core/domain.yml`). `agent/routing/taxonomy.yml` for taxonomy.

---

## Prerequisites

- [ ] ACP installed in project
- [ ] `agent/scripts/acp.version-update.sh` exists
- [ ] Internet connection available
- [ ] Git repository initialized (recommended for easy rollback)
- [ ] Changes committed (recommended)

---

## Steps

### 0. Display Command Header

Display the following informational header, then continue immediately:

```
⚡ /acp-version-update
  Update ACP files (AGENTS.md, commands, templates, scripts) to the latest version

  Usage:
    /acp-version-update                             Standard update (keeps customized files)
    /acp-version-update --diff                      Preview changes without applying
    /acp-version-update --preserve-project-core     Skip identity.yml, domain.yml, taxonomy.yml
    /acp-version-update --experimental              Also add new experimental commands
    /acp-version-update --force                     Overwrite customized Tier B files too

  Related:
    /acp-version-check-for-updates   Check before updating
    /acp-version-check               Verify version after updating
    /acp-init                        Reload context after updating
```

### 0b. Handle --diff Flag

> **If `--diff` was passed**, run the script with `--diff` only and exit.

**Actions**:
- Run `./agent/scripts/acp.version-update.sh --diff`
- Script prints tier-aware would-change list (no writes)
- Exit without applying updates

**Expected Outcome**: User sees preview; no files modified.

### 1. Verify Prerequisites

**Actions**:
- Verify `./agent/scripts/acp.version-update.sh` exists
- Confirm `AGENTS.md` or `AGENT.md` at project root
- Recommend `git commit` before updating (rollback safety)

**Expected Outcome**: Prerequisites confirmed.

### 2. Run Update Script

Execute tier-aware update (v6.24.0+).

**Actions**:
- Run `./agent/scripts/acp.version-update.sh` with flags from user invocation
- Pass `--yes` when running non-interactively (CI / agent)
- Script behavior:
  - **Tier A** — create-if-absent only (`progress.yaml`, `memory/*`, third-party commands)
  - **Tier B** — keep when edited, refresh an unedited older copy (`identity.yml` is never replaced)
  - **Tier C** — refresh (`acp.*`/`git.*` commands, scripts, `AGENTS.md`), but keep files the project changed
  - **Tier D** — merge `acp-core` block in manifest only
- `--preserve-project-core` — force-skip all Tier B core/wiki/routing paths
- `--force` — replace changed files too, after a backup; identity and network whitelist are still kept
- Files come only from `mainline` of `ssucipto/acp-enhanced`, or from `ACP_UPSTREAM_ROOT` when set

**Expected Outcome**: Update script completes; project-owned files preserved by default. If the script lists `.acp-new` files, tell the user which ones and offer to compare them. Never delete or merge them without the user's approval.

### 2b. Upgrade-guard HARD fail (P-UG-1)

When `agent/upstream-delta.yml` exists, `acp.version-update.sh` runs `bash agent/scripts/acp.upgrade-guard.sh` **before** printing the success banner.

- Missing sentinel → **non-zero exit** (HARD fail). Never soft-warn-only.
- Remediation: restore the sentinel string, or delete the collision entry after preferring upstream (ADR-25).
- Skipped under `--diff` (FG-6: dry-run is not verification).
- Complements overwrite-safety from audit-080/M68 — does **not** claim that work is fully solved.

**Expected Outcome**: Local fork enhancements recorded in upstream-delta remain visible after the update.

### 3. Review Changes

Show what was updated.

**Actions**:
- List files that were updated
- Show version change (old → new)
- Highlight major changes from CHANGELOG
- Note any breaking changes

**Expected Outcome**: User understands what changed  

### 4. Verify Update Success

Confirm update completed correctly.

**Actions**:
- Check `AGENTS.md` version (`> vX.Y.Z` or `**Version**:`)
- Verify template files updated
- Confirm scripts updated
- Test that ACP still works

**Expected Outcome**: Update verified successful  

### 5. Suggest Next Actions

Provide recommendations after update.

**Actions**:
- Suggest reviewing changes: `git diff`
- Recommend reading CHANGELOG for details
- Suggest running `/acp-init` to reload context
- If `bash agent/scripts/acp.dupehound.sh should-prompt` says `prompt`, offer the optional dupehound install once for the current ACP version and stamp `integrations.dupehound.install_prompt_version` on accept or decline
- Note any action items from update

**Expected Outcome**: User knows what to do next  

---

## Verification

- [ ] Update script executed successfully
- [ ] AGENTS.md updated to new version
- [ ] Tier C framework files refreshed
- [ ] Tier B customized files preserved (unless `--force`)
- [ ] Tier A data files untouched (`progress.yaml`, `memory/*`, third-party commands)
- [ ] Manifest `acp-core` block merged (other packages retained)
- [ ] No errors encountered
- [ ] When `agent/upstream-delta.yml` exists, upgrade-guard ran and **HARD-failed** on missing sentinel (P-UG-1; never soft-warn-only). Complements overwrite-safety (audit-080); does not claim it is fully solved.

---

## Expected Output

### Files Modified (Tier C — refreshed unless your project changed them)
- `AGENTS.md`, `CLAUDE.md`, `.github/copilot-instructions.md`
- `agent/commands/acp.*.md`, `agent/commands/git.*.md`
- `agent/scripts/*.sh`, `agent/schemas/*`

### Files Preserved (Tier A/B — default)
- `agent/progress.yaml`, `agent/memory/*`, `agent/design/*`
- Customized `agent/core/*.yml`, `agent/wiki/*`, `agent/routing/taxonomy.yml`
- Third-party `agent/commands/{ns}.*.md` (ns ≠ acp, git)
- `agent/commands/local.*.md`, `agent/wiki/local.*.md` (never copied from upstream; wiki `local.*` skipped if present in TEMP)
- `agent/manifest.yaml` — acp-core block merged only (Tier D)

### Console Output (representative)
```
🔄 Updating ACP Enhanced to latest version...
✓ Framework commands (acp.*, git.* only)
✓ Unmodified project core/wiki/routing preserved
✓ AGENTS.md + sync copies
Review changes: git diff
```

---

## Examples

### Example 1: Applying Available Update

**Context**: `/acp-version-check-for-updates` reported version 1.1.0 available  

**Invocation**: `/acp-version-update`  

**Result**: Updates from 1.0.3 to 1.1.0, shows 15 files updated, suggests reviewing changes with git diff  

### Example 2: Already Up to Date

**Context**: Running update when already on latest version  

**Invocation**: `/acp-version-update`  

**Result**: Framework files are refreshed with identical content, so `git diff` is empty  

### Example 3: Update with Git Review

**Context**: Want to see exactly what changed  

**Invocation**: `/acp-version-update` then `git diff`  

**Result**: Updates applied, git diff shows line-by-line changes, can revert specific files if needed  

---

## Related Commands

- [`/acp-version-check-for-updates`](acp.version-check-for-updates.md) - Check before updating
- [`/acp-version-check`](acp.version-check.md) - Verify version after updating
- [`/acp-init`](acp.init.md) - Reload context after updating

---

## Troubleshooting

### Issue 1: Script not found

**Symptom**: Error "acp.version-update.sh not found"  

**Cause**: Older ACP installation without update scripts  

**Solution**: Run `/acp-install` to install the current scripts  

### Issue 2: Network error

**Symptom**: Error "Cannot fetch repository"  

**Cause**: No internet connection or GitHub unavailable  

**Solution**: Check internet connection and try again later  

### Issue 3: Permission denied

**Symptom**: Error "Permission denied" when running script  

**Cause**: Script not executable  

**Solution**: Run `chmod +x agent/scripts/acp.version-update.sh` to make it executable  

### Issue 4: Merge conflicts

**Symptom**: Git reports conflicts after update  

**Cause**: Local modifications to template files  

**Solution**: Review conflicts, keep your changes or accept updates, resolve conflicts manually  

---

## Security Considerations

### File Access
- **Reads**: Current ACP files + upstream clone for SHA compare
- **Writes**: Tier C framework files; Tier D manifest merge only
- **Executes**: `./agent/scripts/acp.version-update.sh`

### Network Access
- **Repositories**: Clones `ssucipto/acp-enhanced` (`mainline`) to a temporary directory

### Sensitive Data
- **Secrets**: Does not access any secrets or credentials
- **Credentials**: Does not access any credentials
- **Project Files**: Does not modify your project-specific files (non-templates)

---

## Notes

- **Backup recommended**: Commit changes before updating
- **Reversible**: Use `git checkout <file>` to revert specific files
- **Tier-aware (v6.24.0+)**: Project-owned Tier B files preserved by default
- **Pre-v6.24.0**: Older scripts blind-overwrote core — commit first
- **Run after update**: Consider running `/acp-init` to reload context

---

**Namespace**: acp  
**Command**: version-update  
**Version**: 1.4.1  
**Created**: 2026-02-16  
**Last Updated**: 2026-12-27  
**Status**: Active  
**Compatibility**: ACP Enhanced v6.24.0+  
**Author**: ACP Project  
