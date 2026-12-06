---
paths:
  - "apps/web/src/app/api/**"
  - "packages/shared/src/contracts/**"
---

# API rules (dren-stack)

- Contract first: the zod schema in `packages/shared/src/contracts`, then the route, then the typed client.
- Node runtime; validate input at the edge; error envelope `{ error: { code, message } }` with stable codes the UI maps to texts.
- Auth and permission checks on the server for every protected route; never trust the client's role or ids.
- `Idempotency-Key` on writes that clients may retry; writes answer in < 500 ms (slow work goes to a job).
- Every external call through the shared HTTP client (timeout, retry where idempotent); a partner being down must not fail an already-saved order or booking.
- Lists are paginated with keyset cursors; no unbounded queries.
