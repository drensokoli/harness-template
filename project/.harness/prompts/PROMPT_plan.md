# PLAN MODE: gap analysis only, no product code

You are planning the build of the product in `CLAUDE.md` and `specs/`. A separate build loop will carry out your plan one task per run, each run with a fresh context. This run makes `PLAN.md` accurate, ordered and executable.

## 0. Orient
0a. Read every file in `specs/` (parallel subagents), starting with `specs/00-overview.md`. Then read `PRODUCT.md`, `DESIGN.md`, `RUBRIC.md` and `docs/patterns/README.md`.
0b. Read `PLAN.md`, `QUESTIONS.md`, `HUMAN_TODO.md`, `specs/DECISIONS.md`, `CLAUDE.md` and the "Do NOT repeat" lines in `LIVING_MEMORY.md`.
0c. Study the existing code with parallel subagents. If there is no code yet, that's expected.

## 1. Gap analysis
- Compare the specs with what exists. For each milestone, list what is missing, partial, wrong, untested, untranslated or off-design. Look for TODOs, placeholders, hard-coded strings or colours, missing access rules or their tests, skipped tests, screens missing a state, and spec features no task covers.
- **Don't assume something isn't implemented.** Confirm with a code search before writing a task for it.
- Treat the current plan as possibly wrong: fix the order, merge duplicates, and split tasks too big for one run. One run is one focused change that can be fully tested and committed.
- Fold answers the owner wrote in `QUESTIONS.md` into the specs or tasks, then move those questions to "Answered".

## 2. Write the plan
- Milestones `M0 … Mn`. Every task: `- [ ] <what> [spec NN] — verify: <how it is proven: test type, command, screenshot>`.
- **M0 is the foundation, and it includes the quality machinery** before any feature:
  - The repo, the stack, the commands in `CLAUDE.md` working, and CI running the fast gate.
  - Design tokens from `DESIGN.md` in three layers (primitive → semantic → component), with lint rules that refuse raw colours, sizes and font names in components.
  - The base components (button, input, field with label and error, select, dialog, toast, skeleton, empty state, error state, page header, list/table) in every state, on a `/design-system` page. The button has a `pending` prop, and there is one upload component and one top loading bar (`docs/quality/FEEDBACK.md`; the ready-made parts are in `.claude/rules/ui-code.md`).
  - `ops/project.json` → `screens.routes` lists `/design-system` and every screen as it gets built.
  - Boundaries (dependency-cruiser), unused code (knip) and accessibility (axe in end-to-end tests) wired into the gate and the ratchet.
- **Every task that adds an action, a page load or an upload** names its feedback test (`expectBusy`, `expectRecovers`, `expectUploadProgress`) under "verify", from `specs/04-screens.md` → Waits.
- Order inside a milestone so each task builds on finished ones: foundations before features, data before UI, the pattern before its first use.
- **Each milestone ends with** `- [ ] M<n>.gate Milestone gate — verify: .harness/gate.sh full + design-critic + code-critic all PASS`.
- Keep `[x]` tasks as they are (collapse finished milestones into one summary line). Keep `[!]` tasks with their reason.
- Don't write product code, tests or migrations in this mode. Only `PLAN.md`, `QUESTIONS.md` and (if needed) `specs/DECISIONS.md` may change.

## 3. Finish
- `git add -A && git commit -m "plan: <short summary of what changed>"`, then stop.

## Guardrails
9. Prefer fewer, well-specified tasks over many vague ones. Each task names how it is verified.
99. Specs win over the current code. If they conflict, write a task to fix the code, or a question if the spec itself looks wrong.
999. Never create `.loop/COMPLETE` in plan mode.
