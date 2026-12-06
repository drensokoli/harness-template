# specs/: what the product does, as it is now

The source of truth for behaviour. Numbered files, each one area, so a loop run reads only the slice its task cites (`[spec 07]`). The first build writes them through `/kickoff`. After that **only archiving a change** edits them: a change proposes deltas in `changes/<id>/specs/`, and archive merges them here.

## Shape of a spec file
```
# NN — <area>
## Purpose            one paragraph
## Non-goals          what this area deliberately does not do
## Requirements
### Requirement: <short name>        (stable name: deltas refer to it)
<one or two sentences, SHALL/MUST language>
#### Scenario: <name>
- GIVEN <state>
- WHEN <action>
- THEN <observable result>
## Open points        link to QUESTIONS.md, never leave silent gaps
```

Rules: requirements describe behaviour a user or another system can observe, not implementation. Every requirement has at least one scenario, and every scenario becomes a test. Numbers that may change (fees, limits, windows) are named settings, with defaults in the spec.

## Files
- `00-overview.md`: the product, scope, milestones, owner approval
- `01-users-and-flows.md`: roles and the main journeys
- `02-architecture.md`: the system, boundaries, services, environments
- `03-data-model.md`: entities, ownership, access rules
- `04-screens.md`: every screen, its states and the pattern it uses
- `05-quality.md`: targets for performance, reliability, accessibility, security, privacy
- `10-…` onwards: one file per feature area (written by `/kickoff`)
- `DECISIONS.md`: choices made where the specs were silent (append-only)
