#!/usr/bin/env node
// harness: the project's own toolbox for the agent loops. No dependencies, Node 20+.
// Run `harness help` (or `.harness/bin/harness help`) for the commands.
//
// Rules this file enforces for the agent:
//   - secrets are read here, never printed, never passed on a command line
//   - in unattended runs (HARNESS_UNATTENDED=1) nothing remote is changed
import { spawn, spawnSync } from "node:child_process";
import { createHash, randomBytes } from "node:crypto";
import {
  appendFileSync, cpSync, existsSync, mkdirSync, openSync, readdirSync, readFileSync,
  renameSync, rmSync, statSync, writeFileSync,
} from "node:fs";
import { homedir } from "node:os";
import { dirname, join, relative } from "node:path";
import { fileURLToPath } from "node:url";

// ---------------------------------------------------------------------------------------------
// Basics

const ROOT = findRoot();
const HARNESS_HOME = process.env.HARNESS_HOME || join(homedir(), ".config", "harness");
const CREDENTIALS = join(HARNESS_HOME, "credentials.env");
const UNATTENDED = process.env.HARNESS_UNATTENDED === "1";

function findRoot() {
  if (process.env.HARNESS_ROOT) return process.env.HARNESS_ROOT;
  // the project this copy of the CLI belongs to: <root>/.harness/bin/harness.mjs
  const own = dirname(dirname(dirname(fileURLToPath(import.meta.url))));
  if (existsSync(join(own, ".harness", "bin"))) return own;
  let dir = process.cwd();
  for (;;) {
    if (existsSync(join(dir, "ops", "project.json")) || existsSync(join(dir, ".harness"))) return dir;
    const up = dirname(dir);
    if (up === dir) return process.cwd();
    dir = up;
  }
}
const p = (...parts) => join(ROOT, ...parts);
const read = (file, fallback = "") => (existsSync(file) ? readFileSync(file, "utf8") : fallback);
const readJson = (file, fallback) => (existsSync(file) ? JSON.parse(readFileSync(file, "utf8")) : fallback);
const writeJson = (file, data) => {
  mkdirSync(dirname(file), { recursive: true });
  writeFileSync(file, `${JSON.stringify(data, null, 2)}\n`);
};
const today = () => new Date().toISOString().slice(0, 10);
const die = (msg, code = 2) => {
  console.error(msg);
  process.exit(code);
};
const project = () => readJson(p("ops", "project.json"), {});
const flag = (args, name) => {
  const i = args.indexOf(name);
  return i === -1 ? undefined : args[i + 1];
};
const has = (args, name) => args.includes(name);

// ---------------------------------------------------------------------------------------------
// Checklists (PLAN.md, changes/<id>/tasks.md, .loop/<mode>.md)

const UNCHECKED = /^\s*- \[ \] (.*)$/;
const CHECKED = /^\s*- \[x\] /i;
const BLOCKED = /^\s*- \[!\] (.*)$/;

function checklist(file) {
  const lines = read(file).split("\n");
  const open = [];
  let done = 0;
  const blocked = [];
  for (const line of lines) {
    const u = line.match(UNCHECKED);
    if (u) open.push(u[1].trim());
    else if (CHECKED.test(line)) done++;
    const b = line.match(BLOCKED);
    if (b) blocked.push(b[1].trim());
  }
  return { exists: existsSync(file), open, done, blocked };
}

// Where each loop mode keeps its work and how it knows it is finished.
function modeSpec(mode, id) {
  switch (mode) {
    case "plan":
      return { file: p("PLAN.md"), doneFile: null };
    case "build":
      return { file: p("PLAN.md"), doneFile: p(".loop", "COMPLETE") };
    case "change":
      if (!id) die("change mode needs the change id: change <id>");
      if (!existsSync(p("changes", id))) die(`no change folder changes/${id}`);
      return { file: p("changes", id, "tasks.md"), doneFile: p("changes", id, "REVIEW.md") };
    case "maintain":
    case "polish":
      return { file: p(".loop", `${mode}.md`), doneFile: p(".loop", `${mode}.done`) };
    case "launch":
      return { file: null, doneFile: null };
    default:
      return die(`unknown mode "${mode}" (plan, build, change, launch, maintain, polish)`);
  }
}

function loopNext(mode, id) {
  if (mode === "launch") {
    const { agent } = launchWork();
    return agent.length ? `${agent[0].id}: ${fillText(agent[0].title)}` : "";
  }
  const spec = modeSpec(mode, id);
  if (spec.doneFile && existsSync(spec.doneFile)) return "";
  const list = checklist(spec.file);
  if (!list.exists) {
    if (mode === "maintain" || mode === "polish")
      return `create .loop/${mode}.md (the checklist for this ${mode} session) as PROMPT_${mode}.md says`;
    return `create ${relative(ROOT, spec.file)}`;
  }
  if (list.open.length) return list.open[0];
  if (mode === "build") return "every task is ticked: run the done condition in PROMPT_build.md and write .loop/COMPLETE";
  if (mode === "change") return `every task is ticked: run the critics and write changes/${id}/REVIEW.md`;
  if (mode === "maintain" || mode === "polish") return `every item is ticked: write .loop/${mode}.done`;
  return "";
}

function loopCount(mode, id) {
  if (mode === "launch") return launchWork().agent.length;
  const spec = modeSpec(mode, id);
  const list = checklist(spec.file);
  return `${list.open.length}:${list.done}`;
}

function cmdLoop(args) {
  const [sub, mode, id] = args;
  const ACTIVE = p(".loop", "active");
  if (sub === "next") {
    const next = loopNext(mode, id);
    if (next) console.log(next);
    return;
  }
  if (sub === "done") process.exit(loopNext(mode, id) ? 1 : 0);
  if (sub === "count") return console.log(loopCount(mode, id));
  if (sub === "start") {
    modeSpec(mode, id);
    mkdirSync(p(".loop"), { recursive: true });
    writeFileSync(ACTIVE, `${mode}${id ? ` ${id}` : ""}\n`);
    console.log(`Supervised loop on: ${mode}${id ? ` ${id}` : ""}. The Stop hook sends the agent back until it is done.`);
    return;
  }
  if (sub === "stop") {
    rmSync(ACTIVE, { force: true });
    rmSync(p(".loop", "stop-state"), { force: true });
    console.log("Supervised loop off.");
    return;
  }
  if (sub === "active") {
    const a = read(ACTIVE).trim();
    if (a) console.log(a);
    return;
  }
  die("usage: harness loop next|done|count|start <mode> [id] | stop | active");
}

// ---------------------------------------------------------------------------------------------
// Unfilled template markers

