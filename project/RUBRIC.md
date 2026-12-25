# RUBRIC.md: what "done" means

Every item is pass or fail, never a score out of 10. **Tier 1** is deterministic and runs in `.harness/gate.sh`. **Tier 2** is graded by the critics (`.claude/agents/design-critic.md`, `code-critic.md`) in a fresh context, with evidence for each verdict: a file and line, or a screenshot name. The bar is 100%: one FAIL means fix tasks, then the gate again.

## Tier 1: the gate (`ops/project.json` → `gate`, `ratchet`, `screens.budgets`)
- T1. Typecheck, lint, unit and integration tests pass (`gate.fast`).
- T2. Build and end-to-end tests pass, including axe accessibility checks on every page they visit (`gate.full`).
- T3. Every screen in `screens.routes` loads (no HTTP error) at every viewport, theme and language (`harness shots`).
- T4. Lab budgets per screen hold: LCP ≤ 2500 ms, CLS ≤ 0.1, JS ≤ the `jsKb` budget (`screens.budgets`).
- T5. No ratchet got worse: lint problems, unused code (knip), boundary violations (dependency-cruiser), duplication, accessibility violations, design anti-patterns, JS size.
- T6. Nothing waits in silence: every row in `specs/04-screens.md` → Waits has its `e2e/feedback.ts` test, and it passes (`docs/quality/FEEDBACK.md`).

## Tier 2a: design (design-critic, from screenshots + DESIGN.md + docs/patterns + docs/quality/UI.md)
- D1. **Hierarchy:** each screen has one clear primary action and one clear heading. The eye lands where the task starts.
- D2. **Tokens and patterns:** colours, type, spacing, radii and shadows match `DESIGN.md`. The screen is built from the patterns in `docs/patterns/`, with no near-duplicate variants.
- D3. **Spacing rhythm and alignment:** every gap is a step of the spacing scale, related things sit closer than unrelated ones, edges line up, and there are no orphan pixels.
- D4. **Typography:** the scale is used as defined, body lines are ≤ 65 characters, there are no widows in headings, and numbers are tabular where compared.
- D5. **States:** empty (with a next step), loading (a skeleton matching the final layout), error (says how to fix it), sparse and dense all exist and look intentional.
- D6. **Responsive:** phone (390 px) and desktop (1440 px) are both designed, not just squeezed. No horizontal scroll, touch targets ≥ 44 px, nothing hidden behind sticky bars.
- D7. **Long text:** the longest language and long names wrap or truncate on purpose. Nothing overflows or clips.
- D8. **Dark mode:** contrast holds, nothing is invisible, and shadows and borders still separate surfaces.
- D9. **Copy:** specific labels ("Save changes", not "Submit"), the same name for an action through the whole flow, sentence case, no filler, and errors that say how to fix the problem (`docs/quality/COPY.md`).
- D10. **Not generic:** none of the anti-patterns in `DESIGN.md` → Never or `docs/quality/UI.md` → Generic tells. The screen looks like this product, not like a template.
- D11. **Accessibility seen in the screenshots:** focus states visible, status not shown by colour alone, icon-only buttons have a name (checked in code), and contrast that looks low is flagged for measurement.
- D12. **Usable:** the screen passes the ten questions in `docs/quality/FEEDBACK.md` §6. Name the question that fails.
{{FILL: project-specific design items, e.g. "D13. Listing photos are the largest element on browse screens."}}

## Tier 2b: code (code-critic, from the diff + specs + CLAUDE.md + .claude/rules)
- C1. **Spec match:** the change does what the spec or delta spec says, and nothing it doesn't. Acceptance scenarios have tests.
- C2. **Reuse:** no new helper, component or query that duplicates an existing one (the critic searches).
- C3. **Boundaries:** logic sits where `CLAUDE.md` says (domain logic pure and tested, screens thin), and no layer reaches across another.
- C4. **Errors:** every external call has a timeout and handles failure. Errors reach the user as a fixable message, never a raw code or a blank screen. Nothing fails silently.
- C5. **Data safety:** input is validated at the edge, access rules cover new tables and routes (with tests), writes are idempotent where retried, and money and time follow the conventions.
- C6. **Migrations:** additive, or expand-contract once `"live": true`. Never edits applied history.
- C7. **Tests are honest:** they assert behaviour from the spec; nothing is skipped, weakened, or made green by mocking the thing under test.
- C8. **Performance:** no N+1 queries, no unbounded lists without pagination or virtualisation, no large client bundles for server-renderable content, and images are sized.
- C9. **Security:** no secrets in code or logs; no injection (SQL, HTML, shell); auth checked on the server for every protected action.
- C10. **Readability:** names say what things are, functions do one thing, no dead code or commented-out blocks, and comments explain why, not what.
- C11. **Observability:** new server paths log failures with context (no personal data), and errors reach the error tracker.
- C12. **Config:** tunable numbers live in settings or config, not inline. Every new environment variable is in `.env.example` and `ops/env.json`.
{{FILL: project-specific code items, e.g. "C13. Every money movement goes through the ledger and sums to zero."}}
