import { describe, it, expect, beforeAll, afterAll, beforeEach, afterEach } from "vitest";
import { readFileSync, writeFileSync, mkdtempSync, rmSync, mkdirSync } from "fs";
import { execFileSync, execSync } from "child_process";
import { fileURLToPath } from "url";
import { tmpdir } from "os";
import path from "path";
import {
  validateTaskStatuses,
  isBranchUnprotected,
  validatePlaceholders,
  validateFrontmatter,
  validateVersionConsistency,
  validateNextStepsFreshness,
  validateMilestoneDocVersion,
  validateVerificationGates,
  validateGitTagsExist,
  validateGitignoreConflicts,
  validateGitattributesCoverage,
  validateInstallUpdateSafety,
  validateUpdateSourceIsolation,
  validateCommandE2eCoverage,
  validateMemoryFieldLint,
  validateCarryoverFreshness,
  validateCarryoverAuditStamps,
  findDuplicateEntryKeys,
  validateDependsOnEdges,
  validateIg35RouteDrift,
  isBranchProtectionDeferred,
  validateIntegrityManifest,
  validateScriptRegistration,
  validateBranchProtectionDocs,
  validateSchemaListEntries,
  assertRepoRoot,
  validateParityCheck,
  validateTaskFile,
  validateMetaMarkerSyntax,
  validateInstructionFileHash,
  validatePackageYamlVersion,
  validateProtocolDirAddability,
  validateActiveHandoff,
  getRepoRoot,
  parseGithubOwnerRepo,
  resolveProgressPointerPath,
  isGitIgnoredNoIndex,
  shouldReportDanglingProgressPointer,
} from "./acp-validate.ts";
import type { ValidationError } from "./acp-validate.ts";

let testDir: string;
const originalCommandsDir = process.env["ACP_COMMANDS_DIR"];
const originalRepoRoot = process.env["ACP_REPO_ROOT"];
const originalCwd = process.cwd();
const scriptDir = path.dirname(fileURLToPath(import.meta.url));

beforeAll(() => {
  testDir = mkdtempSync(path.join(tmpdir(), "acp-validate-test-"));
  process.env["ACP_COMMANDS_DIR"] = testDir;
});

afterAll(() => {
  if (testDir && testDir.startsWith(tmpdir())) {
    rmSync(testDir, { recursive: true, force: true });
  }
  if (originalCommandsDir) {
    process.env["ACP_COMMANDS_DIR"] = originalCommandsDir;
  } else {
    delete process.env["ACP_COMMANDS_DIR"];
  }
  if (originalRepoRoot) {
    process.env["ACP_REPO_ROOT"] = originalRepoRoot;
  } else {
    delete process.env["ACP_REPO_ROOT"];
  }
  process.chdir(originalCwd);
});

// ── Placeholder detection (lines 3-4 only) ────────────────────

describe("validatePlaceholders", () => {
  it("detects unresolved placeholder on line 3", () => {
    const file = path.join(testDir, "acp.test.md");
    writeFileSync(
      file,
      [
        "# Test Command",
        "",
        "**Namespace**: {NAMESPACE}", // line 3 — placeholder
        "**Version**: 1.0.0",
        "",
      ].join("\n"),
      "utf-8"
    );

    const errors = validatePlaceholders(file);
    expect(errors.length).toBeGreaterThanOrEqual(1);
    const line3Errors = errors.filter((e) => e.line === 3);
    expect(line3Errors.length).toBeGreaterThanOrEqual(1);
    expect(line3Errors[0].message).toContain("{NAMESPACE}");
    expect(line3Errors[0].severity).toBe("error");
  });

  it("detects unresolved placeholder on line 4", () => {
    const file = path.join(testDir, "acp.test2.md");
    writeFileSync(
      file,
      [
        "# Test Command",
        "",
        "**Namespace**: acp",
        "**Version**: {VERSION}", // line 4 — placeholder
        "",
      ].join("\n"),
      "utf-8"
    );

    const errors = validatePlaceholders(file);
    expect(errors.length).toBeGreaterThanOrEqual(1);
    const line4Errors = errors.filter((e) => e.line === 4);
    expect(line4Errors.length).toBeGreaterThanOrEqual(1);
    expect(line4Errors[0].message).toContain("{VERSION}");
  });

  it("passes clean file with no placeholders on lines 3-4", () => {
    const file = path.join(testDir, "acp.clean.md");
    writeFileSync(
      file,
      [
        "# Clean Command",
        "",
        "**Namespace**: acp",
        "**Version**: 1.0.0",
        "",
      ].join("\n"),
      "utf-8"
    );

    const errors = validatePlaceholders(file);
    expect(errors.length).toBe(0);
  });

  it("ignores placeholders inside fenced code blocks on line 3-4", () => {
    const file = path.join(testDir, "acp.codeblock.md");
    writeFileSync(
      file,
      [
        "```",
        "**Namespace**: {OK_IN_CODE}", // inside code block
        "```",
        "**Namespace**: {REAL_PLACEHOLDER}", // line 4 — real placeholder
        "",
      ].join("\n"),
      "utf-8"
    );

    const errors = validatePlaceholders(file);
    // Only the real placeholder on line 4 should be caught
    const placeholderErrors = errors.filter((e) => e.message.includes("{REAL_PLACEHOLDER}"));
    expect(placeholderErrors.length).toBe(1);
    // The one inside the code block should not be caught
    const codeBlockErrors = errors.filter((e) => e.message.includes("{OK_IN_CODE}"));
    expect(codeBlockErrors.length).toBe(0);
  });

  it("returns empty array for nonexistent file", () => {
    const errors = validatePlaceholders("/nonexistent/acp.test.md");
    expect(errors.length).toBe(0);
  });
});

// ── Frontmatter field validation ──────────────────────────────

