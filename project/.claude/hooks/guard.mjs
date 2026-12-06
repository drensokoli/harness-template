#!/usr/bin/env node
// PreToolUse hook. Hooks run even when permissions are skipped, so this is the real fence for
// the unattended loops. Three rules:
//   1. Nobody reads the credential files: only .harness/bin/harness does, and never prints them.
//   2. Unattended build/change/maintain/polish runs change nothing outside this computer.
//   3. In any loop run, spending money and deleting remote things wait for the owner.
// Supervised sessions get rules 1 and 3 through .claude/settings.json ("ask"), plus rule 1 here.
import { readFileSync } from "node:fs";

let input = {};
try {
  input = JSON.parse(readFileSync(0, "utf8") || "{}");
} catch {
  process.exit(0);
}
const tool = input.tool_name ?? "";
const ti = input.tool_input ?? {};
const unattended = process.env.HARNESS_UNATTENDED === "1";
const inLoop = Boolean(process.env.HARNESS_LOOP_MODE);

function deny(reason) {
  process.stdout.write(JSON.stringify({
    hookSpecificOutput: { hookEventName: "PreToolUse", permissionDecision: "deny", permissionDecisionReason: reason },
  }));
  process.exit(0);
}

const paths = [ti.file_path, ti.path, ti.notebook_path, ti.pattern].filter((x) => typeof x === "string");

if (["Read", "Edit", "Write", "MultiEdit", "NotebookEdit", "Grep", "Glob"].includes(tool)) {
  if (paths.some((x) => /\.config\/harness|credentials\.env/.test(x)))
    deny("The credential files are read only by .harness/bin/harness. Use `harness creds check`, `harness run --creds …`, `harness api …` or `harness env set …`.");
  if (["Read", "Edit", "Write", "MultiEdit"].includes(tool) && paths.some((x) => /(^|\/)\.env(\.local|\.production(\.local)?)?$/.test(x)))
    deny("Real .env files are not read or written by the agent. Variable names live in .env.example; values stay where they are (local defaults come from the dev scripts).");
  if (unattended && ["Edit", "Write", "MultiEdit"].includes(tool) &&
      paths.some((x) => /(\.claude\/settings\.json|\.claude\/hooks\/|\.harness\/(loop\.sh|gate\.sh|bin\/|ratchet\.json))/.test(x)))
    deny("Unattended runs do not change the harness itself (settings, hooks, loop, gate, ratchet). Write the proposal in LIVING_MEMORY.md under 'Harness ideas'.");
}

if (tool === "Bash") {
  const cmd = String(ti.command ?? "");
  if (/\.config\/harness|credentials\.env/.test(cmd))
    deny("The credential files are read only by .harness/bin/harness, never from the shell. Use `harness creds check` or `harness run --creds NAME -- …`.");
  if (/\b(cat|less|head|tail|source|\.)\s+[^|;&]*\.env(\.local|\.production(\.local)?)?\b/.test(cmd) && !/\.env\.example/.test(cmd))
    deny("Real .env files are not read. Variable names are in .env.example; values stay where they are.");

  const money = /\b(vercel\s+(domains\s+(buy|renew|transfer-in)|buy)|vercel\s+(project\s+)?(rm|remove|delete)\b|gh\s+repo\s+delete|supabase\s+projects\s+delete|harness\s+api\s+\S+\s+DELETE|git\s+push\s+(-f|--force)|git\s+reset\s+--hard\s+origin|rm\s+-rf\s+(\/|~|\$HOME)(\s|$))/i;
  if (inLoop && money.test(cmd))
    deny("Spending money and deleting things outside this computer need the owner's yes. Hand it over: `harness launch wait <step> --note \"…\"` or a line in HUMAN_TODO.md, then go on with other work.");

  const remote = [
    /\bgit\s+push\b/,
    /\bvercel\b(?!\s+(env\s+ls|ls|list|inspect|logs|whoami|project\s+ls|domains\s+(ls|inspect|check|price)|--version|-v\b|help))/,
    /\bsupabase\s+(db\s+push|link|projects\s+create|secrets\s+set)\b/,
    /\bwrangler\s+(deploy|r2|d1|kv|secret)\b/,
    /\bgh\s+(repo\s+create|secret|release|workflow\s+run|pr\s+merge)\b/,
    /\beas\s+(build|submit|update)\b/,
    /\bnpm\s+publish\b/,
    /\bterraform\s+apply\b/,
    /\bharness\s+env\s+set\b/,
    /\bharness\s+api\s+\S+\s+(POST|PATCH|PUT|DELETE)\b/i,
  ];
  if (unattended && remote.some((r) => r.test(cmd)))
    deny("Unattended runs change nothing outside this computer (no push, deploy, remote database, API writes, env changes). Write the step into HUMAN_TODO.md (or leave it to the launch loop) and continue with local work.");
}
process.exit(0);
