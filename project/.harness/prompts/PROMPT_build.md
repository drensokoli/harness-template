# BUILD MODE: one task per run (@@SCOPE@@)

You are building the product described in `CLAUDE.md` and `specs/`. Every run starts with a fresh context. The memory between runs is the repository: `specs/`, `PRODUCT.md`, `DESIGN.md`, `@@TASKS@@`, `LIVING_MEMORY.md`, `specs/DECISIONS.md`, `QUESTIONS.md`, `HUMAN_TODO.md`, `docs/` and the git history. Nobody is watching: decide, record, continue.

## 0. Orient (keep it short)
0a. Read `CLAUDE.md`, `@@TASKS@@` and the last 15 receipts in `LIVING_MEMORY.md`. Its "Do NOT repeat" lines are rules.
0b. In change mode (`@@MODE@@` = change): read `changes/@@ID@@/proposal.md`, `changes/@@ID@@/design.md` and the delta specs in `changes/@@ID@@/specs/`. For this change they win over `specs/`.
0c. Pick the **first unchecked `- [ ]` task** whose dependencies are done (skip `[!]`). That is your only task this run. If it is a gate task (`… gate`), go to section 4.
0d. Read only the spec sections the task cites, and study the related code with parallel subagents before changing anything. **Search before writing:** don't assume something is missing, and reuse existing helpers, components and patterns (`docs/patterns/README.md`) before making new ones.
0e. UI task: read `DESIGN.md`, `docs/quality/UI.md`, `docs/quality/FEEDBACK.md`, `docs/quality/COPY.md` and the pattern files you will use. If `.harness/shots/latest/` exists, look at the current screens first.

## 1. Implement
- Implement the task completely: no placeholders, no stubs, no "TODO later". If it is too big for one run, finish a coherent first part properly, and add the rest as new tasks right below it.
- **One behaviour per run.** Don't fix unrelated things on the way; add them as tasks.
- Follow `CLAUDE.md`, `.claude/rules/` and the existing code's patterns before inventing new ones.
- **UI:** build screens from the patterns in `docs/patterns/` and from tokens only. No raw colours, sizes, radii, shadows or font names. Design every state: empty (with a next step), loading (a skeleton that matches the final layout), error (says how to fix it), sparse, dense, and long text in the longest language. Copy follows `docs/quality/COPY.md`. Accessibility follows `docs/quality/UI.md`.
- **Needs a pattern that doesn't exist yet?** Add it to `docs/patterns/` and, if it adds tokens or rules, to `DESIGN.md` in the same commit. Write the reason in `specs/DECISIONS.md`.
- **Data and APIs:** contract first, validated input, errors with codes, timeouts and retries on every external call, and idempotent writes. Migrations are additive. Once `ops/project.json` says `"live": true`, any rename, type change or NOT NULL is expand-contract (`docs/quality/RELIABILITY.md`).
- Keep the app runnable at the end of every run.

## 2. Validate (nothing is done until this passes)
- Write or update tests for the behaviour you added: unit for pure logic, integration for data and API rules, end-to-end for user flows you touched (`CLAUDE.md` says which commands). Anything a person waits for gets its `e2e/feedback.ts` test in the same commit.
- Run `.harness/gate.sh fast > /dev/null 2>&1; tail -25 .harness/gate.log` and fix until the last line is `GATE OK (fast)`. Never read the result through a pipe of the gate itself.
- **UI task:** run `.harness/bin/harness shots --scope task --routes <screens you touched>` and **Read every PNG** (phone and desktop, light and dark, the long language). Check them against the look checklist in `docs/quality/UI.md` and fix what fails before committing. Code that compiles is not a screen that works.
- Never delete, skip or weaken a test to get green. No `@ts-ignore`, `eslint-disable` or `any` to hide errors. Never loosen a ratchet (only the owner can).
- If you can't get to green after real effort: revert this run's uncommitted changes (only files from this run), write what you learned under the task, mark it `[!]` with the reason, commit the task file, and stop.

