#!/usr/bin/env bash
# harness-template installer.
#
#   ./install.sh global                          skills (kickoff, learn), owner rules, credentials file,
#                                                third-party design skills (Impeccable, web-design-guidelines, Loopy)
#   ./install.sh new <dir> [--preset P]          a new project: the whole harness, filled in later by /kickoff
#   ./install.sh existing <dir> [--preset P]     an existing repo: adds the harness, never overwrites a file
#   ./install.sh update <dir>                    brings a project's harness machinery up to this template
#   ./install.sh remove-global                   removes what `global` installed (credentials stay)
# Options: --preset dren-stack|next-lite|none   --no-global   --no-third-party
#
# Presets: presets/<name>/ (preset.json, CLAUDE.stack.md, rules/, configs).
set -euo pipefail

TEMPLATE="$(cd "$(dirname "$0")" && pwd)"
CLAUDE_HOME="${CLAUDE_HOME:-$HOME/.claude}"
HARNESS_HOME="${HARNESS_HOME:-$HOME/.config/harness}"
MARK_BEGIN="<!-- harness-template:begin"
MARK_END="<!-- harness-template:end -->"
SKILL_MARK="<!-- installed from harness-template by install.sh -->"

CMD="${1:-}"; shift || true
TARGET=""; PRESET=""; NO_GLOBAL=0; NO_THIRD=0
while [ $# -gt 0 ]; do
  case "$1" in
    --preset) PRESET="${2:-}"; shift 2 ;;
    --no-global) NO_GLOBAL=1; shift ;;
    --no-third-party) NO_THIRD=1; shift ;;
    -*) echo "unknown option $1"; exit 2 ;;
    *) TARGET="$1"; shift ;;
  esac
done

say() { printf '%s\n' "$*"; }
template_version() { git -C "$TEMPLATE" rev-parse --short HEAD 2>/dev/null || echo "unversioned"; }

# Skills the template owns inside a project (update replaces exactly these).
PROJECT_SKILLS="change launch provision-github provision-vercel provision-database provision-redis buy-domain provision-dns provision-storage provision-email provision-captcha provision-phone setup-monitoring provision-firewall setup-backups setup-seo manage-env go-live-check"
PROJECT_AGENTS="design-critic code-critic"

# --------------------------------------------------------------------------------------------
install_global() {
  mkdir -p "$CLAUDE_HOME/skills" "$CLAUDE_HOME"
  for s in kickoff learn; do
    local dst="$CLAUDE_HOME/skills/$s"
    if [ -e "$dst/SKILL.md" ] && ! grep -qF "$SKILL_MARK" "$dst/SKILL.md"; then
      say "skip    skill $s: a skill of your own is already at $dst"
      continue
    fi
    rm -rf "$dst"; cp -R "$TEMPLATE/global/skills/$s" "$dst"
    find "$dst" -type f -name '*.md' -exec sed -i.bak "s|{{TEMPLATE_DIR}}|$TEMPLATE|g" {} + && find "$dst" -name '*.bak' -delete
    printf '\n%s\n' "$SKILL_MARK" >> "$dst/SKILL.md"
    say "skill   $s"
  done

  # Owner rules: replace the block between the markers, keep everything else in ~/.claude/CLAUDE.md.
  local md="$CLAUDE_HOME/CLAUDE.md" block
  block="$(sed "s|{{TEMPLATE_DIR}}|$TEMPLATE|g" "$TEMPLATE/global/CLAUDE.md")"
  touch "$md"
  BLOCK="$block" node -e '
    const fs = require("fs"); const f = process.argv[1]; const b = process.env.BLOCK;
    let s = fs.readFileSync(f, "utf8");
    const start = s.indexOf("<!-- harness-template:begin"); const endMark = "<!-- harness-template:end -->";
    const end = s.indexOf(endMark);
    if (start !== -1 && end !== -1) s = s.slice(0, start) + b.trim() + s.slice(end + endMark.length);
    else s = (s.trim() ? s.trimEnd() + "\n\n" : "") + b.trim() + "\n";
    fs.writeFileSync(f, s.endsWith("\n") ? s : s + "\n");
  ' "$md"
  say "rules   $md (harness block)"

  mkdir -p "$HARNESS_HOME" && chmod 700 "$HARNESS_HOME"
  if [ ! -f "$HARNESS_HOME/credentials.env" ]; then
    cat > "$HARNESS_HOME/credentials.env" <<'CREDS'
# Account-wide keys for every harness project. One NAME=value per line, no quotes.
# Only .harness/bin/harness reads this file; agents never do. Never paste these into a chat.
# `harness creds check` in a project lists which ones that project needs and where to get them.
#
# vercel.com/account/tokens (optional if `vercel login` works on this machine)
VERCEL_TOKEN=
# supabase.com/dashboard/account/tokens
SUPABASE_ACCESS_TOKEN=
# console.neon.tech → Account settings → API keys
NEON_API_KEY=
# console.upstash.com → Account → Management API
UPSTASH_EMAIL=
UPSTASH_API_KEY=
# dash.cloudflare.com → My Profile → API Tokens (template "Create Additional Tokens"); Account ID from any domain's overview
CLOUDFLARE_API_TOKEN=
CLOUDFLARE_ACCOUNT_ID=
# resend.com/api-keys (full access; the apps get sending-only keys made from it)
RESEND_API_KEY=
# app.prelude.so → API keys (only for phone verification)
PRELUDE_API_KEY=
# sentry.io → Settings → Auth Tokens (project:write, org:read) and your organisation slug
SENTRY_AUTH_TOKEN=
SENTRY_ORG=
CREDS
    chmod 600 "$HARNESS_HOME/credentials.env"
    say "created $HARNESS_HOME/credentials.env (fill in the keys you use)"
  fi

  if [ "$NO_THIRD" = "0" ]; then
    install_third_party
  fi
  date -u +%Y-%m-%dT%H:%M:%SZ > "$HARNESS_HOME/last-skill-update"
}

