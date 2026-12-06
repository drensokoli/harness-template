# EXPERIENCE.md

How the template changed and why. Every upgrade has a cue (what went wrong or what was learned), the upgrade (which file, what change) and the evidence (project, receipt, critique or commit). `/learn` appends here.

## 2026-12-06 — v1 from five projects
- **Cue:** features added after the first build in the booking and marketplace templates were visibly worse than the original build. **Upgrade:** the `/change` loop (delta specs, approval, same gate and critics, screenshot board, archive). **Evidence:** the owner's review of Zanora and VeshDesh features.
- **Cue:** the agent built screens without ever looking at them (the marketplace CLAUDE.md told it not to open a browser). **Upgrade:** `harness shots` plus "read every PNG" in every UI task, and a design critic at every gate. **Evidence:** Rrafsh's `reviewScreenshot` habit produced the most consistent UI of the five.
- **Cue:** UI rules said only what was forbidden (tokens, toasts), never what good looks like. **Upgrade:** `DESIGN.md` (direction, principles, Never list), `docs/patterns/`, `docs/quality/UI.md` (each rule with how it is checked), and a design direction step in `/kickoff` with rendered options.
- **Cue:** nothing stopped slow drift (duplicates, raw values, unused code, growing bundles). **Upgrade:** ratchets in the gate and design lint rules in the presets.
- **Cue:** the loop machinery differed per project (Rrafsh `loop.sh`, VeshDesh Stop hook, the marketplace launch loop). **Upgrade:** one `loop.sh` with modes plus one supervised Stop hook, both driven by `harness loop`.
- **Cue:** each template carried its own secrets handling and provisioning scripts. **Upgrade:** `harness creds/api/env/run` with redaction and `$NAME` substitution, plus generic provisioning skills that call the REST APIs.

## 2026-12-06 — just talk, short answers
- **Cue:** the owner won't remember harness commands. **Upgrade:**
  - a router hook (`.claude/hooks/route.mjs`, UserPromptSubmit) that maps every message to a flow
  - `harness bg` to start loops in the background
  - kickoff, change and launch start their loops themselves instead of handing over commands
  **Evidence:** the owner's request after v1.
- **Cue:** replies arrive as walls of text he has no time or energy for. **Upgrade:**
  - a reply shape in the owner rules and the router: answer first, ≤ 5 numbered to-dos, one next step, ~12 lines
  - longer explanations become visual pages
  - install caveman, i-have-adhd, visual-explainer, archify and Understand-Anything
  **Evidence:** the owner's request after v1.
