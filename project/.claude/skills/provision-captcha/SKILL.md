---
name: provision-captcha
description: Put Cloudflare Turnstile in front of sign-in and sign-up in the only order that does not lock everyone out. Use for the launch step "captcha", or when logins fail with a verification error.
---

# Captcha on sign-in (Turnstile)

**The order is the whole skill.** If auth starts requiring the check before the live site sends real tokens, every login fails.

1. Create the widget and give the site its public key:
   ```bash
   cat > /tmp/ts.json <<'JSON'
   { "name": "<slug>", "domains": ["<domain>", "www.<domain>"], "mode": "managed" }
   JSON
   .harness/bin/harness api cloudflare POST '/accounts/$CLOUDFLARE_ACCOUNT_ID/challenges/widgets' --body /tmp/ts.json --save TURNSTILE_SECRET_KEY=result.secret
   printf '%s' '<result.sitekey>' | .harness/bin/harness env set NEXT_PUBLIC_TURNSTILE_SITE_KEY --value-stdin
   .harness/bin/harness env set TURNSTILE_SECRET_KEY --from-secret --sensitive
   ```
2. **Deploy**, so the site is built with the key (public variables are baked in at build time). Wait for "Ready".
3. **Only now** require it in auth (Supabase: `"security_captcha_enabled": true, "security_captcha_provider": "turnstile", "security_captcha_secret": "$TURNSTILE_SECRET_KEY"` in the auth PATCH; other auth: the server checks the token).
4. Check that a sign-in **without** a token is refused (a scripted request). Then ask the owner to log in once on the live site. Never solve a check yourself.

If their login fails: switch the requirement off at once, then find out why (domain list on the widget, the deployment didn't pick up the key).

The widget is "managed" (shown only when Cloudflare is unsure), so most people never see it. "I don't see it" is the working state.

## Done when
A tokenless sign-in is refused and the owner confirmed one real login. `harness launch done captcha` (or `wait` until they confirm).