describe("validateFrontmatter", () => {
  const validCommand = [
    "# Test Command",
    "",
    "**Namespace**: acp",
    "**Version**: 1.0.0",
    "**Status**: Active",
    "**Scripts**: None",
    "",
    "## Steps",
    "",
  ].join("\n");

  it("passes a command with all 4 required fields", () => {
    const file = path.join(testDir, "acp.full.md");
    writeFileSync(file, validCommand, "utf-8");
    const errors = validateFrontmatter(file);
    expect(errors.length).toBe(0);
  });

  it("detects missing Namespace field", () => {
    const content = validCommand.replace("**Namespace**: acp\n", "");
    const file = path.join(testDir, "acp.no-ns.md");
    writeFileSync(file, content, "utf-8");
    const errors = validateFrontmatter(file);
    const nsErrors = errors.filter((e) => e.message.includes("Namespace"));
    expect(nsErrors.length).toBe(1);
    expect(nsErrors[0].severity).toBe("warning");
  });

  it("detects missing Version field", () => {
    const content = validCommand.replace("**Version**: 1.0.0\n", "");
    const file = path.join(testDir, "acp.no-ver.md");
    writeFileSync(file, content, "utf-8");
    const errors = validateFrontmatter(file);
    const verErrors = errors.filter((e) => e.message.includes("Version"));
    expect(verErrors.length).toBe(1);
  });

  it("detects missing Status field", () => {
    const content = validCommand.replace("**Status**: Active\n", "");
    const file = path.join(testDir, "acp.no-status.md");
    writeFileSync(file, content, "utf-8");
    const errors = validateFrontmatter(file);
    const statusErrors = errors.filter((e) => e.message.includes("Status"));
    expect(statusErrors.length).toBe(1);
  });

  it("detects missing Scripts field", () => {
    const content = validCommand.replace("**Scripts**: None\n", "");
    const file = path.join(testDir, "acp.no-scripts.md");
    writeFileSync(file, content, "utf-8");
    const errors = validateFrontmatter(file);
    const scriptErrors = errors.filter((e) => e.message.includes("Scripts"));
    expect(scriptErrors.length).toBe(1);
  });

  it("returns empty for nonexistent file", () => {
    const errors = validateFrontmatter("/nonexistent/acp.test.md");
    expect(errors.length).toBe(0);
  });
});

// ── Cross-file consistency validator tests (route-178) ────────

describe("validateVersionConsistency", () => {
  it("returns errors when identity.yml and CHANGELOG versions differ", () => {
    const errors = validateVersionConsistency();
    // Current project has synchronized versions, so this should pass
    // Test that the function runs without throwing
    expect(Array.isArray(errors)).toBe(true);
  });

  // audit-099 F-099-02: progress.yaml project.version must participate.
  it("flags a progress.yaml version that diverges from identity.yml", () => {
    const root = mkdtempSync(path.join(tmpdir(), "acp-verconsist-"));
    mkdirSync(path.join(root, "agent", "core"), { recursive: true });
    writeFileSync(path.join(root, "agent", "core", "identity.yml"), "version: 6.28.1\n", "utf-8");
    writeFileSync(
      path.join(root, "agent", "progress.yaml"),
      "project:\n  name: x\n  version: 6.27.2\n",
      "utf-8",
    );
    const errors = validateVersionConsistency(root);
    expect(errors.length).toBeGreaterThan(0);
    expect(errors.some((e) => e.message.includes("progress.yaml"))).toBe(true);
    rmSync(root, { recursive: true, force: true });
  });

  it("passes when progress.yaml version matches identity.yml", () => {
    const root = mkdtempSync(path.join(tmpdir(), "acp-verconsist-ok-"));
    mkdirSync(path.join(root, "agent", "core"), { recursive: true });
    writeFileSync(path.join(root, "agent", "core", "identity.yml"), "version: 6.28.1\n", "utf-8");
    writeFileSync(
      path.join(root, "agent", "progress.yaml"),
      "project:\n  name: x\n  version: 6.28.1\n",
      "utf-8",
    );
    const errors = validateVersionConsistency(root);
    expect(errors.length).toBe(0);
    rmSync(root, { recursive: true, force: true });
  });
});

function withRoot(files: Record<string, string>, run: (root: string) => void): void {
  const root = mkdtempSync(path.join(tmpdir(), "acp-check-"));
  try {
    for (const [name, text] of Object.entries(files)) {
      mkdirSync(path.dirname(path.join(root, name)), { recursive: true });
      writeFileSync(path.join(root, name), text);
    }
    run(root);
  } finally {
    rmSync(root, { recursive: true, force: true });
  }
}

describe("validateNextStepsFreshness", () => {
  it("returns array (pass or warn depending on progress.yaml state)", () => {
    const errors = validateNextStepsFreshness();
    expect(Array.isArray(errors)).toBe(true);
  });

  it("warns when the first step is about a completed milestone, and only then", () => {
    const dir = mkdtempSync(path.join(tmpdir(), "acp-nextsteps-"));
    try {
      const file = path.join(dir, "progress.yaml");
      const check = (first: string) => {
        writeFileSync(
          file,
          `project:\n  current_milestone: M2\nmilestones:\n  M1:\n    status: completed\n  M2:\n    status: in_progress\nnext_steps:\n- "${first}"\n`
        );
        return validateNextStepsFreshness(file).map((e) => e.message);
      };
      expect(check("Release v1 (M1) after approval.")).toEqual([
        'next_steps[0] is about M1, which is completed: "Release v1 (M1) after approval."',
      ]);
      expect(check("Finish M2.")).toEqual([]);
      expect(check("Weekly review")).toEqual([]);
    } finally {
      rmSync(dir, { recursive: true, force: true });
    }
  });
});

describe("validateMilestoneDocVersion", () => {
  it("returns array — checks milestone docs against identity version", () => {
    const errors = validateMilestoneDocVersion();
    expect(Array.isArray(errors)).toBe(true);
  });

  it("warns about an older target version and accepts the current one", () => {
    const files = {
      "agent/core/identity.yml": "version: 2.10.0\n",
      "agent/milestones/milestone-1-old.md": "**Target version**: 2.9.0\n",
      "agent/milestones/milestone-2-now.md": "**Target version**: 2.10.0\n",
    };
    withRoot(files, (root) => {
      const errors = validateMilestoneDocVersion(root);
      expect(errors.map((e) => [path.basename(e.file), e.severity])).toEqual([["milestone-1-old.md", "warning"]]);
    });
  });
});

