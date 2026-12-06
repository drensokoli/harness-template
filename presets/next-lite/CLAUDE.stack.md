## Stack
One Next.js app (App Router, TypeScript strict) on Vercel; Postgres on Neon through Prisma or Drizzle; server actions and route handlers for writes; Tailwind with tokens only; Vitest; Playwright (+ axe). External API responses are cached in Next's data cache instead of a separate cache service.
```
src/app           routes (pages, layouts, route handlers)
src/components    UI from tokens (src/components/ui = the design system, shown on /design-system)
src/lib           domain logic (pure, unit-tested), API clients (with timeouts), db access
prisma/ or drizzle/   schema and migrations
e2e/              Playwright tests (axe on every page, no network)
```
{{FILL: adapt the layout to this product}}

## Commands (all of these work; keep this list true)
- `pnpm i` · `pnpm dev` · `pnpm typecheck` · `pnpm lint` · `pnpm test` (Vitest) · `pnpm build` · `pnpm test:e2e`
- Database: `pnpm db:migrate` (dev) · `pnpm db:deploy` (production, through `harness run --creds DATABASE_URL_UNPOOLED -- …`, only with a yes once live)
{{FILL: product-specific commands, or delete this line}}

## Conventions
- Logic in `src/lib` (pure, tested); pages and handlers stay thin; one API client per external service, with timeouts and caching rules in one place.
- Validate every input with zod at the edge; errors as `{ error: { code, message } }` for route handlers.
- Time: UTC stored, the user's time zone shown; time-dependent code takes `now: Date`.
- Tunable numbers in one config module, never inline.
{{FILL: product-specific conventions, or delete this line}}
