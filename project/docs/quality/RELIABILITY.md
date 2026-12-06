# Reliability rules

What keeps the product up and its data correct once real people use it. The code-critic checks these (C4, C5, C6, C11) and the launch checklist sets up the rest.

## Calls to anything outside the process
- Every call has a **timeout**. Retries only where the call is idempotent, with backoff and a cap.
- A third party being down never loses the user's work: save first, then do the slow or fragile part in a background job, and tell the user when it finishes. (A calendar or email outage must not lose a booking or an order.)
- Partner adapters are created lazily, so one missing configuration doesn't break unrelated pages.
- Show only what can complete: a payment method or feature without a working partner behind it is hidden or marked "coming soon".

## Writes
- Writes that can be retried carry an idempotency key.
- Races are settled by the database (unique constraints, exclusion constraints, row locks), not by "check, then insert".
- Background jobs are idempotent and safe to run twice.

## Schema changes
- Before `"live": true`: any migration, but never edit one that has been applied anywhere; add a new one.
- After `"live": true`: **expand-contract** for renames, type changes and new NOT NULL columns. Add the new column, write to both, backfill, switch reads, then drop the old column in a later release. Each step is deployable on its own and can be rolled back.
- Hand-written SQL that depends on a table goes in its own migration, dated after the table's.
- Risky behaviour ships behind a feature switch that is off by default; the switch is removed once it has proven itself.

## Builds and deploys
- A build never needs the production database; pages that read data render on request.
- Production follows the main branch; a new environment variable needs a new deployment; `NEXT_PUBLIC_*`-style values are baked in at build time.

## Seeing problems
- Errors go to the error tracker with context, never personal data or secrets. Logs are structured.
- A health endpoint reports the database, storage and version (the commit), and an uptime monitor watches it.
- Backups run on a schedule, and a restore drill proves a backup can actually be restored. An untested backup is not a backup.

## Before real users (the go-live check)
- Error tracking, health, uptime monitor, backups with one green restore drill, the domain's email inbox receiving, and the owner having walked through the main journeys on the live site.