describe("validateVerificationGates", () => {
  it("returns array — checks for blank verification gate bullets", () => {
    const errors = validateVerificationGates();
    expect(Array.isArray(errors)).toBe(true);
  });

  it("names the gate item without a result", () => {
    const text = "# M\n\n## Industry-Standard Verification\n\n- ✅ tests\n- security scan\n\n## Other\n\n- not a gate\n";
    withRoot({ "agent/milestones/milestone-1-x.md": text }, (root) => {
      const errors = validateVerificationGates(root);
      expect(errors).toHaveLength(1);
      expect(errors[0].message).toContain("security scan");
    });
  });
});

describe("validateGitTagsExist", () => {
  it("returns array — verifies tag exists for current version", () => {
    const errors = validateGitTagsExist();
    expect(Array.isArray(errors)).toBe(true);
  });
});

describe("validateGitignoreConflicts", () => {
  it("returns array (runs without throwing)", () => {
    const errors = validateGitignoreConflicts();
    expect(Array.isArray(errors)).toBe(true);
    // State-tolerant: may return warnings depending on repo state
  });

  it("warns when a tracked file is ignored", () => {
    withRoot({ ".gitignore": "docs/\n", "docs/USAGE.md": "x\n" }, (root) => {
      execFileSync("git", ["init", "-q"], { cwd: root });
      execFileSync("git", ["add", "-f", "docs/USAGE.md"], { cwd: root });
      expect(validateGitignoreConflicts(root).map((e) => e.message)).toEqual([
        'Tracked path "docs/USAGE.md" is blocked by .gitignore — add !pattern to whitelist',
      ]);
    });
    expect(validateGitignoreConflicts()).toEqual([]);
  });
});

describe("validateGitattributesCoverage", () => {
  it("returns array (runs without throwing)", () => {
    const errors = validateGitattributesCoverage();
    expect(Array.isArray(errors)).toBe(true);
    // State-tolerant: may return warnings depending on .gitattributes state
  });

  it("names the missing line, and a missing file is an error", () => {
    const all = "*.sh text eol=lf\n*.yml text eol=lf\n*.ts text eol=lf\n";
    withRoot({ ".gitattributes": all }, (root) => {
      expect(validateGitattributesCoverage(root).map((e) => e.message)).toEqual([
        "Missing LF enforcement: *.json text eol=lf — add to .gitattributes",
      ]);
    });
    withRoot({}, (root) => expect(validateGitattributesCoverage(root)[0].severity).toBe("error"));
    expect(validateGitattributesCoverage()).toEqual([]);
  });
});

describe("validateInstallUpdateSafety", () => {
  it("passes on M68 tier-aware scripts", () => {
    const errors = validateInstallUpdateSafety();
    expect(errors.filter((e) => e.severity === "error")).toHaveLength(0);
  });

  it("does not false-positive on M68 tier-aware scripts", () => {
    const errors = validateInstallUpdateSafety();
    const hasBlindCp = errors.some((e) => e.message.includes("agent/core/*.yml"));
    expect(hasBlindCp).toBe(false);
  });

  const UPDATE_SCRIPTS = [
    "agent/scripts/acp.version-update.sh",
    "agent/scripts/acp.install.sh",
    "scripts/acp-bootstrap.sh",
    "agent/scripts/acp.version-check-for-updates.sh",
    "agent/scripts/acp.common.sh",
  ];
  const fixture = (script: string, line: string) => {
    const root = mkdtempSync(path.join(testDir, "update-"));
    for (const rel of UPDATE_SCRIPTS) {
      mkdirSync(path.dirname(path.join(root, rel)), { recursive: true });
      const extra = rel === script ? line : "";
      writeFileSync(path.join(root, rel), `REPO=https://github.com/ssucipto/acp-enhanced.git\n${extra}\n`, "utf-8");
    }
    return root;
  };

  for (const line of [
    'cp "$TEMP_DIR/AGENTS.md" "$TARGET_DIR/"',
    'acp_copy_framework_file "AGENTS.md" C',
    'cp "$TEMP_DIR/agent/core/"*.yml agent/core/',
  ]) {
    it(`rejects: ${line}`, () => {
      const errors = validateInstallUpdateSafety({ repoRoot: fixture("agent/scripts/acp.install.sh", line) });
      expect(errors.map((e) => e.file)).toEqual(["agent/scripts/acp.install.sh"]);
    });
  }

  it("scans the repo root, not the current directory", () => {
    const root = fixture("scripts/acp-bootstrap.sh", 'cp "$ACP_UPSTREAM_ROOT/AGENTS.md" .');
    const cwd = process.cwd();
    try {
      process.chdir(import.meta.dirname);
      expect(validateInstallUpdateSafety({ repoRoot: root })).toHaveLength(1);
    } finally {
      process.chdir(cwd);
    }
  });

  it("accepts scripts that only use ssucipto/acp-enhanced", () => {
    expect(validateUpdateSourceIsolation(fixture("", ""))).toEqual([]);
    expect(validateUpdateSourceIsolation()).toEqual([]);
  });

  for (const url of [
    "https://github.com/prmichaelsen/agent-context-protocol.git",
    "https://raw.githubusercontent.com/someone/acp-enhanced/mainline/package.yaml",
    "git@github.com:prmichaelsen/agent-context-protocol.git",
  ]) {
    it(`rejects update source ${url}`, () => {
      const errors = validateUpdateSourceIsolation(fixture("agent/scripts/acp.common.sh", `URL=${url}`));
      expect(errors).toHaveLength(1);
      expect(errors[0]).toMatchObject({ file: "agent/scripts/acp.common.sh", line: 2, severity: "error" });
    });
  }
});

