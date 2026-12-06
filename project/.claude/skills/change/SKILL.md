---
name: change
description: Start, run, review or archive a feature, change or redesign in a project that is already built (after kickoff). Use whenever the owner asks for something new or different ("add …", "change …", "I want …", "redesign …", "make X work like Y"), or says "continue the change", "review it", "archive it". Small bug fixes and copy tweaks under ~50 lines take the quick fix path in CLAUDE.md instead.
---

# /change: features after the first build, at the same quality

The first build got a spec, a plan, gates and critics. Work added afterwards needs the same, or the product slowly turns into a patchwork. This skill is that machinery, sized to the change.

## 0. Is it a change?
- **Quick fix** (a bug, a copy tweak, a style fix within existing patterns, no new screen, no data change, under ~50 lines): follow the quick fix path in `CLAUDE.md`. Fix it, run `.harness/gate.sh fast`, take screenshots if UI changed, add a receipt, commit. Stop here.
- Anything else is a change. Many changes at once: one change folder each, unless they are truly one piece of work.
- Check `harness change list`: is a change already in progress or waiting for review? Finish or park that first, unless the owner says otherwise.

## 1. Understand (grill-me, sized to the change)
1. Read `specs/00-overview.md`, the spec files the request touches, `PRODUCT.md`, `DESIGN.md`, `docs/patterns/README.md`, and the related code (subagents for anything large). Look at the current screens (`harness shots --scope before-<id> --routes <affected>`).
2. Ask the questions whose answers change what gets built. Use AskUserQuestion: 1–4 questions per round, recommended option first, each answerable without having read your notes. Typical: the goal behind the request, who uses it, what happens at the edges (empty, error, permissions, money), phone vs desktop, what is out of scope, and how they will know it works. A small change needs one round; a big one, two or three.
3. Don't ask what the code, the specs or a sensible default already answer. Say what you assumed.

## 2. Write the change
Run `.harness/bin/harness change new <id>` (lowercase-words-with-dashes, e.g. `group-bookings`). Then fill:
- `proposal.md`: why, what (from the user's point of view), out of scope, affected specs, risks, size. Size L (11+ tasks): propose splitting.
- `specs/<NN-file>.md`: delta specs. ADDED, MODIFIED (the full new text) and REMOVED requirements, each requirement with GIVEN/WHEN/THEN scenarios. Requirement names match the existing ones exactly.
- `design.md`:
  - every screen and **every state** it shows
  - the pattern from `docs/patterns/` each one uses (a new pattern only with a reason)
  - copy in the default language
  - data, API and settings changes
  - migration and rollout (expand-contract and a feature switch if `ops/project.json` says `"live": true`)
  - tests
  - the screens to add to `ops/project.json` → `screens.routes`, including state variants (e.g. `search-empty` with `?q=zzzz`)
- `tasks.md`: one task per loop run, ordered data → logic → UI, each `- [ ] <what> [delta/design section] — verify: <how>`. Include tasks for every language, for adding the new screens to `screens.routes`, and for updating `docs/patterns/` or `DESIGN.md` if they change. The last task is always the change gate.

For anything visual and new (a new screen type, a redesign), show the owner the direction before they approve. Either render a quick HTML mock using tokens from `DESIGN.md`, or describe it against an existing screen ("like the bookings list, with a status column").

## 3. Approval
Give a short summary in the reply shape (≤ 12 lines): what will change, what won't, the risky part, how many tasks, and the mock if any. If it needs more, make a visual-explainer page (`/visual-explainer:generate-visual-plan`) and give 3 lines plus its path. Ask for approval. When the owner approves, write `Approved: <YYYY-MM-DD>` in `proposal.md` and commit (`<id>: proposal`). Never approve on their behalf.

## 4. Build (you start it; the owner never types a command)
- **Size S:** build it here, supervised. Run `.harness/bin/harness loop start change <id>`, then work the tasks exactly as `.harness/prompts/PROMPT_build.md` says (one task, gate, screenshots, receipt, commit, next). The Stop hook keeps you going until the change is done. Run `harness loop stop` when finished or when the owner wants to stop.
- **Size M and L:** run `.harness/bin/harness bg change <id>`. It starts the unattended loop in the background: one fresh session per task, stopping when `REVIEW.md` is written. Tell the owner in one line that it's running, roughly how long it will take (about 5–15 minutes per task), and that he can keep talking to you meanwhile. `harness bg status` shows progress; `harness bg stop` stops it after the current task.

Either way the change ends with the gate task: `gate.sh full`, design-critic and code-critic PASS, then `REVIEW.md` with the screenshot board (`.harness/shots/change-<id>/index.html`).

## 5. Review with the owner
When `REVIEW.md` exists: tell the owner at the top of your reply, in at most 5 lines, what changed, where the board is (open it for them if you can), and what to click through. For a big change, add a visual recap (`/visual-explainer:diff-review` over the change's commits) and link it instead of explaining in text. They approve by saying so; then write `Approved: <date>` in `REVIEW.md`. If they want changes, add tasks to `tasks.md`, remove `REVIEW.md`, and build again.

## 6. Archive (after the owner approved the review)
1. Merge every delta into `specs/`: add the ADDED requirements, replace the MODIFIED ones, delete the REMOVED ones. Keep the spec format. Update `specs/04-screens.md` and `docs/patterns/README.md` for new screens and patterns.
2. Tick `- [x] specs merged` (and the patterns line) in `REVIEW.md`.
3. Run `.harness/bin/harness change archive <id>`, commit (`<id>: archive`).
4. Deploying is separate. Before launch, a supervised session can push `main` (production follows `main`). Once live, ask first if the change has a migration.
5. Suggest `/learn` if the change produced "Do NOT repeat" lines or "Harness idea" lines.
