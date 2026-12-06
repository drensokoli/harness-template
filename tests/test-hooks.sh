#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"
echo "hooks and gate"
PROJ="$TMP_ROOT/p"; new_project "$PROJ"; fill_project "$PROJ"
G="$PROJ/.claude/hooks/guard.mjs"
guard() { # env-assignments… -- json
  local envs=(); while [ "$1" != "--" ]; do envs+=("$1"); shift; done; shift
  printf '%s' "$1" | env "${envs[@]}" node "$G"
}
bash_json() { printf '{"tool_name":"Bash","tool_input":{"command":%s}}' "$(node -e 'console.log(JSON.stringify(process.argv[1]))' "$1")"; }
denied() { contains "$1" "$2" '"permissionDecision":"deny"'; }
allowed() { equals "$1" "$2" ""; }

# rule 1: credentials
denied "Read of the credentials file is denied" "$(guard X=1 -- '{"tool_name":"Read","tool_input":{"file_path":"/Users/d/.config/harness/credentials.env"}}')"
denied "cat of the credentials file is denied" "$(guard X=1 -- "$(bash_json 'cat ~/.config/harness/credentials.env')")"
denied "source of the project secrets is denied" "$(guard X=1 -- "$(bash_json 'source ~/.config/harness/testapp.env')")"
denied "Read of .env.local is denied" "$(guard X=1 -- '{"tool_name":"Read","tool_input":{"file_path":"/p/.env.local"}}')"
denied "cat .env.production is denied" "$(guard X=1 -- "$(bash_json 'cat apps/web/.env.production')")"
allowed "Read of .env.example is allowed" "$(guard X=1 -- '{"tool_name":"Read","tool_input":{"file_path":"/p/.env.example"}}')"
allowed "cat .env.example is allowed" "$(guard X=1 -- "$(bash_json 'cat .env.example')")"
allowed "harness creds check is allowed" "$(guard X=1 -- "$(bash_json '.harness/bin/harness creds check')")"

# rule 2: unattended = nothing remote
denied "git push denied unattended" "$(guard HARNESS_UNATTENDED=1 HARNESS_LOOP_MODE=build -- "$(bash_json 'git push origin main')")"
denied "vercel deploy denied unattended" "$(guard HARNESS_UNATTENDED=1 HARNESS_LOOP_MODE=build -- "$(bash_json 'vercel --prod')")"
denied "supabase db push denied unattended" "$(guard HARNESS_UNATTENDED=1 HARNESS_LOOP_MODE=build -- "$(bash_json 'pnpm exec supabase db push')")"
denied "harness api POST denied unattended" "$(guard HARNESS_UNATTENDED=1 HARNESS_LOOP_MODE=build -- "$(bash_json '.harness/bin/harness api neon POST /projects --body x')")"
denied "harness env set denied unattended" "$(guard HARNESS_UNATTENDED=1 HARNESS_LOOP_MODE=build -- "$(bash_json '.harness/bin/harness env set X --generate')")"
allowed "vercel env ls allowed unattended" "$(guard HARNESS_UNATTENDED=1 HARNESS_LOOP_MODE=build -- "$(bash_json 'vercel env ls production')")"
allowed "git commit allowed unattended" "$(guard HARNESS_UNATTENDED=1 HARNESS_LOOP_MODE=build -- "$(bash_json 'git add -A && git commit -m "M1: x"')")"
allowed "pnpm test allowed unattended" "$(guard HARNESS_UNATTENDED=1 HARNESS_LOOP_MODE=build -- "$(bash_json 'pnpm -s test:unit')")"
allowed "git push allowed in a supervised session" "$(guard X=1 -- "$(bash_json 'git push origin main')")"
allowed "git push allowed in the launch loop" "$(guard HARNESS_UNATTENDED=0 HARNESS_LOOP_MODE=launch -- "$(bash_json 'git push -u origin main')")"
denied "editing hooks denied unattended" "$(guard HARNESS_UNATTENDED=1 HARNESS_LOOP_MODE=build -- '{"tool_name":"Edit","tool_input":{"file_path":"/p/.claude/hooks/guard.mjs"}}')"
denied "editing the ratchet denied unattended" "$(guard HARNESS_UNATTENDED=1 HARNESS_LOOP_MODE=build -- '{"tool_name":"Write","tool_input":{"file_path":"/p/.harness/ratchet.json"}}')"
allowed "editing app code allowed unattended" "$(guard HARNESS_UNATTENDED=1 HARNESS_LOOP_MODE=build -- '{"tool_name":"Edit","tool_input":{"file_path":"/p/apps/web/src/app/page.tsx"}}')"

# rule 3: money and deletes wait for the owner in any loop
denied "domain purchase denied in the launch loop" "$(guard HARNESS_UNATTENDED=0 HARNESS_LOOP_MODE=launch -- "$(bash_json 'vercel domains buy veshdesh.shop')")"
denied "project delete denied in the launch loop" "$(guard HARNESS_UNATTENDED=0 HARNESS_LOOP_MODE=launch -- "$(bash_json 'vercel project rm veshdesh')")"
denied "API DELETE denied in the launch loop" "$(guard HARNESS_UNATTENDED=0 HARNESS_LOOP_MODE=launch -- "$(bash_json '.harness/bin/harness api cloudflare DELETE /zones/1 --confirmed')")"
denied "force push denied in the launch loop" "$(guard HARNESS_UNATTENDED=0 HARNESS_LOOP_MODE=launch -- "$(bash_json 'git push --force origin main')")"
allowed "domain purchase left to permissions in a supervised session" "$(guard X=1 -- "$(bash_json 'vercel domains buy x.com')")"
allowed "garbage input is ignored" "$(printf 'not json' | node "$G")"

