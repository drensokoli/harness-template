# changes/: every feature or change after the first build

One folder per change, created by `/change` (`harness change new <id>`). `specs/` keeps describing the product as it is; a change describes what will be different, so the difference stays small and reviewable. Archived changes are the project's history of why things are the way they are.

```
changes/<id>/
  proposal.md   why, what, scope, non-goals, risks; "Approved: <date>" by the owner
  specs/        delta specs: ADDED / MODIFIED / REMOVED requirements, by spec file
  design.md     screens, states, patterns reused or added, data and API changes, migration plan
  tasks.md      the loop's checklist; the last task is the change gate
  REVIEW.md     written by the loop when done: summary, screenshot board, critic verdicts; "Approved:" by the owner
changes/archive/<date>-<id>/   finished changes
```

Life of a change:
1. `/change` interviews the owner and writes proposal, deltas, design and tasks.
2. The owner approves.
3. `.harness/loop.sh change <id>`, or the same in a supervised session.
4. The loop builds, gates, runs the critics and writes REVIEW.md.
5. The owner looks at the board and approves.
6. The agent merges the deltas into `specs/`, ticks "specs merged" and runs `harness change archive <id>`.
