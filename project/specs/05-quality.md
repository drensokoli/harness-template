# 05 — Quality targets

Defaults below come from the harness; change a number only with a reason in DECISIONS.md.

## Performance
- Lab, per screen (harness shots --metrics): LCP ≤ 2.5 s, CLS ≤ 0.1, JS per screen ≤ {{FILL: kB, e.g. 200}}.
- Field (after launch, 75th percentile): LCP ≤ 2.5 s, INP ≤ 200 ms, CLS ≤ 0.1.
- Server: writes answer in < 500 ms; lists are paginated; no query without an index on a growing table.

## Reliability
- Every external call has a timeout, a retry policy where safe, and a visible failure path.
- Errors are tracked ({{FILL: Sentry or none}}); a health endpoint reports the dependencies.
- Backups: {{FILL: schedule and a tested restore}}.
- Once live: migrations are expand-contract; risky features ship behind a switch.

## Accessibility
- WCAG 2.2 AA: contrast, keyboard, focus, labels, names; axe finds nothing in end-to-end tests.

## Security and privacy
- {{FILL: auth method, data stored about people, retention, export/delete, GDPR or local law}}

## Languages
- {{FILL: languages, default, the longest one used in screenshots}}
