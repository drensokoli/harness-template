#!/usr/bin/env bash
# The unattended loop: one fresh Claude Code run per task, until the work is done.
#
#   .harness/loop.sh plan [runs]        gap analysis: writes/repairs PLAN.md (default 1 run)
#   .harness/loop.sh build [max]        build PLAN.md task by task until .loop/COMPLETE
#   .harness/loop.sh change <id> [max]  build changes/<id>/tasks.md until changes/<id>/REVIEW.md
#   .harness/loop.sh launch [max]       work the launch checklist until only the owner's steps are left
#   .harness/loop.sh maintain [max]     dependency updates, full gate, fixes (you start it; never scheduled)
#   .harness/loop.sh polish [max]       design sweep over every screen, small fixes
#   max 0 = no limit (the default for everything but plan)
#
# Stop from another terminal:  touch .loop/PAUSE   (delete it to resume)
# Env:
#   MODEL           model for the runs (default: Claude Code's default)
#   STALL_LIMIT     runs in a row without a commit before stopping (default 3)
#   ERROR_SLEEP     seconds to wait after Claude exits with an error (default 600)
#   MAX_ERROR_WAIT  total seconds of error waiting before giving up (default 21600 = 6 h)
#   LOOP_PUSH=1     git push after each commit (only in launch mode; build/change stay local)
#   CLAUDE_BIN      the claude CLI (default: claude)
#
# Unattended runs get HARNESS_UNATTENDED=1: the guard hook and `harness` refuse remote changes
# (push, deploy, API writes), except in launch mode, where the launch skills do remote work but
# anything that costs money or deletes something still waits for the owner.
set -uo pipefail

cd "$(dirname "$0")/.." || exit 1
H=".harness/bin/harness"
MODE="${1:-}"
case "$MODE" in
  plan)   MAX="${2:-1}" ;;
  change) ID="${2:-}"; MAX="${3:-0}"; [ -n "$ID" ] || { echo "Usage: $0 change <id> [max]"; exit 1; } ;;
  build|launch|maintain|polish) MAX="${2:-0}" ;;
  *) sed -n '2,13p' "$0"; exit 1 ;;
esac
ID="${ID:-}"
STALL_LIMIT="${STALL_LIMIT:-3}"
ERROR_SLEEP="${ERROR_SLEEP:-600}"
MAX_ERROR_WAIT="${MAX_ERROR_WAIT:-21600}"
CLAUDE_BIN="${CLAUDE_BIN:-claude}"
LOOP_DIR=".loop"

[[ "$MAX" =~ ^[0-9]+$ ]] || { echo "max must be a number"; exit 1; }
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "Run this inside the git repo (git init first)."; exit 1; }
command -v "$CLAUDE_BIN" >/dev/null 2>&1 || { echo "Claude Code CLI not found ($CLAUDE_BIN)."; exit 1; }

# The harness must be filled in and the work approved before anything is built.
if ! "$H" check-filled --quiet; then
  "$H" check-filled
  echo "[loop] Fill the harness first: open Claude Code here and run /kickoff."
  exit 1
fi
case "$MODE" in
  plan|build)
    grep -qE '^Approved: *[0-9]' specs/00-overview.md 2>/dev/null || { echo "[loop] specs/00-overview.md has no 'Approved: <date>' line. The owner approves the spec first (/kickoff ends with that)."; exit 1; } ;;
  change)
    [ -d "changes/$ID" ] || { echo "[loop] No changes/$ID. Start it with /change in Claude Code."; exit 1; }
    grep -qE '^Approved: *[0-9]' "changes/$ID/proposal.md" || { echo "[loop] changes/$ID/proposal.md has no 'Approved: <date>' line. The owner approves the proposal first."; exit 1; } ;;
esac

PROMPT_SRC=".harness/prompts/PROMPT_${MODE}.md"
[ "$MODE" = "change" ] && PROMPT_SRC=".harness/prompts/PROMPT_build.md"
[ -f "$PROMPT_SRC" ] || { echo "Missing $PROMPT_SRC"; exit 1; }

mkdir -p "$LOOP_DIR/logs"
rm -f "$LOOP_DIR/active"   # the supervised Stop hook stays out of unattended runs

# A new maintain/polish session starts from a clean checklist; the last one goes to the logs.
if [ "$MODE" = "maintain" ] || [ "$MODE" = "polish" ]; then
  if [ -f "$LOOP_DIR/$MODE.done" ]; then
    stamp_old="$(date +%Y%m%d-%H%M%S)"
    mv "$LOOP_DIR/$MODE.md" "$LOOP_DIR/logs/$stamp_old-$MODE.md" 2>/dev/null || true
    mv "$LOOP_DIR/$MODE.done" "$LOOP_DIR/logs/$stamp_old-$MODE.done"
  fi
fi

