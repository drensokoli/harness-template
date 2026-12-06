---
name: manage-env
description: See, set and check the deployed app's environment variables on Vercel, with values never on a command line or in a reply. Use for the launch step "env", whenever a variable is missing or wrong, or when the owner asks what is set.
---

# Environment variables

The list of what production needs is `ops/env.json` (name, where the value comes from, the launch step that sets it, `when` a service is used). Every variable the code reads is also in `.env.example`.

```bash
.harness/bin/harness env plan                     # every variable: set / MISSING, source, step
.harness/bin/harness env check production         # exit 1 when a required one is missing
.harness/bin/harness env set NAME --from-credentials [--as CRED_NAME] [--sensitive]   # from ~/.config/harness/credentials.env
.harness/bin/harness env set NAME --from-secret [--as SECRET_NAME] [--sensitive]       # from this project's secrets file
.harness/bin/harness env set NAME --generate --sensitive                              # new random secret, kept in the secrets file too
printf '%s' 'https://<domain>' | .harness/bin/harness env set APP_URL --value-stdin    # non-secret values
.harness/bin/harness env set NAME … --env production                                  # default: production and preview
```

## Rules
- **A new variable takes effect only on the next deployment.** Redeploy after setting (push `main`, or `vercel redeploy <latest production url>`). Public build-time variables (`NEXT_PUBLIC_*`) are baked in at build time.
- Secrets are stored as sensitive (they can't be read back from Vercel; the copy is in the project secrets file, which only harness reads).
- A new variable in code → `.env.example` and `ops/env.json` in the same commit (a test or the code-critic checks it).
- Local development needs no real secrets: dev scripts fill local defaults; never copy production values into local files.
- GitHub Actions secrets: `gh secret set NAME` with the value on stdin (through `harness run --creds NAME -- bash -c 'printf %s "$NAME" | gh secret set NAME'`).

## Done when (launch step "env")
`harness env check production` exits 0 for everything this step owns (others are set by their own steps). `harness launch done env`.
