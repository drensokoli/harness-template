---
name: kickoff
description: Start a new product with Dren's harness, or bring an existing repo under it (adopt mode). Installs the harness, runs grill-me interview rounds, researches, works out a design direction with the owner, fills PRODUCT.md, DESIGN.md, specs, rubric, CLAUDE.md and the ops files, and stops for the owner's approval before anything is built. Use for "new project", "let's build …", "start a product for …", "/kickoff", or "put <repo> under the harness".
---

# /kickoff

The harness template is at `{{TEMPLATE_DIR}}` (GitHub: drensokoli/harness-template). The result of this skill is a folder where `harness check-filled` passes, the owner has approved the spec, and `.harness/loop.sh plan 1` followed by `.harness/loop.sh build` can run unattended.

The quality of everything that follows depends on this session. Don't hurry it, and don't fill a gap with a generic answer when a question or a search would give a specific one.

## 0. Where are we?
- **Empty folder, or the owner names a new product:** new mode.
- **A repo with code but no `.harness/`:** adopt mode (see `references/adopt.md` and do that instead of steps 1–3 where it says so).
- **`.harness/` exists and `harness check-filled` passes:** kickoff is already done. Offer `/change` for new work.
- Install the harness if it is missing:
  `{{TEMPLATE_DIR}}/install.sh new <folder> --preset <dren-stack|next-lite|none>` (adopt: `install.sh existing <folder> --preset …`). Ask the preset question in round 1 if it isn't obvious. `dren-stack` is the pnpm/Turborepo/Next/Expo/Supabase monorepo; `next-lite` is a single Next.js app (Rafti-style).
- Use a task list for the session: rounds, research, design direction, writing, summary.

## 1. Grill-me rounds (AskUserQuestion)
Ask in rounds of 1–4 questions. Put the recommended option first and say why in its description. Every question has to stand on its own, because the owner may see only the dialog. Search between rounds when an answer depends on facts (competitors, APIs, prices, laws). Use the first answers to sharpen the next questions. Stop asking when the answers would no longer change what gets built. Full question bank: `references/interview.md`. The rounds, in order:
1. **Product:** the job it does, for whom, where (country, languages), why existing options fail them, and what success looks like.
2. **Scope:** the core of the first build, what is explicitly out, phone apps or a web app first (default: a web app that installs to the home screen), accounts, payments, admin.
3. **Feel:** 3–5 products they admire and what exactly to take from each; anti-references; brand vs. product register; how formal per language.
4. **Platform:** preset, hosting and services (default: Vercel, Supabase or Neon, Cloudflare DNS + R2, Resend, Sentry; Prelude, Turnstile and Upstash only if needed), domain (bought? name ideas?), budget for paid tiers.
5. **Rules and money** (only if relevant): fees, prices, payouts, legal requirements (fiscalisation, GDPR, age limits), moderation.

Record the answers as you go (into the files of step 3), not only in the chat.

## 2. Design direction (before any spec is final)
Follow `references/design-direction.md`. In short:
1. From `PRODUCT.md` (audience, references, anti-references, register), draft **2–3 genuinely different directions**. Each gets: a named palette (4–6 hex), a type pairing chosen for this product, a layout concept with an ASCII wireframe of the two most important screens, 3–5 principles, and the one memorable element.
2. Review each against the generic defaults (`docs/quality/UI.md` §2 and the frontend-design calibration list). Revise anything that is the default you would produce for any similar product, and say what you changed.
3. Render each as a static HTML board in `docs/design/directions/<n>-<name>.html`, using real content from the product (real listing titles, real prices, Albanian/German text). Show two key screens on a phone and on a desktop. Screenshot them if Playwright is available, and read the screenshots before showing them.
4. The owner picks one or mixes them. Then write `DESIGN.md` (tokens in the front matter in three layers, plus every prose section) and the "Never" list.

## 3. Fill the harness
Write every file with a `{{FILL}}` marker. `harness check-filled` lists them.
- `PRODUCT.md`, `DESIGN.md` (from steps 1–2).
- `specs/00-overview.md … 05-quality.md`, plus one file per feature area from `10-…`. Use the format in `specs/README.md`: purpose, non-goals, requirements with GIVEN/WHEN/THEN scenarios, settings with defaults, open points linked to `QUESTIONS.md`. Leave `Approved:` empty in `00-overview.md`.
- `specs/04-screens.md`: every screen with its pattern and states, and the Waits table. `docs/patterns/README.md`: the pattern rows.
- `RUBRIC.md`: add the project-specific D and C items (or delete the `{{FILL}}` line if none).
- `CLAUDE.md`: the stack, commands and conventions sections. Start from the preset's `CLAUDE.stack.md` (already merged by install.sh if a preset was given) and adapt it to this product.
- `ops/project.json`:
  - name, slug, domain
  - services (the launch steps filter on them)
  - gate commands and ratchet metrics (from the preset)
  - `screens.routes`: every screen, plus state variants
  - locales and `localeUrl`
- `ops/env.json`: every production variable with its source and launch step.
- `ops/launch/steps.json`: add product-specific steps (a partner contract, a store listing, a bank) or leave it as it is.
- `LOOPS.md`: project-specific loops, or delete the `{{FILL}}` line.
- Research notes, sources and prices with dates: `docs/research.md`.
Then run `.harness/bin/harness check-filled` until it passes, and `harness creds check` to know which keys will be needed.

## 4. Summary and approval (hard gate)
Make the summary a visual-explainer page (`/visual-explainer:generate-visual-plan`), with the design board, the milestones as a timeline and the services as a list. In chat, give at most 8 lines:
- what the product is
- what's in and what's out
- the number of milestones
- the chosen direction
- the keys he will need later
- the page's path
Ask: "Approve this spec? Say 'approved', or what to change." Change what he says and ask again. On approval:
- write `Approved: <YYYY-MM-DD>` in `specs/00-overview.md`
- `git add -A && git commit -m "kickoff: approved spec"` (git init first if needed)
- never write the approval yourself without his word

## 5. Start the build yourself
Don't hand over commands. After the approval:
1. Run `.harness/loop.sh plan 1` here (one run, a few minutes) and check that `PLAN.md` looks right.
2. Start the build in the background: `.harness/bin/harness bg build`.
3. Tell Dren in at most 4 lines:
   - that it's running, and roughly how long (count the tasks; about 5–15 minutes each)
   - that he can keep talking to you or close the session (the loop keeps going while the computer is awake)
   - that saying "where are we?" any time gives the status
   - which keys to put in `~/.config/harness/credentials.env` before launch, with links (only if some are missing)
