---
name: learn
description: The outer loop. Collect lessons from this project (LIVING_MEMORY "Do NOT repeat" and "Harness idea" lines, critiques, gotchas, LESSONS) and turn the ones that apply to every project into upgrades of harness-template, with the owner's approval. Use at the end of a milestone, a change or a project, when the owner says "/learn", "remember this for next time", "the harness should …", or when the session-start hook lists unhandled harness ideas.
---

# /learn: make the next project start smarter

The template is at `{{TEMPLATE_DIR}}` (GitHub: drensokoli/harness-template). Its `EXPERIENCE.md` logs every upgrade: cue → harness upgrade → evidence.

## 1. Collect (in the project)
- `LIVING_MEMORY.md`: every "Do NOT repeat" and "Harness idea" line, and receipts whose root cause was a **loop bug** (weak task, prompt, rubric, stop condition) or a **harness bug** (missing guidance, broken tool, permission, timeout).
- `.harness/critique/*.md`: FAILs that came back across several gates (the same mistake twice is a missing rule).
- `CLAUDE.md` → Gotchas, `docs/LESSONS.md` → "This project", `specs/DECISIONS.md` entries that would be the same decision anywhere.
- `git log` of `.harness/`, `.claude/`, `docs/quality/`: local fixes to the harness that never went back to the template.

## 2. Sort each lesson
- **Project only** (about this product's domain, data or partners): it stays in the project (CLAUDE.md gotcha, a spec, DECISIONS). Done.
- **Stack-specific** (true for every project on the same preset): an upgrade of `presets/<preset>/` (rules, CLAUDE.stack.md, gate commands, ratchet).
- **Every project**: an upgrade of `project/` (prompts, rubric, quality docs, skills, hooks, harness CLI) or `global/` (owner rules, kickoff, learn).
- **Not a lesson** (one-off noise, already covered): drop it, and say so.

## 3. Propose (one upgrade per lesson, the smallest that removes the whole class of failure)
Prefer, in this order: a deterministic check (lint rule, test, gate command, ratchet metric, guard rule) → a rubric item the critics grade → a sentence in a prompt or skill → a line in LESSONS. A rule in prose is the weakest fix; a check that fails is the strongest.
Show the owner a short table: lesson (cue) → upgrade (file and change) → evidence (receipt, critique or commit). Ask which to apply (AskUserQuestion, multi-select).

## 4. Apply (in the template)
```bash
cd {{TEMPLATE_DIR}} && git pull --ff-only
# edit the files
bash tests/run.sh > /tmp/harness-tests.log 2>&1; echo "exit $?"; tail -20 /tmp/harness-tests.log
```
Append to `EXPERIENCE.md`: date, project, cue, upgrade, evidence. Commit (`learn: <what>`). Push after the owner's yes (it is their repo, and pushing is how other machines get it).
Reinstall the global parts if `global/` changed: `{{TEMPLATE_DIR}}/install.sh global`.

## 5. Spread (optional, ask)
Other projects get the upgrade with `{{TEMPLATE_DIR}}/install.sh update <project path>`. It replaces only the harness machinery (`.harness/bin`, prompts, gate, loop, hooks, critics, the template's skills, `docs/quality/`), never the project's filled files. List the projects that would get it (ask the owner where they keep them, e.g. `~/Projects/*/.harness`) and update the ones they choose, one commit per project (`harness: update from template <short sha>`).

Mark the handled lines in `LIVING_MEMORY.md` with `(→ template <sha>)` so they aren't collected again.
