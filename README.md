# harness-template

Dren's reusable harness for building products with Claude Code. Agent = model + harness: this repo is the harness. It holds the instructions, specs, loops, gates, critics, ratchets and launch skills that make every project come out to the same professional bar, both on the first build and on every change after it.

It grew out of what worked on VeshDesh, Zanora, Rrafsh and the marketplace and booking templates, plus ideas from:
- Darren Lester's harness engineering talk and demo (binary rubrics, LIVING_MEMORY, fresh context per iteration, the ratchet, the outer loop)
- OpenSpec (delta specs for changes)
- ICM (state in plain files, the "walk test")
- Loopy / Loop Library (bounded loops)
- Google's DESIGN.md format
- Vercel's Web Interface Guidelines
- Impeccable and Anthropic's frontend-design guidance
- Antigravity's `/grill-me` and `/goal` ideas

## Install once per computer
```bash
git clone https://github.com/drensokoli/harness-template ~/Projects/harness-template
~/Projects/harness-template/install.sh global
```
`global` installs:
- the `kickoff` and `learn` skills into `~/.claude/skills`
- the owner rules into `~/.claude/CLAUDE.md` (between markers; the rest of the file is kept)
- the credentials file `~/.config/harness/credentials.env` (mode 600; only the harness CLI reads it)
- third-party tools, globally. They update weekly: the projects' session-start hook runs `npx skills update`, `npx impeccable update` and `claude plugin marketplace update` in the background.
  - design: **Impeccable**, Vercel's **web-design-guidelines**, Emil Kowalski's **apple-design** (the default feel), **fix-layout-shift** and **mobile-native**
  - loops: **Loopy**
  - readable replies: **caveman** (terse voice; `/caveman off` to stop), **i-have-adhd** (answer first, short lists)
  - visual explanations: **visual-explainer** (HTML pages), **archify** (diagrams), **Understand-Anything** (codebase knowledge graph)
  The plugins need the `claude` CLI on PATH; otherwise the installer prints the `/plugin` commands to run once inside Claude Code.

## Use: just talk
You don't need to remember any command below. In a harness project, a router hook reminds Claude of the flows with every message. You say what you want ("add group bookings", "where are we?", "this page looks cheap", "put it online"). Claude picks the flow, says which one in its first line, and runs it, including starting long loops in the background (`harness bg …`). The table is for reference.

Replies follow one shape (owner rules + caveman + i-have-adhd):
- the answer first
- your to-dos numbered, at most 5
- one next step
- about 12 lines at most
Anything bigger becomes a visual page: visual-explainer for plans, comparisons, reviews and recaps; archify for architecture and flows; Understand-Anything for a whole codebase, on request. Say "explain properly" when you want the long version.

| You want… | What happens |
| --- | --- |
| Start a new product | In Claude Code, in an empty folder: `/kickoff`. It installs the harness, runs grill-me rounds, renders 2–3 design directions for you to pick from, writes the specs, and stops for your approval. |
| Put an existing repo under the harness | `/kickoff` in that repo (adopt mode). It writes specs from the code, extracts `DESIGN.md` and the pattern catalogue from the real UI, and sets the ratchet baselines at today's numbers. |
| Build the first version | After your approval, `/kickoff` plans and starts the build in the background itself (`harness bg build`; one fresh session per task). "Where are we?" gives the status; "stop" pauses it. |
| Add a feature or change something | `/change` in Claude Code. Short interview → `changes/<id>/` (proposal, delta specs, design, tasks) → your approval → `.harness/loop.sh change <id>` → critics → a screenshot board for you → approve → archive into `specs/`. |
| Go live | The `launch` skill, or `.harness/loop.sh launch`. Repository, Vercel, database, domain, DNS, storage, email, captcha, monitoring, firewall, backups, SEO, go-live check. It does the work itself through API keys; money, deletes and live data wait for your yes. |
| A design quality sweep | `.harness/loop.sh polish`. The design critic sweeps every screen, then the loop makes small fixes, and you get before and after boards. |
| Maintenance (when the reminder says so) | `.harness/loop.sh maintain`. Dependencies (majors one at a time), audit, full gate, ratchet. |
| Make the template smarter | `/learn` at the end of a milestone, change or project. Lessons become checks, rules or prompt lines here, logged in `EXPERIENCE.md`. |
| Bring a project up to the latest template | `./install.sh update <project>`. It replaces the machinery only, never your filled files. |

