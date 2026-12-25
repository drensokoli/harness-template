# UI quality rules

The bar: the product should look and behave as if a senior design team and senior frontend engineers built it. That doesn't come from adjectives. It comes from hundreds of small decisions made the same way every time. These rules are those decisions. `DESIGN.md` holds this product's tokens and direction, `docs/patterns/` its building blocks, and this file the rules that hold for every product.

Each rule says how it is checked: **lint** (a rule in the linter config), **test** (unit or end-to-end), **axe** (accessibility checks in end-to-end tests), **shots** (the screenshots you must read), or **critic** (design-critic at the gate).

Sources, distilled and adapted: Vercel's Web Interface Guidelines (MIT; the live version is the `web-design-guidelines` skill), Anthropic's frontend-design guidance and Impeccable (Apache-2.0; the `impeccable` skill and `npx impeccable detect`). When unsure, run `/impeccable critique <area>` or the guidelines skill on the files.

**Apple's approach is the default for how things feel** (Emil Kowalski's `apple-design` skill, MIT): pressed states on touch-down, motion that can be interrupted, things leaving the way they came, size-specific type, few and clear choices. Load it before building or changing a screen. It is written for the web: on the phone app follow Apple's HIG and, if installed, Expo's own skills (`expo-native-ui`). Where sources disagree, this order wins: `DESIGN.md`, `FEEDBACK.md`, this file, then the skill. So its glass effect is only for bars and sheets that float over content, never for cards or decoration, and its sizes and colours never replace our tokens.

## 1. Look checklist (read every screenshot against this before committing UI work)
1. Where does the eye land first? It should be the heading or the main action. Only one thing shouts.
2. Squint: do the groups read as groups? Related things are closer than unrelated things.
3. Edges: do left edges line up down the page? Are icons optically centred with their text?
4. Are all the gaps steps of the spacing scale, with the same gap for the same relation everywhere?
5. Type: at most 3–4 sizes visible per screen; hierarchy comes from size and weight, not from colour alone; body lines ≤ 65 characters.
6. Colour: brand colour only where `DESIGN.md` says; no grey text on coloured backgrounds; dark mode is as finished as light.
7. Phone (390 px): one column, thumb-reachable main action, nothing cut off, no sideways scroll, inputs ≥ 16 px text.
8. Desktop (1440 px): content has a max width and doesn't stretch; density fits the task (lists denser than marketing pages).
9. Long language and long names: wrapped or truncated on purpose with the full text available; nothing overlaps.
10. Would a stranger know what this screen is for and what to do next, without reading a paragraph?

## 2. Generic tells (never, unless DESIGN.md explicitly asks for it)
- The SaaS-card kit: content chopped into identical rounded cards with the same soft grey shadow and one radius on everything. Use cards only for things that are objects (a listing, a booking), not to wrap every section.
- Gradient washes, glows, glassmorphism or blobs as decoration; purple-to-blue gradients.
- One word in a headline coloured, italic or bold for emphasis.
- All-caps tracked-out labels above every heading; "WORD — fragment" labels; meta strings joined with middle dots everywhere.
- Numbered markers (01 / 02 / 03) on content that is not a sequence.
- Emoji as icons; a different icon set per screen; icons without meaning next to every heading.
- A fade-and-slide-up entrance on every section; hover lift on every card.
- A "→" appended to every link and button.
- The default font of every template (Inter, Roboto, system UI) chosen by default instead of on purpose.
- Hero = big number + small label + three feature cards, regardless of the product.
Checked by: critic; `npx impeccable detect` (ratchet `design_antipatterns`).

## 3. Layout and spacing
- MUST use only the spacing scale and the layout tokens. No magic numbers. (lint where possible, critic)
- MUST align every element to the grid, a shared edge or an optical centre. (shots, critic)
- MUST design phone and desktop separately when the task differs: phones get one decision per screen, desktops can show list and detail together. (shots, critic)
- MUST keep content within `layout.content-max`; text within `typography.measure`. (critic)
- MUST respect safe areas on phones (notches, home bar) for fixed bars. (shots)
- SHOULD separate sections with space first, a line second, a box last.
- NEVER let a sticky header or bar cover focused or anchored content (scroll-margin). (test)

