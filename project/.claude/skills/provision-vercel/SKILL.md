---
name: provision-vercel
description: Create the Vercel project, link this folder, connect the GitHub repository and set the build settings (root directory, framework, Node version, region). Use for the launch step "vercel", or when deployments do not start or build from the wrong folder.
---

# Vercel project

Needs: the GitHub repo exists; `vercel whoami` works (or `VERCEL_TOKEN` is in the credentials file; `harness` passes it to the CLI). If the owner has several Vercel teams, ask once which one, write it to `ops/project.json` → `vercelScope`, and pass `--scope <team>` to every `vercel` command.

```bash
vercel project add <slug>                     # older CLIs: vercel projects add <slug>
vercel link --yes --project <slug>            # writes .vercel/ (git-ignored)
vercel git connect                            # connects the origin remote's repo
```

Build settings through the API (field names: `harness api vercel GET /v9/projects/<slug>` shows the current ones):

```bash
cat > /tmp/vercel-project.json <<'JSON'
{ "rootDirectory": "<apps/web or null for a single app>", "framework": "nextjs", "nodeVersion": "22.x" }
JSON
.harness/bin/harness api vercel PATCH /v9/projects/<slug> --body /tmp/vercel-project.json
```

Region: functions near the database (Frankfurt `fra1` for EU databases), set in the app's `vercel.json` (`"regions": ["fra1"]`), not in the dashboard, so it is in git.

Optional and free: `vercel project web-analytics enable` and `speed-insights enable` (needs their small script in the app; field data for INP/LCP/CLS).

**Plan:** the free Hobby plan is for non-commercial use. Before money changes hands the team needs Pro. That is the owner's decision; say it once at go-live and never upgrade yourself.

**Do not deploy yet** if the database and env steps are not done; the first deployment is its own step.

## Done when
`harness api vercel GET /v9/projects/<slug>` shows the root directory and framework, and `link.repo` is the GitHub repo. `harness launch done vercel`.

## If something is off
- "Project not found": wrong team; `vercel switch` or `--scope`.
- `vercel git connect` asks to install the GitHub app: that is a browser click for the owner. `harness launch wait vercel --note "Install the Vercel GitHub app on <owner>/<slug>: <link it printed>"`.
