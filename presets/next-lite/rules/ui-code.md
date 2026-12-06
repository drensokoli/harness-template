---
paths:
  - "src/**/*.tsx"
---

# UI code rules (next-lite)

Read `DESIGN.md`, `docs/patterns/README.md` and `docs/quality/UI.md` before changing UI.

- **Tokens only:** Tailwind classes backed by the theme variables generated from `DESIGN.md`. No hex, rgb, arbitrary values (`p-[7px]`) or font names: the design lint rules refuse them. A new value is a new token first.
- **Components from `src/components/ui`** only, in their existing variants; a near-copy is a bug. Extend the component and its `/design-system` entry instead.
- **Every screen has its states** (empty with a next step, skeleton matching the layout, error with a fix, sparse, dense, long text).
- **Text** through the project's i18n if it has more than one language; long words must wrap.
- **Feedback:** results are toasts; confirmations are in-page dialogs with Undo where possible; never `window.confirm`/`alert`. A waiting click shows progress at once and keeps its label.
- **Accessibility:** labels, visible focus, names on icon-only buttons, headings in order; axe runs in e2e and is never silenced.
- **After the change:** `.harness/bin/harness shots --scope task --routes <screens>` and read the PNGs.
