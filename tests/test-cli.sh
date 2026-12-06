#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"
echo "harness CLI"

PROJ="$TMP_ROOT/p"; new_project "$PROJ"
check_not "check-filled fails on a fresh project" H check-filled --quiet
fill_project "$PROJ"
check "check-filled passes after filling" H check-filled --quiet

# --- loop next / done / count
equals "build next on an empty plan" "$(H loop next build)" "every task is ticked: run the done condition in PROMPT_build.md and write .loop/COMPLETE"
cat >> "$PROJ/PLAN.md" <<'P'
## M0
- [x] first thing [spec 01] — verify: test
- [ ] second thing [spec 02] — verify: test
- [!] blocked thing
- [ ] M0.gate Milestone gate — verify: gate
P
equals "build next = first unchecked" "$(H loop next build)" "second thing [spec 02] — verify: test"
equals "build count" "$(H loop count build)" "2:1"
check_not "build not done" H loop done build
mkdir -p "$PROJ/.loop"; echo done > "$PROJ/.loop/COMPLETE"
check "build done with COMPLETE" H loop done build
rm "$PROJ/.loop/COMPLETE"
contains "maintain next asks for the checklist" "$(H loop next maintain)" "create .loop/maintain.md"

# --- supervised loop state
H loop start build >/dev/null
equals "loop active" "$(H loop active)" "build"
H loop stop >/dev/null
equals "loop stopped" "$(H loop active)" ""

# --- changes
check "change new" H change new group-bookings
check "change folder has tasks" test -f "$PROJ/changes/group-bookings/tasks.md"
contains "change id filled in" "$PROJ/changes/group-bookings/proposal.md" "# Change group-bookings"
check_not "change new refuses bad ids" H change new "Bad Id"
check_not "change new refuses duplicates" H change new group-bookings
contains "change next is the gate task" "$(H loop next change group-bookings)" "Change gate"
contains "change list shows it" "$(H change list)" "group-bookings"
check_not "archive refuses open tasks" H change archive group-bookings
sed -i.bak 's/- \[ \] Change gate/- [x] Change gate/' "$PROJ/changes/group-bookings/tasks.md"
check_not "change not done without REVIEW.md" H loop done change group-bookings
cp "$PROJ/changes/_template/REVIEW.md" "$PROJ/changes/group-bookings/REVIEW.md"
check "change done with REVIEW.md" H loop done change group-bookings
check_not "archive refuses without approval" H change archive group-bookings
sed -i.bak 's/^Approved:$/Approved: 2026-12-07/' "$PROJ/changes/group-bookings/REVIEW.md"
check_not "archive refuses before specs are merged" H change archive group-bookings
sed -i.bak 's/- \[ \] specs merged/- [x] specs merged/' "$PROJ/changes/group-bookings/REVIEW.md"
check "archive after approval and merge" H change archive group-bookings
check "archived folder exists" bash -c "ls '$PROJ/changes/archive/' | grep -q group-bookings"

# --- launch
node -e 'const f=process.argv[1];const fs=require("fs");const c=JSON.parse(fs.readFileSync(f));c.services=["vercel","neon","resend"];fs.writeFileSync(f,JSON.stringify(c))' "$PROJ/ops/project.json"
st="$(H launch)"
contains "launch shows applicable steps" "$st" "database-neon"
lacks "launch hides steps of unused services" "$st" "storage "
contains "launch shows steps of used services" "$st" "Sending email from testapp.example"
contains "launch next is kickoff" "$(H launch next)" "kickoff:"
H launch done kickoff --note "approved" >/dev/null
check_not "wait needs a note" H launch wait credentials
H launch wait credentials --note "add keys" >/dev/null
contains "human list shows the waiting step" "$(H launch human)" "add keys"
equals "launch loop next" "$(H loop next launch | cut -d: -f1)" "first-build"

# --- ratchet
node -e 'const f=process.argv[1];const fs=require("fs");const c=JSON.parse(fs.readFileSync(f));
c.ratchet=[{name:"warnings",cmd:"cat '"$TMP_ROOT"'/n.txt",better:"lower",fast:true},{name:"coverage",cmd:"echo 80",better:"higher"}];fs.writeFileSync(f,JSON.stringify(c))' "$PROJ/ops/project.json"
echo 10 > "$TMP_ROOT/n.txt"
check "ratchet sets baselines" H ratchet check
contains "baseline recorded" "$PROJ/.harness/ratchet.json" '"value": 10'
echo 12 > "$TMP_ROOT/n.txt"
check_not "ratchet fails when worse" H ratchet check --fast
echo 7 > "$TMP_ROOT/n.txt"
check "ratchet passes when better" H ratchet check
contains "ratchet tightens on improvement" "$PROJ/.harness/ratchet.json" '"value": 7'
echo 9 > "$TMP_ROOT/n.txt"
check_not "worse than the new baseline fails" H ratchet check
check_not "loosen needs a reason" H ratchet loosen warnings
check "loosen with a reason" H ratchet loosen warnings --reason "new lint rule added 2 legit warnings"
contains "loosening is recorded in DECISIONS" "$PROJ/specs/DECISIONS.md" "ratchet \"warnings\" loosened 7 → 9"
check "ratchet passes after loosening" H ratchet check

