#!/usr/bin/env bash
# Checks the preset files: JSON valid, configs load, and the design lint rules catch what they claim.
# Needs npm registry access for eslint (skipped when offline).
source "$(dirname "$0")/lib.sh"
echo "presets"
for p in "$TEMPLATE"/presets/*/; do
  n="$(basename "$p")"
  check "$n: preset.json is valid" node -e 'JSON.parse(require("fs").readFileSync(process.argv[1]))' "$p/preset.json"
  check "$n: dependency-cruiser config loads" node -e 'const c=require(process.argv[1]); if(!c.forbidden.length) process.exit(1)' "$p/.dependency-cruiser.cjs"
  check "$n: CLAUDE.stack.md has the three sections" bash -c "grep -q '^## Stack' '$p/CLAUDE.stack.md' && grep -q '^## Commands' '$p/CLAUDE.stack.md' && grep -q '^## Conventions' '$p/CLAUDE.stack.md'"
  for r in "$p"/rules/*.md; do check "$n: rule $(basename "$r") has paths front matter" grep -q '^paths:' "$r"; done
done
check "dren-stack knip.json is valid" node -e 'JSON.parse(require("fs").readFileSync(process.argv[1]))' "$TEMPLATE/presets/dren-stack/knip.json"

W="$TMP_ROOT/lint"; mkdir -p "$W/apps/web/src/components" "$W/packages/ui/src"
if (cd "$W" && npm init -y >/dev/null 2>&1 && timeout 240 npm i -s eslint@9 @typescript-eslint/parser@8 >/dev/null 2>&1); then
  cp "$TEMPLATE/presets/dren-stack/eslint.design.mjs" "$W/"
  cat > "$W/eslint.config.mjs" <<'C'
import tsParser from "@typescript-eslint/parser";
import design from "./eslint.design.mjs";
export default [{ files: ["**/*.tsx", "**/*.ts"], languageOptions: { parser: tsParser, parserOptions: { ecmaFeatures: { jsx: true } } } }, ...design];
C
  cat > "$W/apps/web/src/components/Bad.tsx" <<'C'
export function Bad() {
  if (window.confirm("Sure?")) return null;
  return (
    <div className="p-[7px] text-[#333] transition-all" style={{ color: "#ff0000", padding: "13px" }}>
      <span style={{ background: "rgba(0,0,0,.5)" }}>x</span>
    </div>
  );
}
C
  cat > "$W/apps/web/src/components/Good.tsx" <<'C'
export function Good({ href }: { href: string }) {
  return (
    <a href={href} className="p-4 text-muted bg-surface rounded-md transition-colors w-[var(--sidebar)]">
      <span className="text-body">Rezervo</span>
    </a>
  );
}
C
  # Feedback rules: the shapes Zanora shipped (silent uploads) and the ones that are fine.
  mkdir -p "$W/apps/mobile/src/lib"
  cat > "$W/apps/mobile/src/Silent.tsx" <<'C'
export async function Silent({ file, api }: any) {
  await uploadPhoto("sq", file, "chat_photo", () => {});
  await uploadPhoto("sq", file, "chat_photo", () => undefined);
  await api.upload(file, { onProgress: () => {} });
  await file.createUploadTask("https://x").uploadAsync();
  return <button onClick={() => api.save()}>Ruaj</button>;
}
C
  cat > "$W/apps/mobile/src/Shown.tsx" <<'C'
export async function Shown({ file, api, setProgress }: any) {
  await uploadPhoto("sq", file, "chat_photo", (p: number) => setProgress(p));
  await api.upload(file, { onProgress: setProgress });
  return <Button pending={api.pending} onPress={() => {}}>Ruaj</Button>;
}
C
  cat > "$W/apps/mobile/src/lib/upload.ts" <<'C'
export const send = (file: any, onProgress: any) => file.createUploadTask("https://x", { onProgress }).uploadAsync();
C
  fb="$(cd "$W" && npx eslint apps/mobile -f json 2>/dev/null | node -e 'const r=JSON.parse(require("fs").readFileSync(0,"utf8"));for(const f of r)console.log(require("path").basename(f.filePath)+":"+f.messages.map(m=>m.line).join(","))')"
  contains "feedback lint flags every silent upload and the raw button" "$fb" "Silent.tsx:2,3,4,5,5,6"
  check "feedback lint passes uploads that show progress" grep -qx "Shown.tsx:" <<<"$fb"
  check "the shared upload module may talk to storage" grep -qx "upload.ts:" <<<"$fb"
  out="$(cd "$W" && npx eslint apps/web -f json 2>/dev/null)"
  bad="$(printf '%s' "$out" | node -e 'const r=JSON.parse(require("fs").readFileSync(0,"utf8"));for(const f of r)console.log(require("path").basename(f.filePath)+":"+f.messages.length)')"
  contains "design lint flags the bad component" "$bad" "Bad.tsx:"
  n="$(printf '%s' "$bad" | grep Bad.tsx | cut -d: -f2)"
  check "design lint finds at least 6 problems in it (got $n)" test "$n" -ge 6
  contains "design lint passes the good component" "$bad" "Good.tsx:0"
  msgs="$(printf '%s' "$out" | node -e 'const r=JSON.parse(require("fs").readFileSync(0,"utf8"));for(const f of r)for(const m of f.messages)console.log(m.message)')"
  contains "flags arbitrary Tailwind values" "$msgs" "Arbitrary Tailwind value"
  contains "flags window.confirm" "$msgs" "in-page dialog"
  contains "flags transition-all" "$msgs" "Never transition all"
  count="$(printf '%s' "$out" | node "$PWD/../project/.harness/bin/harness.mjs" count eslint 2>/dev/null || printf '%s' "$out" | node "$TEMPLATE/project/.harness/bin/harness.mjs" count eslint)"
  equals "harness count eslint matches the problems" "$count" "$n"
else
  echo "  skip  eslint not installable here (offline); design lint rules not exercised"
fi
summary
