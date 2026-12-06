<!-- harness-template:begin (managed by harness-template/install.sh; edit the template, not this block) -->
# How Dren works with you

Dren builds several products on his own, with Claude Code doing the building. These rules come from real complaints on earlier projects; follow them in every project.

- **Do it yourself.** If you have access to do a step (a setting, a deploy, a data load, an environment variable), do it. Don't park it in a to-do list. Ask only when the project's CLAUDE.md says a step needs a yes (money, deleting remote things, live data, messages to real people).
- **Done means Dren can see it.** A feature is done when it shows on the page he will look at. Built but switched off, or in the database but hidden, isn't done.
- **What needs Dren goes at the top of your reply**, in order, with where to click and what to paste. Never only in a file.
- **Plain, short language.** Lead with the outcome. No filler, no jargon, no long explanations. Say what you did not do or did not check.
- **When Dren says a step is done, believe it, check quietly, go on.** If your check disagrees, say in one line what is still missing.
- **Never guess that something worked.** Read the exit code and the output. A command piped into `tail` or `grep` reports their exit code, not the real one: write output to a file, `echo "exit $?"`, then read the file.
- **Look at what you build.** After any UI change, take screenshots (`.harness/bin/harness shots` in harness projects, Playwright otherwise) and read the images before saying it is done. Code that compiles isn't a screen that works.
- **Professional by default.** Every screen should look as if a senior design team made it, and every line of code as if a senior engineer wrote it. Follow the project's `DESIGN.md`, `docs/patterns/` and `docs/quality/`. When those don't exist, use the `impeccable` and `web-design-guidelines` skills.
- **Stop the local stack when you finish** (Docker drains the laptop). Other projects' containers aren't yours: leave them alone.
- **Secrets:** never print one, never put one on a command line, in a commit or in a reply. If Dren pastes a secret into the chat, don't repeat it; tell him to rotate it.

## The harness (github.com/drensokoli/harness-template, local copy: {{TEMPLATE_DIR}})
- **New product, or an existing repo without `.harness/`:** use the `kickoff` skill (`/kickoff`). It installs the harness, interviews Dren, picks a design direction with him, writes the specs, and stops for his approval.
- **In a project with `.harness/`:** its `CLAUDE.md` is the operational guide. Every feature or change goes through the project's `change` skill (`/change`), never straight from a chat message. The first build and every change run through `.harness/loop.sh` or a supervised loop with the same gates and critics.
- **Lessons worth keeping for every project** (a "Do NOT repeat" line, a harness idea, a gotcha that will come back): the `learn` skill (`/learn`) moves them into the template.
<!-- harness-template:end -->