# budgets
mkdir -p "$PROJ/.harness/shots"; echo '[{"route":"home","lcpMs":3100,"cls":0.02,"jsKb":120}]' > "$PROJ/.harness/shots/metrics.json"
out="$(H ratchet check 2>&1)"; rc=$?
equals "LCP over budget fails" "$rc" "1"
contains "budget failure is named" "$out" "BUDGET FAIL home lcpMs 3100 > 2500"
rm "$PROJ/.harness/shots/metrics.json"

# --- counters
equals "count eslint" "$(echo '[{"errorCount":2,"warningCount":3},{"errorCount":0,"warningCount":1}]' | H count eslint)" "6"
equals "count knip" "$(echo '{"files":["a.ts"],"issues":[{"file":"b","dependencies":[{"name":"x"}],"exports":[{"name":"y"},{"name":"z"}]}]}' | H count knip)" "4"
equals "count depcruise" "$(echo 'noise {"summary":{"violations":[1,2,3]}}' | H count depcruise)" "3"
equals "count impeccable" "$(echo '{"findings":[1,2]}' | H count impeccable)" "2"
equals "count axe" "$(echo '[{"violations":[1]},{"violations":[1,2]}]' | H count axe)" "3"
equals "count empty input" "$(echo '' | H count eslint)" "0"

# --- credentials and secrets
mkdir -p "$HARNESS_HOME"; printf 'NEON_API_KEY=neon_secret_value_123\nRESEND_API_KEY=\n' > "$HARNESS_HOME/credentials.env"
out="$(H creds check 2>&1)"; rc=$?
equals "creds check fails when something is missing" "$rc" "1"
contains "creds check says set" "$out" "set     NEON_API_KEY"
contains "creds check says missing with a link" "$out" "VERCEL_TOKEN: vercel.com/account/tokens"
lacks "creds check never prints values" "$out" "neon_secret_value_123"
check "creds has" H creds has NEON_API_KEY
check_not "creds has (missing)" H creds has RESEND_API_KEY
out="$(H run --creds NEON_API_KEY -- bash -c 'echo "value=$NEON_API_KEY"' 2>&1)"
equals "run passes the secret and redacts it" "$out" "value=[secret]"
H secret gen APP_SECRET >/dev/null
check "secret gen stores it" grep -q '^APP_SECRET=' "$HARNESS_HOME/testapp.env"
mode="$(stat -c %a "$HARNESS_HOME/testapp.env" 2>/dev/null || stat -f %Lp "$HARNESS_HOME/testapp.env")"
equals "project secrets file is 600" "$mode" "600"
contains "secret gen does not overwrite" "$(H secret gen APP_SECRET)" "already exists"
H secret sha256 APP_SECRET_HASH APP_SECRET >/dev/null
want="$(grep '^APP_SECRET=' "$HARNESS_HOME/testapp.env" | cut -d= -f2 | tr -d '\n' | sha256sum | cut -d' ' -f1)"
check "sha256 secret is right" grep -q "^APP_SECRET_HASH=$want" "$HARNESS_HOME/testapp.env"