const FILL = /\{\{FILL[^}]*\}\}/g;
const FILL_FILES = [
  "CLAUDE.md", "PRODUCT.md", "DESIGN.md", "RUBRIC.md", "PLAN.md", "LOOPS.md",
  "ops/project.json", "ops/env.json", "ops/launch/steps.json", "docs/patterns/README.md",
];

function cmdCheckFilled(args) {
  const quiet = has(args, "--quiet");
  const files = [...FILL_FILES];
  if (existsSync(p("specs"))) for (const f of readdirSync(p("specs"))) if (f.endsWith(".md")) files.push(`specs/${f}`);
  const hits = [];
  for (const f of files) {
    const text = read(p(f));
    text.split("\n").forEach((line, i) => {
      const m = line.match(FILL);
      if (m) hits.push(`${f}:${i + 1}: ${m.join(" ")}`);
    });
  }
  if (existsSync(p("CLAUDE.harness.md"))) hits.unshift("CLAUDE.harness.md: merge it into CLAUDE.md (adopt mode), then delete it");
  if (!hits.length) {
    if (!quiet) console.log("All filled: no {{FILL}} markers left.");
    return;
  }
  if (!quiet) {
    console.log(`${hits.length} unfilled marker${hits.length > 1 ? "s" : ""}. Run /kickoff (or fill them) before any loop:`);
    for (const h of hits.slice(0, 40)) console.log(`  ${h}`);
    if (hits.length > 40) console.log(`  … and ${hits.length - 40} more`);
  }
  process.exit(1);
}

// ---------------------------------------------------------------------------------------------
// Launch checklist (ops/launch/steps.json, ops/launch/state.json)

function fillText(text) {
  const c = project();
  return String(text)
    .replaceAll("<domain>", c.domain ?? "<domain>")
    .replaceAll("<slug>", c.slug ?? "<slug>")
    .replaceAll("<name>", c.name ?? "<name>");
}

function launchWork() {
  const steps = readJson(p("ops", "launch", "steps.json"), []);
  const state = readJson(p("ops", "launch", "state.json"), {});
  const services = new Set(project().services ?? []);
  const st = new Map();
  const settled = (sid) => ["done", "skipped", "off"].includes(st.get(sid));
  for (const s of steps) {
    const applies = !s.when || !s.when.startsWith("service:") || services.has(s.when.slice(8));
    if (!applies) st.set(s.id, "off");
    else if (state[s.id]) st.set(s.id, state[s.id].status);
    else st.set(s.id, (s.needs ?? []).every(settled) ? "ready" : "later");
  }
  const agent = steps.filter((s) => st.get(s.id) === "ready" && s.owner !== "human");
  const human = steps.filter((s) => (st.get(s.id) === "ready" && s.owner === "human") || st.get(s.id) === "waiting");
  return { steps, state, st, agent, human };
}

function printHuman({ human, state }) {
  if (!human.length) return console.log("Nothing is waiting for you right now.");
  console.log(`${human.length} thing${human.length > 1 ? "s" : ""} for you, in this order:\n`);
  human.forEach((s, i) => {
    console.log(`${i + 1}. ${fillText(s.title)}`);
    if (state[s.id]?.note) console.log(`   Note: ${state[s.id].note}`);
    if (s.human) {
      console.log(`   Where: ${fillText(s.human.where)}`);
      for (const line of s.human.steps) console.log(`   - ${fillText(line)}`);
    }
    console.log("");
  });
}

function cmdLaunch(args) {
  const [sub = "status", id] = args;
  const w = launchWork();
  const note = flag(args, "--note");
  const ACTIVE = p("ops", "launch", ".active");
  const marks = { done: "done", wait: "waiting", skip: "skipped", block: "blocked" };
  if (sub === "status") {
    const icon = { done: "[x]", skipped: "[-]", waiting: "[you]", blocked: "[!]", ready: "[ ]", later: " . " };
    let phase = "";
    for (const s of w.steps) {
      const status = w.st.get(s.id);
      if (status === "off") continue;
      if (s.phase !== phase) console.log(`\n${(phase = s.phase).toUpperCase()}`);
      const n = w.state[s.id]?.note ? `  (${w.state[s.id].note})` : "";
      console.log(`  ${icon[status].padEnd(5)} ${s.id.padEnd(16)} ${s.owner.padEnd(6)} ${fillText(s.title)}${n}`);
    }
    const count = (x) => [...w.st.values()].filter((v) => v === x).length;
    console.log(`\n${count("done")} done, ${count("ready")} ready, ${count("waiting")} waiting for you, ${count("blocked")} blocked, ${count("later")} later.`);
    return;
  }
  if (sub === "human") return printHuman(w);
  if (sub === "next") {
    const next = w.agent[0];
    if (!next) {
      console.log("No step is ready for the agent.");
      return printHuman(w);
    }
    console.log(`${next.id}: ${fillText(next.title)}  [${next.owner}]`);
    console.log(`How: ${fillText(next.how)}`);
    console.log(`Done when: ${fillText(next.verify)}`);
    if (next.human) {
      console.log(`The owner's part (${fillText(next.human.where)}):`);
      for (const line of next.human.steps) console.log(`  - ${fillText(line)}`);
    }
    return;
  }
  if (sub in marks || sub === "reopen") {
    if (!id || !w.steps.some((s) => s.id === id)) die(`unknown step "${id ?? ""}". Steps: ${w.steps.map((s) => s.id).join(", ")}`);
    if (sub === "reopen") delete w.state[id];
    else {
      if (sub !== "done" && !note) die(`"${sub}" needs --note "<why, or what the owner must do>"`);
      w.state[id] = { status: marks[sub], at: new Date().toISOString(), ...(note ? { note } : {}) };
    }
    writeJson(p("ops", "launch", "state.json"), w.state);
    console.log(`${id}: ${sub === "reopen" ? "reopened" : marks[sub]}`);
    return;
  }
  if (sub === "start") {
    writeFileSync(ACTIVE, `${new Date().toISOString()}\n`);
    return console.log("Launch loop on: the agent keeps going until only your steps are left.");
  }
  if (sub === "pause") {
    rmSync(ACTIVE, { force: true });
    return console.log("Launch loop off.");
  }
  die("usage: harness launch [status|next|human|done <id>|wait <id>|skip <id>|block <id>|reopen <id>|start|pause] [--note …]");
}

// ---------------------------------------------------------------------------------------------
// Counters: turn a tool's JSON report into one number for the ratchet

