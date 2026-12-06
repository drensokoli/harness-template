## Stack
pnpm workspaces + Turborepo, Node 22 (pinned through `devEngines`), TypeScript strict. Next.js App Router on Vercel (site, `/admin`, `/api/v1`, `/api/internal`); Expo + Expo Router for phone apps (optional, web first); Supabase (Postgres, Auth, Realtime) locally through the Supabase CLI and Docker; Drizzle ORM or SQL migrations; zod as the one source of request and response shapes; Tailwind with tokens only; Vitest; Playwright (+ axe).
```
apps/web          Next.js: site, /admin, /api/v1, /api/internal (jobs, webhooks, auth hooks)
apps/mobile       Expo Router app (only if phone apps are on)
packages/core     framework-free domain logic (pure, unit-tested)
packages/db       schema, migrations, seeds, query helpers
packages/shared   zod contracts, enums, money, settings schemas
packages/ui       tokens (from DESIGN.md), components, the /design-system page's pieces
packages/i18n     message catalogues and formatting
packages/config   tsconfig / ESLint / Prettier presets (incl. the design lint rules)
supabase/         config and migrations
e2e/              Playwright tests (axe on every page, no network)
```
{{FILL: adapt the layout to this product (remove what it doesn't use, add workers or simulators it needs)}}

## Commands (all of these work; keep this list true)
- `pnpm i` · `pnpm dev:all` (local Supabase + web) · `pnpm dev:stop` (always when done: Docker drains the laptop)
- `pnpm typecheck` · `pnpm lint` · `pnpm test:unit` (no services) · `pnpm test:integration` (needs `pnpm db:start`) · `pnpm test:e2e` (builds web, then Playwright)
- `pnpm build` · `pnpm db:start | db:stop | db:reset` · `pnpm db:generate --name <change>` · `pnpm db:seed`
- One test file: `pnpm --filter <pkg> exec vitest run <path>` · one e2e spec: `pnpm --filter e2e exec playwright test <spec>`
{{FILL: product-specific commands as they get added, or delete this line}}

## Conventions
- **Money is integer cents**; fee maths only in `packages/shared/src/money`; rounding half-up. Every money movement through the ledger if the product moves money.
- **Time:** `timestamptz` UTC in the database; display in `Europe/Belgrade`, 24 h, `dd.MM.yyyy`; time-dependent code takes `now: Date`.
- **IDs:** UUIDv7 primary keys; short numeric public ids in URLs where people share them.
- **Tunable numbers** (fees, limits, windows) live in `platform_settings` with a zod schema per key; never inline.
- **i18n:** sq (default), en, de. Every UI string through message keys in all languages at once; a missing key fails tests.
- **API:** contract first (zod in `packages/shared`), Node runtime, error envelope `{ error: { code, message } }`, `Idempotency-Key` on writes.
- **Database:** RLS on with default deny on every table, with tests; clients use Supabase only for auth and Realtime, everything else through `/api/v1`; migrations are new files, never edited history.
- **Logic** in `packages/core` (pure, unit-tested); screens and route handlers stay thin.
- Tests next to code: `*.test.ts` (unit), `*.int.test.ts` (integration). Commit prefixes: `M<n>:` (build), `<change id>:` (change).
{{FILL: product-specific conventions (domain rules, state machines, partners), or delete this line}}
