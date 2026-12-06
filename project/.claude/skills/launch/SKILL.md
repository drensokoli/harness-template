---
name: launch
description: Continue bringing this project live through its launch checklist (accounts, repository, Vercel, database, domain, DNS, storage, email, monitoring, backups, go-live). Use when the owner says "launch it", "deploy it", "put it live", "what's left to go live", "continue the launch", or at the start of a session where the launch loop is on.
---

# Launch

The checklist is `ops/launch/steps.json` (filtered by `ops/project.json` → `services`), progress `ops/launch/state.json`.

```bash
.harness/bin/harness launch            # where things stand
.harness/bin/harness launch next       # the next step you can work on: how, and when it counts as done
.harness/bin/harness launch human      # what the owner must do now, in order
.harness/bin/harness launch done <id> --note "what you checked"
.harness/bin/harness launch wait <id> --note "exactly what the owner must click or paste, where"
.harness/bin/harness launch block <id> --note "what is in the way"
.harness/bin/harness launch skip <id> --note "why it is not needed"
.harness/bin/harness launch start | pause    # supervised keep-going (with harness loop start launch)
```

## How to work a step
1. Run `harness launch next` and load the skill it names (`.claude/skills/<name>/SKILL.md`).
2. Check that the credentials the step needs are there: `harness creds check`. A missing key is a hand-over, not a stop. Use `harness launch wait <id> --note "Add NAME to ~/.config/harness/credentials.env: <link>"` and continue with another ready step.
3. Do the step in the skill's order. Secrets only through `harness` (`api`, `env set`, `run --creds`). Never print one.
4. Run the step's "done when" check. Never mark a step done because a command "should have" worked.
5. Mark it, commit `ops/launch/state.json` (`launch: <id> done`), next step.

To keep going on your own in this session: `.harness/bin/harness loop start launch`. For a long stretch with nothing the owner must do, run it in the background instead: `.harness/bin/harness bg launch`, and tell him in one line.

## Rules
- **Do it yourself** when you can (settings, deploys, DNS, variables). Hand over only what needs the owner: money, a click in their inbox or browser, accepting terms, a password, a decision.
- **Money:** show the exact price and get a yes for that exact thing (domains, plan upgrades, paid add-ons).
- **Deleting anything remote, or touching a live product's data or sign-in:** ask first, every time.
- End every turn with the owner's list at the top of your reply (`harness launch human`), in order, with where to click and what to paste.
- When `go-live` is done and the owner says real users may come: set `"live": true` in `ops/project.json` and commit. From then on, migrations are expand-contract and production changes need a yes.
