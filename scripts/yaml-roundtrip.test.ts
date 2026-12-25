// Reads and saves every tracked YAML file with acp.yaml-parser.sh, once with LF and once
// with Windows line endings, and compares the data with what js-yaml reads.
import { describe, it, expect } from "vitest";
import { execFileSync } from "child_process";
import { existsSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "fs";
import { tmpdir } from "os";
import path from "path";
import { fileURLToPath } from "url";
import yaml from "js-yaml";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const MAX_LINES = 1000;

const script = `
. "$1"; i=0
while IFS= read -r f; do
  yaml_parse "$f" && yaml_write "$2/$i.lf"
  sed $'s/$/\\r/' "$f" > "$2/src"; yaml_parse "$2/src" && yaml_write "$2/$i.crlf"
  i=$((i + 1))
done < "$2/list"
`;

// FAILSAFE: every value is text, so a changed value cannot hide behind its type
const read = (text: string) => yaml.loadAll(text, undefined, { schema: yaml.FAILSAFE_SCHEMA });

function isReadable(file: string): boolean {
  try {
    read(readFileSync(path.join(root, file), "utf8"));
    return true;
  } catch {
    return false;
  }
}

describe("acp.yaml-parser.sh", () => {
  it("saves every tracked YAML file without changing its data", () => {
    const files = execFileSync("git", ["ls-files", "*.yaml", "*.yml"], { cwd: root, encoding: "utf8" })
      .split("\n")
      .filter((f) => f && existsSync(path.join(root, f)))
      .filter((f) => readFileSync(path.join(root, f), "utf8").split("\n").length <= MAX_LINES)
      .filter(isReadable);
    expect(files.length).toBeGreaterThan(50);

    const dir = mkdtempSync(path.join(tmpdir(), "acp-yaml-"));
    try {
      writeFileSync(path.join(dir, "list"), files.join("\n") + "\n");
      execFileSync("bash", ["-c", script, "_", "agent/scripts/acp.yaml-parser.sh", dir], { cwd: root });
      files.forEach((file, i) => {
        const saved = readFileSync(path.join(dir, `${i}.lf`), "utf8");
        expect(read(saved), file).toEqual(read(readFileSync(path.join(root, file), "utf8")));
        expect(readFileSync(path.join(dir, `${i}.crlf`), "utf8"), `${file} with CRLF`).toBe(saved);
      });
    } finally {
      rmSync(dir, { recursive: true, force: true });
    }
  }, 60_000);
});