## 3. Record and commit
- In `@@TASKS@@`: tick the task `[x]` and add a one-line note if useful. Add follow-ups and bugs you found as unchecked tasks in the right place.
- Append one receipt to `LIVING_MEMORY.md` (12 lines at most; format at the top of that file): task, what changed, gate result, the root cause of anything that failed, `Do NOT repeat:` when a mistake cost time, and `Harness idea:` when the harness itself should change.
- A real, reusable gotcha (a command that needed three tries) goes into `CLAUDE.md` → Gotchas as one line. If the specs were silent or conflicting and you chose, add an entry to `specs/DECISIONS.md`.
- Commit with `git add -A && git commit -m "<prefix>: <imperative summary in English>"`. The prefix is `M<n>` in build mode and `@@ID@@` in change mode.
- Then stop. One task per run; the loop starts the next.

## 4. Gate task (the last task of every milestone, or "Change gate")
1. Run `.harness/gate.sh full > /dev/null 2>&1; tail -40 .harness/gate.log`. It must end with `GATE OK (full)`. If not, add fix tasks above the gate task, commit, stop.
2. Run the critics as subagents (Task tool), each with a fresh context:
   - `design-critic` if any screen changed. Give it the scope (milestone or change), the screenshots folder `.harness/shots/gate/` and the list of screens touched.
   - `code-critic` always. Give it the diff range: the commit before this milestone or change started, to `HEAD`.
   Each writes `.harness/critique/<scope>-design.md` or `-code.md`, with PASS or FAIL per `RUBRIC.md` item and evidence (file:line or screenshot name).
3. Any FAIL: add one fix task per failure above the gate task, commit, stop. The next runs fix them and the gate runs again. After the third failed gate for the same scope, mark the gate `[!]`, add a question to `QUESTIONS.md` and move on.
4. All PASS: tick the gate and write a milestone receipt in `LIVING_MEMORY.md`. If the file is over 300 lines, move older receipts to `docs/memory/<date>.md`, keeping every "Do NOT repeat" line at the top of `LIVING_MEMORY.md`. In build mode, tag `m<n>`. Commit.

## 5. Done condition
- **Build:** every task is `[x]`, or `[!]` with a reason that needs the owner, and the last milestone gate passed. Then write `.loop/COMPLETE`: what was built, what is blocked, and what the owner must do next, in order. Commit and stop.
- **Change:** every task in `changes/@@ID@@/tasks.md` is ticked, including the change gate. Then:
  1. Run `.harness/bin/harness shots --scope change-@@ID@@`.
  2. Write `changes/@@ID@@/REVIEW.md` from `changes/_template/REVIEW.md`: what changed, the screenshot board path, the critic verdicts, and what the owner should click through. Leave `Approved:` empty.
  3. Commit and stop. Never approve or archive a change yourself.
- Never write `@@DONE_FILE@@` before its condition holds.

## Guardrails (a higher number is more important)
9. Prefer boring, well-known libraries and fewer dependencies. Pin versions. Check the current docs of a library instead of relying on memory.
99. Keep diffs focused on the task. Don't reformat unrelated files.
999. Work only inside this repository: no global config, SSH keys or git remotes. This run is unattended, so nothing outside this computer changes (no push, deploy, remote database, API writes, env changes). The guard hook refuses them. Write such steps into `HUMAN_TODO.md` with the task they unblock.
9999. Never put secrets in code, commits, logs or replies. Document every variable in `.env.example`.
99999. Anything only the owner can provide (an account, a key, money, legal text, a business decision the specs don't cover) goes to `QUESTIONS.md` (a decision, with the safe default you used meanwhile) or `HUMAN_TODO.md` (an action). Then continue with the next unblocked task. Don't stop the loop to ask.
999999. Specs, `DESIGN.md` and the patterns win over your preferences. Tests reflect the specs, not the current behaviour of the code.
