# Lessons

Things that broke or wasted days on earlier projects (VeshDesh, Zanora, the marketplace and booking templates, Rrafsh). Each one is already handled by the harness, a skill or a rule; this file says why. Project-specific lessons are added below the line; lessons that apply to every project go back to the template through `/learn`.

## Working with the owner
1. **Built is not done.** A feature coded but switched off, or data that exists but is hidden by a filter, reads as "you still haven't done it". Check the page the owner will look at.
2. **A to-do file is not a hand-over.** Steps left only in a document were not read. If the agent can do it, it does it; if not, it says so at the top of the reply, in order, with where to click.
3. **Ask once, then act.** A question that went unanswered and then only into a file left legal texts unpublished for weeks.
4. **Never trust a green you did not read.** A background check ending in `tail` reported success while a test failed.
5. **Docker left running drains a laptop.** Stop the local stack at the end of a session.
6. **Agents do not award themselves audits.** "Security reviewed" written by the agent that built it is a note, not an assurance. Say what was actually run, against what.
7. **The agent must see the UI it builds.** Screens built without the agent looking at them came out worse than the first build. Every UI task reads its screenshots now.
8. **Features after the first build need the same machinery.** Work that skipped the spec, plan, gate and critics was visibly worse; every change goes through `/change` now.

## Production
9. **Supabase from serverless: use the transaction pooler (port 6543), no prepared statements and no pipelining.** Pages hung until the platform timeout because frozen instances woke up holding dead connections. The session pooler has few slots and fills up.
10. **A build must not need the database.** Pages that read data render on request.
11. **Auth emails go through the app** (Supabase's Send Email hook → Resend), in the user's language, with the live domain in `site_url` and the redirect list.
12. **Cloudflare R2 in the EU jurisdiction needs the `.eu.` endpoint**, and R2 custom domains need the DNS zone in the same Cloudflare account.
13. **Captcha order:** site key in the deployment → deploy → only then require it in auth. The other way round nobody can log in.
14. **Bot protection needs a bypass first** for `/api/`, `/.well-known/`, `robots.txt`, the sitemap, the manifest, the home page, legal pages and the site's own static files. Without it, schedulers, email hooks, link previews and Google's checks are challenged. Default to "log", not "challenge".
15. **Phone codes (Prelude) block Kosovo by default** (`region_blocked_by_customer`); it is unblocked in their dashboard or by support.
16. **One key per purpose:** a backup that "worked" until the upload used the photo key.
17. **New variables need a new deployment;** public build-time variables are baked in.
18. **The contact address must be a real inbox from day one** (Cloudflare Email Routing). The owner must click the confirmation email before the rule can be made.
19. **Read a third party's error the way they see the page.** Google's branding check failed with four unrelated-looking errors that were all the firewall.

## Product
20. Sign-up asks for as little as possible; usernames are generated; onboarding is one small skippable screen at a time.
21. Major places first in long lists, and any long list can be typed into.
22. Show only what works; mark the rest "coming soon".
23. Phone verification costs money per person and stops people: make it a setting.
24. Start as a website that installs to the home screen; store apps come when the product has proven itself.
25. Too much was built before there were users. Keep extras behind switches and launch with the core.
26. Let the database refuse double bookings (exclusion constraint); catch its error and say "that time was just taken".
27. Store UTC, decide the day in the provider's time zone, show the user's; test both daylight-saving change days.

---
## This project