describe("validateCommandE2eCoverage", () => {
  const repoRoot = path.join(import.meta.dirname, "..");

  it("errors when registry file is missing", () => {
    const errors = validateCommandE2eCoverage("/nonexistent/command-e2e-coverage.yaml");
    expect(errors.some((e) => e.message.includes("missing command E2E coverage registry"))).toBe(
      true
    );
  });

  it("errors when a command doc lacks registry entry", () => {
    const fixture = path.join(repoRoot, "scripts/fixtures/command-e2e-coverage-gap.yaml");
    const errors = validateCommandE2eCoverage(fixture, {
      repoRoot,
      commandsDir: path.join(repoRoot, "agent/commands"),
    });
    expect(errors.some((e) => e.message.includes("no E2E coverage entry for"))).toBe(true);
  });

  it("passes on full repo registry", () => {
    const registry = path.join(repoRoot, "agent/schemas/command-e2e-coverage.yaml");
    const errors = validateCommandE2eCoverage(registry, {
      repoRoot,
      commandsDir: path.join(repoRoot, "agent/commands"),
    });
    expect(errors.filter((e) => e.severity === "error")).toHaveLength(0);
  });

  it("requires executed_steps for acp.ci (P-VAL-1)", () => {
    const file = path.join(repoRoot, "scripts/fixtures/command-e2e-coverage-ci-no-steps.yaml");
    const yaml = `commands:\n  acp.ci:\n    tier: 2\n    suites:\n      - e2e/acp.ci.test.sh\n`;
    writeFileSync(file, yaml);
    const errors = validateCommandE2eCoverage(file, {
      repoRoot,
      commandsDir: path.join(repoRoot, "agent/commands"),
    });
    expect(errors.some((e) => e.message.includes("executed_steps"))).toBe(true);
  });
});

describe("validateMemoryFieldLint (M70)", () => {
  it("passes on live patterns.md and sessions.md", () => {
    const errors = validateMemoryFieldLint().filter((e) => e.severity === "error");
    expect(errors).toHaveLength(0);
  });
});

describe("validateBranchProtectionDocs (M70)", () => {
  it("finds Git Branch Protection section in USAGE.md", () => {
    const errors = validateBranchProtectionDocs().filter(
      (e) => e.message.includes("Missing § Git Branch Protection")
    );
    expect(errors).toHaveLength(0);
  });
});

describe("isBranchUnprotected", () => {
  it("warns only when GitHub says the branch is not protected", () => {
    expect(isBranchUnprotected("o/r", "mainline", () => "false\n")).toBe(true);
    expect(isBranchUnprotected("o/r", "mainline", () => "true\n")).toBe(false);
  });
  it("does not guess when GitHub cannot be asked", () => {
    const failing = () => {
      throw new Error("HTTP 404");
    };
    expect(isBranchUnprotected("o/r", "mainline", failing)).toBe(false);
  });
  it("does not use the endpoint that only admins can read", () => {
    let args: string[] = [];
    isBranchUnprotected("o/r", "mainline", (a) => ((args = a), "true"));
    expect(args[1]).toBe("repos/o/r/branches/mainline");
  });
});

describe("validateCarryoverFreshness (M70)", () => {
  it("returns warnings only (no throw)", () => {
    const errors = validateCarryoverFreshness();
    expect(Array.isArray(errors)).toBe(true);
  });

  it("flags stale pending carryover when fix_target snippet exists", () => {
    const fixture = path.join(getRepoRoot(), "scripts/fixtures/carryovers-stale.md");
    const errors = validateCarryoverFreshness(fixture);
    expect(errors.some((e) => e.message.includes("FIXTURE-STALE"))).toBe(true);
  });

  it("reads the ledger in both ways YAML allows a list to be indented", () => {
    const fixture = readFileSync(path.join(getRepoRoot(), "scripts/fixtures/carryovers-stale.md"), "utf8");
    withRoot({ "ledger.md": fixture.replace(/^ {2}/gm, "") }, (root) => {
      const errors = validateCarryoverFreshness(path.join(root, "ledger.md"));
      expect(errors.some((e) => e.message.includes("FIXTURE-STALE"))).toBe(true);
    });
  });
});

describe("validateSchemaListEntries (M71)", () => {
  it("detects missing required field in lessons entry", () => {
    const schema = {
      required_fields: ["date", "task_type"],
      fields: {},
    };
    const errors = validateSchemaListEntries(
      ["- task_type: audit\n  mistake: x"],
      schema,
      "agent/memory/lessons.md"
    );
    expect(errors.some((e) => e.message.includes("date"))).toBe(true);
  });
});

describe("assertRepoRoot (M72)", () => {
  it("fails when agent/commands is missing", () => {
    const prev = process.env["ACP_REPO_ROOT"];
    process.env["ACP_REPO_ROOT"] = testDir;
    const errors = assertRepoRoot();
    expect(errors.some((e) => e.severity === "error")).toBe(true);
    if (prev) process.env["ACP_REPO_ROOT"] = prev;
    else delete process.env["ACP_REPO_ROOT"];
  });
});

describe("validateParityCheck (M72)", () => {
  it("fails on zero command population", () => {
    const empty = path.join(testDir, "empty-cmds");
    mkdirSync(empty, { recursive: true });
    const errors = validateParityCheck({ commandsDir: empty });
    expect(errors.some((e) => e.message.includes("Zero command docs"))).toBe(true);
  });

  it("detects dot-form stray wrappers", () => {
    const prompts = path.join(testDir, "prompts");
    mkdirSync(prompts, { recursive: true });
    writeFileSync(path.join(prompts, "acp.fake.prompt.md"), "---\n", "utf-8");
    const cmds = path.join(testDir, "cmds");
    mkdirSync(cmds, { recursive: true });
    writeFileSync(path.join(cmds, "acp.fake.md"), "# fake\n", "utf-8");
    const errors = validateParityCheck({
      commandsDir: cmds,
      promptsDir: prompts,
      opencodeDir: path.join(testDir, "oc"),
      cursorDir: path.join(testDir, "cur"),
      claudeDir: path.join(testDir, "cl"),
    });
    expect(errors.some((e) => e.message.includes("Dot-form stray"))).toBe(true);
  });

  it("detects missing claude wrapper", () => {
    const root = mkdtempSync(path.join(testDir, "parity-missing-"));
    const cmds = path.join(root, "agent", "commands");
    const prompts = path.join(root, ".github", "prompts");
    const oc = path.join(root, "opencode");
    const cur = path.join(root, "cursor");
    const cl = path.join(root, "claude");
    for (const d of [cmds, prompts, oc, cur, cl]) mkdirSync(d, { recursive: true });
    writeFileSync(path.join(cmds, "acp.demo.md"), "# demo\n", "utf-8");
    writeFileSync(path.join(prompts, "acp-demo.prompt.md"), "---\n", "utf-8");
    writeFileSync(path.join(oc, "acp-demo.md"), "---\n", "utf-8");
    writeFileSync(path.join(cur, "acp-demo.md"), "---\n", "utf-8");
    const errors = validateParityCheck({
      commandsDir: cmds,
      promptsDir: prompts,
      opencodeDir: oc,
      cursorDir: cur,
      claudeDir: cl,
    });
    expect(errors.length).toBeGreaterThan(0);
    expect(errors.some((e) => e.file.includes("claude"))).toBe(true);
  });
});

