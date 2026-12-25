#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"
echo "install.sh"

P="$TMP_ROOT/new1"
out="$("$TEMPLATE/install.sh" new "$P" --preset dren-stack --no-third-party 2>&1)"; rc=$?
equals "new exits 0" "$rc" "0"
for f in CLAUDE.md DESIGN.md PRODUCT.md RUBRIC.md LOOPS.md PLAN.md specs/00-overview.md ops/project.json .harness/loop.sh .harness/gate.sh .harness/bin/harness .claude/settings.json .claude/agents/design-critic.md .claude/skills/change/SKILL.md .claude/rules/ui-code.md .dependency-cruiser.cjs eslint.design.mjs e2e/feedback.ts docs/quality/FEEDBACK.md .github/workflows/ci.yml; do
  check "new: $f exists" test -e "$P/$f"
done
check "new: loop.sh executable" test -x "$P/.harness/loop.sh"
check "new: git repo" test -d "$P/.git"
contains "preset stack merged into CLAUDE.md" "$P/CLAUDE.md" "pnpm workspaces + Turborepo"
lacks "no preset placeholder left in CLAUDE.md" "$P/CLAUDE.md" "{{FILL: from the preset"
contains "preset gate in project.json" "$P/ops/project.json" "pnpm -s test:unit"
contains "preset ratchet in project.json" "$P/ops/project.json" "boundary_violations"
contains "screens keep the design-system route" "$P/ops/project.json" "/design-system"
contains "screens take the preset start command" "$P/ops/project.json" "PORT=3100"
contains "gitignore has harness lines" "$P/.gitignore" ".harness/shots/"
check "state.json has the install date" grep -q installed "$P/.harness/state.json"
check_not "a fresh project is not filled" node "$P/.harness/bin/harness.mjs" check-filled --quiet

# global pieces
check "kickoff skill installed" test -f "$HOME/.claude/skills/kickoff/SKILL.md"
check "learn skill installed" test -f "$HOME/.claude/skills/learn/SKILL.md"
check "kickoff references installed" test -f "$HOME/.claude/skills/kickoff/references/adopt.md"
lacks "TEMPLATE_DIR replaced in kickoff" "$HOME/.claude/skills/kickoff/SKILL.md" "{{TEMPLATE_DIR}}"
lacks "TEMPLATE_DIR replaced in references" "$HOME/.claude/skills/kickoff/references/adopt.md" "{{TEMPLATE_DIR}}"
contains "kickoff points at the template" "$HOME/.claude/skills/kickoff/SKILL.md" "$TEMPLATE/install.sh"
contains "owner rules block in ~/.claude/CLAUDE.md" "$HOME/.claude/CLAUDE.md" "How Dren works with you"
check "credentials file exists" test -f "$HARNESS_HOME/credentials.env"
mode="$(stat -c %a "$HARNESS_HOME/credentials.env" 2>/dev/null || stat -f %Lp "$HARNESS_HOME/credentials.env")"
equals "credentials file is 600" "$mode" "600"

# global again: idempotent, keeps the user's own text
printf '\nMy own rule.\n' >> "$HOME/.claude/CLAUDE.md"
echo "SUPABASE_ACCESS_TOKEN=keepme" >> "$HARNESS_HOME/credentials.env"
"$TEMPLATE/install.sh" global --no-third-party >/dev/null 2>&1
equals "owner block appears once" "$(grep -c 'harness-template:begin' "$HOME/.claude/CLAUDE.md")" "1"
contains "own text kept" "$HOME/.claude/CLAUDE.md" "My own rule."
contains "credentials not overwritten" "$HARNESS_HOME/credentials.env" "keepme"

# a user's own skill named kickoff is never overwritten
mkdir -p "$TMP_ROOT/h2/.claude/skills/kickoff"; echo "mine" > "$TMP_ROOT/h2/.claude/skills/kickoff/SKILL.md"
out="$(HOME="$TMP_ROOT/h2" "$TEMPLATE/install.sh" global --no-third-party 2>&1)"
contains "own kickoff skill kept" "$TMP_ROOT/h2/.claude/skills/kickoff/SKILL.md" "mine"
contains "installer says it skipped it" "$out" "skip    skill kickoff"