# Stop hook
S="$PROJ/.claude/hooks/stop-continue.mjs"
stop() { (cd "$PROJ" && echo '{}' | CLAUDE_PROJECT_DIR="$PROJ" node "$S"); }
allowed "Stop hook silent without an active loop" "$(stop)"
printf '## M0\n- [ ] first — verify: x\n' >> "$PROJ/PLAN.md"; git -C "$PROJ" commit -qam plan
node "$PROJ/.harness/bin/harness.mjs" loop start build >/dev/null
out="$(stop)"
contains "Stop hook blocks while tasks are open" "$out" '"decision":"block"'
contains "Stop hook names the next task" "$out" "first — verify: x"
stop >/dev/null; stop >/dev/null; out="$(stop)"
contains "still blocks before the stall limit" "$out" '"decision":"block"'
allowed "lets go after 4 stops without progress" "$(stop)"
check "keeps the loop on after a stall release" test -f "$PROJ/.loop/active"
touch "$PROJ/.loop/BLOCKED.md"
allowed "lets go when BLOCKED.md exists" "$(stop)"
rm "$PROJ/.loop/BLOCKED.md"
sed -i.bak 's/- \[ \] first/- [x] first/' "$PROJ/PLAN.md"; echo ok > "$PROJ/.loop/COMPLETE"
allowed "lets go when the work is done" "$(stop)"
check_not "switches the loop off when done" test -f "$PROJ/.loop/active"
node "$PROJ/.harness/bin/harness.mjs" loop start build >/dev/null
allowed "silent in unattended runs" "$( (cd "$PROJ" && echo '{}' | HARNESS_UNATTENDED=1 CLAUDE_PROJECT_DIR="$PROJ" node "$S") )"
node "$PROJ/.harness/bin/harness.mjs" loop stop >/dev/null

# Session start
out="$(cd "$PROJ" && echo '{}' | CLAUDE_PROJECT_DIR="$PROJ" node .claude/hooks/session-start.mjs)"
contains "session start prints the status" "$out" "Project: Testapp"
contains "session start states the work rules" "$out" "goes through /change"
out="$(cd "$TMP_ROOT" && echo '{}' | CLAUDE_PROJECT_DIR="$TMP_ROOT" node "$PROJ/.claude/hooks/session-start.mjs")"
allowed "session start silent outside a harness project" "$out"

# settings.json hooks point at files that exist
for f in $(node -e 'const s=require(process.argv[1]);for(const g of Object.values(s.hooks))for(const x of g)for(const h of x.hooks)console.log(h.command.match(/hooks\/[a-z-]+\.mjs/)[0])' "$PROJ/.claude/settings.json"); do
  check "hook file exists: $f" test -f "$PROJ/.claude/$f"
done

# gate
node -e 'const fs=require("fs");const f=process.argv[1];const c=JSON.parse(fs.readFileSync(f));c.gate={fast:["true","echo fast-ran"],full:["echo full-ran"],advisory:["false"]};c.ratchet=[];fs.writeFileSync(f,JSON.stringify(c))' "$PROJ/ops/project.json"
(cd "$PROJ" && .harness/gate.sh fast >/dev/null 2>&1); rc=$?
equals "gate fast passes" "$rc" "0"
equals "gate log ends with GATE OK" "$(tail -1 "$PROJ/.harness/gate.log")" "GATE OK (fast)"
(cd "$PROJ" && .harness/gate.sh full >/dev/null 2>&1); rc=$?
equals "advisory failures do not fail the full gate" "$rc" "0"
contains "full gate ran the fast commands too" "$PROJ/.harness/gate.log" "fast-ran"
contains "advisory failure is reported" "$PROJ/.harness/gate.log" "advisory, exit 1"
node -e 'const fs=require("fs");const f=process.argv[1];const c=JSON.parse(fs.readFileSync(f));c.gate.fast.push("exit 3");fs.writeFileSync(f,JSON.stringify(c))' "$PROJ/ops/project.json"
(cd "$PROJ" && .harness/gate.sh fast >/dev/null 2>&1); rc=$?
equals "a failing command fails the gate" "$rc" "1"
contains "the failure is named" "$PROJ/.harness/gate.log" "FAIL exit 3"
check_not "no GATE OK after a failure" grep -q '^GATE OK' "$PROJ/.harness/gate.log"
node -e 'const fs=require("fs");const f=process.argv[1];const c=JSON.parse(fs.readFileSync(f));c.gate.fast.pop();c.ratchet=[{name:"n",cmd:"echo 5",better:"lower",fast:true}];fs.writeFileSync(f,JSON.stringify(c))' "$PROJ/ops/project.json"
echo '{"n":{"value":3}}' > "$PROJ/.harness/ratchet.json"
(cd "$PROJ" && .harness/gate.sh fast >/dev/null 2>&1); rc=$?
equals "a worse ratchet fails the gate" "$rc" "1"
summary
