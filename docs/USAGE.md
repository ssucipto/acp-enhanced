# ACP Enhanced: Usage

The usage guide has been replaced by four shorter, tested documents:

| Guide | What it covers |
|---|---|
| [Executive Summary](EXECUTIVE-SUMMARY.md) | Why and when to use it, costs and limits |
| [Quick Start](QUICK-START.md) | From install to a first finished task |
| [User Guide](USER-GUIDE.md) | Everyday work, scenarios with flowcharts, checks, teams, updates, troubleshooting |
| [Templates](TEMPLATES.md) | Texts to copy |

The rest of this page is for maintainers of the ACP Enhanced repository.

---

## Git Branch Protection (GitFlow-Lite)

ACP Enhanced uses `develop` as the daily working branch and `mainline` as production (`agent/core/identity.yml → git_workflow`). Branch protection must be enabled in GitHub so CI gates merges.

### Required GitHub settings

**Repository → Settings → Branches → Add branch ruleset** (or classic protection rules):

| Branch | Rules |
|--------|--------|
| `mainline` | Require PR before merge · ≥1 approval once there is a second maintainer · require status checks (`validate`, `shellcheck`, `supply-chain`, `e2e-smoke`, `e2e (ubuntu-latest)`, `e2e (windows-latest)`) · require branches up to date · block force pushes and deletions |
| `develop` | Require PR before merge (optional self-review) · require status checks (`validate`, `shellcheck`, `e2e-smoke`) · block force pushes |

### Verify

- Direct `git push origin mainline` from a local branch should be rejected.
- PRs cannot merge until CI jobs are green.

### Protection checklist

Document and verify branch protection (M70 / route-162 / CRIT-065-002):

- [x] `mainline` requires PR and the six status checks above
- [ ] `mainline` requires ≥1 approval (set to 0: a single maintainer cannot approve their own PR)
- [ ] `develop` requires PR and status checks (not enabled as of 2026-12-26; PRs into it are a working rule, not enforced by GitHub)
- [x] Force push and branch deletion blocked on `mainline`
- [x] Policy documented in this section

**Enable on GitHub** (requires repo admin):

```bash
bash agent/scripts/acp.branch-protection-setup.sh
```

Or manually: **Repository → Settings → Branches → Add rule** per table above.

`acp-validate` warns (non-blocking) when `gh api` reports mainline is unprotected — unless CRIT-065-002 is `status: deferred` in `audit-carryovers.md` (e.g. GitHub Free private repo).

> **Note:** Branch protection is a repository setting. When enabled, stamp `route-162.md` `completed:` and CRIT-065-002 carryover `status: fixed`. On **GitHub Free** (private repos), defer with `status: deferred` and use manual develop→mainline merge discipline.
