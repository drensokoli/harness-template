# LOOPS.md: the loops of this project

Every loop is bounded. Each one has a trigger, its inputs, the actions, how progress is checked, when it stops, its guardrails, and who gets the result. This follows the loop format of Loop Library / Loopy, so `/loopy` can read, audit and extend these. Shared machinery:

- `.harness/loop.sh <mode>`: unattended, one fresh `claude -p` run per item. The agent starts it in the background itself with `.harness/bin/harness bg <mode>`, so the owner never types it.
- `harness loop start <mode>`: supervised, the Stop hook keeps the session going.
- `.harness/gate.sh fast|full`: the checks.
- `.harness/bin/harness`: state, ratchet, screenshots, secrets.

All loops stop on `.loop/PAUSE`, after `STALL_LIMIT` runs without progress, or after 6 hours of errors (usage limits).

## kickoff (once per project)
- **Trigger:** the owner runs `/kickoff` in an empty folder, or in an existing repo (adopt mode).
- **Inputs:** the owner's idea, references, accounts; for adopt, the existing code.
- **Actions:** grill-me rounds → research → design direction (2–3 rendered options, the owner picks) → fill `PRODUCT.md`, `DESIGN.md`, `specs/`, `RUBRIC.md`, `CLAUDE.md`, `ops/*`, the patterns list → one-screen summary.
- **Verify:** `harness check-filled` passes, and the owner wrote `Approved: <date>` in `specs/00-overview.md`.
- **Stop:** the owner's approval, or the owner says stop.
- **Guardrails:** asks before assuming anything that would be expensive to redo; nothing is built before approval.
- **Handoff:** the plan loop.

## plan
- **Trigger:** `.harness/loop.sh plan [runs]` after kickoff, or when the specs changed a lot.
- **Inputs:** `specs/`, `DESIGN.md`, `RUBRIC.md`, the code, `QUESTIONS.md` answers.
- **Actions:** gap analysis → `PLAN.md` with milestones, verifiable tasks and a gate task per milestone. M0 includes the design system and the quality tooling.
- **Verify:** every spec section is covered by a task; every task names its proof.
- **Stop:** after the given number of runs (default 1).
- **Guardrails:** no product code.
- **Handoff:** the build loop.

## build
- **Trigger:** `.harness/loop.sh build` (unattended) or `harness loop start build` (supervised).
- **Inputs:** `PLAN.md`, `specs/`, `DESIGN.md`, `docs/patterns/`, `LIVING_MEMORY.md`.
- **Actions:** per run: one task → implement → tests → fast gate → screenshots for UI → tick → receipt → commit. At each milestone gate: full gate, design-critic and code-critic, fix tasks for every FAIL.
- **Verify:** `GATE OK`, critic PASS on every rubric item, the ratchet not worse.
- **Stop:** `.loop/COMPLETE` (every task done or blocked, last gate green); same task failing 3 times → `[!]` + question.
- **Guardrails:** nothing remote changes; no skipped or weakened tests; one behaviour per run; never loosen a ratchet.
- **Handoff:** `.loop/COMPLETE` and `HUMAN_TODO.md` → the owner, then the launch loop.

## change (every feature or change after the first build)
- **Trigger:** the owner asks for a feature, a change or a redesign → `/change` in a supervised session.
- **Inputs:** the request, `specs/`, `DESIGN.md`, `docs/patterns/`, the code.
- **Actions:**
  1. Short grill-me (sized to the change).
  2. `changes/<id>/` with `proposal.md`, delta specs (ADDED / MODIFIED / REMOVED), `design.md` (screens, states, patterns reused) and `tasks.md`.
  3. The owner approves (`Approved: <date>`).
  4. `.harness/loop.sh change <id>`, or supervised: tasks run like build tasks; the last task is the change gate (full gate + critics).
  5. `REVIEW.md` with a screenshot board.
  6. The owner approves the review.
  7. Merge the deltas into `specs/`, then `harness change archive <id>`.
- **Verify:** same as build; the owner's look at the board.
- **Stop:** `changes/<id>/REVIEW.md` written (the loop), then archive after approval (supervised).
- **Guardrails:** as build; a change never edits `specs/` directly before archive.
- **Handoff:** the owner reviews; deploy through the launch skills or a supervised session.

## launch
- **Trigger:** `.harness/loop.sh launch` or the `launch` skill.
- **Inputs:** `ops/launch/steps.json`, `ops/project.json` services, credentials.
- **Actions:** one step per run: `harness launch next` → the skill it names → verify → `done` / `wait` (owner) / `block`.
- **Verify:** each step's "done when" check.
- **Stop:** only the owner's steps are left (`harness launch human`).
- **Guardrails:** money, deletes and live data wait for the owner; secrets only through `harness`.
- **Handoff:** the owner's list at the top of the reply and in `HUMAN_TODO.md`.

## maintain (manual; the session-start hook reminds after `maintenanceDays`)
- **Trigger:** the owner runs `.harness/loop.sh maintain`.
- **Inputs:** outdated and vulnerable dependencies, the full gate, the ratchet, `LIVING_MEMORY.md`.
- **Actions:** the first run writes `.loop/maintain.md`; each next run does one item (majors one at a time).
- **Verify:** the full gate green; the ratchet held or improved.
- **Stop:** `.loop/maintain.done`.
- **Guardrails:** nothing remote; a major that breaks is reverted and marked `[!]`.
- **Handoff:** summary for the owner; redeploy is theirs.

## polish (manual; a design team's weekly quality session)
- **Trigger:** the owner runs `.harness/loop.sh polish`.
- **Inputs:** screenshots of every screen, the design-critic's full sweep, Impeccable's detector.
- **Actions:** the first run writes `.loop/polish.md` (≤ 30 small fixes, worst first); each next run fixes one at the right level (token → component → pattern → screen).
- **Verify:** the fast gate; before and after screenshots.
- **Stop:** `.loop/polish.done` with the before and after boards.
- **Guardrails:** no new features or dependencies; bigger redesigns become /change proposals.
- **Handoff:** the boards to the owner.

## learn (the outer loop)
- **Trigger:** `/learn` at the end of a milestone, a change or a project.
- **Inputs:** `LIVING_MEMORY.md` (Do NOT repeat, Harness ideas), `docs/LESSONS.md`, critiques, `CLAUDE.md` gotchas.
- **Actions:** sort each lesson: this project only, or every project (template) → propose `cue → harness upgrade → evidence` → the owner approves → commit to harness-template and log in its `EXPERIENCE.md`.
- **Verify:** the template's own tests pass.
- **Stop:** the proposals are applied or rejected.
- **Guardrails:** one upgrade per lesson; nothing project-specific goes into the template.
- **Handoff:** the next `install.sh update` brings the upgrades into other projects.

{{FILL: project-specific loops, or remove this line}}
