#!/usr/bin/env bash
# harness shots against a tiny local site. Needs Playwright from npm and a browser
# (Playwright's Chromium or an installed Google Chrome); skipped when neither is available.
source "$(dirname "$0")/lib.sh"
echo "harness shots"
PROJ="$TMP_ROOT/p"; new_project "$PROJ"; fill_project "$PROJ"
if ! (cd "$PROJ" && npm init -y >/dev/null 2>&1 && timeout 240 npm i -s playwright@1 >/dev/null 2>&1); then
  echo "  skip  playwright not installable here"; summary; exit $?
fi
cat > "$PROJ/site.mjs" <<'S'
import http from "node:http";
const js = "/*" + "x".repeat(60 * 1024) + "*/ console.log(1)";
http.createServer((req, res) => {
  if (req.url === "/app.js") { res.writeHead(200, { "content-type": "text/javascript" }); return res.end(js); }
  if (req.url.includes("/missing")) { res.writeHead(404); return res.end("no"); }
  res.writeHead(200, { "content-type": "text/html" });
  res.end(`<!doctype html><html><head><meta name="color-scheme" content="light dark"><style>
    body{font:16px system-ui;margin:0;padding:24px} @media (prefers-color-scheme: dark){body{background:#111;color:#eee}}
    </style><script src="/app.js"></script></head><body><h1>Page ${req.url}</h1><p>Rezervimet e tua</p></body></html>`);
}).listen(Number(process.env.PORT));
S
node -e '
  const fs=require("fs");const f=process.argv[1];const c=JSON.parse(fs.readFileSync(f));
  c.screens={...c.screens, baseUrl:"http://127.0.0.1:4555", start:"PORT=4555 node site.mjs", localeUrl:"/{locale}{path}", locales:["sq","de"],
    budgets:{lcpMs:2500,cls:0.1,jsKb:30}, routes:[{name:"home",path:"/"},{name:"about",path:"/about"}]};
  fs.writeFileSync(f,JSON.stringify(c,null,2));' "$PROJ/ops/project.json"
out="$(cd "$PROJ" && node .harness/bin/harness.mjs shots --scope t --metrics 2>&1)"; rc=$?
if printf '%s' "$out" | grep -q "No browser for screenshots"; then echo "  skip  no browser available"; summary; exit $?; fi
equals "shots exit 0" "$rc" "0"
# 2 routes × (sq: 2 viewports × 2 themes + de: 2 viewports × light) = 12
equals "12 screenshots" "$(ls "$PROJ/.harness/shots/t/"*.png | wc -l | tr -d ' ')" "12"
check "dark screenshot exists" test -f "$PROJ/.harness/shots/t/home--sq--390--dark.png"
check "long-language screenshot exists" test -f "$PROJ/.harness/shots/t/about--de--1440--light.png"
check_not "no dark shots for the extra language" test -f "$PROJ/.harness/shots/t/about--de--1440--dark.png"
contains "board lists the screens" "$PROJ/.harness/shots/t/index.html" "home"
contains "board shows metrics" "$PROJ/.harness/shots/t/index.html" "LCP ms"
check "metrics written" test -f "$PROJ/.harness/shots/metrics.json"
js="$(node -e 'console.log(Math.max(...require(process.argv[1]).map(m=>m.jsKb)))' "$PROJ/.harness/shots/metrics.json")"
check "JS size measured (~60 kB, got $js)" test "$js" -ge 55
out="$(cd "$PROJ" && node .harness/bin/harness.mjs ratchet check 2>&1)"; rc=$?
equals "JS budget of 30 kB fails the ratchet check" "$rc" "1"
contains "budget failure names jsKb" "$out" "jsKb"
check "server stopped after shots" bash -c "! curl -s -o /dev/null http://127.0.0.1:4555/"
node -e 'const fs=require("fs");const f=process.argv[1];const c=JSON.parse(fs.readFileSync(f));c.screens.routes.push({name:"gone",path:"/missing"});fs.writeFileSync(f,JSON.stringify(c))' "$PROJ/ops/project.json"
out="$(cd "$PROJ" && node .harness/bin/harness.mjs shots --scope t2 --routes gone 2>&1)"; rc=$?
equals "a screen that does not load fails shots" "$rc" "1"
contains "the failing screen is named" "$out" "did not load: gone"
summary
