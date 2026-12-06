# Adopt mode: bring an existing repo under the harness

For projects that already exist (VeshDesh, Zanora, Rrafsh, Rafti …). The goal is not to rebuild. It is to make every future change go through the same spec → loop → gate → critic → review path, and to stop the code and the design from getting worse from today on.

## 1. Install without overwriting
`{{TEMPLATE_DIR}}/install.sh existing <repo> --preset <preset>`. It copies the harness files, but never overwrites an existing file:
- An existing `CLAUDE.md` is kept, and the harness version is written next to it as `CLAUDE.harness.md` for you to merge.
- `.claude/settings.json` is merged: hooks added, existing permissions kept, harness permissions appended.
- Existing skills and agents with the same name are kept.

## 2. Read what is there (parallel subagents)
- The existing instructions and state: `CLAUDE.md`, `AGENTS.md`, `SPEC.md`, `specs/`, `docs/PLAN.md` or `IMPLEMENTATION_PLAN.md`, `PROGRESS.md`, `DECISIONS.md`, `HUMAN_TODO.md`, `QUESTIONS.md`, `docs/LESSONS.md`, `.claude/rules/`, `ops/launch/`, existing hooks and loop scripts.
- The code: the layout, the routes and screens, the data model (migrations), the UI package (tokens, themes, components), the tests, and how the gate commands are spelled (`package.json` scripts).

## 3. Map, don't duplicate
- Specs: write `specs/` as **the current behaviour** (from the existing spec and the code; where they disagree, the code is the truth and the gap becomes a question or a change proposal). Keep the old spec file under `docs/archive/`.
- Plan: if the first build is finished, write `.loop/COMPLETE` with a summary, so the session-start hook routes new work to `/change`. Unfinished items of the old plan become the first change proposals (one per coherent group), not a revived plan.
- State files: move open human items into `HUMAN_TODO.md`, open questions into `QUESTIONS.md`, decisions into `specs/DECISIONS.md` (append, with dates), lessons into `docs/LESSONS.md` → "This project". Leave the old files with one line at the top pointing to the new place, or move them to `docs/archive/`.
- Old loop machinery (`scripts/agent-loop.sh`, `loop.sh`, `continue-until-done.sh`, `PROMPT_*.md`): move it to `docs/archive/old-loop/` once the harness hooks work, and remove the old Stop hook from `.claude/settings.json` so two hooks don't fight.
- Old permissions that contradict the harness autonomy table (VeshDesh denies `git push`, `vercel` and edits to `.claude/**`): show the owner the list and remove the ones he no longer wants. The guard hook already keeps unattended runs local, so a blanket deny only blocks the launch work he asked the agent to do.
- The old CLAUDE.md's stack, commands, conventions and gotchas go into the harness `CLAUDE.md` sections. The owner rules are global now: drop duplicates.

## 4. The design system as it is
- `DESIGN.md` from the real tokens (theme files, brand JSON, Tailwind config) and the real components. Write down what the product actually is, then a short "Inconsistencies found" list: these become polish items.
- `docs/patterns/README.md` from the existing components and screens: one reference implementation per pattern, and duplicates listed.
- `ops/project.json` → `screens.routes` with every real screen; run `harness shots --scope adopt --metrics` and read every PNG.

## 5. Baselines
- Wire the preset's quality tools (dependency-cruiser, knip, axe, Impeccable detector) to the existing code. Expect many findings.
- Run `.harness/gate.sh full`: the first ratchet run records today's numbers as baselines. From now on they can only go down. Don't try to fix everything at once.
- Fix the gate commands until the deterministic part passes. What can't be fixed quickly becomes a polish or maintain item.

## 6. Short interview, then approval
Ask only what adoption needs:
- what bothers the owner most today (screens, flows, bugs)
- what is next on their list
- which references and anti-references they want for the product's look
Then the summary:
- what the harness found (specs written, inconsistencies, baselines, the worst screens from the critic)
- the first 3–5 proposals: a polish loop, and changes in priority order
The owner approves; write `Approved:` in `specs/00-overview.md` and commit. Suggest starting with `.harness/loop.sh polish` (quick visible wins) and then the top `/change`.
