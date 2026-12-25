---
paths:
  - "apps/web/src/**/*.tsx"
  - "apps/mobile/src/**/*.tsx"
  - "packages/ui/**"
---

# UI code rules (dren-stack)

Read `DESIGN.md`, `docs/patterns/README.md`, `docs/quality/UI.md` and `docs/quality/FEEDBACK.md` before changing UI.

- **Tokens only:** Tailwind classes backed by the theme variables generated from `DESIGN.md` (`bg-surface`, `text-muted`, `rounded-md`, `shadow-low`). No hex, rgb, arbitrary values (`p-[7px]`) or font names: the design lint rules refuse them. A new value is a new token in `DESIGN.md` and `packages/ui` first.
- **Components from `packages/ui`** only, in their existing variants. A near-copy of a component is a bug; extend the component (with its `/design-system` entry) instead.
- **Every screen has its states** (empty with a next step, skeleton matching the layout, error with a fix, sparse, dense, long text), and each state appears in the screen's e2e test or screenshot variant.
- **Text** through i18n keys in sq, en, de at once; long German and Albanian words must wrap (`overflow-wrap: anywhere` on user content, `hyphens: auto` with `lang`).
- **Load the `apple-design` skill** before building or changing a screen (`docs/quality/UI.md` says where it stops).
- **Nothing waits in silence** (`docs/quality/FEEDBACK.md`). Use these maintained parts, wrapped once in `packages/ui`. Don't write your own:
  - button: shadcn `button` + `spinner`, with a `pending` prop that sets `aria-busy`, blocks a second press and keeps the label
  - loading and saving data: TanStack Query (`isPending`, `isError`, `keepPreviousData`), or `useActionState` for server actions
  - screens: `loading.tsx` or Suspense with shadcn `skeleton`; top bar: `@bprogress/next` with `role="progressbar"` in its template
  - uploads: Uppy (`@uppy/core`, `@uppy/aws-s3` for R2 and S3) behind `src/lib/upload`, with shadcn `progress` (its Radix version drops `value`: pass it on to `ProgressPrimitive.Root`, or the bar has no `aria-valuenow`)
  - phone app: the same Button and upload component on `File.createUploadTask` from `expo-file-system` (it has `onProgress` and cancel), `sonner-native` for toasts
  - results: `sonner` toasts; failures: `role="alert"` next to the cause; confirmations: in-page dialogs, never `window.confirm`/`alert`
  - each one gets its `e2e/feedback.ts` test
- **Accessibility:** labels on every input, visible focus, `aria-pressed` on toggles, names on icon-only buttons, headings in order. The e2e suite runs axe; never silence it.
- **Touch:** targets ≥ 44 px on touch screens; inputs ≥ 16 px text.
- **Phone app parity:** if `apps/mobile` exists, a member-facing change usually has a twin there; if you didn't touch it, say so.
- **After the change:** `.harness/bin/harness shots --scope task --routes <screens>` and read the PNGs.
