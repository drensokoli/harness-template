---
paths:
  - "packages/db/**"
  - "supabase/**"
---

# Database rules (dren-stack)

- Every table: `enable row level security`, default deny, explicit grants, and RLS tests for anon / user / admin / service. New table, view or function exposed to the API → add it to the access test that pins all of them.
- Migrations are new files with a UTC timestamp; never edit one that has been applied anywhere. Hand-written SQL that depends on a table goes in its own migration dated after it. After changing the schema, generate again and read the result.
- Invariants in the database: unique and exclusion constraints, check constraints, row locks for counters. Code catches the error code and shows a clear message.
- Supabase from serverless: the transaction pooler (6543), prepared statements off, no pipelining; the direct connection only for migrations and backups.
- Integration tests create their own rows and clean up (or run in a rolled-back transaction); never depend on table counts or shared seed rows.
- Once `ops/project.json` says `"live": true`: expand-contract for renames, type changes and NOT NULL (`docs/quality/RELIABILITY.md`), and every production migration needs the owner's yes.