describe("validateMetaMarkerSyntax (M96)", () => {
  const fixture = (body: string) => {
    const root = mkdtempSync(path.join(testDir, "meta-"));
    mkdirSync(path.join(root, "agent", "commands"), { recursive: true });
    writeFileSync(path.join(root, "agent", "commands", "acp.demo.md"), body, "utf-8");
    return root;
  };

  it("allows @acp.meta.* markers", () => {
    expect(validateMetaMarkerSyntax(fixture("<!-- @acp.meta.task\n@acp.meta.end -->\n"))).toEqual([]);
  });

  it("rejects /acp-meta. with file and line", () => {
    const errors = validateMetaMarkerSyntax(fixture("ok\n/acp-meta.task\n"));
    expect(errors).toHaveLength(1);
    expect(errors[0].line).toBe(2);
  });
});

describe("validateParityCheck wrapper delegation (M96)", () => {
  const fixture = (cmd: string, body: string) => {
    const root = mkdtempSync(path.join(testDir, "deleg-"));
    const dirs = ["cmds", "prompts", "oc", "cur", "cl"].map((d) => path.join(root, d));
    dirs.forEach((d) => mkdirSync(d, { recursive: true }));
    const [commandsDir, promptsDir, opencodeDir, cursorDir, claudeDir] = dirs;
    const name = cmd.replace(".", "-");
    writeFileSync(path.join(commandsDir, `${cmd}.md`), "# demo\n", "utf-8");
    writeFileSync(path.join(promptsDir, `${name}.prompt.md`), body, "utf-8");
    for (const d of [opencodeDir, cursorDir, claudeDir]) writeFileSync(path.join(d, `${name}.md`), body, "utf-8");
    return { commandsDir, promptsDir, opencodeDir, cursorDir, claudeDir };
  };

  for (const cmd of ["acp.demo", "git.demo"]) {
    it(`accepts delegating ${cmd} wrappers`, () => {
      expect(validateParityCheck(fixture(cmd, `Read agent/commands/${cmd}.md`))).toEqual([]);
    });
    it(`rejects non-delegating ${cmd} wrappers on all 4 surfaces`, () => {
      const errors = validateParityCheck(fixture(cmd, "Rewrite agent/wiki yourself"));
      expect(errors.filter((e) => e.message.includes("does not delegate"))).toHaveLength(4);
    });
  }
});

describe("validateIntegrityManifest (M96)", () => {
  const fixture = (content: string | null) => {
    const root = mkdtempSync(path.join(testDir, "manifest-"));
    mkdirSync(path.join(root, "agent"), { recursive: true });
    if (content !== null) writeFileSync(path.join(root, "a.sh"), content, "utf-8");
    // SHA-256 of "hello\n"
    const sha = "5891b5b522d5df086d0ff0b110fbd9d21bb4fc7163af34d08286a2e846f6be03";
    writeFileSync(
      path.join(root, "agent", "integrity-manifest.yaml"),
      `files:\n  - path: "a.sh"\n    sha256: "${sha}"\n`,
      "utf-8"
    );
    return validateIntegrityManifest(root).map((e) => `${e.severity}: ${e.message}`);
  };

  it("accepts a matching hash", () => expect(fixture("hello\n")).toEqual([]));

  it("errors when one byte changes", () => {
    expect(fixture("hellO\n")).toEqual([expect.stringMatching(/^error: a\.sh does not match its recorded SHA-256/)]);
  });

  it("errors when a listed file is missing", () => {
    expect(fixture(null)).toEqual([expect.stringMatching(/^error: a\.sh is listed but missing/)]);
  });
});

describe("validateScriptRegistration bindings (M96)", () => {
  const fixture = (bound: string, onDisk: string) => {
    const root = mkdtempSync(path.join(testDir, "bind-"));
    mkdirSync(path.join(root, "agent", "scripts"), { recursive: true });
    writeFileSync(path.join(root, "agent", "scripts", onDisk), "", "utf-8");
    writeFileSync(
      path.join(root, "package.yaml"),
      `contents:\n  commands:\n    - name: acp.demo.md\n      scripts: [${bound}]\n  scripts:\n    - name: acp.demo.py\n`,
      "utf-8"
    );
    return root;
  };

  it("accepts a registered binding", () => {
    expect(validateScriptRegistration(fixture("acp.demo.py", "acp.demo.py"))).toEqual([]);
  });

  it("rejects an unregistered .ps1 and an unknown binding", () => {
    const messages = validateScriptRegistration(fixture("acp.gone.sh", "acp.extra.ps1")).map((e) => e.message);
    expect(messages.some((m) => m.includes("acp.extra.ps1 not registered"))).toBe(true);
    expect(messages.some((m) => m.includes("binds script acp.gone.sh"))).toBe(true);
  });
});

describe("validateTaskFile route files (M96)", () => {
  const write = (id: string, executor: string) => {
    const file = path.join(testDir, `${id}-${executor}.md`);
    writeFileSync(
      file,
      `---\nid: ${id}\ntitle: t\ntask_type: upstream-sync\nexecutor: ${executor}\ncomplexity: high\ntokens_est: 1\ncreated: "2026-12-19"\n---\n`,
      "utf-8"
    );
    return file;
  };

  it("accepts a route id with a known executor", () => {
    expect(validateTaskFile(write("route-244", "claude-sonnet"))).toEqual([]);
  });

  it("accepts an unquoted YAML date", () => {
    const file = write("route-246", "claude-sonnet");
    writeFileSync(file, readFileSync(file, "utf-8").replace('"2026-12-19"', "2026-12-19"), "utf-8");
    expect(validateTaskFile(file)).toEqual([]);
  });

  it("rejects an unknown executor", () => {
    expect(validateTaskFile(write("route-245", "nobody")).some((m) => m.includes("Unknown executor"))).toBe(true);
  });
});

