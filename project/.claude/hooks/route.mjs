#!/usr/bin/env node
// UserPromptSubmit hook: before every message in a harness project, remind the agent to pick the
// right flow itself (Dren doesn't remember the commands) and to answer in the short reply shape.
// Plain stdout here is added to the agent's context; the owner never sees it.
import { existsSync, readFileSync } from "node:fs";
import { join } from "node:path";

let input = {};
try {
  input = JSON.parse(readFileSync(0, "utf8") || "{}");
} catch {}
const root = process.env.CLAUDE_PROJECT_DIR || process.cwd();
if (!existsSync(join(root, ".harness", "bin")) || process.env.HARNESS_UNATTENDED === "1") process.exit(0);

const prompt = String(input.prompt ?? "");
// Slash commands already name their flow; only the reply shape applies.
const routed = prompt.trim().startsWith("/");

const filled = !/\{\{FILL/.test(readSafe("specs/00-overview.md") + readSafe("CLAUDE.md"));
const built = existsSync(join(root, ".loop", "COMPLETE"));
const bg = readSafe(".loop/bg.json");
const stage = !filled
  ? "Stage: harness NOT filled in yet → anything about building means /kickoff first."
  : !built
    ? "Stage: first build in progress (PLAN.md) → \"continue\" means the build loop; new ideas become QUESTIONS or later changes."
    : "Stage: built → new work goes through /change.";

const lines = [
  "[harness] Dren doesn't remember commands: pick the flow for this message yourself, run it, never ask him to type a command. Say the flow in your first line (\"Treating this as a change: …\").",
];
if (!routed) {
  lines.push(
    stage,
    "- Question, \"explain\", \"how does X work\" → answer briefly; structure or flow → draw it (archify for architecture/flows/sequences; visual-explainer for plans, comparisons, diffs, recaps) and give 3 lines in chat.",
    "- Bug, copy or style tweak (< ~50 lines, no new screen, no data change) → quick fix path (CLAUDE.md).",
    "- Feature, change, redesign, \"add / make / I want / can it …\" → start the change skill now. Size S: build it here (`.harness/bin/harness loop start change <id>`). M/L: after his approval run `.harness/bin/harness bg change <id>`.",
    "- \"Continue\", \"what's next\", \"where are we\", back after a break → `.harness/bin/harness status` (+ `.harness/bin/harness bg status`), then do the next thing or name the one thing waiting for him.",
    "- Deploy, go live, domain, email, keys, \"put it online\" → launch skill.",
    "- \"Looks bad / amateur / inconsistent\", \"polish\" → design-critic on the screens he means; whole app → `.harness/bin/harness bg polish`.",
    "- \"Update\", \"maintenance\", the maintenance reminder → `.harness/bin/harness bg maintain`.",
    "- \"Remember this\", \"next time\", \"the harness should …\" → learn skill.",
    "- \"I don't get this code\" → offer Understand-Anything (/understand; the first run costs many tokens: ask).",
    "- Unsure → choose the most likely flow, say so in one line, go.",
  );
}
if (bg) lines.push(`Background loop on record: ${bg.trim().replace(/\s+/g, " ")} → check \`.harness/bin/harness bg status\` before starting another.`);
lines.push(
  "Reply shape: the answer or outcome first (≤ 2 lines) · what Dren must do, numbered (≤ 5) · one concrete next step · ≤ 12 lines in total; longer → a visual-explainer page + 3 lines. No preamble, recap or pleasantries. Money, deletes, security: full sentences.",
);
console.log(lines.join("\n"));

function readSafe(rel) {
  try {
    return readFileSync(join(root, rel), "utf8");
  } catch {
    return "";
  }
}