## 4. Typography
- MUST use the type scale from `DESIGN.md` only. (lint, critic)
- MUST use tabular numbers where numbers are compared (tables, prices, counters, timers). (critic)
- MUST avoid widows in headings and short paragraphs (`text-wrap: balance` for headings, `pretty` for paragraphs). (critic)
- MUST use real typography: curly quotes, the ellipsis character, non-breaking spaces between number and unit. (critic)
- SHOULD set headings with tighter line-height and slightly tighter tracking than body text.

## 5. Colour and contrast
- MUST meet WCAG 2.2 AA: body text 4.5:1, large text and UI parts 3:1, in light and dark. (axe, critic)
- MUST NOT show status by colour alone: add text or an icon with a name. (critic)
- MUST make hover, active and focus states more contrasted than the resting state. (critic)
- SHOULD tint borders, shadows and muted text toward the background hue instead of pure grey.
- SHOULD use semi-transparent borders and at least two shadow layers when shadows are used.
- MUST set `color-scheme` and `theme-color` for both themes. (test)

## 6. Components and states
- MUST build from the shared components; a near-copy of an existing component is a bug. (code-critic)
- MUST give every screen: an **empty** state that offers the next step, a **loading** state whose skeleton matches the final layout (no jump on load), an **error** state that says what happened and how to fix it, and the **sparse** (1 item), **dense** (many items) and **long text** cases. (shots, critic)
- MUST keep child radii ≤ the parent's and concentric with it. (critic)
- Buttons: one primary per view; a loading button keeps its label and shows progress; a destructive action asks for confirmation in-page or offers Undo; never `window.confirm` or `alert`. (critic, test)
- Waiting, uploading and failing: `docs/quality/FEEDBACK.md`. Nothing works in silence. (lint, test)
- Toasts: for results, announced politely to screen readers, with the same verb as the button ("Publish" → "Published"). (test, critic)
- Optimistic updates where the server almost always agrees, with rollback or Undo on failure. (code-critic)

## 7. Forms
- MUST label every control; clicking the label focuses the control. (axe)
- MUST set the right `type`, `inputmode`, `autocomplete` and `name`; no spellcheck on emails, codes and usernames; one-time codes can be pasted. (test, critic)
- MUST keep the submit button enabled until submission starts, then disable it and show progress. Never block typing; validate and explain instead. (test)
- MUST show errors next to their field, in the user's language, saying how to fix it, and move focus to the first error on submit. (test)
- MUST trim whitespace from values; warn before leaving with unsaved changes. (test)
- SHOULD ask for one thing at a time on phones; optional things can be skipped.
- Mobile inputs use ≥ 16 px text so iOS does not zoom. (shots)

## 8. Interaction and navigation
- MUST make every flow work with the keyboard, with a visible `:focus-visible` ring; dialogs trap focus and return it on close. (axe, test)
- MUST use links (`<a>`) for navigation, so new-tab and middle-click work; buttons for actions. (lint, critic)
- MUST keep shareable state in the URL: filters, tabs, sort, pagination, the open item. Back, refresh and share work. (test)
- MUST keep hit targets ≥ 24 px everywhere and ≥ 44 px on touch screens. (shots, critic)
- NEVER disable zoom, paste or text selection.
- SHOULD include a "Skip to content" link and one `h1` per page with headings in order. (axe)

## 9. Motion
- MUST provide a reduced-motion version (`prefers-reduced-motion`). (test, critic)
- MUST animate only `transform` and `opacity`; NEVER `transition: all`. (lint)
- MUST make animations interruptible and fast (see `motion` tokens); motion answers an action or draws attention once.
- NEVER autoplay motion longer than 5 s without pause or stop controls.

## 10. Content and copy
- See `docs/quality/COPY.md`. Inline help beats tooltips. `<title>` describes the current page. Dates, numbers and currency are formatted for the user's language. Brand names and code are marked `translate="no"`.

## 11. Performance the user can feel
- MUST set image width and height (or aspect-ratio); lazy-load below the fold; preload only the above-the-fold hero. (test, budgets)
- MUST subset and preload the critical fonts; `font-display: swap` with a metric-matched fallback. (budgets)
- MUST virtualise long lists; paginate server lists. (code-critic)
- SHOULD move long tasks off the main thread; prefer uncontrolled inputs.
- Budgets in `ops/project.json` → `screens.budgets` (LCP ≤ 2.5 s, CLS ≤ 0.1, JS per screen). (shots --metrics, gate)