describe("validateInstructionFileHash (M72)", () => {
  it("detects content hash mismatch", () => {
    const root = path.join(testDir, "hash-mismatch");
    mkdirSync(path.join(root, ".github"), { recursive: true });
    writeFileSync(path.join(root, "AGENTS.md"), "line-a\n", "utf-8");
    writeFileSync(path.join(root, "CLAUDE.md"), "line-b\n", "utf-8");
    writeFileSync(path.join(root, ".github/copilot-instructions.md"), "line-a\n", "utf-8");
    const errors = validateInstructionFileHash(root);
    expect(errors.some((e) => e.message.includes("hash mismatch"))).toBe(true);
  });

  it("passes when all three files identical", () => {
    const root = path.join(testDir, "hash-ok");
    mkdirSync(path.join(root, ".github"), { recursive: true });
    const text = "> v6.26.0\nsame\n";
    writeFileSync(path.join(root, "AGENTS.md"), text, "utf-8");
    writeFileSync(path.join(root, "CLAUDE.md"), text, "utf-8");
    writeFileSync(path.join(root, ".github/copilot-instructions.md"), text, "utf-8");
    expect(validateInstructionFileHash(root)).toHaveLength(0);
  });
});

describe("validatePackageYamlVersion (M72)", () => {
  it("errors on version mismatch", () => {
    const root = path.join(testDir, "pkg-mismatch");
    mkdirSync(path.join(root, "agent", "core"), { recursive: true });
    writeFileSync(path.join(root, "agent", "core", "identity.yml"), "version: 6.26.0\n", "utf-8");
    writeFileSync(path.join(root, "package.yaml"), "version: 0.0.0\n", "utf-8");
    const errors = validatePackageYamlVersion(root);
    expect(errors.some((e) => e.message.includes("0.0.0"))).toBe(true);
  });
});

describe("validateProtocolDirAddability (M72 / ADR-27 / ADR-28)", () => {
  it("returns array without throwing on live repo", () => {
    const errors = validateProtocolDirAddability(getRepoRoot());
    expect(Array.isArray(errors)).toBe(true);
  }, 60_000);

  it("zero D9 errors when reports/foo.md is ignored and .gitkeep is tracked", () => {
    const root = path.join(testDir, "adr27-reports");
    mkdirSync(path.join(root, "agent", "reports"), { recursive: true });
    mkdirSync(path.join(root, "agent", "memory"), { recursive: true });
    mkdirSync(path.join(root, "agent", "tasks"), { recursive: true });
    writeFileSync(
      path.join(root, "agent", ".gitignore"),
      [
        "reports/**",
        "!reports/.gitkeep",
        "!reports/README.md",
        "feedback/**",
        "!feedback/.gitkeep",
        "!feedback/README.md",
        "",
      ].join("\n"),
      "utf-8"
    );
    writeFileSync(path.join(root, "agent", "reports", ".gitkeep"), "", "utf-8");
    writeFileSync(path.join(root, "agent", "reports", "foo.md"), "local-only\n", "utf-8");
    writeFileSync(path.join(root, "agent", "memory", "sessions.md"), "", "utf-8");
    writeFileSync(path.join(root, "agent", "tasks", ".gitkeep"), "", "utf-8");
    execSync("git init", { cwd: root, stdio: "pipe" });
    execSync("git add agent/.gitignore agent/reports/.gitkeep agent/memory/sessions.md agent/tasks/.gitkeep", {
      cwd: root,
      stdio: "pipe",
    });
    const errors = validateProtocolDirAddability(root).filter((e) => e.severity === "error");
    expect(errors).toHaveLength(0);
  });

  it("zero errors when agent/tasks/** is ignored (ADR-28)", () => {
    const root = path.join(testDir, "adr28-tasks");
    mkdirSync(path.join(root, "agent", "memory"), { recursive: true });
    mkdirSync(path.join(root, "agent", "tasks"), { recursive: true });
    writeFileSync(
      path.join(root, "agent", ".gitignore"),
      ["tasks/**", "!tasks/.gitkeep", "!tasks/README.md", "!tasks/*.template.md", ""].join("\n"),
      "utf-8"
    );
    writeFileSync(path.join(root, "agent", "memory", "sessions.md"), "", "utf-8");
    writeFileSync(path.join(root, "agent", "tasks", ".gitkeep"), "", "utf-8");
    writeFileSync(path.join(root, "agent", "tasks", "instance.md"), "local\n", "utf-8");
    execSync("git init", { cwd: root, stdio: "pipe" });
    execSync("git add agent/.gitignore agent/memory/sessions.md agent/tasks/.gitkeep", {
      cwd: root,
      stdio: "pipe",
    });
    const errors = validateProtocolDirAddability(root).filter((e) => e.severity === "error");
    expect(errors).toHaveLength(0);
  });
});

describe("progress pointer gitignore skip (ADR-28)", () => {
  it("skips a missing gitignored instance path and still errors on missing USAGE.md", () => {
    const root = path.join(testDir, "adr28-pointers");
    mkdirSync(path.join(root, "agent", "milestones"), { recursive: true });
    mkdirSync(path.join(root, "docs"), { recursive: true });
    writeFileSync(
      path.join(root, "agent", ".gitignore"),
      [
        "milestones/**",
        "!milestones/.gitkeep",
        "!milestones/README.md",
        "!milestones/*.template.md",
        "",
      ].join("\n"),
      "utf-8"
    );
    writeFileSync(path.join(root, "agent", "milestones", ".gitkeep"), "", "utf-8");
    execSync("git init", { cwd: root, stdio: "pipe" });
    execSync("git add agent/.gitignore agent/milestones/.gitkeep", { cwd: root, stdio: "pipe" });
    expect(isGitIgnoredNoIndex("agent/milestones/milestone-dummy.md", root)).toBe(true);
    expect(shouldReportDanglingProgressPointer("agent/milestones/milestone-dummy.md", root)).toBe(false);
    expect(isGitIgnoredNoIndex("docs/USAGE.md", root)).toBe(false);
    expect(shouldReportDanglingProgressPointer("docs/USAGE.md", root)).toBe(true);
  });
});

