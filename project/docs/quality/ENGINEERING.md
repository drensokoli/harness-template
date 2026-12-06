# Engineering quality rules

What the code-critic checks (`RUBRIC.md` C1–C12) and what the gate enforces mechanically. The aim is code a strong team would merge without comments: small, obvious, tested, and impossible to misuse.

## Structure
- **Boundaries are enforced, not hoped for.** `specs/02-architecture.md` names the allowed dependency directions. `.dependency-cruiser.cjs` turns them into rules (no UI → database, no cycles, no reaching into another package's internals) and the ratchet holds the violation count at its baseline. An agent sees files, not architecture: the check is what keeps the shape.
- **Logic lives in pure, tested modules.** Screens and route handlers stay thin: parse input, call the domain, map the result.
- **One way to do each thing:** one HTTP client (with timeouts), one money module, one date module, one settings reader, one error type with codes. Before writing a helper, search for it.
- **No dead code.** knip runs in the gate; unused files, exports and dependencies only go down (ratchet).
- **Duplication** is measured (jscpd) and only goes down.

## Correctness
- **Types are strict.** No `any`, `@ts-ignore`, or non-null assertions to silence the compiler. Parse external data (requests, API answers, env, database rows from raw SQL) with a schema at the edge.
- **Time and randomness are passed in** (`now: Date`, an id generator), never read deep inside logic, so tests are deterministic.
- **Money** is integer minor units with one rounding rule; **IDs** are generated in one place.
- **Invariants live in the database** where they can (constraints, unique and exclusion indexes, row-level security), and the code handles the database's refusal with a clear message.

## Tests
- Each spec scenario becomes a test at the cheapest level that proves it: unit for logic, integration for data, access rules and APIs, end-to-end for user journeys.
- Tests assert behaviour, not implementation; they never mock the thing under test.
- No skipped, deleted or weakened tests to get green. A flaky test is a bug with a task.
- End-to-end tests run axe on every page they visit, and refuse any request that leaves the machine.

## Readability
- Names say what things are, in the domain's words (`booking`, not `item2`).
- A function does one thing and fits on a screen; a file has one reason to change.
- Comments explain why, not what. No commented-out code.
- Formatting and import order are the formatter's job, never a review comment.

## Dependencies
- Prefer the platform and boring, maintained libraries. Every new dependency needs a reason in the commit message; heavy client-side ones need a reason in DECISIONS.
- Versions are pinned (lockfile, one catalogue of versions in monorepos). Majors are upgraded one at a time in the maintain loop.
