#!/usr/bin/env bash
# e2e/feedback.ts against a small page: the good version passes, and each way of leaving the person
# in the dark fails with a message that says what is wrong. Needs Playwright from npm and a browser.
source "$(dirname "$0")/lib.sh"
echo "feedback helper"
for p in dren-stack next-lite; do check "$p ships e2e/feedback.ts" test -f "$TEMPLATE/presets/$p/e2e/feedback.ts"; done
check "both presets ship the same helper" cmp "$TEMPLATE/presets/dren-stack/e2e/feedback.ts" "$TEMPLATE/presets/next-lite/e2e/feedback.ts"
W="$TMP_ROOT/fb"; mkdir -p "$W/e2e"; cp "$TEMPLATE/presets/dren-stack/e2e/feedback.ts" "$W/e2e/"
if ! (cd "$W" && npm init -y >/dev/null 2>&1 && timeout 240 npm i -s @playwright/test@1 typescript@5 @types/node@22 >/dev/null 2>&1); then
  echo "  skip  playwright not installable here"; summary; exit $?
fi
check "the helper typechecks (strict)" bash -c "cd '$W' && npx tsc --noEmit --strict --noUncheckedIndexedAccess --skipLibCheck --target es2022 --module esnext --moduleResolution bundler e2e/feedback.ts"
cat > "$W/site.mjs" <<'S'
import http from "node:http";
const page = `<!doctype html><meta charset="utf-8"><body>
<label>Emri <input id="name" value=""></label> <button id="save">Rezervo</button> <input type="file" id="file">
<div id="bar"></div><div id="err"></div><script>
const mode = new URLSearchParams(location.search).get("mode"); const $ = (i) => document.getElementById(i);
const set = (on) => { if (mode === "silent") return; on ? save.setAttribute("aria-busy", "true") : save.removeAttribute("aria-busy"); if (mode !== "double") save.disabled = on; };
const save = $("save");
save.onclick = async () => {
  $("err").innerHTML = ""; set(true); if (mode === "flash") setTimeout(() => set(false), 400);
  try { await fetch("/api/book", { method: "POST" }); set(false); }
  catch { if (mode !== "stuck") set(false); if (mode === "lost") $("name").value = ""; if (mode !== "mute") $("err").innerHTML = '<p role="alert">Nuk u ruajt. Provo përsëri.</p>'; }
};
$("file").onchange = (e) => {
  if (mode === "nobar") { fetch("/api/upload", { method: "PUT", body: e.target.files[0] }); return; }
  $("bar").innerHTML = '<div role="progressbar" aria-valuenow="0" style="width:200px;height:8px;background:#ccc"></div>'; const b = $("bar").firstChild;
  const x = new XMLHttpRequest(); x.open("PUT", "/api/upload");
  x.upload.onprogress = (p) => { if (mode !== "bar0") b.setAttribute("aria-valuenow", Math.round(100 * p.loaded / p.total)); };
  x.onload = () => ($("bar").innerHTML = ""); x.send(e.target.files[0]);
};
</script>`;
http.createServer((q, r) => {
  if (q.url.startsWith("/api")) { q.resume(); q.on("end", () => r.end("{}")); return; }
  r.writeHead(200, { "content-type": "text/html" }); r.end(page);
}).listen(4556);
S
cat > "$W/playwright.config.ts" <<'S'
import { defineConfig } from "@playwright/test";
import { existsSync } from "node:fs";
import { chromium } from "@playwright/test";
export default defineConfig({ testDir: "e2e", workers: 4, fullyParallel: true, reporter: "json", timeout: 60_000,
  use: { baseURL: "http://localhost:4556", ...(existsSync(chromium.executablePath()) ? {} : { channel: "chrome" }) },
  webServer: { command: "node site.mjs", url: "http://localhost:4556" } });
S
cat > "$W/e2e/all.spec.ts" <<'S'
import { test } from "@playwright/test";
import { expectBusy, expectRecovers, expectUploadProgress } from "./feedback";
const t = { request: "**/api/book", method: "POST" };
const photo = { name: "p.jpg", mimeType: "image/jpeg", buffer: Buffer.alloc(1_000_000, 7) };
for (const mode of ["good", "silent", "flash", "double"]) test(`busy ${mode}`, async ({ page }) => {
  await page.goto(`/?mode=${mode}`); await expectBusy(page, { action: page.locator("#save"), ...t });
});
for (const mode of ["good", "stuck", "mute", "lost"]) test(`recovers ${mode}`, async ({ page }) => {
  await page.goto(`/?mode=${mode}`); await page.fill("#name", "Arta");
  await expectRecovers(page, { action: page.locator("#save"), ...t, keeps: [page.locator("#name")] });
});
for (const mode of ["good", "nobar", "bar0"]) test(`upload ${mode}`, async ({ page }) => {
  await page.goto(`/?mode=${mode}`); await expectUploadProgress(page, { choose: () => page.locator("#file").setInputFiles(photo) });
});
S
out="$(cd "$W" && npx playwright test 2>"$W/err" | node -e '
  const r=JSON.parse(require("fs").readFileSync(0,"utf8"));const strip=(s)=>s.replace(/\u001b\[[0-9;]*m/g,"");
  const walk=(s)=>{for(const x of s.specs??[])console.log(x.title+" | "+(x.ok?"pass":strip(x.tests[0].results[0].errors?.[0]?.message??"").split("\n")[0]));for(const y of s.suites??[])walk(y)};
  r.suites.forEach(walk);for(const e of r.errors??[])console.log("ERROR "+strip(e.message).slice(0,300))' 2>&1)"
[ -n "${SHOW:-}" ] && printf '%s\n' "$out"
if printf '%s' "$out" | grep -qE "Executable doesn't exist|is not found at"; then echo "  skip  no browser available"; summary; exit $?; fi
says() { local l; l="$(printf '%s\n' "$out" | grep "^$2 | ")"; contains "$1" "$l" "$3"; }
says "a button that shows it is working passes" "busy good" "pass"
says "a silent button fails" "busy silent" "nothing on the page showed it was working"
says "a spinner that disappears early fails" "busy flash" "disappeared before the answer came"
says "a button that can be pressed twice fails" "busy double" "a second press sent the request again"
says "a failure that is shown and can be retried passes" "recovers good" "pass"
says "a spinner that never stops fails" "recovers stuck" "still busy after the request failed"
says "a silent failure fails" "recovers mute" "the failure was not shown"
says "a failure that loses the input fails" "recovers lost" "the input was lost"
says "an upload bar that moves passes" "upload good" "pass"
says "an upload without a bar fails" "upload nobar" "no upload bar"
says "an upload bar stuck at 0 fails" "upload bar0" "did not move"
summary