render_prompt() {
  local tasks="PLAN.md" scope="the first build" done_file=".loop/COMPLETE"
  if [ "$MODE" = "change" ]; then
    tasks="changes/$ID/tasks.md"; scope="change $ID"; done_file="changes/$ID/REVIEW.md"
  fi
  sed -e "s|@@MODE@@|$MODE|g" -e "s|@@ID@@|$ID|g" -e "s|@@TASKS@@|$tasks|g" \
      -e "s|@@SCOPE@@|$scope|g" -e "s|@@DONE_FILE@@|$done_file|g" "$PROMPT_SRC"
}

STOP_REQUESTED=0
trap 'echo; echo "[loop] Ctrl-C: stopping after the current run (press again to kill)."; STOP_REQUESTED=1; trap - INT' INT

head_sha() { git rev-parse HEAD 2>/dev/null || echo "none"; }
stamp() { date '+%Y-%m-%d %H:%M:%S'; }
progress() { "$H" loop count "$MODE" $ID 2>/dev/null; }

runs=0; attempt=0; stalls=0; error_wait=0
echo "[loop] $(stamp) mode=$MODE${ID:+ id=$ID} max=$MAX${MODEL:+ model=$MODEL}"

while true; do
  if [ "$MODE" != "plan" ] && "$H" loop done "$MODE" $ID >/dev/null 2>&1; then
    case "$MODE" in
      build)  echo "[loop] $(stamp) Build finished:"; cat "$LOOP_DIR/COMPLETE" ;;
      change) echo "[loop] $(stamp) Change $ID is ready for your review: changes/$ID/REVIEW.md" ;;
      launch) echo "[loop] $(stamp) Only your steps are left:"; "$H" launch human ;;
      maintain) "$H" maintenance done; echo "[loop] $(stamp) Maintenance finished:"; cat "$LOOP_DIR/maintain.done" ;;
      polish) "$H" maintenance polished; echo "[loop] $(stamp) Polish finished:"; cat "$LOOP_DIR/polish.done" ;;
    esac
    exit 0
  fi
  if [ -f "$LOOP_DIR/PAUSE" ]; then echo "[loop] $(stamp) .loop/PAUSE found. Stopping. Delete it to resume."; exit 0; fi
  if [ "$STOP_REQUESTED" -eq 1 ]; then echo "[loop] $(stamp) Stopped by Ctrl-C."; exit 0; fi
  if [ "$MAX" -gt 0 ] && [ "$runs" -ge "$MAX" ]; then echo "[loop] $(stamp) Reached $MAX runs."; exit 0; fi

  runs=$((runs + 1)); attempt=$((attempt + 1))
  before="$(head_sha)"; before_progress="$(progress)"
  log="$LOOP_DIR/logs/$(date +%Y%m%d-%H%M%S)-$MODE${ID:+-$ID}-$attempt.log"
  echo "[loop] $(stamp) run $runs → $log   next: $("$H" loop next "$MODE" $ID 2>/dev/null | head -1)"

  unattended=1; [ "$MODE" = "launch" ] && unattended=0
  render_prompt | HARNESS_UNATTENDED="$unattended" HARNESS_LOOP_MODE="$MODE" \
    "$CLAUDE_BIN" -p \
      --dangerously-skip-permissions \
      ${MODEL:+--model "$MODEL"} \
      --output-format stream-json \
      --verbose \
      > "$log" 2>&1
  rc=$?
  after="$(head_sha)"; after_progress="$(progress)"

  if [ "$rc" -ne 0 ] && [ "$after" = "$before" ]; then
    # Usually a usage limit, a network problem or a crash. Not counted as a run.
    runs=$((runs - 1))
    error_wait=$((error_wait + ERROR_SLEEP))
    if [ "$error_wait" -gt "$MAX_ERROR_WAIT" ]; then
      echo "[loop] $(stamp) Claude kept failing for more than $MAX_ERROR_WAIT s. Last log: $log"; exit 2
    fi
    echo "[loop] $(stamp) Claude exited with $rc and no commit. Sleeping $ERROR_SLEEP s (waited $error_wait s so far)."
    sleep "$ERROR_SLEEP"
    continue
  fi
  error_wait=0

  if [ "$after" = "$before" ] && [ "$after_progress" = "$before_progress" ]; then
    stalls=$((stalls + 1))
    echo "[loop] $(stamp) No commit and no progress this run ($stalls/$STALL_LIMIT)."
    if [ "$stalls" -ge "$STALL_LIMIT" ]; then
      echo "[loop] $(stamp) Stuck: $STALL_LIMIT runs without progress. Read the last log and LIVING_MEMORY.md."; exit 3
    fi
  else
    stalls=0
    [ "$after" != "$before" ] && echo "[loop] $(stamp) Committed: $(git log -1 --pretty=%s)"
    if [ "$MODE" = "launch" ] && [ "${LOOP_PUSH:-0}" = "1" ] && git remote | grep -q .; then
      git push --quiet || echo "[loop] $(stamp) git push failed (continuing)."
    fi
  fi
done