# new refuses a non-empty folder
mkdir -p "$TMP_ROOT/busy"; echo x > "$TMP_ROOT/busy/file"
check_not "new refuses a non-empty folder" "$TEMPLATE/install.sh" new "$TMP_ROOT/busy" --no-third-party

# existing: an adopted repo shaped like VeshDesh
E="$TMP_ROOT/existing"; mkdir -p "$E/.claude/hooks" "$E/specs" "$E/docs"
git -C "$E" init -q -b main
echo "# CLAUDE.md — Old project" > "$E/CLAUDE.md"
echo "old spec" > "$E/specs/00-overview.md"
cat > "$E/.claude/settings.json" <<'JSON'
{ "hooks": { "Stop": [ { "hooks": [ { "type": "command", "command": "old-stop.sh" } ] } ] },
  "permissions": { "allow": ["Bash(make:*)"], "deny": ["Bash(git push:*)"] } }
JSON
git -C "$E" add -A && git -C "$E" commit -qm old
out="$("$TEMPLATE/install.sh" existing "$E" --preset dren-stack --no-third-party 2>&1)"; rc=$?
equals "existing exits 0" "$rc" "0"
contains "existing keeps CLAUDE.md" "$E/CLAUDE.md" "Old project"
check "existing writes CLAUDE.harness.md" test -f "$E/CLAUDE.harness.md"
contains "preset merged into CLAUDE.harness.md" "$E/CLAUDE.harness.md" "pnpm workspaces + Turborepo"
contains "existing keeps the old spec" "$E/specs/00-overview.md" "old spec"
check "existing adds missing spec files" test -f "$E/specs/04-screens.md"
contains "settings keep the old Stop hook" "$E/.claude/settings.json" "old-stop.sh"
contains "settings add the harness Stop hook" "$E/.claude/settings.json" "stop-continue.mjs"
contains "settings keep the old permissions" "$E/.claude/settings.json" "Bash(make:*)"
contains "settings add the guard hook" "$E/.claude/settings.json" "guard.mjs"
check "settings stay valid JSON" node -e 'JSON.parse(require("fs").readFileSync(process.argv[1]))' "$E/.claude/settings.json"
out="$(cd "$E" && node .harness/bin/harness.mjs check-filled 2>&1)"
contains "check-filled asks to merge CLAUDE.harness.md" "$out" "CLAUDE.harness.md: merge it"
check_not "existing refuses a repo that has the harness" "$TEMPLATE/install.sh" existing "$E" --no-third-party

# update: machinery replaced, filled files untouched
echo "tampered" > "$P/.harness/prompts/PROMPT_build.md"
echo "my product" > "$P/PRODUCT.md"
mkdir -p "$P/.claude/skills/my-own"; echo own > "$P/.claude/skills/my-own/SKILL.md"
"$TEMPLATE/install.sh" update "$P" >/dev/null 2>&1; rc=$?
equals "update exits 0" "$rc" "0"
contains "update restores the prompts" "$P/.harness/prompts/PROMPT_build.md" "BUILD MODE"
contains "update keeps PRODUCT.md" "$P/PRODUCT.md" "my product"
check "update keeps the project's own skills" test -f "$P/.claude/skills/my-own/SKILL.md"
check "update keeps loop.sh executable" test -x "$P/.harness/loop.sh"
equals "update keeps one Stop hook" "$(grep -c stop-continue.mjs "$P/.claude/settings.json")" "1"

# remove-global
"$TEMPLATE/install.sh" remove-global >/dev/null 2>&1
check_not "remove-global removes kickoff" test -e "$HOME/.claude/skills/kickoff"
lacks "remove-global removes the block" "$HOME/.claude/CLAUDE.md" "harness-template:begin"
contains "remove-global keeps own text" "$HOME/.claude/CLAUDE.md" "My own rule."
check "remove-global keeps credentials" test -f "$HARNESS_HOME/credentials.env"

# next-lite preset
L="$TMP_ROOT/lite"; "$TEMPLATE/install.sh" new "$L" --preset next-lite --no-third-party >/dev/null 2>&1
contains "next-lite stack in CLAUDE.md" "$L/CLAUDE.md" "One Next.js app"
contains "next-lite gate" "$L/ops/project.json" "pnpm -s test"
contains "next-lite services" "$L/ops/project.json" "neon"
summary
