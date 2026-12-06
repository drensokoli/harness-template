---
name: provision-database
description: Create the production database (Supabase or Neon Postgres), apply migrations and reference data, set auth settings and the connection variables on Vercel. Use for the launch steps "database" / "database-neon", or when migrations, connection strings or auth settings need fixing in production.
---

# Production database

Region: EU (Frankfurt) unless the specs say otherwise; it must match the Vercel function region.
**A project with real users (`"live": true`): every migration or data change needs the owner's yes first, and migrations are expand-contract (`docs/quality/RELIABILITY.md`).**

## Supabase

Two ways. **A (preferred with Vercel): through the Vercel Marketplace**, one bill, and Vercel sets the env vars itself:
```bash
vercel integration add supabase --name <slug> -e production -e preview -e development
```
Choose Frankfurt (eu-central-1). The first time on a team, Supabase's terms are accepted in the browser: `harness launch wait database --note "Accept Supabase's terms in the page Vercel opened"`.

**B: directly** (needs `SUPABASE_ACCESS_TOKEN`):
```bash
.harness/bin/harness secret gen SUPABASE_DB_PASSWORD --bytes 24 --format base64url
.harness/bin/harness api supabase GET /v1/organizations           # pick the organisation id
cat > /tmp/sb.json <<'JSON'
{ "name": "<slug>", "organization_id": "<org id>", "region": "eu-central-1", "db_pass": "$SUPABASE_DB_PASSWORD" }
JSON
.harness/bin/harness api supabase POST /v1/projects --body /tmp/sb.json      # note "id" = the project ref
.harness/bin/harness api supabase GET /v1/projects/<ref>/api-keys --query reveal=true --save SUPABASE_SERVICE_ROLE_KEY=1.api_key
```
(The order of keys in that answer can differ: check the `name` fields in the redacted output and adjust the index.)
Then set the variables the app reads (`ops/env.json`): `harness env set SUPABASE_SERVICE_ROLE_KEY --from-secret --sensitive`; public URL and anon key with `--value-stdin`; connection strings with `--value-stdin` built from the ref and `$SUPABASE_DB_PASSWORD` by `harness run`.

**Lessons that cost an outage:** the app uses the **transaction pooler** (port 6543) with prepared statements off and no pipelining; the direct connection (5432) is only for migrations and backups; the session pooler has few slots and fills up. A build never needs the database.

### Migrations and reference data
```bash
.harness/bin/harness run --creds SUPABASE_ACCESS_TOKEN,SUPABASE_DB_PASSWORD -- npx supabase link --project-ref <ref>
.harness/bin/harness run --creds SUPABASE_ACCESS_TOKEN,SUPABASE_DB_PASSWORD -- npx supabase db push --dry-run
.harness/bin/harness run --creds SUPABASE_ACCESS_TOKEN,SUPABASE_DB_PASSWORD -- npx supabase db push
```
Then the project's seed for reference data (the preset's command, against production only for reference data, never demo data).

### Auth settings
Write the body to a file (no secrets in it; `$NAME` is filled in by harness), then PATCH. Typical fields:
```json
{ "site_url": "https://<domain>", "uri_allow_list": "https://<domain>/**,https://www.<domain>/**,http://localhost:3000/**",
  "mailer_autoconfirm": false, "password_min_length": 8, "mfa_totp_enroll_enabled": true, "mfa_totp_verify_enabled": true }
```
```bash
.harness/bin/harness api supabase PATCH /v1/projects/<ref>/config/auth --body /tmp/auth.json
```
Field names are Supabase's and they do rename them: on a 400, GET the config, find the current names, fix this skill file and note it in LIVING_MEMORY. Email hooks wait for the email step; captcha for its own step (switching it on early locks everyone out).

## Neon
```bash
cat > /tmp/neon.json <<'JSON'
{ "project": { "name": "<slug>", "region_id": "aws-eu-central-1", "pg_version": 17 } }
JSON
.harness/bin/harness api neon POST /projects --body /tmp/neon.json     # note project.id
.harness/bin/harness api neon GET /projects/<id>/connection_uri --query database_name=neondb --query role_name=neondb_owner --query pooled=true --save DATABASE_URL=uri
.harness/bin/harness api neon GET /projects/<id>/connection_uri --query database_name=neondb --query role_name=neondb_owner --save DATABASE_URL_UNPOOLED=uri
.harness/bin/harness env set DATABASE_URL --from-secret --sensitive
.harness/bin/harness env set DATABASE_URL_UNPOOLED --from-secret --sensitive
```
Migrations with the preset's command, run through `harness run --creds DATABASE_URL_UNPOOLED -- …` (the migration tool reads the env var). Neon branches are good preview databases; set that up only if the owner wants per-PR databases.

## Done when
Migrations applied (the migration tool's status shows none pending), reference data loaded, the connection variables set on Vercel (`harness env plan`), auth `site_url` is the live domain (Supabase). `harness launch done database --note "<ref or id>, <n> migrations"`.
