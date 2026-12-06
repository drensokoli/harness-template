#!/usr/bin/env node
// SessionStart hook: tells a new session where the project stands (what is filled in, what is in
// progress, what waits for the owner, whether maintenance is due), so nobody starts blind.
// Once a week it also updates the third-party design skills in the background.
import { spawn, spawnSync } from "node:child_process";
import { existsSync, mkdirSync, readFileSync, statSync, writeFileSync } from "node:fs";
import { homedir } from "node:os";
import { join } from "node:path";

try { readFileSync(0); } catch {}
const root = process.env.CLAUDE_PROJECT_DIR || process.cwd();
const cli = join(root, ".harness", "bin", "harness.mjs");
if (!existsSync(cli)) process.exit(0);

const r = spawnSync(process.execPath, [cli, "status"], { cwd: root, encoding: "utf8", env: { ...process.env, HARNESS_ROOT: root } });
const status = (r.stdout ?? "").trim();
if (status) {
  console.log(status);
  console.log("Work rules: Dren just talks; you pick the flow (router hook) and run it yourself. Features go through /change. Read CLAUDE.md, DESIGN.md and docs/patterns/README.md before touching UI. If a background loop finished, tell him its result first, in 2–3 lines.");
}

// Weekly background update of the third-party skills and plugin marketplaces (installed by install.sh).
if (process.env.HARNESS_UNATTENDED !== "1" && process.env.HARNESS_NO_SKILL_UPDATE !== "1") {
  const dir = join(process.env.HARNESS_HOME || join(homedir(), ".config", "harness"));
  const stamp = join(dir, "last-skill-update");
  const week = 7 * 24 * 3600 * 1000;
  const old = !existsSync(stamp) || Date.now() - statSync(stamp).mtimeMs > week;
  if (old) {
    try {
      mkdirSync(dir, { recursive: true });
      writeFileSync(stamp, `${new Date().toISOString()}\n`);
      const child = spawn("bash", ["-c", "npx -y skills update -g -y >/dev/null 2>&1; npx -y impeccable update --global -y >/dev/null 2>&1; command -v claude >/dev/null && claude plugin marketplace update >/dev/null 2>&1"], { detached: true, stdio: "ignore" });
      child.unref();
    } catch {}
  }
}
