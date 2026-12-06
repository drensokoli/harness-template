# Shared helpers for the template's tests. Each test file sources this.
set -uo pipefail
TEMPLATE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PASS=0; FAIL=0
TMP_ROOT="$(mktemp -d)"
export HOME="$TMP_ROOT/home"; mkdir -p "$HOME"
export HARNESS_HOME="$HOME/.config/harness"
export HARNESS_NO_SKILL_UPDATE=1
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
cleanup() { rm -rf "$TMP_ROOT"; }
trap cleanup EXIT

ok()   { PASS=$((PASS + 1)); printf '  ok    %s\n' "$1"; }
bad()  { FAIL=$((FAIL + 1)); printf '  FAIL  %s\n' "$1"; [ -n "${2:-}" ] && printf '        %s\n' "$2"; }
check() { # description, command…
  local d="$1"; shift
  if "$@" >/dev/null 2>&1; then ok "$d"; else bad "$d" "command: $*"; fi
}
check_not() {
  local d="$1"; shift
  if "$@" >/dev/null 2>&1; then bad "$d" "expected failure: $*"; else ok "$d"; fi
}
contains() { # description, file-or-string, needle
  local hay="$2"; [ -f "$2" ] && hay="$(cat "$2")"
  if printf '%s' "$hay" | grep -qF -- "$3"; then ok "$1"; else bad "$1" "missing: $3"; fi
}
lacks() {
  local hay="$2"; [ -f "$2" ] && hay="$(cat "$2")"
  if printf '%s' "$hay" | grep -qF -- "$3"; then bad "$1" "should not contain: $3"; else ok "$1"; fi
}
equals() { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1" "got [$2], want [$3]"; fi; }

# A fresh project with the harness installed (no preset unless given), filled and approved.
new_project() { # dir [preset]
  "$TEMPLATE/install.sh" new "$1" ${2:+--preset "$2"} --no-third-party >/dev/null
}
fill_project() { # dir: replace every {{FILL…}} so check-filled passes, approve the spec
  local dir="$1"
  (cd "$dir" && grep -rl '{{FILL' --include='*.md' --include='*.json' . | while read -r f; do
     sed -i.bak -E 's/\{\{FILL[^}]*\}\}/filled/g' "$f" && rm -f "$f.bak"; done)
  sed -i.bak -E 's/^Approved:.*/Approved: 2026-12-06/' "$dir/specs/00-overview.md" && rm -f "$dir/specs/00-overview.md.bak"
  node -e '
    const fs=require("fs");const f=process.argv[1];const c=JSON.parse(fs.readFileSync(f,"utf8"));
    c.name="Testapp";c.slug="testapp";c.domain="testapp.example";c.gate={fast:["true"],full:["true"],advisory:[]};c.ratchet=[];c.screens.routes=[];
    fs.writeFileSync(f,JSON.stringify(c,null,2));' "$dir/ops/project.json"
  git -C "$dir" add -A >/dev/null && git -C "$dir" commit -qm init >/dev/null
}
H() { node "$PROJ/.harness/bin/harness.mjs" "$@"; }
summary() { printf '%s: %d passed, %d failed\n' "$(basename "$0")" "$PASS" "$FAIL"; [ "$FAIL" -eq 0 ]; }
