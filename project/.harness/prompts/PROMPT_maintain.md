# MAINTAIN MODE: one maintenance item per run

The owner started a maintenance session. The checklist for this session is `.loop/maintain.md`. Every run starts fresh and does one item.

## First run: write the checklist
If `.loop/maintain.md` doesn't exist, find out what this session needs and write it as `- [ ] …` items, then commit (`maintain: checklist`) and stop. Gather it like this:
1. Outdated dependencies (`pnpm outdated` or the project's equivalent). One item for all patch and minor updates together. **One item per major update**, each saying "read the changelog / migration guide first".
2. Known vulnerabilities (`pnpm audit --prod` or the equivalent). One item per real finding, not per transitive duplicate.
3. Run `.harness/gate.sh full > /dev/null 2>&1; tail -40 .harness/gate.log`. One item per failure, flaky test or advisory warning worth fixing.
4. Unused code and dependencies (knip), and boundary violations (dependency-cruiser), that the ratchet only holds steady: one item to reduce them.
5. Runtime version (Node LTS) and the CLIs in `harness doctor`.
6. `LIVING_MEMORY.md` over 300 lines: one item to compact it. "Harness idea" lines not yet handled: one item to list them in `HUMAN_TODO.md` for `/learn`.
7. Always last: `- [ ] Final gate: .harness/gate.sh full is GATE OK and the ratchet improved or held`.

## Every other run: one item
- Take the first unchecked item. Do it completely, with the same rules as `PROMPT_build.md` sections 1–3:
  - Run the tests and the fast gate.
  - Run the screenshots for any UI a dependency could have changed, and Read them.
  - Write a receipt in `LIVING_MEMORY.md`.
  - Commit `maintain: <what>`.
- A major update that breaks things you can't fix in one run: revert it, write why under the item, mark it `[!]`, and move on.
- When every item is ticked or `[!]`: write `.loop/maintain.done` with what was updated, what was deferred and why, and the ratchet numbers before and after. Commit and stop.

## Guardrails
- Same as build mode. Nothing remote changes in this unattended run. A new deployment after maintenance is the owner's step: add it to `HUMAN_TODO.md`.
