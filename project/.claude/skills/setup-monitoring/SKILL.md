---
name: setup-monitoring
description: Error tracking (Sentry), a health endpoint, an uptime monitor and field performance data, so problems are seen before users report them. Use for the launch step "monitoring", or when the owner asks "how would I know if it breaks?".
---

# Monitoring

## Errors (Sentry, if `sentry` is in the project's services)
Needs `SENTRY_AUTH_TOKEN` and `SENTRY_ORG`.
```bash
.harness/bin/harness api sentry GET '/organizations/$SENTRY_ORG/teams/'     # pick a team slug ($NAME in a path is filled in by harness)
echo '{ "name": "<slug>", "platform": "javascript-nextjs" }' > /tmp/sp.json
.harness/bin/harness api sentry POST '/teams/$SENTRY_ORG/<team>/projects/' --body /tmp/sp.json
.harness/bin/harness api sentry GET '/projects/$SENTRY_ORG/<slug>/keys/' --save SENTRY_DSN=0.dsn.public
.harness/bin/harness env set SENTRY_DSN --from-secret
```
The app reports errors with context (route, user id, release = commit), never personal data or secrets. Set up the SDK the preset documents (or a small fetch to the DSN's store endpoint when no SDK is wanted). Prove it: trigger a test error on a preview deployment and see it arrive. Alerts go to the owner's email (Sentry's default rule: new issue).

## Health
`/api/health` (or the preset's equivalent) returns 200 with the version (the commit) and the status of the database, storage and other dependencies, and 503 when one is down. It must answer a plain script (firewall bypass).

## Uptime (the owner's account)
A free monitor (UptimeRobot, Better Stack) on `https://<domain>/api/health` every 5 minutes, alerting the owner's email. Give them the exact URL and interval: `harness launch wait monitoring --note "…"`.

## Field performance
Vercel Speed Insights (or the preset's equivalent) gives real users' LCP, INP and CLS. Targets: `specs/05-quality.md`. The maintain loop looks at them.

## Done when
A test error arrived in the tracker, the health endpoint answers with the latest commit, and the owner confirmed the uptime monitor. `harness launch done monitoring`.