# Third-party skills and plugins, installed globally for Claude Code:
#   design: Impeccable, Vercel's web-design-guidelines, Emil Kowalski's apple-design, fix-layout-shift and mobile-native · loops: Loopy
#   readable replies: caveman (terse voice), i-have-adhd (answer first, short lists),
#   visual-explainer (HTML pages instead of walls of text), archify (diagrams),
#   Understand-Anything (codebase knowledge graph, on demand)
# They update weekly through the projects' session-start hook.
install_third_party() {
  command -v npx >/dev/null 2>&1 || { say "skip    third-party skills: npx not found"; return; }
  run_quiet() { # name, command…
    local name="$1"; shift
    local t=""; command -v timeout >/dev/null 2>&1 && t="timeout 300"; command -v gtimeout >/dev/null 2>&1 && t="gtimeout 300"
    if $t "$@" </dev/null >/tmp/harness-install-$name.log 2>&1; then say "skill   $name (third-party)"
    else say "WARN    $name did not install. Run it yourself: $* (log: /tmp/harness-install-$name.log)"; fi
  }
  # design
  run_quiet web-design-guidelines npx -y skills add vercel-labs/agent-skills --skill web-design-guidelines -a claude-code -g -y
  run_quiet emil-design npx -y skills add emilkowalski/skills --skill apple-design --skill fix-layout-shift --skill mobile-native -a claude-code -g -y
  run_quiet impeccable npx -y impeccable install --providers=claude --scope=global -y
  # loops
  run_quiet loopy npx -y skills add Forward-Future/loopy --skill loopy -a claude-code -g -y
  # readable replies and visual explanations
  run_quiet archify npx -y skills add tt-a1i/archify --skill archify -a claude-code -g -y --copy
  if command -v claude >/dev/null 2>&1; then
    plugin caveman JuliusBrussee/caveman caveman@caveman
    plugin i-have-adhd ayghri/i-have-adhd i-have-adhd@i-have-adhd
    plugin visual-explainer nicobailon/visual-explainer visual-explainer@visual-explainer-marketplace
    plugin understand-anything Egonex-AI/Understand-Anything understand-anything
  else
    say "skip    Claude Code plugins (caveman, i-have-adhd, visual-explainer, understand-anything): the claude CLI is not on PATH"
  fi
}

