---
paths:
  - "src/**/*.tsx"
---

# UI code rules (next-lite)

Read `DESIGN.md`, `docs/patterns/README.md`, `docs/quality/UI.md` and `docs/quality/FEEDBACK.md` before changing UI.

- **Tokens only:** Tailwind classes backed by the theme variables generated from `DESIGN.md`. No hex, rgb, arbitrary values (`p-[7px]`) or font names: the design lint rules refuse them. A new value is a new token first.
- **Components from `src/components/ui`** only, in their existing variants; a near-copy is a bug. Extend the component and its `/design-system` entry instead.
- **Every screen has its states** (empty with a next step, skeleton matching the layout, error with a fix, sparse, dense, long text).
- **Text** through the project's i18n if it has more than one language; long words must wrap.
- **Load the `apple-design` skill** before building or changing a screen (`docs/quality/UI.md` says where it stops).
- **Nothing waits in silence** (`docs/quality/FEEDBACK.md`). Use these maintained parts, wrapped once in `src/components/ui`. Don't write your own:
  - button: shadcn `button` + `spinner`, with a `pending` prop that sets `aria-busy`, blocks a second press and keeps the label
  - loading and saving data: TanStack Query (`isPending`, `isError`, `keepPreviousData`), or `useActionState` for server actions
  - screens: `loading.tsx` or Suspense with shadcn `skeleton`; top bar: `@bprogress/next` with `role="progressbar"` in its template
  - uploads: Uppy (`@uppy/core`, `@uppy/aws-s3` for R2 and S3) behind `src/lib/upload`, with shadcn `progress` (its Radix version drops `value`: pass it on to `ProgressPrimitive.Root`, or the bar has no `aria-valuenow`)
  - results: `sonner` toasts; failures: `role="alert"` next to the cause; confirmations: in-page dialogs, never `window.confirm`/`alert`
  - each one gets its `e2e/feedback.ts` test
- **Accessibility:** labels, visible focus, names on icon-only buttons, headings in order; axe runs in e2e and is never silenced.
- **After the change:** `.harness/bin/harness shots --scope task --routes <screens>` and read the PNGs.