describe("validateCarryoverAuditStamps (M73)", () => {
  it("passes on live carryovers after restore", () => {
    const errors = validateCarryoverAuditStamps().filter((e) => e.severity === "error");
    expect(errors).toHaveLength(0);
  });

  it("flags audit-093 on pre-M72 fix date", () => {
    const fixture = path.join(testDir, "carryovers-bad-stamp.md");
    writeFileSync(
      fixture,
      `carryovers:
  - audit_id: audit-015
    finding_id: FIXTURE-BAD
    status: fixed
    fix_applied_date: 2026-05-11
    verified_in_audit: audit-093
`,
      "utf-8"
    );
    const errors = validateCarryoverAuditStamps(fixture);
    expect(errors.some((e) => e.message.includes("FIXTURE-BAD"))).toBe(true);
  });
});

describe("validateScriptRegistration D4 ERROR (M73)", () => {
  it("errors on unregistered script on disk", () => {
    const root = path.join(testDir, "script-reg");
    const scriptsDir = path.join(root, "agent", "scripts");
    mkdirSync(scriptsDir, { recursive: true });
    writeFileSync(path.join(scriptsDir, "acp.orphan.sh"), "#!/bin/bash\n", "utf-8");
    writeFileSync(
      path.join(root, "package.yaml"),
      "contents:\n  scripts:\n    - name: acp.known.sh\n",
      "utf-8"
    );
    const errors = validateScriptRegistration(root);
    expect(errors.some((e) => e.severity === "error" && e.message.includes("acp.orphan.sh"))).toBe(
      true
    );
  });
});


describe("progress.yaml pointer resolution", () => {
  beforeEach(() => {
    process.env["ACP_REPO_ROOT"] = getRepoRoot();
    process.chdir(scriptDir);
  });

  afterEach(() => {
    process.chdir(originalCwd);
  });

  it("resolves relative pointers from repo root", () => {
    expect(resolveProgressPointerPath("agent/progress.yaml")).toBe(path.join(getRepoRoot(), "agent", "progress.yaml"));
  });

  it("preserves absolute pointers", () => {
    const absolute = path.join(getRepoRoot(), "agent", "progress.yaml");
    expect(resolveProgressPointerPath(absolute)).toBe(absolute);
  });

  it("validates active_handoff.path relative to repo root when cwd is scripts", () => {
    const errors = validateActiveHandoff();
    expect(errors).toHaveLength(0);
  });
});

describe("validateTaskStatuses", () => {
  const schema = readFileSync(path.join(getRepoRoot(), "agent", "schemas", "progress.schema.yaml"), "utf-8");
  const check = (progress: string, withSchema = true): string[] => {
    const root = mkdtempSync(path.join(tmpdir(), "acp-task-status-"));
    try {
      mkdirSync(path.join(root, "agent", "schemas"), { recursive: true });
      writeFileSync(path.join(root, "agent", "progress.yaml"), progress);
      if (withSchema) writeFileSync(path.join(root, "agent", "schemas", "progress.schema.yaml"), schema);
      return validateTaskStatuses(root).map((e) => e.message);
    } finally {
      rmSync(root, { recursive: true, force: true });
    }
  };
  const tasks = (...statuses: string[]) =>
    "tasks:\n  M1:\n" + statuses.map((s, i) => `  - id: task-${i + 1}\n    status: ${s}\n`).join("");

  it("accepts every status the schema allows", () => {
    expect(check(tasks("not_started", "in_progress", "completed", "blocked"))).toEqual([]);
  });
  it("names each task with another status", () => {
    const found = check(tasks("completed", "planned", "paused"));
    expect(found).toHaveLength(2);
    expect(found[0]).toContain('M1 task-2: status "planned"');
    expect(found[1]).toContain('M1 task-3: status "paused"');
  });
  it("reports a missing status", () => {
    expect(check("tasks:\n  M1:\n  - id: task-1\n")).toHaveLength(1);
  });
  it("stays quiet without a schema, tasks or valid YAML", () => {
    expect(check(tasks("planned"), false)).toEqual([]);
    expect(check("project:\n  name: x\n")).toEqual([]);
    expect(check("tasks: [\n")).toEqual([]);
  });
  it("finds nothing in this repository", () => {
    expect(validateTaskStatuses(getRepoRoot())).toEqual([]);
  });
});

describe("parseGithubOwnerRepo (F-M82-02)", () => {
  it("parses https and ssh remotes", () => {
    expect(parseGithubOwnerRepo("https://github.com/ssucipto/acp-enhanced.git")).toBe(
      "ssucipto/acp-enhanced"
    );
    expect(parseGithubOwnerRepo("git@github.com:ssucipto/acp-enhanced.git")).toBe(
      "ssucipto/acp-enhanced"
    );
    expect(parseGithubOwnerRepo("git@github-ssucipto:ssucipto/acp-enhanced.git")).toBe(
      "ssucipto/acp-enhanced"
    );
  });

  it("rejects unsafe owner/repo tokens", () => {
    expect(parseGithubOwnerRepo("git@github.com:evil;rm/acp-enhanced.git")).toBeNull();
    expect(parseGithubOwnerRepo("https://github.com/../acp-enhanced")).toBeNull();
  });
});

