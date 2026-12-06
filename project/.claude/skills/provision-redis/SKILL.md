---
name: provision-redis
description: Create an Upstash Redis database (rate limits, caches, queues) and give the app its REST URL and token. Use for the launch step "redis".
---

# Redis (Upstash)

Needs `UPSTASH_EMAIL` and `UPSTASH_API_KEY`.

```bash
cat > /tmp/redis.json <<'JSON'
{ "database_name": "<slug>", "platform": "aws", "primary_region": "eu-central-1", "tls": true }
JSON
.harness/bin/harness api upstash POST /redis/database --body /tmp/redis.json --save UPSTASH_REDIS_REST_TOKEN=rest_token
# the answer shows "endpoint" (not secret): the REST URL is https://<endpoint>
printf 'https://%s' '<endpoint>' | .harness/bin/harness env set UPSTASH_REDIS_REST_URL --value-stdin
.harness/bin/harness env set UPSTASH_REDIS_REST_TOKEN --from-secret --sensitive
```
If Upstash renamed a field (400), `harness api upstash GET /redis/databases` and their API docs show the current shape; fix this skill.

Free tier limits (check upstash.com/pricing before quoting): a daily command cap and a size cap. Caches must survive Redis being down: the app falls back to the source, never errors.

## Done when
Both variables set (`harness env plan`), and after the next deployment the app's health check reports Redis ok. `harness launch done redis`.
