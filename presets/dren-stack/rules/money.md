---
paths:
  - "packages/shared/src/money/**"
  - "packages/core/**/ledger/**"
  - "packages/core/**/payments/**"
---

# Money rules (dren-stack)

- Integer cents everywhere; no floats; one rounding rule (half-up) in one module.
- Fees, minimums and percentages come from settings, never inline numbers.
- Every money movement is a double-entry ledger transaction that sums to zero, written in one database transaction with the state change it belongs to.
- Show only payment methods that can complete; "coming soon" for the rest.
- Tests cover rounding at the edges, minimums, refunds and partial refunds, and the ledger balance after each.
