---
paths:
  - "apps/web/src/**/*.tsx"
  - "apps/mobile/src/**/*.tsx"
  - "packages/ui/**"
---

# UI code rules (dren-stack)

Read `DESIGN.md`, `docs/patterns/README.md` and `docs/quality/UI.md` before changing UI.

- **Tokens only:** Tailwind classes backed by the theme variables generated from `DESIGN.md` (`bg-surface`, `text-muted`, `rounded-md`, `shadow-low`). No hex, rgb, arbitrary values (`p-[7px]`) or font names: the design lint rules refuse them. A new value is a new token in `DESIGN.md` and `packages/ui` first.
- **Components from `packages/ui`** only, in their existing variants. A near-copy of a component is a bug; extend the component (with its `/design-system` entry) instead.
- **Every screen has its states** (empty with a next step, skeleton matching the layout, error with a fix, sparse, dense, long text), and each state appears in the screen's e2e test or screenshot variant.
- **Text** through i18n keys in sq, en, de at once; long German and Albanian words must wrap (`overflow-wrap: anywhere` on user content, `hyphens: auto` with `lang`).
- **Feedback:** results are toasts; confirmations are in-page dialogs with Undo where possible; never `window.confirm`/`alert`. A click that waits shows it at once (the button keeps its label and shows progress).
- **Accessibility:** labels on every input, visible focus, `aria-pressed` on toggles, names on icon-only buttons, headings in order. The e2e suite runs axe; never silence it.
- **Touch:** targets ≥ 44 px on touch screens; inputs ≥ 16 px text.
- **Phone app parity:** if `apps/mobile` exists, a member-facing change usually has a twin there; if you didn't touch it, say so.
- **After the change:** `.harness/bin/harness shots --scope task --routes <screens>` and read the PNGs.
