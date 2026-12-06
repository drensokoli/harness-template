#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"
echo "router, background loops, third-party install"
export CLAUDE_BIN="$TEMPLATE/tests/fake-claude" FAKE_LOG="$TMP_ROOT/fake.log" ERROR_SLEEP=0 STALL_LIMIT=2

PROJ="$TMP_ROOT/p"; new_project "$PROJ"
R="$PROJ/.claude/hooks/route.mjs"
route() { (cd "$PROJ" && printf '%s' "$1" | CLAUDE_PROJECT_DIR="$PROJ" node "$R"); }
out="$(route '{"prompt":"add a dark mode"}')"
contains "router: never ask him to type commands" "$out" "never ask him to type a command"
contains "router: unfilled stage sends to kickoff" "$out" "NOT filled in yet"
contains "router: features go to the change skill" "$out" "start the change skill now"
contains "router: continue → status" "$out" ".harness/bin/harness status"
contains "router: reply shape" "$out" "≤ 12 lines"
fill_project "$PROJ"
contains "router: building stage" "$(route '{"prompt":"continue"}')" "first build in progress"
mkdir -p "$PROJ/.loop"; echo done > "$PROJ/.loop/COMPLETE"
contains "router: built stage" "$(route '{"prompt":"x"}')" "Stage: built"
out="$(route '{"prompt":"/change something"}')"
lacks "router: slash commands skip the flow list" "$out" "Deploy, go live"
contains "router: slash commands keep the reply shape" "$out" "Reply shape"
allowed() { equals "$1" "$2" ""; }
allowed "router: silent in unattended runs" "$( (cd "$PROJ" && echo '{"prompt":"x"}' | HARNESS_UNATTENDED=1 CLAUDE_PROJECT_DIR="$PROJ" node "$R") )"
allowed "router: silent outside a harness project" "$( (cd "$TMP_ROOT" && echo '{"prompt":"x"}' | CLAUDE_PROJECT_DIR="$TMP_ROOT" node "$R") )"
check "router: registered in settings" grep -q route.mjs "$PROJ/.claude/settings.json"
rm "$PROJ/.loop/COMPLETE"

# background loops
printf '## M0\n- [ ] a — verify: x\n- [ ] b — verify: x\n' >> "$PROJ/PLAN.md"; git -C "$PROJ" commit -qam plan
export FAKE_SCENARIO=build
out="$(H bg build)"
contains "bg build starts" "$out" "Started in the background: build"
check "bg record written" test -f "$PROJ/.loop/bg.json"
contains "router mentions the background loop" "$(route '{"prompt":"x"}')" "Background loop on record"
for i in $(seq 1 100); do [ -f "$PROJ/.loop/COMPLETE" ] && break; sleep 0.2; done
sleep 0.5
check "bg build ran to completion" test -f "$PROJ/.loop/COMPLETE"
for i in $(seq 1 50); do out="$(H bg status)"; printf '%s' "$out" | grep -q FINISHED && break; sleep 0.2; done
contains "bg status says finished" "$out" "FINISHED: build"
contains "bg status shows the log tail" "$out" "built"
contains "bg status clears the record" "$(H bg status)" "No background loop has run here"
rm "$PROJ/.loop/COMPLETE"; printf -- '- [ ] c — verify: x\n' >> "$PROJ/PLAN.md"; git -C "$PROJ" commit -qam more
export FAKE_SCENARIO=slow
H bg build >/dev/null
contains "status shows a running loop" "$(H status)" "Background loop RUNNING: build"
check_not "a second background loop is refused" H bg build
contains "bg status says running" "$(H bg status)" "RUNNING: build"
contains "bg status shows the current task" "$(H bg status)" "Working on: c"
contains "bg stop pauses after the current run" "$(H bg stop)" "stops after the current run"
check "bg stop wrote PAUSE" test -f "$PROJ/.loop/PAUSE"
bgpid="$(node -e 'console.log(require(process.argv[1]).pid)' "$PROJ/.loop/bg.json")"
H bg stop --now >/dev/null
gone() { local st; for i in $(seq 1 30); do st="$(ps -o stat= -p "$1" 2>/dev/null | tr -d ' ')"; { [ -z "$st" ] || [ "${st#Z}" != "$st" ]; } && return 0; sleep 0.1; done; return 1; }
check "bg stop --now ends the loop process" gone "$bgpid"
check_not "bg stop --now clears the record" test -f "$PROJ/.loop/bg.json"
H bg build >/dev/null; sleep 0.3
check_not "bg start removes a stale PAUSE" test -f "$PROJ/.loop/PAUSE"
H bg stop --now >/dev/null

# installer: third-party tools through fake npx and claude
mkdir -p "$TMP_ROOT/fakebin"
printf '#!/usr/bin/env bash\necho "npx $*" >> "%s"\n' "$TMP_ROOT/calls.log" > "$TMP_ROOT/fakebin/npx"
printf '#!/usr/bin/env bash\necho "claude $*" >> "%s"\n' "$TMP_ROOT/calls.log" > "$TMP_ROOT/fakebin/claude"
chmod +x "$TMP_ROOT/fakebin/"*
PATH="$TMP_ROOT/fakebin:$PATH" "$TEMPLATE/install.sh" global > "$TMP_ROOT/inst.log" 2>&1
for n in web-design-guidelines loopy archify; do contains "installs $n" "$TMP_ROOT/calls.log" "--skill $n"; done
contains "installs impeccable" "$TMP_ROOT/calls.log" "impeccable install --providers=claude --scope=global"
for r in JuliusBrussee/caveman ayghri/i-have-adhd nicobailon/visual-explainer Egonex-AI/Understand-Anything; do
  contains "adds marketplace $r" "$TMP_ROOT/calls.log" "claude plugin marketplace add $r"
done
for n in caveman@caveman i-have-adhd@i-have-adhd visual-explainer@visual-explainer-marketplace understand-anything; do
  contains "installs plugin $n" "$TMP_ROOT/calls.log" "claude plugin install $n"
done
contains "installer reports plugins" "$TMP_ROOT/inst.log" "plugin  caveman"
contains "owner rules carry the reply shape" "$HOME/.claude/CLAUDE.md" "How to talk to Dren"
summary
