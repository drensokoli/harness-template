# CLAUDE.md: {{FILL: product name}}

{{FILL: one sentence: what the product is, for whom, where}}. Product truth lives in `specs/` (current behaviour) and `PRODUCT.md` (audience, voice). The look lives in `DESIGN.md` and `docs/patterns/`. This file is the operational guide: keep it under ~100 lines, true and short.

## How work happens here (read first)
- **Dren just talks; you pick the flow and run it.** He doesn't remember commands, so never ask him to type one. The router hook (`.claude/hooks/route.mjs`) lists the flows with every message: question → short answer or a diagram; small fix → quick fix path; feature → `/change`; "continue" → `harness status` and the next step; go live → the launch skill; "looks bad" → design critic or polish; maintenance → maintain; "remember this" → `/learn`. Say which flow you picked in your first line.
- **Long loops run in the background:** `.harness/bin/harness bg build | change <id> | launch | maintain | polish` starts `.harness/loop.sh` detached; `harness bg status` shows progress; `harness bg stop` stops it after the current run. Start them yourself when the flow calls for it, and tell Dren in one line.
- **The first build** runs from `PLAN.md` (`LOOPS.md` explains every loop).
- **Everything after it (features, changes, redesigns) goes through `/change`:**
  1. Short interview.
  2. `changes/<id>/` with a proposal, delta specs, design and tasks.
  3. The owner approves.
  4. The loop builds it with the same gates.
  5. The critics review it, and the owner looks at the screenshot board.
  6. Archive merges the deltas into `specs/`.
  Never build a feature straight from a chat message.
- **Quick fix path** (a bug or a copy tweak, no new screen, no data change, under ~50 lines): fix it, run `.harness/gate.sh fast`, add a receipt to `LIVING_MEMORY.md`, commit. Anything bigger is a change.
- **State lives in files, not in your context:**
  - `PLAN.md` or `changes/<id>/tasks.md`: the tasks
  - `LIVING_MEMORY.md`: receipts and "Do NOT repeat" lines
  - `QUESTIONS.md`: decisions for the owner
  - `HUMAN_TODO.md`: actions for the owner
  - `specs/DECISIONS.md`: choices you made
- **Gate before every commit:** `.harness/gate.sh fast > /dev/null 2>&1; tail -20 .harness/gate.log` must end in `GATE OK`. Milestones and changes end with `gate.sh full` plus the `design-critic` and `code-critic` subagents (`RUBRIC.md`).
- **UI work:** read `DESIGN.md`, `docs/quality/UI.md`, `docs/quality/FEEDBACK.md` and the pattern you are using first. After the change, run `.harness/bin/harness shots --scope task --routes <screens>` and **look at the PNGs** before saying it is done.

## Stack
{{FILL: from the preset: languages, frameworks, hosting, database, the folder layout in a short code block}}

## Commands (all of these work; keep this list true)
{{FILL: from the preset: install, dev, dev stop, unit/integration/e2e tests, typecheck, lint, build, db start/reset/migrate/seed, one test file}}
- `.harness/gate.sh fast|full`: the gate (commands in `ops/project.json` → `gate`)
- `.harness/bin/harness status | shots | ratchet show | launch next | change list | doctor`

## Conventions
{{FILL: from the preset and the specs: money, time zone and formats, IDs, i18n languages, API shape, database rules, where logic lives, commit message prefixes}}
- Look through tokens only (`DESIGN.md`). No raw colours, sizes, radii, shadows or font names in components.
- Every user-facing text in every language the product offers. No string literals in UI code.

## What you may do without asking, and what needs a yes
| Without asking | Ask once, plainly, then act |
| --- | --- |
| Everything local: code, tests, local database, commits | Anything that costs money: a domain, a plan upgrade, a paid add-on. Show the exact price first. |
| In supervised sessions and the launch loop: push, create the repo, Vercel project, database, buckets, DNS records, env vars, email domain, captcha, keys **while there are no real users** (`ops/project.json` → `"live": false`) | Once `"live": true`: migrations, data fixes, sign-in or firewall changes on production |
| Reading logs, `harness env plan`, `harness api … GET` | Deleting anything outside this computer (project, bucket, DNS zone, domain, user data) |
| | Sending an email or message to a real person; posting on social accounts |
Unattended build, change, maintain and polish runs change **nothing** outside this computer (`.claude/hooks/guard.mjs` enforces it). A yes covers the thing asked, once.

## Secrets
- Account-wide tokens: `~/.config/harness/credentials.env`. This project's generated secrets: `~/.config/harness/<slug>.env`. **You never read these files and never print a secret.** Only `.harness/bin/harness` reads them: `harness creds check`, `harness api <service> …`, `harness env set NAME --from-credentials|--from-secret|--generate`, `harness run --creds NAME -- <cmd>`.
- A missing key: tell the owner the exact name, where to create it (`harness creds check` prints it), and that it goes into the file, not the chat.
- If the owner pastes a secret into the chat, don't repeat it. Tell them to rotate it and put the new one in the file.

## Gotchas (append short, real lessons here)
- Read results from files, not pipes: `cmd > out.log 2>&1; echo "exit $?"` before `tail`. A pipe into `tail` reports `tail`'s exit code.
