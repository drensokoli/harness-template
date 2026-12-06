---
name: go-live-check
description: Check the live product end to end before telling the owner it is ready, and whenever the owner asks "is everything working?". Use for the launch step "go-live".
---

# Go-live check

Run everything that can be checked by a script, fix what fails (or say exactly why it stays open), then hand the owner the short list only a human can check.

## Automated
```bash
.harness/bin/harness launch                    # every earlier step done or consciously skipped
.harness/bin/harness env check production
curl -s https://<domain>/api/health            # 200, dependencies ok, version = git rev-parse --short origin/main
gh run list --limit 5                          # CI green, backup and drill green
```
And each line below, each one broken on a real launch before:
- [ ] Production is built from `main` at the latest commit, not from a branch promoted by hand.
- [ ] Home, legal pages, `robots.txt`, sitemap, manifest and `/api/health` answer 200 to a plain `curl` (no bot challenge).
- [ ] Legal pages show real text in every language, no placeholders; the company details are filled.
- [ ] Nothing shows "localhost", "demo", "lorem", the template's placeholder brand or a test email.
- [ ] Emails come from the real domain, in the user's language, with links to the live domain.
- [ ] `info@<domain>` receives (mailbox step), and a test error reached the error tracker.
- [ ] Images load from `img.<domain>` (not `r2.dev`); uploads work from the live domain (CORS).
- [ ] The captcha refuses a tokenless sign-in; the Google button (if any) shows the product name, not the database's address.
- [ ] `harness shots --metrics` against production (set `screens.baseUrl` temporarily, or a copy of the config): every screen loads and the budgets hold.
- [ ] Field data (Speed Insights) is switched on, and an uptime monitor watches `/api/health`.
- [ ] Backups: one green backup and one green restore drill.
- [ ] Paid plans: if money will change hands, the hosting plan allows commercial use (Vercel Pro). That is the owner's decision; say it.

## What only the owner can check (put this at the top of your reply)
1. Sign up with a real email, confirm from the inbox, finish onboarding, on the phone.
2. Do the main job of the product once, end to end (book, buy, list, pay), on the phone and on the laptop.
3. Share a page's link in WhatsApp: the preview shows title and image.
4. Add the site to the phone's home screen.
5. Read the legal pages (launch step "legal-review").

## Done when
All automated lines pass, and the owner walked the list and said "live". Then set `"live": true` in `ops/project.json`, commit, and tell them what changes now: migrations become expand-contract and production changes need their yes. `harness launch done go-live`, `harness launch pause`.
