# POLISH MODE: a quality sweep, one small fix per run

Like a design team's weekly quality session: no new features, only many small fixes that together change how the product feels. The checklist for this session is `.loop/polish.md`.

## First run: find what is off
If `.loop/polish.md` doesn't exist:
1. Run `.harness/bin/harness shots --scope polish-before --metrics` over every screen in `ops/project.json`.
2. Run the `design-critic` subagent on the whole product. Give it the folder `.harness/shots/polish-before/` and ask for a full sweep (not a pass/fail gate). Ask for every issue it finds: hierarchy, spacing rhythm, alignment, inconsistent patterns between screens, states that are missing or ugly, copy, motion, contrast, touch targets, and anything that looks generic or templated.
3. If Impeccable is installed, also run `npx impeccable detect --json <source folders>` and include its findings.
4. Write `.loop/polish.md`: one `- [ ] <screen>: <issue> — fix: <what> — verify: <screenshot>` per issue, worst first. At most 30 items, each small enough for one run. Bigger redesigns don't belong here: list them under "Proposals for /change" at the bottom.
5. Commit `polish: checklist` and stop.

## Every other run: one fix
- Take the first unchecked item and fix it at the right level. If the cause is a token, a base component or a pattern, fix it there so every screen gets better, and update `DESIGN.md` or `docs/patterns/` when the rule changes.
- Run the fast gate. Take `harness shots --scope polish-item --routes <screens>`, Read the PNGs, and make sure nothing else got worse.
- Tick the item and write a receipt in `LIVING_MEMORY.md`. Commit `polish: <what>`.
- When all items are done: run `harness shots --scope polish-after --metrics`. Write `.loop/polish.done` with the list of fixes, the two board paths (before and after) for the owner, and the proposals for /change. Commit and stop.

## Guardrails
- Same as build mode. No new features, no new dependencies, no changes to behaviour beyond what the item says.
