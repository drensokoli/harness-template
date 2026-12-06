#!/usr/bin/env bash
# The gate: nothing is committed as done until this prints GATE OK.
#
#   .harness/gate.sh fast     every task: the "fast" commands + fast ratchets   (minutes)
#   .harness/gate.sh full     milestone / change end / done condition: "full" commands, all
#                             ratchets, budgets; also screenshots + metrics when screens are set
#
# Commands come from ops/project.json → gate.fast / gate.full / gate.advisory (advisory ones are
# reported, never fail the gate). Output goes to .harness/gate.log.
#
# Read the result from the log, never through a pipe (a pipe into tail hides the exit code):
#   .harness/gate.sh fast > /dev/null 2>&1; tail -5 .harness/gate.log
#   grep -q "^GATE OK" .harness/gate.log && git commit …
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
TIER="${1:-fast}"
case "$TIER" in fast|full) ;; *) echo "Usage: $0 fast|full"; exit 2 ;; esac
LOG=".harness/gate.log"
H=".harness/bin/harness"
: > "$LOG"

cmds() { node -e '
  const g = (require("./ops/project.json").gate ?? {});
  for (const c of (g[process.argv[1]] ?? [])) console.log(c);
' "$1"; }

failed=0
run_list() {
  local list="$1" advisory="${2:-0}"
  while IFS= read -r cmd; do
    [ -z "$cmd" ] && continue
    echo "=== $cmd" >> "$LOG"
    start=$(date +%s)
    bash -c "$cmd" >> "$LOG" 2>&1
    rc=$?
    took=$(( $(date +%s) - start ))
    if [ "$rc" -eq 0 ]; then
      echo "--- ok (${took}s): $cmd" | tee -a "$LOG"
    elif [ "$advisory" = "1" ]; then
      echo "--- advisory, exit $rc (${took}s): $cmd" | tee -a "$LOG"
    else
      echo "--- FAIL exit $rc (${took}s): $cmd" | tee -a "$LOG"
      failed=$((failed + 1))
    fi
  done < <(cmds "$list")
}

if [ "$TIER" = "fast" ]; then
  run_list fast
  echo "=== ratchet (fast)" >> "$LOG"
  "$H" ratchet check --fast >> "$LOG" 2>&1 || { echo "--- FAIL ratchet (fast)" | tee -a "$LOG"; failed=$((failed + 1)); }
else
  run_list fast
  run_list full
  if node -e 'process.exit((require("./ops/project.json").screens?.routes ?? []).length ? 0 : 1)'; then
    echo "=== harness shots --scope gate --metrics" >> "$LOG"
    "$H" shots --scope gate --metrics >> "$LOG" 2>&1 || { echo "--- FAIL screens (a screen did not load)" | tee -a "$LOG"; failed=$((failed + 1)); }
  fi
  echo "=== ratchet (all) + budgets" >> "$LOG"
  "$H" ratchet check >> "$LOG" 2>&1 || { echo "--- FAIL ratchet/budgets (see $LOG)" | tee -a "$LOG"; failed=$((failed + 1)); }
  run_list advisory 1
fi

if [ "$failed" -eq 0 ]; then
  echo "GATE OK ($TIER)" | tee -a "$LOG"
  exit 0
fi
echo "GATE FAILED ($TIER): $failed check(s). Details: $LOG" | tee -a "$LOG"
exit 1