# A Claude Code plugin from a GitHub marketplace (user scope). label, owner/repo, plugin[@marketplace]
plugin() {
  local label="$1" repo="$2" name="$3"
  local t=""; command -v timeout >/dev/null 2>&1 && t="timeout 300"; command -v gtimeout >/dev/null 2>&1 && t="gtimeout 300"
  if $t claude plugin marketplace add "$repo" </dev/null >"/tmp/harness-install-$label.log" 2>&1 || grep -qi "already" "/tmp/harness-install-$label.log"; then
    if $t claude plugin install "$name" </dev/null >>"/tmp/harness-install-$label.log" 2>&1 || grep -qi "already installed" "/tmp/harness-install-$label.log"; then
      say "plugin  $label"
      return
    fi
  fi
  say "WARN    plugin $label did not install. In Claude Code run: /plugin marketplace add $repo  then  /plugin install $name (log: /tmp/harness-install-$label.log)"
}

remove_global() {
  for s in kickoff learn; do
    local dst="$CLAUDE_HOME/skills/$s"
    if [ -f "$dst/SKILL.md" ] && grep -qF "$SKILL_MARK" "$dst/SKILL.md"; then rm -rf "$dst"; say "removed skill $s"; fi
  done
  if [ -f "$CLAUDE_HOME/CLAUDE.md" ]; then
    node -e '
      const fs = require("fs"); const f = process.argv[1]; let s = fs.readFileSync(f, "utf8");
      const a = s.indexOf("<!-- harness-template:begin"); const e = "<!-- harness-template:end -->"; const b = s.indexOf(e);
      if (a !== -1 && b !== -1) { s = (s.slice(0, a) + s.slice(b + e.length)).replace(/\n{3,}/g, "\n\n"); fs.writeFileSync(f, s); }
    ' "$CLAUDE_HOME/CLAUDE.md"
    say "removed the harness block from $CLAUDE_HOME/CLAUDE.md"
  fi
  say "Credentials in $HARNESS_HOME were left alone. Third-party skills: npx skills remove / npx impeccable uninstall."
}

# --------------------------------------------------------------------------------------------
# Copy project/ into a folder. mode=new: everything; mode=existing: never overwrite a file.
copy_project() {
  local dir="$1" mode="$2"
  (cd "$TEMPLATE/project" && find . -type f) | while IFS= read -r rel; do
    rel="${rel#./}"
    local src="$TEMPLATE/project/$rel" dst="$dir/$rel"
    [ "$rel" = ".harness/gitignore" ] && continue
    if [ -e "$dst" ]; then
      if [ "$rel" = "CLAUDE.md" ] && [ "$mode" = "existing" ]; then
        cp "$src" "$dir/CLAUDE.harness.md"; say "kept    CLAUDE.md (the harness version is CLAUDE.harness.md: /kickoff merges it)"
      elif [ "$rel" = ".claude/settings.json" ]; then
        merge_settings "$src" "$dst"; say "merged  .claude/settings.json"
      else
        say "kept    $rel (exists)"
      fi
      continue
    fi
    mkdir -p "$(dirname "$dst")"; cp "$src" "$dst"
  done
  chmod +x "$dir/.harness/loop.sh" "$dir/.harness/gate.sh" "$dir/.harness/bin/harness" "$dir/.harness/bin/"*.mjs "$dir/.claude/hooks/"*.mjs 2>/dev/null || true
  # .gitignore lines
  touch "$dir/.gitignore"
  while IFS= read -r line; do
    [ -z "$line" ] && continue
    grep -qxF "$line" "$dir/.gitignore" || echo "$line" >> "$dir/.gitignore"
  done < "$TEMPLATE/project/.harness/gitignore"
  mkdir -p "$dir/.loop"
  node -e '
    const fs=require("fs"); const f=process.argv[1]; let s={}; try{s=JSON.parse(fs.readFileSync(f,"utf8"))}catch{}
    s.installed ??= new Date().toISOString().slice(0,10); s.template = process.argv[2];
    fs.writeFileSync(f, JSON.stringify(s,null,2)+"\n");
  ' "$dir/.harness/state.json" "$(template_version)"
  echo "$(template_version)" > "$dir/.harness/version"
}