function readInput(file) {
  if (file && file !== "-") return read(file);
  try {
    return readFileSync(0, "utf8");
  } catch {
    return "";
  }
}
function parseJsonLoose(text) {
  const start = text.search(/[[{]/);
  if (start === -1) return null;
  try {
    return JSON.parse(text.slice(start));
  } catch {
    return null;
  }
}
const COUNTERS = {
  eslint: (t) => (parseJsonLoose(t) ?? []).reduce((n, r) => n + (r.errorCount ?? 0) + (r.warningCount ?? 0) + (r.fatalErrorCount ?? 0), 0),
  knip: (t) => {
    const j = parseJsonLoose(t) ?? {};
    let n = Array.isArray(j.files) ? j.files.length : 0;
    for (const issue of j.issues ?? [])
      for (const [k, v] of Object.entries(issue)) if (k !== "file" && Array.isArray(v)) n += v.length;
    return n;
  },
  depcruise: (t) => {
    const j = parseJsonLoose(t) ?? {};
    return j.summary?.violations?.length ?? (j.summary?.error ?? 0) + (j.summary?.warn ?? 0);
  },
  jscpd: (t) => Number((parseJsonLoose(t) ?? {}).statistics?.total?.percentage ?? 0),
  impeccable: (t) => {
    const j = parseJsonLoose(t);
    if (Array.isArray(j)) return j.length;
    if (!j) return 0;
    for (const k of ["findings", "results", "issues", "violations"]) if (Array.isArray(j[k])) return j[k].length;
    return 0;
  },
  axe: (t) => {
    const j = parseJsonLoose(t);
    const runs = Array.isArray(j) ? j : j ? [j] : [];
    return runs.reduce((n, r) => n + (r.violations?.length ?? 0), 0);
  },
  "perf-js": () => Math.max(0, ...shotMetrics().map((m) => m.jsKb ?? 0)),
  "perf-lcp": () => Math.max(0, ...shotMetrics().map((m) => m.lcpMs ?? 0)),
  "perf-cls": () => Math.max(0, ...shotMetrics().map((m) => m.cls ?? 0)),
  lines: (t) => t.split("\n").filter((l) => l.trim()).length,
  number: (t) => Number((t.match(/-?\d+(\.\d+)?/g) ?? ["0"]).at(-1)),
};
function shotMetrics() {
  return readJson(p(".harness", "shots", "metrics.json"), []);
}
function cmdCount(args) {
  const [kind, file] = args;
  const fn = COUNTERS[kind];
  if (!fn) die(`usage: harness count <${Object.keys(COUNTERS).join("|")}> [file]`);
  console.log(fn(readInput(file)));
}

// ---------------------------------------------------------------------------------------------
// Ratchet: numbers that may only get better (.harness/ratchet.json)

function runMetric(cmd) {
  const r = spawnSync("bash", ["-c", cmd], { cwd: ROOT, encoding: "utf8", env: process.env, maxBuffer: 256 * 1024 * 1024 });
  const nums = (r.stdout ?? "").match(/-?\d+(\.\d+)?/g);
  if (!nums) return { error: `no number in the output of: ${cmd}\n${(r.stderr ?? "").slice(-800)}` };
  return { value: Number(nums.at(-1)) };
}

function cmdRatchet(args) {
  const [sub = "check"] = args;
  const FILE = p(".harness", "ratchet.json");
  const base = readJson(FILE, {});
  const metrics = project().ratchet ?? [];
  if (sub === "show") {
    for (const m of metrics) console.log(`${m.name.padEnd(24)} ${String(base[m.name]?.value ?? "-").padEnd(10)} (${m.better} is better)`);
    return;
  }
  if (sub === "loosen") {
    const name = args[1];
    const reason = flag(args, "--reason");
    const m = metrics.find((x) => x.name === name);
    if (!m || !reason) die('usage: harness ratchet loosen <name> --reason "<why this is acceptable>"');
    const r = runMetric(m.cmd);
    if (r.error) die(r.error, 1);
    const old = base[name]?.value;
    base[name] = { value: r.value, at: today() };
    writeJson(FILE, base);
    appendFileSync(p("specs", "DECISIONS.md"), `\n## ${today()} — ratchet "${name}" loosened ${old} → ${r.value}\n${reason}\n`);
    console.log(`${name}: baseline ${old} → ${r.value} (recorded in specs/DECISIONS.md)`);
    return;
  }
  if (sub !== "check") die("usage: harness ratchet check [--fast] | show | loosen <name> --reason …");
  const fastOnly = has(args, "--fast");
  let failed = 0;
  for (const m of metrics) {
    if (fastOnly && !m.fast) continue;
    const r = runMetric(m.cmd);
    if (r.error) {
      console.log(`RATCHET ERROR ${m.name}: ${r.error}`);
      failed++;
      continue;
    }
    const prev = base[m.name]?.value;
    const tol = m.tolerance ?? 0;
    if (prev === undefined) {
      base[m.name] = { value: r.value, at: today() };
      console.log(`ratchet ${m.name}: baseline set to ${r.value}`);
      continue;
    }
    const worse = m.better === "higher" ? r.value < prev - tol : r.value > prev + tol;
    const better = m.better === "higher" ? r.value > prev : r.value < prev;
    if (worse) {
      console.log(`RATCHET FAIL ${m.name}: ${r.value} is worse than the baseline ${prev} (${m.better} is better). Fix it; loosening needs: harness ratchet loosen ${m.name} --reason "…"`);
      failed++;
    } else if (better) {
      base[m.name] = { value: r.value, at: today() };
      console.log(`ratchet ${m.name}: improved ${prev} → ${r.value} (new baseline)`);
    } else console.log(`ratchet ${m.name}: ${r.value} ok`);
  }
  if (budgetsFailed()) failed++;
  writeJson(FILE, base);
  if (failed) process.exit(1);
}

// Absolute budgets from ops/project.json screens.budgets against the last `harness shots --metrics`.
function budgetsFailed() {
  const budgets = project().screens?.budgets;
  const metrics = shotMetrics();
  if (!budgets || !metrics.length) return false;
  let bad = false;
  for (const m of metrics) {
    for (const [key, limit] of [["lcpMs", budgets.lcpMs], ["cls", budgets.cls], ["jsKb", budgets.jsKb]]) {
      if (limit !== undefined && m[key] !== undefined && m[key] > limit) {
        console.log(`BUDGET FAIL ${m.route} ${key} ${m[key]} > ${limit}`);
        bad = true;
      }
    }
  }
  return bad;
}

// ---------------------------------------------------------------------------------------------
// Credentials and project secrets (never printed)

const SERVICE_CREDS = {
  vercel: [["VERCEL_TOKEN", "vercel.com/account/tokens → Create (scope: your team). Optional if `vercel login` works."]],
  supabase: [["SUPABASE_ACCESS_TOKEN", "supabase.com/dashboard/account/tokens → Generate new token"]],
  neon: [["NEON_API_KEY", "console.neon.tech → Account settings → API keys → Create"]],
  upstash: [
    ["UPSTASH_EMAIL", "the email of your Upstash account"],
    ["UPSTASH_API_KEY", "console.upstash.com → Account → Management API → Create API key"],
  ],
  cloudflare: [
    ["CLOUDFLARE_API_TOKEN", "dash.cloudflare.com → My Profile → API Tokens → Create Token (template \"Create Additional Tokens\", or a custom token with Zone DNS Edit, Zone Read, R2 Edit, Turnstile Edit, Email Routing Edit)"],
    ["CLOUDFLARE_ACCOUNT_ID", "dash.cloudflare.com → any domain → Overview → right column \"Account ID\""],
  ],
  resend: [["RESEND_API_KEY", "resend.com/api-keys → Create API key → Full access"]],
  prelude: [["PRELUDE_API_KEY", "app.prelude.so → API keys (and unblock the countries you serve)"]],
  sentry: [
    ["SENTRY_AUTH_TOKEN", "sentry.io → Settings → Auth Tokens → Create (scopes: project:write, org:read)"],
    ["SENTRY_ORG", "the slug of your Sentry organisation (in its URL)"],
  ],
};
const SERVICE_ALIAS = { "cloudflare-dns": "cloudflare", r2: "cloudflare", turnstile: "cloudflare", "email-routing": "cloudflare" };

function parseEnvFile(file) {
  const out = {};
  for (const line of read(file).split("\n")) {
    const m = line.match(/^\s*([A-Z][A-Z0-9_]*)\s*=\s*(.*)\s*$/);
    if (!m) continue;
    let v = m[2];
    if ((v.startsWith('"') && v.endsWith('"')) || (v.startsWith("'") && v.endsWith("'"))) v = v.slice(1, -1);
    if (v) out[m[1]] = v;
  }
  return out;
}
const secretsFile = () => join(HARNESS_HOME, `${project().slug || "project"}.env`);
const allSecrets = () => ({ ...parseEnvFile(CREDENTIALS), ...parseEnvFile(secretsFile()) });

function storeSecret(name, value) {
  mkdirSync(HARNESS_HOME, { recursive: true, mode: 0o700 });
  const file = secretsFile();
  const lines = read(file).split("\n").filter((l) => l && !l.startsWith(`${name}=`));
  lines.push(`${name}=${value}`);
  writeFileSync(file, `${lines.join("\n")}\n`, { mode: 0o600 });
}

function neededCreds() {
  const out = [];
  for (const s of project().services ?? []) {
    const key = SERVICE_ALIAS[s] ?? s;
    for (const c of SERVICE_CREDS[key] ?? []) if (!out.some((o) => o[0] === c[0])) out.push([...c, key]);
  }
  return out;
}

function cmdCreds(args) {
  const [sub = "check", ...names] = args;
  if (sub === "path") return console.log(`${CREDENTIALS}\n${secretsFile()}`);
  const have = allSecrets();
  if (sub === "has") {
    if (!names.length) die("usage: harness creds has NAME…");
    process.exit(names.every((n) => have[n]) ? 0 : 1);
  }
  if (sub === "list") {
    for (const n of Object.keys(have).sort()) console.log(n);
    return;
  }
  if (sub !== "check") die("usage: harness creds check [NAME…] | has NAME… | list | path");
  const wanted = names.length ? names.map((n) => [n, "", ""]) : neededCreds();
  const missing = wanted.filter(([n]) => !have[n]);
  for (const [n] of wanted) console.log(`${have[n] ? "set    " : "MISSING"} ${n}`);
  if (missing.length) {
    console.log(`\nAdd the missing ones to ${CREDENTIALS} as NAME=value (one per line). Never paste them in the chat.`);
    for (const [n, how] of missing) if (how) console.log(`  ${n}: ${how}`);
    process.exit(1);
  }
}

// harness run --creds A,B [--all-secrets] -- command args…
function cmdRun(args) {
  const sep = args.indexOf("--");
  if (sep === -1) die("usage: harness run --creds NAME,NAME -- command args…");
  const names = (flag(args.slice(0, sep), "--creds") ?? "").split(",").filter(Boolean);
  const cmd = args.slice(sep + 1);
  if (!cmd.length) die("nothing to run");
  if (UNATTENDED && isRemoteChange(cmd.join(" "))) die("Unattended run: remote changes are not allowed here. Put it in HUMAN_TODO.md or the launch loop.", 3);
  const have = allSecrets();
  const env = { ...process.env };
  for (const n of names) {
    if (!have[n]) die(`${n} is not set. harness creds check ${n}`);
    env[n] = have[n];
  }
  const r = spawnSync(cmd[0], cmd.slice(1), { cwd: process.cwd(), env, stdio: ["inherit", "pipe", "pipe"], encoding: "utf8" });
  const values = names.map((n) => have[n]);
  process.stdout.write(redactValues(r.stdout ?? "", values));
  process.stderr.write(redactValues(r.stderr ?? "", values));
  process.exit(r.status ?? 1);
}

function redactValues(text, values) {
  let out = text;
  for (const v of values) if (v && v.length >= 6) out = out.split(v).join("[secret]");
  return out;
}

// Commands that change something outside this computer.
function isRemoteChange(cmd) {
  return [
    /\bgit\s+push\b/,
    /\bvercel\b(?!\s+(env\s+ls|ls|list|inspect|logs|whoami|project\s+ls|domains\s+(ls|inspect|check|price)|--version|-v\b|help))/,
    /\bsupabase\s+(db\s+push|link|projects\s+create|secrets\s+set)\b/,
    /\bwrangler\s+(deploy|r2|d1|kv|secret)\b/,
    /\bgh\s+(repo\s+create|secret|release|workflow\s+run|pr\s+merge)\b/,
    /\beas\s+(build|submit|update)\b/,
    /\bnpm\s+publish\b/,
    /\bterraform\s+apply\b/,
  ].some((r) => r.test(cmd));
}

// ---------------------------------------------------------------------------------------------
// harness api <service> <METHOD> <path> [--body file] [--save NAME=path] [--query k=v]…

const APIS = {
  vercel: { base: "https://api.vercel.com", auth: (s) => s.VERCEL_TOKEN && `Bearer ${s.VERCEL_TOKEN}`, need: "VERCEL_TOKEN" },
  supabase: { base: "https://api.supabase.com", auth: (s) => s.SUPABASE_ACCESS_TOKEN && `Bearer ${s.SUPABASE_ACCESS_TOKEN}`, need: "SUPABASE_ACCESS_TOKEN" },
  cloudflare: { base: "https://api.cloudflare.com/client/v4", auth: (s) => s.CLOUDFLARE_API_TOKEN && `Bearer ${s.CLOUDFLARE_API_TOKEN}`, need: "CLOUDFLARE_API_TOKEN" },
  resend: { base: "https://api.resend.com", auth: (s) => s.RESEND_API_KEY && `Bearer ${s.RESEND_API_KEY}`, need: "RESEND_API_KEY" },
  neon: { base: "https://console.neon.tech/api/v2", auth: (s) => s.NEON_API_KEY && `Bearer ${s.NEON_API_KEY}`, need: "NEON_API_KEY" },
  upstash: {
    base: "https://api.upstash.com/v2",
    auth: (s) => s.UPSTASH_EMAIL && s.UPSTASH_API_KEY && `Basic ${Buffer.from(`${s.UPSTASH_EMAIL}:${s.UPSTASH_API_KEY}`).toString("base64")}`,
    need: "UPSTASH_EMAIL and UPSTASH_API_KEY",
  },
  prelude: { base: "https://api.prelude.dev/v2", auth: (s) => s.PRELUDE_API_KEY && `Bearer ${s.PRELUDE_API_KEY}`, need: "PRELUDE_API_KEY" },
  sentry: { base: "https://sentry.io/api/0", auth: (s) => s.SENTRY_AUTH_TOKEN && `Bearer ${s.SENTRY_AUTH_TOKEN}`, need: "SENTRY_AUTH_TOKEN" },
  github: { base: "https://api.github.com", auth: (s) => s.GITHUB_TOKEN && `Bearer ${s.GITHUB_TOKEN}`, need: "GITHUB_TOKEN (or use the gh CLI)" },
};
const SECRETISH = /(secret|token|password|passwd|api_?key|private|dsn|connection_?string|database_?url|uri$|credential)/i;

function redactJson(value, secrets) {
  if (Array.isArray(value)) return value.map((v) => redactJson(v, secrets));
  if (value && typeof value === "object") {
    const out = {};
    for (const [k, v] of Object.entries(value))
      out[k] = typeof v === "string" && SECRETISH.test(k) && v.length > 8 ? "[redacted]" : redactJson(v, secrets);
    return out;
  }
  if (typeof value === "string") return redactValues(value, secrets);
  return value;
}
const getPath = (obj, path) => path.split(".").reduce((o, k) => (o == null ? undefined : o[/^\d+$/.test(k) ? Number(k) : k]), obj);

async function cmdApi(args) {
  const [service, methodRaw, path] = args;
  const api = APIS[service];
  if (!api || !methodRaw || !path) die(`usage: harness api <${Object.keys(APIS).join("|")}> <GET|POST|PATCH|PUT|DELETE> <path> [--body file] [--query k=v] [--header k:v] [--save NAME=json.path] [--confirmed for DELETE]`);
  const method = methodRaw.toUpperCase();
  if (UNATTENDED && method !== "GET") die("Unattended run: only GET is allowed. Put the change in HUMAN_TODO.md or run it from the launch loop.", 3);
  if (method === "DELETE" && !has(args, "--confirmed"))
    die("DELETE removes something outside this computer. Ask the owner, then repeat the command with --confirmed.", 3);
  const secrets = allSecrets();
  const auth = api.auth(secrets);
  if (!auth) die(`${api.need} is not set. harness creds check`);
  const base = process.env[`HARNESS_API_BASE_${service.toUpperCase()}`] || api.base;
  // $NAME in the path (account ids, org slugs) is filled in from the credentials file too.
  const fullPath = path.replace(/\$([A-Z][A-Z0-9_]+)/g, (m, n) => (secrets[n] !== undefined ? encodeURIComponent(secrets[n]) : m));
  const url = new URL(base.replace(/\/$/, "") + (fullPath.startsWith("/") ? fullPath : `/${fullPath}`));
  for (let i = 0; i < args.length; i++) if (args[i] === "--query") {
    const [k, ...v] = args[i + 1].split("=");
    url.searchParams.set(k, v.join("="));
  }
  if (service === "vercel" && secrets.VERCEL_TEAM_ID && !url.searchParams.has("teamId")) url.searchParams.set("teamId", secrets.VERCEL_TEAM_ID);
  let body;
  const bodyFile = flag(args, "--body");
  if (bodyFile) {
    // $NAME in the body is replaced by a credential or project secret, so secrets never sit in files.
    body = read(bodyFile).replace(/\$([A-Z][A-Z0-9_]+)/g, (m, n) => (secrets[n] !== undefined ? secrets[n] : m));
  }
  const headers = { Authorization: auth, "Content-Type": "application/json", Accept: "application/json" };
  for (let i = 0; i < args.length; i++) if (args[i] === "--header") {
    const [k, ...v] = args[i + 1].split(":");
    headers[k.trim()] = v.join(":").trim();
  }
  const res = await fetch(url, { method, headers, body });
  const text = await res.text();
  let data;
  try {
    data = JSON.parse(text);
  } catch {
    data = text;
  }
  const saves = [];
  for (let i = 0; i < args.length; i++) if (args[i] === "--save") saves.push(args[i + 1]);
  const values = Object.values(secrets);
  for (const s of saves) {
    const [name, jpath] = s.split("=");
    const v = typeof data === "object" ? getPath(data, jpath) : undefined;
    if (v === undefined || v === null) console.error(`--save ${name}: nothing at "${jpath}" in the answer`);
    else {
      storeSecret(name, String(v));
      values.push(String(v));
      console.error(`saved ${name} to the project secrets file (not shown)`);
    }
  }
  const shown = typeof data === "object" ? JSON.stringify(redactJson(data, values), null, 2) : redactValues(String(data), values);
  console.log(`HTTP ${res.status}`);
  console.log(shown.length > 20000 ? `${shown.slice(0, 20000)}\n… (cut at 20 000 characters)` : shown);
  if (!res.ok) process.exit(1);
}

// ---------------------------------------------------------------------------------------------
// Project secrets and Vercel environment variables

function cmdSecret(args) {
  const [sub, name] = args;
  if (sub === "gen") {
    if (!name) die("usage: harness secret gen NAME [--bytes 32] [--format hex|base64url]");
    if (allSecrets()[name] && !has(args, "--force")) return console.log(`${name} already exists (use --force to replace it).`);
    const bytes = Number(flag(args, "--bytes") ?? 32);
    const value = randomBytes(bytes).toString(flag(args, "--format") === "base64url" ? "base64url" : "hex");
    storeSecret(name, value);
    return console.log(`${name} generated and stored in the project secrets file (not shown).`);
  }
  if (sub === "has") process.exit(name && allSecrets()[name] ? 0 : 1);
  if (sub === "sha256") {
    // harness secret sha256 NEW FROM: NEW = hex sha256 of FROM (Cloudflare R2: secret key = sha256(token value))
    const from = args[2];
    const v = allSecrets()[from];
    if (!name || !v) die("usage: harness secret sha256 NEW_NAME FROM_NAME (FROM_NAME must exist)");
    storeSecret(name, createHash("sha256").update(v).digest("hex"));
    return console.log(`${name} stored (sha256 of ${from}, not shown).`);
  }
  die("usage: harness secret gen NAME | has NAME | sha256 NEW FROM");
}

function vercelArgs() {
  const scope = project().vercelScope;
  return scope ? ["--scope", scope] : [];
}
function vercelEnv() {
  const s = allSecrets();
  return { ...process.env, ...(s.VERCEL_TOKEN ? { VERCEL_TOKEN: s.VERCEL_TOKEN } : {}) };
}

function cmdEnv(args) {
  const [sub, name] = args;
  const spec = readJson(p("ops", "env.json"), []);
  const services = new Set(project().services ?? []);
  const applies = (v) => !v.when || !v.when.startsWith("service:") || services.has(v.when.slice(8));
  if (sub === "plan" || sub === "check") {
    const target = (sub === "check" ? args[1] : undefined) ?? "production";
    const r = spawnSync("vercel", ["env", "ls", target, ...vercelArgs()], { cwd: ROOT, encoding: "utf8", env: vercelEnv() });
    if (r.status !== 0) die(`vercel env ls failed: ${(r.stderr ?? "").slice(-500)}`, 1);
    const listed = r.stdout ?? "";
    let missing = 0;
    for (const v of spec.filter(applies)) {
      const set = new RegExp(`(^|\\s)${v.name}(\\s|$)`, "m").test(listed);
      if (!set && !v.optional) missing++;
      if (sub === "plan") console.log(`${set ? "set    " : v.optional ? "unset  " : "MISSING"} ${v.name.padEnd(34)} ${v.source.padEnd(11)} step ${v.step.padEnd(12)} ${v.note ?? ""}`);
    }
    if (sub === "check" && missing) {
      console.log(`${missing} required variable${missing > 1 ? "s" : ""} missing on ${target}. harness env plan`);
      process.exit(1);
    }
    return;
  }
  if (sub === "set") {
    if (!name) die("usage: harness env set NAME (--from-credentials|--from-secret|--generate|--value-stdin) [--env production,preview] [--sensitive]");
    if (UNATTENDED) die("Unattended run: environment variables are not changed here.", 3);
    let value;
    const secrets = allSecrets();
    if (has(args, "--from-credentials") || has(args, "--from-secret")) {
      value = secrets[flag(args, "--as") ?? name];
      if (!value) die(`${flag(args, "--as") ?? name} is not in the credentials or project secrets file. harness creds check ${name}`);
    } else if (has(args, "--generate")) {
      value = secrets[name] ?? randomBytes(32).toString("hex");
      storeSecret(name, value);
    } else if (has(args, "--value-stdin")) value = readFileSync(0, "utf8").replace(/\n$/, "");
    else die("say where the value comes from: --from-credentials, --from-secret, --generate or --value-stdin");
    const envs = (flag(args, "--env") ?? "production,preview").split(",");
    for (const e of envs) {
      spawnSync("vercel", ["env", "rm", name, e, "--yes", ...vercelArgs()], { cwd: ROOT, env: vercelEnv(), encoding: "utf8" });
      const extra = has(args, "--sensitive") ? ["--sensitive"] : [];
      const r = spawnSync("vercel", ["env", "add", name, e, ...extra, ...vercelArgs()], { cwd: ROOT, input: value, env: vercelEnv(), encoding: "utf8" });
      if (r.status !== 0) die(`vercel env add ${name} ${e} failed: ${redactValues((r.stderr ?? "").slice(-500), [value])}`, 1);
      console.log(`${name} set on ${e} (value not shown). It takes effect on the next deployment.`);
    }
    return;
  }
  die("usage: harness env plan | check [production] | set NAME …");
}

// ---------------------------------------------------------------------------------------------
// Changes (changes/<id>/ …, archived into changes/archive/<date>-<id>)

function cmdChange(args) {
  const [sub, id] = args;
  const dir = id ? p("changes", id) : "";
  if (sub === "new") {
    if (!id || !/^[a-z0-9][a-z0-9-]{1,60}$/.test(id)) die("usage: harness change new <id> (lowercase-words-with-dashes)");
    if (existsSync(dir)) die(`changes/${id} already exists`);
    cpSync(p("changes", "_template"), dir, { recursive: true });
    rmSync(join(dir, "REVIEW.md"), { force: true }); // written by the loop when the change is done
    for (const f of ["proposal.md", "design.md", "tasks.md"]) {
      const file = join(dir, f);
      if (existsSync(file)) writeFileSync(file, read(file).replaceAll("<id>", id).replaceAll("<date>", today()));
    }
    return console.log(`changes/${id} created: proposal.md, design.md, tasks.md, specs/`);
  }
  if (sub === "list") {
    if (!existsSync(p("changes"))) return;
    for (const d of readdirSync(p("changes"))) {
      if (d === "_template" || d === "archive" || !statSync(p("changes", d)).isDirectory()) continue;
      const list = checklist(p("changes", d, "tasks.md"));
      const review = existsSync(p("changes", d, "REVIEW.md")) ? (approved(d) ? "approved" : "waiting for your review") : "in progress";
      console.log(`${d.padEnd(32)} ${list.done}/${list.done + list.open.length} tasks  ${review}`);
    }
    return;
  }
  if (sub === "archive") {
    if (!id || !existsSync(dir)) die("usage: harness change archive <id>");
    const list = checklist(join(dir, "tasks.md"));
    if (list.open.length) die(`changes/${id} still has ${list.open.length} open task(s).`, 1);
    if (!approved(id)) die(`changes/${id}/REVIEW.md has no "Approved: <date>" line yet. The owner approves first.`, 1);
    if (!/^- \[x\] specs merged/im.test(read(join(dir, "REVIEW.md")))) die(`Tick "- [x] specs merged" in changes/${id}/REVIEW.md after merging the delta specs into specs/.`, 1);
    mkdirSync(p("changes", "archive"), { recursive: true });
    const target = p("changes", "archive", `${today()}-${id}`);
    renameSync(dir, target);
    return console.log(`archived to ${relative(ROOT, target)}`);
  }
  die("usage: harness change new <id> | list | archive <id>");
}
const approved = (id) => /^Approved:\s*\S+/m.test(read(p("changes", id, "REVIEW.md")));

// ---------------------------------------------------------------------------------------------
// Background loops: start .harness/loop.sh detached, so Dren never has to open a terminal.

const BG = () => p(".loop", "bg.json");
const alive = (pid) => {
  try {
    process.kill(pid, 0);
  } catch {
    return false;
  }
  // an exited process nobody has reaped yet still answers kill(0): ask ps for its state
  const stat = (spawnSync("ps", ["-o", "stat=", "-p", String(pid)], { encoding: "utf8" }).stdout ?? "").trim();
  return stat !== "" && !stat.startsWith("Z");
};

function cmdBg(args) {
  const [sub = "status"] = args;
  const rec = readJson(BG(), null);
  if (sub === "start") {
    const loopArgs = args.slice(1).filter((a) => !a.startsWith("--"));
    if (!loopArgs.length) die("usage: harness bg start <build|change <id>|launch|maintain|polish|plan> [max]");
    if (rec && alive(rec.pid)) die(`A loop is already running in the background: ${rec.mode} (pid ${rec.pid}, since ${rec.started}). harness bg status | harness bg stop`, 1);
    mkdirSync(p(".loop", "logs"), { recursive: true });
    rmSync(p(".loop", "PAUSE"), { force: true });
    const log = p(".loop", `bg-${loopArgs.join("-")}.log`);
    const out = openSync(log, "a");
    const child = spawn("bash", [p(".harness", "loop.sh"), ...loopArgs], { cwd: ROOT, detached: true, stdio: ["ignore", out, out], env: process.env });
    child.unref();
    const info = { pid: child.pid, mode: loopArgs.join(" "), started: new Date().toISOString().slice(0, 16).replace("T", " "), log: relative(ROOT, log) };
    writeJson(BG(), info);
    console.log(`Started in the background: ${info.mode} (pid ${info.pid}). Log: ${info.log}. Stop with: harness bg stop`);
    return;
  }
  if (sub === "status") {
    if (!rec) return console.log("No background loop has run here.");
    const running = alive(rec.pid);
    const tail = read(p(rec.log)).trim().split("\n").slice(-4).join("\n");
    console.log(`${running ? "RUNNING" : "FINISHED"}: ${rec.mode} (pid ${rec.pid}, started ${rec.started})`);
    const [m, cid] = rec.mode.split(" ");
    if (running && !["plan"].includes(m)) {
      const next = loopNext(m, /^[a-z0-9-]+$/.test(cid ?? "") && m === "change" ? cid : undefined);
      if (next) console.log(`Working on: ${next}`);
    }
    if (tail) console.log(`Last lines of ${rec.log}:\n${tail}`);
    if (!running) rmSync(BG(), { force: true });
    return;
  }
  if (sub === "stop") {
    if (!rec || !alive(rec.pid)) {
      rmSync(BG(), { force: true });
      return console.log("Nothing is running in the background.");
    }
    if (has(args, "--now")) {
      try { process.kill(-rec.pid, "SIGTERM"); } catch { try { process.kill(rec.pid, "SIGTERM"); } catch {} }
      rmSync(BG(), { force: true });
      return console.log(`Stopped ${rec.mode} now (the current run was cut off; uncommitted work may be left in git status).`);
    }
    mkdirSync(p(".loop"), { recursive: true });
    writeFileSync(p(".loop", "PAUSE"), `${new Date().toISOString()}\n`);
    return console.log(`${rec.mode} stops after the current run (a few minutes). harness bg stop --now to cut it off.`);
  }
  // shorthand: harness bg build | harness bg change <id> | …
  if (["plan", "build", "change", "launch", "maintain", "polish"].includes(sub)) return cmdBg(["start", ...args]);
  die("usage: harness bg <build|change <id>|launch|maintain|polish|plan> | bg status | bg stop [--now]");
}

// ---------------------------------------------------------------------------------------------
// Status (for the session-start hook) and maintenance reminder

const STATE = () => p(".harness", "state.json");
function daysSince(date) {
  if (!date) return Infinity;
  return Math.floor((Date.now() - new Date(date).getTime()) / 86400000);
}
function cmdMaintenance(args) {
  const [sub = "due"] = args;
  const st = readJson(STATE(), {});
  if (sub === "done" || sub === "polished") {
    st[sub === "done" ? "lastMaintenance" : "lastPolish"] = today();
    writeJson(STATE(), st);
    return console.log(`${sub === "done" ? "Maintenance" : "Polish"} recorded for ${today()}.`);
  }
  if (sub === "due") {
    const every = project().maintenanceDays ?? 30;
    const d = daysSince(st.lastMaintenance ?? st.installed);
    if (d >= every) {
      console.log(`Maintenance is due: ${d === Infinity ? "never done" : `last one ${d} days ago`}. Run it yourself when you have an hour: ./.harness/loop.sh maintain (and ./.harness/loop.sh polish for a design sweep).`);
      process.exit(0);
    }
    process.exit(1);
  }
  die("usage: harness maintenance due | done | polished");
}

function cmdStatus() {
  const c = project();
  const out = [];
  out.push(`Project: ${c.name ?? "(not named yet)"}${c.domain ? ` (${c.domain})` : ""}, preset ${c.preset ?? "-"}.`);
  const filled = spawnSync(process.execPath, [process.argv[1], "check-filled", "--quiet"], { cwd: ROOT, env: { ...process.env, HARNESS_ROOT: ROOT } });
  if (filled.status !== 0) out.push("The harness is NOT filled in yet ({{FILL}} markers left): run /kickoff before building anything.");
  const bgRec = readJson(p(".loop", "bg.json"), null);
  if (bgRec) out.push(alive(bgRec.pid) ? `Background loop RUNNING: ${bgRec.mode} since ${bgRec.started} (harness bg status).` : `Background loop FINISHED: ${bgRec.mode} — read its result with harness bg status and tell the owner.`);
  const active = read(p(".loop", "active")).trim();
  if (active) out.push(`Supervised loop ON: ${active}. Next: ${loopNext(...active.split(" ")) || "done"}`);
  if (existsSync(p(".loop", "COMPLETE"))) out.push("The first build is COMPLETE (.loop/COMPLETE). New work goes through /change.");
  const plan = checklist(p("PLAN.md"));
  if (plan.exists && !existsSync(p(".loop", "COMPLETE"))) out.push(`Build plan: ${plan.done} done, ${plan.open.length} open, ${plan.blocked.length} blocked.`);
  if (existsSync(p("changes"))) {
    for (const d of readdirSync(p("changes"))) {
      if (["_template", "archive"].includes(d) || !statSync(p("changes", d)).isDirectory()) continue;
      const l = checklist(p("changes", d, "tasks.md"));
      const r = existsSync(p("changes", d, "REVIEW.md")) ? (approved(d) ? "approved, archive it" : "READY FOR YOUR REVIEW") : `${l.done}/${l.done + l.open.length} tasks`;
      out.push(`Change in progress: ${d} (${r}).`);
    }
  }
  const human = checklist(p("HUMAN_TODO.md"));
  if (human.open.length) {
    out.push(`For the owner (HUMAN_TODO.md, ${human.open.length} open) — tell them first:`);
    for (const h of human.open.slice(0, 5)) out.push(`  - ${h}`);
  }
  const q = read(p("QUESTIONS.md")).split("## Answered")[0].match(/^### Q\d+/gm) ?? [];
  if (q.length) out.push(`Open questions for the owner in QUESTIONS.md: ${q.length}.`);
  const blocked = [...plan.blocked];
  if (blocked.length) out.push(`Blocked tasks: ${blocked.slice(0, 3).join(" | ")}`);
  if (existsSync(p("ops", "launch", ".active"))) out.push("The launch loop is ON: harness launch next");
  const every = c.maintenanceDays ?? 30;
  const st = readJson(STATE(), {});
  const d = daysSince(st.lastMaintenance ?? st.installed);
  if (d >= every) out.push(`Reminder for the owner: maintenance is due (${d === Infinity ? "never done" : `${d} days since the last one`}). It runs only when they start it: ./.harness/loop.sh maintain`);
  console.log(out.join("\n"));
}

// ---------------------------------------------------------------------------------------------
// Doctor

function which(cmd) {
  return spawnSync("bash", ["-c", `command -v ${cmd}`], { encoding: "utf8" }).status === 0;
}
function cmdDoctor() {
  const c = project();
  let bad = 0;
  const line = (ok, text) => {
    console.log(`${ok ? "ok     " : "MISSING"} ${text}`);
    if (!ok) bad++;
  };
  for (const tool of ["git", "node", "claude", "gh"]) line(which(tool), tool);
  const pm = c.packageManager ?? "pnpm";
  line(which(pm), pm);
  const svc = new Set((c.services ?? []).map((s) => SERVICE_ALIAS[s] ?? s));
  if (svc.has("vercel")) line(which("vercel"), "vercel CLI (npm i -g vercel)");
  if (svc.has("supabase") || (c.preset ?? "").includes("dren")) line(which("supabase") || existsSync(p("node_modules", ".bin", "supabase")), "supabase CLI (dev dependency or brew install supabase/tap/supabase)");
  if ((c.preset ?? "").includes("dren")) line(which("docker"), "docker (local Supabase)");
  if (which("gh")) line(spawnSync("gh", ["auth", "status"], { encoding: "utf8" }).status === 0, "gh is signed in (gh auth login)");
  const have = allSecrets();
  for (const [n, how] of neededCreds()) line(Boolean(have[n]), `${n} in ${CREDENTIALS}${have[n] ? "" : ` — ${how}`}`);
  const skillThere = (n) => existsSync(join(homedir(), ".claude", "skills", n)) || existsSync(p(".claude", "skills", n));
  for (const n of ["impeccable", "web-design-guidelines", "archify", "loopy"]) line(skillThere(n), `${n} skill (harness-template/install.sh global installs it)`);
  if (which("claude")) {
    const plugins = spawnSync("claude", ["plugin", "list"], { encoding: "utf8", timeout: 20000 }).stdout ?? "";
    for (const n of ["caveman", "i-have-adhd", "visual-explainer", "understand-anything"])
      console.log(`${plugins.includes(n) ? "ok     " : "missing"} ${n} plugin${plugins.includes(n) ? "" : " (optional; install.sh global installs it)"}`);
  }
  console.log(bad ? `\n${bad} thing${bad > 1 ? "s" : ""} to fix.` : "\nEverything needed is here.");
  if (bad) process.exit(1);
}

// ---------------------------------------------------------------------------------------------

const HELP = `harness — the project's loop toolbox

  status                         short summary (used by the session-start hook)
  check-filled [--quiet]         exit 1 while {{FILL}} markers are left
  loop next|done|count <mode> [id]   mode: plan | build | change <id> | launch | maintain | polish
  loop start <mode> [id] | stop | active     supervised loop for the Stop hook
  launch [status|next|human|done|wait|skip|block|reopen|start|pause] <id> [--note …]
  ratchet check [--fast] | show | loosen <name> --reason "…"
  count <eslint|knip|depcruise|jscpd|impeccable|axe|perf-js|perf-lcp|perf-cls|lines|number> [file]
  creds check [NAME…] | has NAME… | list | path
  run --creds A,B -- command…     run with credentials in the environment, output redacted
  api <service> <METHOD> <path> [--body file] [--query k=v] [--header k:v] [--save NAME=json.path] [--confirmed]
  secret gen NAME [--bytes 32] [--format hex|base64url] | has NAME | sha256 NEW FROM
  env plan | check [production] | set NAME (--from-credentials|--from-secret|--generate|--value-stdin) [--env production,preview] [--sensitive]
  change new <id> | list | archive <id>
  shots [--scope name] [--metrics] [--routes a,b]   screenshots + lab metrics (needs Playwright)
  bg <build|change <id>|launch|maintain|polish> | bg status | bg stop [--now]   loops in the background
  maintenance due | done | polished
  doctor`;

const [command, ...rest] = process.argv.slice(2);
const commands = {
  status: cmdStatus,
  "check-filled": cmdCheckFilled,
  loop: cmdLoop,
  launch: cmdLaunch,
  ratchet: cmdRatchet,
  count: cmdCount,
  creds: cmdCreds,
  run: cmdRun,
  api: cmdApi,
  secret: cmdSecret,
  env: cmdEnv,
  change: cmdChange,
  maintenance: cmdMaintenance,
  bg: cmdBg,
  doctor: cmdDoctor,
  shots: (args) => {
    const r = spawnSync(process.execPath, [join(dirname(process.argv[1]), "shots.mjs"), ...args], { cwd: ROOT, stdio: "inherit", env: { ...process.env, HARNESS_ROOT: ROOT } });
    process.exit(r.status ?? 1);
  },
  help: () => console.log(HELP),
};
if (!command || !commands[command]) {
  console.log(HELP);
  process.exit(command ? 2 : 0);
}
await commands[command](rest);

