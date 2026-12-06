#!/usr/bin/env node
// Stop hook for supervised sessions. While a loop is switched on (`harness loop start <mode> [id]`,
// written to .loop/active), it sends the agent back to work instead of letting it stop.
// It lets the agent stop when:
//   - the work of that mode is done (`harness loop done`)
//   - .loop/PAUSE or .loop/BLOCKED.md exists
//   - nothing moved (same open count, same commit) for MAX_STALLS stops in a row
// Unattended runs (.harness/loop.sh) never use this: loop.sh removes .loop/active.
import { spawnSync } from "node:child_process";
import { existsSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { join } from "node:path";

try { readFileSync(0); } catch {}
const root = process.env.CLAUDE_PROJECT_DIR || process.cwd();
const ACTIVE = join(root, ".loop", "active");
const STATE = join(root, ".loop", "stop-state");
const MAX_STALLS = 4;
if (!existsSync(ACTIVE) || process.env.HARNESS_UNATTENDED === "1") process.exit(0);
if (existsSync(join(root, ".loop", "PAUSE")) || existsSync(join(root, ".loop", "BLOCKED.md"))) process.exit(0);

const [mode, id] = readFileSync(ACTIVE, "utf8").trim().split(/\s+/);
const harness = (...args) =>
  spawnSync(process.execPath, [join(root, ".harness", "bin", "harness.mjs"), ...args], { cwd: root, encoding: "utf8", env: { ...process.env, HARNESS_ROOT: root } });

const next = (harness("loop", "next", mode, ...(id ? [id] : [])).stdout ?? "").trim().split("\n")[0];
if (!next) {
  rmSync(ACTIVE, { force: true });
  rmSync(STATE, { force: true });
  process.exit(0);
}

const count = (harness("loop", "count", mode, ...(id ? [id] : [])).stdout ?? "").trim();
const head = (spawnSync("git", ["rev-parse", "HEAD"], { cwd: root, encoding: "utf8" }).stdout ?? "").trim();
const key = `${count}@${head}`;
let [last, stalls] = existsSync(STATE) ? readFileSync(STATE, "utf8").trim().split(" ") : ["", "0"];
stalls = key === last ? Number(stalls) + 1 : 0;
writeFileSync(STATE, `${key} ${stalls}\n`);
if (stalls >= MAX_STALLS) {
  rmSync(STATE, { force: true });
  process.exit(0); // nothing moved for several stops: let a human look
}

const where = { build: "PLAN.md", change: `changes/${id}/tasks.md`, launch: "the launch checklist", maintain: ".loop/maintain.md", polish: ".loop/polish.md" }[mode] ?? mode;
const reason =
  `Not finished (${mode}${id ? ` ${id}` : ""}). Next in ${where}: ${next}. ` +
  `Follow .harness/prompts/PROMPT_${mode === "change" ? "build" : mode}.md for this item, run the gate, commit, then continue. ` +
  "Questions go to QUESTIONS.md with the safest default; owner-only steps to HUMAN_TODO.md. " +
  "If you are truly blocked, write .loop/BLOCKED.md (what fails, what you tried, what you need) and stop.";
process.stdout.write(JSON.stringify({ decision: "block", reason }));
