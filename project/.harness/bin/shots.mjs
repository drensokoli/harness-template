#!/usr/bin/env node
// harness shots: screenshots of the screens listed in ops/project.json (screens.routes) at every
// viewport, theme and locale, plus lab metrics (LCP, CLS, JS kB) and a board for the owner.
//
//   harness shots [--scope <name>] [--routes home,search] [--metrics] [--no-start]
//
// Output: .harness/shots/<scope>/*.png, .harness/shots/<scope>/index.html (the board),
//         .harness/shots/metrics.json (with --metrics; read by the ratchet and the budgets).
// Uses the project's own Playwright (`playwright` or `@playwright/test` in devDependencies).
import { spawn } from "node:child_process";
import { existsSync, mkdirSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { createRequire } from "node:module";
import { join } from "node:path";

const ROOT = process.env.HARNESS_ROOT || process.cwd();
const args = process.argv.slice(2);
const opt = (n) => (args.includes(n) ? args[args.indexOf(n) + 1] : undefined);
const project = JSON.parse(readFileSync(join(ROOT, "ops", "project.json"), "utf8"));
const cfg = project.screens ?? {};
if (!cfg.routes?.length) {
  console.error("No screens.routes in ops/project.json: list the screens to capture first.");
  process.exit(2);
}

const require = createRequire(join(ROOT, "package.json"));
let pw;
for (const name of ["playwright", "@playwright/test"]) {
  try {
    pw = require(name);
    break;
  } catch {}
}
if (!pw?.chromium) {
  console.error("Playwright is not installed in this project. Add it (pnpm add -D @playwright/test && pnpm exec playwright install chromium).");
  process.exit(2);
}

const scope = opt("--scope") ?? "latest";
const only = opt("--routes")?.split(",");
const routes = cfg.routes.filter((r) => !only || only.includes(r.name));
const viewports = cfg.viewports ?? [[390, 844], [1440, 900]];
const themes = cfg.themes ?? ["light", "dark"];
const locales = cfg.locales?.length ? cfg.locales : [null];
const base = (cfg.baseUrl ?? "http://localhost:3000").replace(/\/$/, "");
const outDir = join(ROOT, ".harness", "shots", scope);
rmSync(outDir, { recursive: true, force: true });
mkdirSync(outDir, { recursive: true });

const urlFor = (route, locale) => {
  const path = route.path ?? "/";
  if (!locale || !cfg.localeUrl) return base + path;
  return base + cfg.localeUrl.replace("{locale}", locale).replace("{path}", path === "/" ? "" : path);
};

async function reachable() {
  try {
    const r = await fetch(base, { redirect: "manual" });
    return r.status < 500;
  } catch {
    return false;
  }
}

let server;
if (!(await reachable())) {
  if (args.includes("--no-start") || !cfg.start) {
    console.error(`${base} does not answer. Start the app (${cfg.start ?? "screens.start in ops/project.json"}) and run again.`);
    process.exit(2);
  }
  console.log(`starting: ${cfg.start}`);
  server = spawn("bash", ["-c", cfg.start], { cwd: ROOT, stdio: "ignore", detached: true });
  const until = Date.now() + (cfg.startTimeoutMs ?? 120000);
  while (!(await reachable())) {
    if (Date.now() > until) {
      process.kill(-server.pid);
      console.error(`${base} did not come up within ${(cfg.startTimeoutMs ?? 120000) / 1000} s.`);
      process.exit(2);
    }
    await new Promise((r) => setTimeout(r, 1000));
  }
}

// Playwright's own Chromium first; the installed Google Chrome when that was never downloaded.
let browser;
try {
  browser = await pw.chromium.launch(process.env.HARNESS_CHROME ? { executablePath: process.env.HARNESS_CHROME } : {});
} catch (e) {
  try {
    browser = await pw.chromium.launch({ channel: "chrome" });
  } catch {
    console.error(`No browser for screenshots: ${String(e).split("\n")[0]}\nRun: pnpm exec playwright install chromium`);
    if (server) try { process.kill(-server.pid); } catch {}
    process.exit(2);
  }
}
const shots = [];
const metrics = [];
try {
  for (const route of routes) {
    for (const [li, locale] of locales.entries()) {
      for (const [w, h] of viewports) {
        // Extra locales (long words, other scripts) only in the light theme to keep the board short.
        for (const theme of li === 0 ? themes : [themes[0]]) {
          const ctx = await browser.newContext({ viewport: { width: w, height: h }, colorScheme: theme, deviceScaleFactor: 1, reducedMotion: "reduce" });
          const page = await ctx.newPage();
          if (args.includes("--metrics") && li === 0 && theme === themes[0]) {
            await page.addInitScript(() => {
              window.__lcp = 0;
              window.__cls = 0;
              new PerformanceObserver((l) => { for (const e of l.getEntries()) window.__lcp = e.startTime; }).observe({ type: "largest-contentful-paint", buffered: true });
              new PerformanceObserver((l) => { for (const e of l.getEntries()) if (!e.hadRecentInput) window.__cls += e.value; }).observe({ type: "layout-shift", buffered: true });
            });
          }
          const url = urlFor(route, locale);
          let status = 0;
          try {
            const res = await page.goto(url, { waitUntil: "networkidle", timeout: 45000 });
            status = res?.status() ?? 0;
          } catch (e) {
            status = -1;
            console.error(`${route.name}: ${String(e).split("\n")[0]}`);
          }
          if (route.waitFor) await page.waitForSelector(route.waitFor, { timeout: 10000 }).catch(() => {});
          await page.waitForTimeout(cfg.settleMs ?? 400);
          const file = `${route.name}--${locale ?? "x"}--${w}--${theme}.png`;
          await page.screenshot({ path: join(outDir, file), fullPage: true });
          shots.push({ route: route.name, locale, w, theme, file, status, url });
          if (args.includes("--metrics") && li === 0 && theme === themes[0]) {
            const m = await page.evaluate(() => {
              const js = performance.getEntriesByType("resource").filter((e) => e.initiatorType === "script").reduce((n, e) => n + (e.encodedBodySize || e.transferSize || 0), 0);
              return { lcpMs: Math.round(window.__lcp), cls: Math.round(window.__cls * 1000) / 1000, jsKb: Math.round(js / 1024) };
            });
            metrics.push({ route: route.name, viewport: `${w}x${h}`, ...m });
          }
          await ctx.close();
        }
      }
    }
  }
} finally {
  await browser.close();
  if (server) try { process.kill(-server.pid); } catch {}
}

if (args.includes("--metrics")) writeFileSync(join(ROOT, ".harness", "shots", "metrics.json"), `${JSON.stringify(metrics, null, 2)}\n`);

const esc = (s) => String(s).replace(/[&<>"]/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" })[c]);
const byRoute = new Map();
for (const s of shots) byRoute.set(s.route, [...(byRoute.get(s.route) ?? []), s]);
const html = `<!doctype html><html lang="en"><meta charset="utf-8"><title>Screens: ${esc(scope)}</title>
<style>body{font:15px/1.5 system-ui,sans-serif;margin:24px;color:#1b1b1b;background:#f6f6f4}h1{font-size:20px}h2{font-size:16px;margin:32px 0 8px}
.row{display:flex;gap:16px;overflow-x:auto;padding-bottom:8px;align-items:flex-start}figure{margin:0;background:#fff;border:1px solid #ddd;border-radius:6px;padding:8px}
figure img{display:block;max-height:640px;width:auto}figcaption{font-size:12px;color:#555;margin-top:6px}.bad{color:#b00020}table{border-collapse:collapse}td,th{border:1px solid #ccc;padding:4px 8px;font-size:13px;text-align:left}</style>
<h1>${esc(project.name ?? "Project")}: ${esc(scope)}</h1><p>${shots.length} screenshots, ${new Date().toISOString().slice(0, 16).replace("T", " ")} UTC. Click an image to open it full size.</p>
${metrics.length ? `<table><tr><th>Screen</th><th>LCP ms</th><th>CLS</th><th>JS kB</th></tr>${metrics.map((m) => `<tr><td>${esc(m.route)}</td><td>${m.lcpMs}</td><td>${m.cls}</td><td>${m.jsKb}</td></tr>`).join("")}</table>` : ""}
${[...byRoute].map(([r, list]) => `<h2>${esc(r)} <small>${esc(list[0].url)}</small></h2><div class="row">${list.map((s) => `<figure><a href="${esc(s.file)}"><img src="${esc(s.file)}" alt="${esc(r)}"></a><figcaption>${s.w}px · ${esc(s.theme)} · ${esc(s.locale ?? "")}${s.status >= 400 || s.status < 0 ? ` <span class="bad">HTTP ${s.status}</span>` : ""}</figcaption></figure>`).join("")}</div>`).join("\n")}
</html>`;
writeFileSync(join(outDir, "index.html"), html);
const failed = shots.filter((s) => s.status >= 400 || s.status < 0);
console.log(`${shots.length} screenshots → ${join(".harness", "shots", scope)}/index.html${metrics.length ? " (metrics in .harness/shots/metrics.json)" : ""}`);
if (failed.length) {
  console.log(`${failed.length} screen(s) did not load: ${[...new Set(failed.map((f) => f.route))].join(", ")}`);
  process.exit(1);
}
