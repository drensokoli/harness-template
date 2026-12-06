---
name: provision-storage
description: Create Cloudflare R2 buckets (public photos, private uploads, backups) in the EU jurisdiction, their CORS and lifecycle rules, the img.<domain> address, and scoped access keys for the app. Use for the launch step "storage", or when uploads or images fail in production.
---

# File storage (Cloudflare R2)

Needs: the zone is active on Cloudflare (`provision-dns`), R2 switched on for the account (a one-time click by the owner that asks for a card: `harness launch wait storage --note "Enable R2 at dash.cloudflare.com → R2"`), `CLOUDFLARE_API_TOKEN` with R2 edit rights, `CLOUDFLARE_ACCOUNT_ID`.

All calls below take `--header cf-r2-jurisdiction:eu` (the EU jurisdiction keeps data in the EU; the private bucket may hold identity documents).

Paths take `$CLOUDFLARE_ACCOUNT_ID` literally (in single quotes): harness fills it in from the credentials file.
```bash
A='/accounts/$CLOUDFLARE_ACCOUNT_ID'
for b in public private backups; do
  echo "{\"name\":\"<slug>-$b\"}" > /tmp/b.json
  .harness/bin/harness api cloudflare POST "$A/r2/buckets" --body /tmp/b.json --header cf-r2-jurisdiction:eu
done
```

**Private bucket:** browsers upload straight to it, only from this site; abandoned uploads are cleaned up.
```bash
cat > /tmp/cors.json <<'JSON'
{ "rules": [ { "allowed": { "origins": ["https://<domain>"], "methods": ["PUT"], "headers": ["content-type"] }, "maxAgeSeconds": 3600 } ] }
JSON
.harness/bin/harness api cloudflare PUT "$A/r2/buckets/<slug>-private/cors" --body /tmp/cors.json --header cf-r2-jurisdiction:eu
cat > /tmp/life.json <<'JSON'
{ "rules": [
  { "id": "abandoned-uploads", "enabled": true, "conditions": { "prefix": "incoming/" }, "deleteObjectsTransition": { "condition": { "type": "Age", "maxAge": 86400 } } },
  { "id": "unfinished-multipart", "enabled": true, "conditions": { "prefix": "" }, "abortMultipartUploadsTransition": { "condition": { "type": "Age", "maxAge": 604800 } } } ] }
JSON
.harness/bin/harness api cloudflare PUT "$A/r2/buckets/<slug>-private/lifecycle" --body /tmp/life.json --header cf-r2-jurisdiction:eu
```
The CORS list is replaced as a whole: a second origin (new domain, staging) is a second entry in the same list, or uploads from it fail while everything else works.

**Public bucket at `img.<domain>`** (never the rate-limited `r2.dev` address; image URLs end up in the database):
```bash
cat > /tmp/dom.json <<'JSON'
{ "domain": "img.<domain>", "zoneId": "<zone id>", "enabled": true, "minTLS": "1.2" }
JSON
.harness/bin/harness api cloudflare POST "$A/r2/buckets/<slug>-public/domains/custom" --body /tmp/dom.json --header cf-r2-jurisdiction:eu
```

**Access keys** (one per purpose; the backups key is made in `setup-backups`). An R2 S3 key is an account API token scoped to the buckets: the token's `id` is the Access Key ID and the SHA-256 of its `value` is the Secret Access Key.
```bash
.harness/bin/harness api cloudflare GET /user/tokens/permission_groups      # find the ids of "Workers R2 Storage Bucket Item Write" (and Read)
# body: name "<slug>-app", policies with those permission groups on resources
#   "com.cloudflare.edge.r2.bucket.<account id>_eu_<slug>-public" and "…_eu_<slug>-private": "*"
.harness/bin/harness api cloudflare POST "$A/tokens" --body /tmp/r2token.json --save R2_TOKEN_VALUE=result.value
#   the answer shows result.id (not secret) → R2_ACCESS_KEY_ID
.harness/bin/harness secret sha256 R2_SECRET_ACCESS_KEY R2_TOKEN_VALUE
printf '%s' '<result.id>' | .harness/bin/harness env set R2_ACCESS_KEY_ID --value-stdin
.harness/bin/harness env set R2_SECRET_ACCESS_KEY --from-secret --sensitive
```
Endpoint for EU buckets: `https://<account id>.eu.r2.cloudflarestorage.com` (with `.eu.`; the plain endpoint answers "bucket not found"). Set it and the bucket names and `STORAGE_PUBLIC_URL=https://img.<domain>` with `harness env set … --value-stdin`. Redeploy.

## Done when
A browser-style preflight passes (`curl -sI -X OPTIONS -H "Origin: https://<domain>" -H "Access-Control-Request-Method: PUT" <private bucket url>`), and a test object is reachable at `https://img.<domain>/<key>` (upload one through the app or with the S3 key, then delete it). `harness launch done storage`.
