#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"
echo "loop.sh"
export CLAUDE_BIN="$TEMPLATE/tests/fake-claude" FAKE_LOG="$TMP_ROOT/fake.log" ERROR_SLEEP=0 STALL_LIMIT=2

PROJ="$TMP_ROOT/p"; new_project "$PROJ"
out="$(cd "$PROJ" && .harness/loop.sh build 2>&1)"; rc=$?
equals "refuses an unfilled harness" "$rc" "1"
contains "says to run /kickoff" "$out" "run /kickoff"
fill_project "$PROJ"
sed -i.bak 's/^Approved:.*/Approved:/' "$PROJ/specs/00-overview.md"; git -C "$PROJ" commit -qam unapprove
out="$(cd "$PROJ" && .harness/loop.sh build 2>&1)"; rc=$?
equals "refuses an unapproved spec" "$rc" "1"
contains "says the owner approves first" "$out" "approves the spec first"
sed -i.bak 's/^Approved:.*/Approved: 2026-12-06/' "$PROJ/specs/00-overview.md"; git -C "$PROJ" commit -qam approve
printf '## M0\n- [ ] a — verify: x\n- [ ] b — verify: x\n- [ ] M0.gate — verify: x\n' >> "$PROJ/PLAN.md"; git -C "$PROJ" commit -qam plan

# build to completion
export FAKE_SCENARIO=build
out="$(cd "$PROJ" && .harness/loop.sh build 2>&1)"; rc=$?
equals "build ends with exit 0" "$rc" "0"
contains "build reports finished" "$out" "Build finished"
equals "all three tasks ticked" "$(grep -c '^- \[x\]' "$PROJ/PLAN.md")" "3"
check "COMPLETE written" test -f "$PROJ/.loop/COMPLETE"
contains "runs are unattended" "$FAKE_LOG" "unattended=1 mode=build"
lacks "prompt is fully rendered" "$FAKE_LOG" "UNRENDERED"
contains "runs use skip-permissions and stream-json" "$FAKE_LOG" "--dangerously-skip-permissions"
check "logs are written" bash -c "ls '$PROJ/.loop/logs/' | grep -q build"
out="$(cd "$PROJ" && .harness/loop.sh build 2>&1)"; rc=$?
equals "a finished build stops at once" "$rc" "0"

# max runs
rm "$PROJ/.loop/COMPLETE"; printf -- '- [ ] c — verify: x\n- [ ] d — verify: x\n' >> "$PROJ/PLAN.md"; git -C "$PROJ" commit -qam more
out="$(cd "$PROJ" && .harness/loop.sh build 1 2>&1)"
contains "stops at max runs" "$out" "Reached 1 runs"
equals "max runs did one task" "$(grep -c '^- \[ \]' "$PROJ/PLAN.md")" "1"

# stall
export FAKE_SCENARIO=stall
out="$(cd "$PROJ" && .harness/loop.sh build 2>&1)"; rc=$?
equals "stall exits 3" "$rc" "3"
contains "stall says stuck" "$out" "Stuck: 2 runs without progress"

# errors (usage limits): waits, then gives up
export FAKE_SCENARIO=error MAX_ERROR_WAIT=0 ERROR_SLEEP=1
out="$(cd "$PROJ" && .harness/loop.sh build 2>&1)"; rc=$?
equals "repeated errors exit 2" "$rc" "2"
export ERROR_SLEEP=0 MAX_ERROR_WAIT=21600

# pause
export FAKE_SCENARIO=touch-pause
out="$(cd "$PROJ" && .harness/loop.sh build 2>&1)"; rc=$?
equals "pause exits 0" "$rc" "0"
contains "pause is reported" "$out" ".loop/PAUSE found"
rm -f "$PROJ/.loop/PAUSE"

# change mode
(cd "$PROJ" && node .harness/bin/harness.mjs change new dark-mode >/dev/null)
printf -- '- [ ] tokens — verify: x\n' > "$TMP_ROOT/t"; cat "$TMP_ROOT/t" "$PROJ/changes/dark-mode/tasks.md" > "$TMP_ROOT/t2" && mv "$TMP_ROOT/t2" "$PROJ/changes/dark-mode/tasks.md"
git -C "$PROJ" add -A && git -C "$PROJ" commit -qm change
export FAKE_SCENARIO=change
out="$(cd "$PROJ" && .harness/loop.sh change dark-mode 2>&1)"; rc=$?
equals "change refuses an unapproved proposal" "$rc" "1"
sed -i.bak 's/^Approved:$/Approved: 2026-12-06/' "$PROJ/changes/dark-mode/proposal.md"; git -C "$PROJ" commit -qam ok
: > "$FAKE_LOG"
out="$(cd "$PROJ" && .harness/loop.sh change dark-mode 2>&1)"; rc=$?
equals "change ends with exit 0" "$rc" "0"
contains "change reports ready for review" "$out" "ready for your review"
check "REVIEW.md written" test -f "$PROJ/changes/dark-mode/REVIEW.md"
lacks "change prompt rendered" "$FAKE_LOG" "UNRENDERED"
check_not "change of an unknown id refused" bash -c "cd '$PROJ' && .harness/loop.sh change nope"

# maintain mode and the reminder
export FAKE_SCENARIO=maintain
out="$(cd "$PROJ" && .harness/loop.sh maintain 2>&1)"; rc=$?
equals "maintain ends with exit 0" "$rc" "0"
contains "maintain reports finished" "$out" "Maintenance finished"
check "maintenance date recorded" grep -q lastMaintenance "$PROJ/.harness/state.json"
out="$(cd "$PROJ" && .harness/loop.sh maintain 2>&1)"
check "a second maintain archived the first checklist" bash -c "ls '$PROJ/.loop/logs/' | grep -q 'maintain.done'"

# launch mode: not unattended
node -e 'const fs=require("fs");const f=process.argv[1];const c=JSON.parse(fs.readFileSync(f));c.services=[];fs.writeFileSync(f,JSON.stringify(c))' "$PROJ/ops/project.json"
git -C "$PROJ" commit -qam services
echo '[{"id":"a","phase":"plan","owner":"agent","title":"A","how":"x","verify":"y"},{"id":"b","phase":"plan","owner":"human","needs":["a"],"title":"B","how":"x","verify":"y"}]' > "$PROJ/ops/launch/steps.json"
git -C "$PROJ" commit -qam steps
export FAKE_SCENARIO=launch; : > "$FAKE_LOG"
out="$(cd "$PROJ" && .harness/loop.sh launch 2>&1)"; rc=$?
equals "launch ends with exit 0" "$rc" "0"
contains "launch ends with the owner's list" "$out" "B"
contains "launch runs are not unattended" "$FAKE_LOG" "unattended=0 mode=launch"

# usage
check_not "unknown mode refused" bash -c "cd '$PROJ' && .harness/loop.sh fly"
summary
