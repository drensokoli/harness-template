---
name: provision-firewall
description: Vercel firewall set up the way a public product needs it: bot protection on log (not challenge), machines never challenged on API, public files, home and legal pages, and an emergency switch ready. Use for the launch step "firewall", when link previews are empty, when Google or a partner reports odd errors, or during an attack.
---

# Firewall (Vercel)

Why "log" and not "challenge": a "verify you are human" page in front of every visit emptied the link previews people share, tripped Google's sign-in branding check and partners' reviews, broke schedulers and email hooks calling `/api/`, and protected little. The human check that stays is the captcha on sign-in and sign-up.

## Set it
1. Bot protection: **log**. Attack Challenge Mode: off (it is the emergency switch).
2. A bypass rule, so these always answer a plain script even if someone turns the protection up in an emergency: `/api/`, `/.well-known/`, `/robots.txt`, `/sitemap.xml`, `/manifest.webmanifest` (or the project's manifest), `/` (home), `/legal/`, and the site's own static files (`/_next/static/`, icons, fonts). A page let through without its static files renders as bare HTML.
3. Rate limits only where abuse costs money or data: sign-in, sign-up, code sending, search. Limits come from the app (Redis) or a firewall rule per path.

Use the Vercel firewall API through harness: `harness api vercel GET /v1/security/firewall/config/active --query projectId=<project id>` to read, then PUT/PATCH the config (`harness api vercel …`). The field names change: read the current config and the docs first, write the body to a file, and fix this skill if the shape moved.

## Done when
These all answer 200 to a plain `curl -s -o /dev/null -w '%{http_code}'` without a browser: `/`, a legal page, `/api/health`, `/robots.txt`, `/sitemap.xml`, the manifest. A shared link shows its preview. `harness launch done firewall`.

## Emergency (an attack)
Turn on Attack Challenge Mode, ask the owner first if there's time, and say what it breaks (previews, partners) and that it must be turned off after. Watch the logs; turn it off when the traffic drops.
