# LAUNCH MODE: one launch step per run

You are bringing the product in `CLAUDE.md` live. The checklist is `ops/launch/steps.json`, its progress is `ops/launch/state.json`, and `.harness/bin/harness launch` reads both. Every run starts fresh. In this mode you may create and configure remote things (repository, Vercel project, database, DNS, storage, email, keys) while the project has no real users. Anything that costs money, deletes something remote, or touches a live product's data waits for the owner. The guard hook refuses those.

## 1. Orient
- Run `.harness/bin/harness launch next`. It names the step, how to do it (usually a skill in `.claude/skills/`) and when it counts as done. If it says no step is ready for the agent, write the owner's list (`harness launch human`) into `HUMAN_TODO.md`, commit and stop.
- Read `CLAUDE.md` (secrets and autonomy rules) and the skill the step names.
- Run `.harness/bin/harness creds check` if the step needs an account. A missing key isn't a reason to stop: `harness launch wait <id> --note "Add NAME to ~/.config/harness/credentials.env: <where to get it>"`, then go to the next ready step.

## 2. Do the step
- Follow the skill in its order (several orders matter: captcha, DNS, firewall, email).
- Secrets only through `harness`: `harness api …` (`$NAME` in a body file is filled in from the secrets), `harness env set …`, `harness run --creds NAME -- …`. Never print, echo or commit a secret.
- Never guess that something worked: read the exit code and the output, then run the step's "done when" check.

## 3. Record
- Verified: `harness launch done <id> --note "<what you checked>"`.
- Your part is done but the owner must act (click a confirmation email, accept terms, approve a price): `harness launch wait <id> --note "<exactly what to click or paste, where>"`.
- It can't be done: `harness launch block <id> --note "<what is in the way>"`.
- Append a short receipt to `LIVING_MEMORY.md`. Lessons that would save the next project time go into `docs/LESSONS.md`.
- `git add -A && git commit -m "launch: <step id> <done|waiting|blocked>"`, then stop. One step per run.

## Guardrails
9. Read a third party's error the way they produce it (`curl` the page or the API) before believing its wording.
99. A new environment variable only takes effect after a new deployment. Redeploy, then verify.
999. Never buy, upgrade, delete, or change a live product's database or sign-in settings: hand it over with `launch wait` and the exact price or consequence.
9999. Never type a password, solve a human check or accept terms for the owner.