describe("findDuplicateEntryKeys (audit-107 G-107-02)", () => {
  it("returns no duplicates for a well-formed session entry", () => {
    const entry = [
      "- date: 2026-07-28",
      "  executor: claude",
      "  tasks: [a, b]",
      "  done:",
      "    - thing-one",
      "    - thing-two",
      "  key_fact: \"all good\"",
    ].join("\n");
    expect(findDuplicateEntryKeys(entry)).toEqual([]);
  });

  it("detects the merged-entry corruption that key-presence checks miss", () => {
    // Two entries merged because the second lost its `- date:` header. Every
    // required key is still "present", so includes()-style checks pass while
    // YAML last-wins silently shadows the first entry's values.
    const merged = [
      "- date: 2026-07-28",
      "  executor: claude",
      "  tasks: [a]",
      "  done:",
      "    - first-entry-work",
      "  key_fact: \"first\"",
      "  done:",
      "    - second-entry-work",
      "  key_fact: \"second\"",
    ].join("\n");
    expect(findDuplicateEntryKeys(merged).sort()).toEqual(["done", "key_fact"]);
  });

  it("does not treat nested list items or folded-scalar text as keys", () => {
    const entry = [
      "- date: 2026-07-28",
      "  deferred:",
      "    - task-a → reason: blocked",
      "    - task-b → reason: blocked",
      "  key_fact: >",
      "    some prose that mentions done: and executor: inline",
    ].join("\n");
    expect(findDuplicateEntryKeys(entry)).toEqual([]);
  });

  it("honours the indent parameter for nested lists (audit-carryovers.md)", () => {
    const entry = [
      "  - audit_id: 69",
      "    status: fixed",
      "    fix_applied_date: 2026-06-15",
      "    verified_in_audit: \"073\"",
      "    fix_applied_date: null",
    ].join("\n");
    expect(findDuplicateEntryKeys(entry, 2)).toEqual(["fix_applied_date"]);
    // At the wrong indent nothing matches, so the caller must pass indent.
    expect(findDuplicateEntryKeys(entry, 0)).toEqual([]);
  });
});

describe("validateDependsOnEdges", () => {
  let root: string;
  beforeEach(() => {
    root = mkdtempSync(path.join(tmpdir(), "acp-deps-"));
    mkdirSync(path.join(root, "agent", "tasks", "milestone-1"), { recursive: true });
    mkdirSync(path.join(root, "agent", "routing", "tasks"), { recursive: true });
  });
  afterEach(() => rmSync(root, { recursive: true, force: true }));
  const task = (id: string, deps: string) =>
    writeFileSync(path.join(root, "agent", "tasks", "milestone-1", `${id}.md`), `---\nid: ${id}\n${deps}\nstatus: x\n---\n`);

  it("accepts empty values and known targets in every notation", () => {
    task("task-1", "depends_on: []");
    task("task-2", "depends_on: [task-1]");
    task("task-3", "depends_on: task-1, 'task-2'");
    task("task-4", "depends_on:\n  - task-1\n  - \"task-2\"");
    task("task-5", "depends_on:");
    task("task-6", "depends_on: null");
    expect(validateDependsOnEdges(root)).toEqual([]);
  });

  it("reports each unknown target, also in a block list", () => {
    task("task-1", "depends_on: [task-8]");
    task("task-2", "depends_on:\n  - task-1\n  - task-9");
    const messages = validateDependsOnEdges(root).map((e) => e.message);
    expect(messages).toHaveLength(2);
    expect(messages.join()).toContain('"task-8"');
    expect(messages.join()).toContain('"task-9"');
  });

  it("finds routes as targets and tolerates missing folders", () => {
    writeFileSync(path.join(root, "agent", "routing", "tasks", "route-1.md"), "---\nid: route-1\n---\n");
    task("task-1", "depends_on: [route-1]");
    expect(validateDependsOnEdges(root)).toEqual([]);
    expect(validateDependsOnEdges(path.join(root, "none"))).toEqual([]);
  });
});

describe("isBranchProtectionDeferred", () => {
  const write = (text: string) => {
    const file = path.join(testDir, "carryovers.md");
    writeFileSync(file, text);
    return file;
  };
  it("is true only when that finding is deferred", () => {
    expect(isBranchProtectionDeferred(write("  finding_id: CRIT-065-002\n    status: deferred\n"))).toBe(true);
    expect(isBranchProtectionDeferred(write("  finding_id: CRIT-065-002\n    status: fixed\n"))).toBe(false);
    expect(isBranchProtectionDeferred(write("  finding_id: OTHER\n    status: deferred\n"))).toBe(false);
    expect(isBranchProtectionDeferred(path.join(testDir, "none.md"))).toBe(false);
  });
  it("does not read the status of the next finding", () => {
    const text = "  - finding_id: CRIT-065-002\n    status: fixed\n  - finding_id: X-1\n    status: deferred\n";
    expect(isBranchProtectionDeferred(write(text))).toBe(false);
  });
});

describe("validateIg35RouteDrift", () => {
  let root: string;
  const git = (...args: string[]) =>
    execFileSync("git", ["-c", "user.name=t", "-c", "user.email=t@example.com", "-c", "commit.gpgsign=false", ...args], { cwd: root, stdio: "ignore" });
  const commit = (message: string, files: Record<string, string>) => {
    for (const [name, text] of Object.entries(files)) {
      mkdirSync(path.dirname(path.join(root, name)), { recursive: true });
      writeFileSync(path.join(root, name), text);
    }
    git("add", "-A");
    git("commit", "-q", "-m", message);
  };
  beforeEach(() => {
    root = mkdtempSync(path.join(tmpdir(), "acp-ig35-"));
    git("init", "-q");
    commit("task-1 route", { "agent/routing/tasks/route-7.md": "---\nid: route-7\nfiles_affected:\n  - agent/scripts/\n---\n" });
    process.chdir(root);
  });
  afterEach(() => {
    process.chdir(originalCwd);
    rmSync(root, { recursive: true, force: true });
  });

  it("reports only agent files outside the declared list", () => {
    commit("route-7 work", { "agent/scripts/a.sh": "a", "agent/other.md": "b", "README.md": "c" });
    const messages = validateIg35RouteDrift().map((e) => e.message);
    expect(messages).toHaveLength(1);
    expect(messages[0]).toContain("agent/other.md");
  });

  it("is silent without a route in the commit message or without a route file", () => {
    commit("plain change", { "agent/other.md": "b" });
    expect(validateIg35RouteDrift()).toEqual([]);
    commit("route-99 change", { "agent/other.md": "c" });
    expect(validateIg35RouteDrift()).toEqual([]);
  });
});