# --- api against a local mock
cat > "$TMP_ROOT/mock.mjs" <<'M'
import http from "node:http"; import fs from "node:fs";
const s = http.createServer((req, res) => { let b=""; req.on("data",c=>b+=c); req.on("end",()=>{
  fs.appendFileSync(process.argv[2], JSON.stringify({m:req.method,u:req.url,a:req.headers.authorization,h:req.headers["cf-r2-jurisdiction"],b})+"\n");
  res.writeHead(req.url.includes("fail")?400:200,{"content-type":"application/json"});
  res.end(JSON.stringify({ok:true,result:{secret:"whsec_verysecretvalue",sitekey:"public-site-key",echo:b},token:"tok_created_abcdef",items:[{name:"x",api_key:"sk_live_abcdefghijk"}]}));
});}); s.listen(0,()=>fs.writeFileSync(process.argv[3], String(s.address().port)));
M
node "$TMP_ROOT/mock.mjs" "$TMP_ROOT/req.log" "$TMP_ROOT/port" & MOCK=$!
for i in $(seq 1 50); do [ -s "$TMP_ROOT/port" ] && break; sleep 0.1; done
export HARNESS_API_BASE_NEON="http://127.0.0.1:$(cat "$TMP_ROOT/port")"
echo '{"name":"x","key":"$APP_SECRET","plain":"$NOT_A_SECRET"}' > "$TMP_ROOT/body.json"
out="$(H api neon POST '/projects/$NEON_API_KEY/x' --body "$TMP_ROOT/body.json" --header cf-r2-jurisdiction:eu --save NEW_TOKEN=token 2>&1)"; rc=$?
equals "api exits 0 on 200" "$rc" "0"
req="$(tail -1 "$TMP_ROOT/req.log")"
contains "api sends the bearer token" "$req" "Bearer neon_secret_value_123"
contains "api fills \$NAME in the path" "$req" "/projects/neon_secret_value_123/x"
contains "api sends extra headers" "$req" '"h":"eu"'
lacks "api leaves unknown \$NAMES" "$req" "NOT_A_SECRET\":\"x"
contains "api keeps unknown \$NAMES literally" "$req" 'NOT_A_SECRET'
check "api fills \$NAME in the body" bash -c "grep -q \"$(grep '^APP_SECRET=' "$HARNESS_HOME/testapp.env" | cut -d= -f2)\" '$TMP_ROOT/req.log'"
lacks "api output hides secret fields" "$out" "whsec_verysecretvalue"
lacks "api output hides nested keys" "$out" "sk_live_abcdefghijk"
lacks "api output hides the saved value" "$out" "tok_created_abcdef"
lacks "api output hides body secrets echoed back" "$out" "$(grep '^APP_SECRET=' "$HARNESS_HOME/testapp.env" | cut -d= -f2)"
contains "api output keeps public fields" "$out" "public-site-key"
check "api --save stores the value" grep -q '^NEW_TOKEN=tok_created_abcdef' "$HARNESS_HOME/testapp.env"
check_not "api exits 1 on HTTP 400" H api neon GET /fail
check_not "api DELETE needs --confirmed" H api neon DELETE /projects/1
check "api DELETE with --confirmed" H api neon DELETE /projects/1 --confirmed
out="$(HARNESS_UNATTENDED=1 H api neon POST /projects 2>&1)"; rc=$?
equals "api refuses writes when unattended" "$rc" "3"
check "api allows GET when unattended" env HARNESS_UNATTENDED=1 node "$PROJ/.harness/bin/harness.mjs" api neon GET /projects
check_not "api without the credential" H api resend GET /domains
kill $MOCK 2>/dev/null

# --- env set through a fake vercel CLI
mkdir -p "$TMP_ROOT/bin"; cat > "$TMP_ROOT/bin/vercel" <<'V'
#!/usr/bin/env bash
echo "$*" >> "$VERCEL_LOG"
if [ "$1 $2" = "env add" ]; then cat >> "$VERCEL_LOG.values"; echo >> "$VERCEL_LOG.values"; fi
if [ "$1 $2" = "env ls" ]; then echo " APP_URL   Encrypted   Production"; fi
exit 0
V
chmod +x "$TMP_ROOT/bin/vercel"; export VERCEL_LOG="$TMP_ROOT/vercel.log"
PATH="$TMP_ROOT/bin:$PATH" node "$PROJ/.harness/bin/harness.mjs" env set APP_SECRET --from-secret --sensitive --env production >/dev/null
contains "env set calls vercel env add" "$VERCEL_LOG" "env add APP_SECRET production --sensitive"
check "env set sends the value on stdin" grep -q "$(grep '^APP_SECRET=' "$HARNESS_HOME/testapp.env" | cut -d= -f2)" "$VERCEL_LOG.values"
lacks "env set never puts the value on the command line" "$VERCEL_LOG" "$(grep '^APP_SECRET=' "$HARNESS_HOME/testapp.env" | cut -d= -f2)"
out="$(PATH="$TMP_ROOT/bin:$PATH" node "$PROJ/.harness/bin/harness.mjs" env plan 2>&1)"
contains "env plan shows set variables" "$out" "set     APP_URL"
out="$(HARNESS_UNATTENDED=1 PATH="$TMP_ROOT/bin:$PATH" node "$PROJ/.harness/bin/harness.mjs" env set X --generate 2>&1)"; rc=$?
equals "env set refused when unattended" "$rc" "3"

# --- status and maintenance
node -e 'const fs=require("fs");const f=process.argv[1];const s=JSON.parse(fs.readFileSync(f));s.installed="2026-01-01";fs.writeFileSync(f,JSON.stringify(s))' "$PROJ/.harness/state.json"
out="$(H status)"
contains "status names the project" "$out" "Project: Testapp (testapp.example)"
contains "status shows plan progress" "$out" "Build plan: 1 done, 2 open, 1 blocked."
contains "status reminds about maintenance" "$out" "maintenance is due"
H maintenance done >/dev/null
lacks "no reminder after maintenance" "$(H status)" "maintenance is due"
check_not "maintenance not due" H maintenance due
echo "- [ ] Buy the domain" >> "$PROJ/HUMAN_TODO.md"
contains "status lists owner items" "$(H status)" "Buy the domain"
summary