## What a project gets
```
CLAUDE.md            operational guide (stack, commands, conventions, autonomy, secrets, gotchas)
PRODUCT.md           audience, register, voice, references, anti-references
DESIGN.md            design system: tokens (primitive → semantic → component) + direction + Never list
RUBRIC.md            binary done-criteria: T (gate), D (design critic), C (code critic)
PLAN.md              the first build's tasks (milestones, each with a gate task)
LOOPS.md             every loop: trigger, inputs, actions, verify, stop, guardrails, handoff
LIVING_MEMORY.md     receipts per run, "Do NOT repeat" rules, harness ideas
QUESTIONS.md  HUMAN_TODO.md
specs/               current behaviour (numbered, requirements with GIVEN/WHEN/THEN), DECISIONS.md
changes/             one folder per change; archive/ is the history
docs/quality/        UI, FEEDBACK, COPY, ENGINEERING, RELIABILITY rules (each says how it is checked)
docs/patterns/       the pattern catalogue screens are built from
docs/LESSONS.md      what broke before and is now prevented
ops/project.json     services, gate commands, ratchet metrics, screens + budgets, live flag
ops/env.json         production variables, their source and launch step
ops/launch/          the launch checklist and its state
.harness/            loop.sh, gate.sh, prompts/, bin/harness (CLI), bin/shots.mjs, ratchet.json, templates/
.claude/             settings (permissions + hooks), hooks/ (guard, stop, session start), agents/ (design-critic, code-critic), skills/ (change, launch, provision-*, setup-*, manage-env, go-live-check), rules/ (from the preset)
```

## The quality machinery, in one place
- **Gate** (`.harness/gate.sh fast|full`): typecheck, lint (including design lint rules that refuse raw colours, arbitrary values, `window.confirm`, `transition: all`, raw buttons and thrown-away upload progress), tests, build, end-to-end tests with axe, screenshots of every screen, lab budgets (LCP, CLS, JS), ratchets.
- **Ratchet** (`.harness/ratchet.json`): lint problems, unused code, boundary violations, duplication, design anti-patterns (Impeccable's detector), JS size. These numbers only go down. Loosening one needs a reason in `specs/DECISIONS.md`.
- **Critics**: fresh-context subagents at every milestone and change gate. The design critic reads the screenshots against `DESIGN.md`, the patterns and the UI rules. The code critic reads the diff against the specs, boundaries and reliability rules. Pass/fail per rubric item, with evidence.
- **Screenshots** (`harness shots`): every screen at 390 px and 1440 px, light and dark, plus the longest language, with an HTML board for you.
- **Guard hook**: the unattended loops change nothing outside your computer, nothing reads the credential files, and money or deletes always wait for you.

## The harness CLI (`.harness/bin/harness help`)
`status`, `bg <mode>|status|stop`, `check-filled`, `loop next|done|count|start|stop`, `launch …`, `ratchet check|show|loosen`, `count <tool>`, `creds check`, `run --creds`, `api <service> …`, `secret gen|sha256`, `env plan|check|set`, `change new|list|archive`, `shots`, `maintenance due|done`, `doctor`.

## Develop the template
- `bash tests/run.sh` runs every test: the loop against a fake Claude, the hooks, the CLI, the installer, the presets.
- Change `project/` for every project, `presets/<name>/` for one stack, `global/` for the skills and owner rules (then `./install.sh global` again).
- Log every upgrade in `EXPERIENCE.md`.
