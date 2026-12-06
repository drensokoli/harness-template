# Interview question bank

Pick from these. Never ask what the code, an earlier answer or a quick search already settles. Every question is answerable on its own, with options where the answers can be listed, and the recommended option first.

## Round 1: product
- What job does the product do for its users, in one sentence? (open)
- Who uses it? (options from the idea: e.g. buyers and sellers / clients and providers / readers / staff of a business)
- Where? Countries and languages; the default language. (options: Kosovo, sq default, en, de / Kosovo + Albania / …)
- Why do the existing options fail these people? Name the competitors you know. (open; then search for more)
- What would make you call the first version a success? (a number, a first customer, a date)

## Round 2: scope
- Which of these are in the first build? (multi-select from the features the idea implies)
- What is explicitly out for now? (multi-select; out ≠ never)
- Web app that installs to the home screen first, or store apps from day one? (recommended: web first)
- Accounts: email + password, Google, phone code, magic link? (multi-select; recommended: email + Google)
- Payments: none yet, cash/offline, card through a local bank, Stripe/Paddle? (local reality: Kosovo card acquiring needs a bank)
- Admin: what must staff be able to do from day one? (moderation, refunds, settings, users)

## Round 3: feel
- Name 3–5 products whose feel you want, and what exactly to take from each. (open; suggest candidates in the same domain)
- Anything it must NOT look like? (options: a 2014 Bootstrap admin / a generic AI SaaS page / a local classifieds site full of banners / a bank)
- Brand or product register: an expressive marketing site, a calm dense app, or both (where)?
- Formality per language: ti or ju in Albanian, du or Sie in German?
- Light, dark, or both? (recommended: both, system default)

## Round 4: platform
- Preset: dren-stack (pnpm + Turborepo, Next.js web + admin + API, Expo app optional, Supabase, Drizzle) / next-lite (single Next.js app, Prisma or Drizzle, Neon) / something else.
- Services (multi-select, defaults ticked): Vercel, Supabase or Neon, Cloudflare DNS + R2, Resend, Sentry, Upstash Redis, Turnstile, Prelude phone codes.
- Domain: already owned (which, where registered) / buy one (name ideas?) / vercel.app for now.
- Budget for paid tiers per month before revenue: €0 / up to €50 / whatever it needs.

## Round 5: rules and money (only if relevant)
- Fees and prices: who pays what, when, minimums, rounding.
- Payouts, refunds, disputes, cancellation windows.
- Legal: fiscalisation (Kosovo ATK SEF for sales), GDPR / Kosovo data protection, age limits, terms acceptance, moderation duties.
- Anything regulated in the niche (health, finance, alcohol, transport).
