---
name: provision-github
description: Create the private GitHub repository for this project and push main. Use for the launch step "github", or when the project has no remote yet.
---

# GitHub repository

Needs: `gh auth status` is signed in (if not, that is the owner's one-time `gh auth login`).

```bash
git status --short                      # commit or stash first; nothing secret is staged (.env files are ignored)
gh repo create <owner>/<slug> --private --source . --remote origin --push
git branch -M main && git push -u origin main
gh repo view <owner>/<slug> --json visibility,defaultBranchRef
```

If the repo already exists (the owner made it), just `git remote add origin https://github.com/<owner>/<slug>.git` and push.

Then switch on what protects `main` without slowing a one-person team down:

```bash
gh api -X PATCH repos/<owner>/<slug> -f delete_branch_on_merge=true -f allow_squash_merge=true
```

CI: if the preset brought `.github/workflows/ci.yml`, check the first run: `gh run list --limit 3`, `gh run view <id> --log-failed` if red.

## Done when
`git remote -v` shows the repo, `main` is pushed, the repo is private, CI is green or its failure is a task. `harness launch done github --note "<owner>/<slug>, private"`.
