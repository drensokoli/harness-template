---
name: provision-dns
description: Connect the domain: add it to the Vercel project, host its DNS on Cloudflare (needed for R2 custom domains, email routing, Turnstile) and point the nameservers there. Use for the launch step "dns", or when the domain, www or a subdomain does not resolve.
---

# Domain and DNS (Cloudflare)

Needs `CLOUDFLARE_API_TOKEN` (Zone and DNS edit) and `CLOUDFLARE_ACCOUNT_ID`.

## 1. Domain on the Vercel project
```bash
vercel domains add <domain> <slug>
vercel domains add www.<domain> <slug>
vercel domains inspect <domain>          # the A record for the apex and the CNAME for www that Vercel wants
```
Make `www` redirect to the apex (project → Domains → www → redirect; or `harness api vercel PATCH /v9/projects/<slug>/domains/www.<domain>` with `{"redirect":"<domain>"}`).

## 2. Zone on Cloudflare
```bash
cat > /tmp/zone.json <<'JSON'
{ "name": "<domain>", "account": { "id": "$CLOUDFLARE_ACCOUNT_ID" }, "type": "full" }
JSON
.harness/bin/harness api cloudflare POST /zones --body /tmp/zone.json        # note result.id and result.name_servers
```

## 3. Records, before switching nameservers
Copy **every** record the domain has now (`vercel dns ls <domain>` or the old DNS host), then create them on Cloudflare. Website records are **DNS only** (`"proxied": false`): Vercel issues the certificate and must see visitors directly.
```bash
cat > /tmp/a.json <<'JSON'
{ "type": "A", "name": "<domain>", "content": "<ip from vercel domains inspect>", "ttl": 1, "proxied": false }
JSON
.harness/bin/harness api cloudflare POST /zones/<zone id>/dns_records --body /tmp/a.json
# same for www (CNAME), and every MX/TXT that existed
.harness/bin/harness api cloudflare GET /zones/<zone id>/dns_records
```

## 4. Nameservers
- Bought through Vercel: try `harness api vercel PATCH /v3/domains/<domain>` with `{"customNameservers":["<ns1>","<ns2>"]}`. If Vercel refuses, it is the owner's step: Vercel → Domains → the domain → Nameservers.
- Bought elsewhere: always the owner's step, at that registrar.
`harness launch wait dns --note "Set the nameservers of <domain> to <ns1> and <ns2> at <registrar>"`.

## 5. Verify (don't poll in a loop; check when the owner says done or at the next step)
```bash
.harness/bin/harness api cloudflare GET /zones/<zone id>        # "status": "active"
dig +short @1.1.1.1 <domain> && dig +short @1.1.1.1 www.<domain>
vercel domains inspect <domain>
curl -sI https://<domain> | head -3
```
Then set `ops/project.json` → `domain`, and update any variable that contains the URL (`APP_URL`), the auth `site_url` and redirect list, and redeploy.

## Done when
The zone is active, apex and www answer over HTTPS from Vercel. `harness launch done dns`.
