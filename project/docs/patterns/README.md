# Pattern catalogue

The building blocks screens are made of. Each pattern has **one** reference implementation and a screenshot. A new screen is composed from these; it never invents a fourth kind of list or a second kind of dialog. When nothing fits, a new pattern is added here (and to `DESIGN.md` if it brings tokens or rules) in the same commit as its first use, with the reason in `specs/DECISIONS.md`.

`/kickoff` writes the first list. The build loop's M0 creates the reference implementations on the `/design-system` page, and `harness shots` captures them.

| Pattern | When to use it | Reference implementation | Screenshot (screen name in ops/project.json) | Rules |
| --- | --- | --- | --- | --- |
{{FILL: one row per pattern. Start from: page shell (header, navigation, footer) · page header (title, actions) · list (rows) · grid (cards for real objects only) · table (dense data, desktop) · detail page · form (single column, labels above) · multi-step flow (one decision per step on phones) · search with filters (state in the URL) · settings page · dialog (confirm, short input) · sheet / drawer (phone) · toast · empty state · loading skeleton · error state · onboarding step · admin table with actions}}

## Rules for every pattern
- It lives in the shared UI package and appears on `/design-system` in every state and both themes.
- It takes content through props or slots; it never hard-codes copy, colours or sizes.
- Its states are part of it: a list pattern brings its empty, loading and error versions.
- Changing a pattern is a change for every screen that uses it: run `harness shots` on all of them.
