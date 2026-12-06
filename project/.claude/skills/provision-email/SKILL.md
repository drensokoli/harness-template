---
name: provision-email
description: Send email from <domain> with Resend (domain, DNS records on Cloudflare, DMARC, a sending-only key), route auth emails through the app, and receive mail at info@<domain> with Cloudflare Email Routing. Use for the launch steps "email" and "mailbox", or when emails do not arrive.
---

# Email

## Sending (Resend), launch step "email"
Needs `RESEND_API_KEY` (full access, used only by harness), the zone on Cloudflare.
```bash
echo '{ "name": "<domain>", "region": "eu-west-1" }' > /tmp/rd.json
.harness/bin/harness api resend POST /domains --body /tmp/rd.json         # note "id" and the "records" list
```
Create each record on Cloudflare as **DNS only** (`harness api cloudflare POST /zones/<zone id>/dns_records`), exactly as Resend lists them (they sit on `send.<domain>` / `resend._domainkey.<domain>`). Add DMARC if missing: TXT `_dmarc.<domain>` = `v=DMARC1; p=none; rua=mailto:dmarc@<domain>` (tighten to `quarantine` after a month of clean reports).
```bash
.harness/bin/harness api resend POST /domains/<id>/verify
.harness/bin/harness api resend GET /domains/<id>                         # "status": "verified" (minutes)
echo '{ "name": "<slug>-app", "permission": "sending_access", "domain_id": "<id>" }' > /tmp/rk.json
.harness/bin/harness api resend POST /api-keys --body /tmp/rk.json --save RESEND_SENDING_KEY=token
.harness/bin/harness env set RESEND_API_KEY --from-secret --as RESEND_SENDING_KEY --sensitive
printf '%s' '<Name> <hello@<domain>>' | .harness/bin/harness env set EMAIL_FROM --value-stdin
```
The app gets the **sending-only** key, never the full-access one.

Supabase auth emails go through the app (Send Email hook → the app → Resend) so they are in the user's language and come from the real domain: `harness secret gen SEND_EMAIL_HOOK_SECRET`, set it on Vercel (`--from-secret --sensitive`) and in the auth config (`"hook_send_email_enabled": true, "hook_send_email_uri": "https://<domain>/api/internal/hooks/send-email", "hook_send_email_secrets": "$SEND_EMAIL_HOOK_SECRET"`), then redeploy.

**Test (ask first: it sends a real email):** "Shall I send one test email to <their address>?"

Limits to say once (check resend.com/pricing): the free plan has a monthly cap and one domain per account.

## Receiving: info@<domain> (launch step "mailbox")
The contact address appears in legal texts and emails, so it must be a real inbox from day one. Ask the owner which inbox receives it (the Cloudflare account email can be a hidden relay address).
```bash
.harness/bin/harness api cloudflare POST /zones/<zone id>/email/routing/enable
echo '{ "email": "<owner inbox>" }' > /tmp/dest.json
.harness/bin/harness api cloudflare POST '/accounts/$CLOUDFLARE_ACCOUNT_ID/email/routing/addresses' --body /tmp/dest.json
```
Cloudflare emails the owner a confirmation link, and **the rule can't be created before they click it**. `harness launch wait mailbox --note "Click the confirmation email from Cloudflare"`. After they say done:
```bash
.harness/bin/harness api cloudflare GET '/accounts/$CLOUDFLARE_ACCOUNT_ID/email/routing/addresses'   # "verified" has a date
cat > /tmp/rule.json <<'JSON'
{ "name": "info to owner", "enabled": true, "matchers": [ { "type": "literal", "field": "to", "value": "info@<domain>" } ],
  "actions": [ { "type": "forward", "value": ["<owner inbox>"] } ] }
JSON
.harness/bin/harness api cloudflare POST /zones/<zone id>/email/routing/rules --body /tmp/rule.json
```
Tell the owner: only `info@` is forwarded, it only receives (replies leave from their own address), and one message from another account is the real test.

## If emails don't arrive
Logs for the send path (`vercel logs`); Resend → Emails shows accepted, bounced or blocked; a 401 from the hook means the secrets differ; links to `localhost` mean the auth `site_url` was never set.

## Done when
"email": the domain is verified with DKIM, SPF and DMARC, the sending key is set, and one test email arrived (with a yes). "mailbox": the rule is active and a test message arrived.