# Union of permissions, our hooks added once; the project's own settings stay.
merge_settings() {
  node -e '
    const fs = require("fs");
    const ours = JSON.parse(fs.readFileSync(process.argv[1], "utf8"));
    const theirs = JSON.parse(fs.readFileSync(process.argv[2], "utf8"));
    theirs.permissions ??= {};
    for (const k of ["allow", "ask", "deny"]) {
      const set = new Set(theirs.permissions[k] ?? []);
      for (const x of ours.permissions?.[k] ?? []) set.add(x);
      if (set.size) theirs.permissions[k] = [...set];
    }
    theirs.hooks ??= {};
    for (const [event, groups] of Object.entries(ours.hooks ?? {})) {
      theirs.hooks[event] ??= [];
      for (const g of groups) {
        const cmd = g.hooks[0].command;
        const present = theirs.hooks[event].some((x) => (x.hooks ?? []).some((h) => h.command === cmd));
        if (!present) theirs.hooks[event].push(g);
      }
    }
    fs.writeFileSync(process.argv[2], JSON.stringify(theirs, null, 2) + "\n");
  ' "$1" "$2"
}

apply_preset() {
  local dir="$1" preset="$2"
  [ -z "$preset" ] || [ "$preset" = "none" ] && return 0
  local pdir="$TEMPLATE/presets/$preset"
  [ -d "$pdir" ] || { say "unknown preset $preset (presets: $(ls "$TEMPLATE/presets" | tr '\n' ' '))"; exit 2; }
  node -e '
    const fs = require("fs");
    const [pj, preset] = [process.argv[1], JSON.parse(fs.readFileSync(process.argv[2], "utf8"))];
    const c = JSON.parse(fs.readFileSync(pj, "utf8"));
    const unfilled = (v) => typeof v === "string" ? v.includes("{{FILL") : Array.isArray(v) ? v.some(unfilled) : v && typeof v === "object" ? Object.values(v).some(unfilled) : false;
    c.preset = preset.preset;
    c.packageManager = preset.packageManager ?? c.packageManager;
    if (!c.services?.length) c.services = preset.services ?? [];
    if (!c.gate || unfilled(c.gate)) c.gate = preset.gate;
    if (!c.ratchet?.length) c.ratchet = preset.ratchet ?? [];
    // the preset knows how its app starts and where it answers; routes, viewports and themes stay
    c.screens = { ...(c.screens ?? {}), ...(preset.screens ?? {}), routes: c.screens?.routes ?? [] };
    if (preset.devDependencies) c.devDependencies = preset.devDependencies;
    fs.writeFileSync(pj, JSON.stringify(c, null, 2) + "\n");
  ' "$dir/ops/project.json" "$pdir/preset.json"
  # CLAUDE.md (or CLAUDE.harness.md in adopt mode): the preset's Stack / Commands / Conventions
  local md="$dir/CLAUDE.md"; [ -f "$dir/CLAUDE.harness.md" ] && md="$dir/CLAUDE.harness.md"
  node -e '
    const fs = require("fs"); const [mdFile, stackFile] = process.argv.slice(1);
    let md = fs.readFileSync(mdFile, "utf8"); const stack = fs.readFileSync(stackFile, "utf8");
    const sections = {}; let cur = null;
    for (const line of stack.split("\n")) { const m = line.match(/^## (.+)$/); if (m) { cur = m[1].split(" (")[0]; sections[cur] = []; } else if (cur) sections[cur].push(line); }
    const lines = md.split("\n"); let heading = null; const out = [];
    for (const line of lines) {
      const m = line.match(/^## (.+)$/); if (m) heading = m[1].split(" (")[0];
      if (line.startsWith("{{FILL: from the preset") && heading && sections[heading]) out.push(...sections[heading].join("\n").trim().split("\n"));
      else out.push(line);
    }
    fs.writeFileSync(mdFile, out.join("\n"));
  ' "$md" "$pdir/CLAUDE.stack.md"
  mkdir -p "$dir/.claude/rules"
  for f in "$pdir"/rules/*.md; do [ -e "$dir/.claude/rules/$(basename "$f")" ] || cp "$f" "$dir/.claude/rules/"; done
  for f in .dependency-cruiser.cjs knip.json eslint.design.mjs; do
    [ -f "$pdir/$f" ] && { [ -e "$dir/$f" ] && say "kept    $f (exists)" || cp "$pdir/$f" "$dir/$f"; }
  done
  if [ -d "$pdir/e2e" ]; then
    mkdir -p "$dir/e2e"
    for f in "$pdir"/e2e/*; do [ -e "$dir/e2e/$(basename "$f")" ] && say "kept    e2e/$(basename "$f") (exists)" || cp "$f" "$dir/e2e/"; done
  fi
  if [ -f "$pdir/ci.yml" ]; then
    mkdir -p "$dir/.github/workflows"
    [ -e "$dir/.github/workflows/ci.yml" ] && say "kept    .github/workflows/ci.yml (exists; add the fast gate to it)" || cp "$pdir/ci.yml" "$dir/.github/workflows/ci.yml"
  fi
  say "preset  $preset (gate, ratchet, screens, rules, configs; dev tools to add in M0: $(node -e 'console.log((require(process.argv[1]).devDependencies??[]).join(", "))' "$pdir/preset.json"))"
}

# --------------------------------------------------------------------------------------------
case "$CMD" in
  global)
    install_global
    say ""; say "Done. In any Claude Code session: \"/kickoff\" for a new product or to adopt a repo." ;;

  remove-global) remove_global ;;

  new|existing)
    [ -n "$TARGET" ] || { say "Usage: $0 $CMD <dir> [--preset dren-stack|next-lite|none]"; exit 2; }
    mkdir -p "$TARGET"; TARGET="$(cd "$TARGET" && pwd)"
    if [ "$CMD" = "new" ] && [ -n "$(ls -A "$TARGET" 2>/dev/null | grep -v '^\.git$' || true)" ]; then
      say "$TARGET is not empty. Use: $0 existing $TARGET"; exit 2
    fi
    if [ "$CMD" = "existing" ] && [ -d "$TARGET/.harness" ]; then
      say "$TARGET already has the harness. Use: $0 update $TARGET"; exit 2
    fi
    [ -d "$TARGET/.git" ] || git -C "$TARGET" init -q -b main
    copy_project "$TARGET" "$CMD"
    apply_preset "$TARGET" "$PRESET"
    if [ "$NO_GLOBAL" = "0" ] && ! grep -qF "$SKILL_MARK" "$CLAUDE_HOME/skills/kickoff/SKILL.md" 2>/dev/null; then install_global; fi
    say ""
    say "Harness installed in $TARGET (template $(template_version))."
    say "Next: open Claude Code in that folder and run /kickoff. Nothing is built before the spec is approved." ;;

  update)
    [ -n "$TARGET" ] && [ -d "$TARGET/.harness" ] || { say "Usage: $0 update <project with .harness/>"; exit 2; }
    TARGET="$(cd "$TARGET" && pwd)"
    for rel in .harness/bin .harness/prompts .harness/templates .harness/loop.sh .harness/gate.sh .claude/hooks docs/quality changes/_template; do
      rm -rf "${TARGET:?}/$rel"; mkdir -p "$(dirname "$TARGET/$rel")"; cp -R "$TEMPLATE/project/$rel" "$TARGET/$rel"
      say "updated $rel"
    done
    for s in $PROJECT_SKILLS; do rm -rf "$TARGET/.claude/skills/$s"; mkdir -p "$TARGET/.claude/skills"; cp -R "$TEMPLATE/project/.claude/skills/$s" "$TARGET/.claude/skills/$s"; done
    say "updated .claude/skills ($(echo $PROJECT_SKILLS | wc -w) template skills; your own skills untouched)"
    for a in $PROJECT_AGENTS; do mkdir -p "$TARGET/.claude/agents"; cp "$TEMPLATE/project/.claude/agents/$a.md" "$TARGET/.claude/agents/$a.md"; done
    say "updated .claude/agents (critics)"
    merge_settings "$TEMPLATE/project/.claude/settings.json" "$TARGET/.claude/settings.json"; say "merged  .claude/settings.json"
    chmod +x "$TARGET/.harness/loop.sh" "$TARGET/.harness/gate.sh" "$TARGET/.harness/bin/harness" "$TARGET/.harness/bin/"*.mjs "$TARGET/.claude/hooks/"*.mjs
    echo "$(template_version)" > "$TARGET/.harness/version"
    node -e 'const fs=require("fs");const f=process.argv[1];let s={};try{s=JSON.parse(fs.readFileSync(f,"utf8"))}catch{};s.template=process.argv[2];fs.writeFileSync(f,JSON.stringify(s,null,2)+"\n")' "$TARGET/.harness/state.json" "$(template_version)"
    say ""; say "Updated to template $(template_version). Your filled files (specs, PLAN, DESIGN, CLAUDE.md, ops/, rubric, memory) were not touched."
    say "Review: git -C $TARGET diff --stat, then commit (harness: update from template $(template_version))." ;;

  *) sed -n '2,12p' "$0"; exit 2 ;;
esac
