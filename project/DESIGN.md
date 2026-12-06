---
# DESIGN.md: the design system as one file for people and agents (Google Stitch DESIGN.md format:
# tokens in this front matter, reasons in the prose below). Code reads the tokens through the
# project's theme files; change a value here first, then in code, in the same commit.
name: "{{FILL: product name}}"
version: 1
colors:
  # primitives: raw values only, never used directly in components
  primitive:
    neutral-0: "{{FILL: #hex}}"
    neutral-50: "{{FILL: #hex}}"
    neutral-100: "{{FILL: #hex}}"
    neutral-300: "{{FILL: #hex}}"
    neutral-500: "{{FILL: #hex}}"
    neutral-700: "{{FILL: #hex}}"
    neutral-900: "{{FILL: #hex}}"
    brand-500: "{{FILL: #hex}}"
    brand-600: "{{FILL: #hex}}"
    accent-500: "{{FILL: #hex or remove}}"
    danger-600: "{{FILL: #hex}}"
    success-600: "{{FILL: #hex}}"
    warning-600: "{{FILL: #hex}}"
  # semantic: what components use; dark mode overrides only this layer
  semantic:
    light:
      bg: "{colors.primitive.neutral-0}"
      surface: "{colors.primitive.neutral-50}"
      border: "{colors.primitive.neutral-100}"
      text: "{colors.primitive.neutral-900}"
      text-muted: "{colors.primitive.neutral-500}"
      primary: "{colors.primitive.brand-600}"
      on-primary: "{colors.primitive.neutral-0}"
      danger: "{colors.primitive.danger-600}"
      success: "{colors.primitive.success-600}"
      focus: "{colors.primitive.brand-500}"
    dark:
      bg: "{colors.primitive.neutral-900}"
      surface: "{colors.primitive.neutral-700}"
      border: "{colors.primitive.neutral-500}"
      text: "{colors.primitive.neutral-50}"
      text-muted: "{colors.primitive.neutral-300}"
      primary: "{colors.primitive.brand-500}"
      on-primary: "{colors.primitive.neutral-900}"
      danger: "{colors.primitive.danger-600}"
      success: "{colors.primitive.success-600}"
      focus: "{colors.primitive.brand-500}"
typography:
  families:
    display: "{{FILL: typeface for headings, chosen for this product, not a default}}"
    body: "{{FILL: typeface for text and UI (may be the same family)}}"
    mono: "{{FILL: only if the product shows code or tabular data, else remove}}"
  # one modular scale; sizes in rem, line-heights unitless
  scale:
    caption: { size: 0.75, line: 1.4, weight: 500 }
    small: { size: 0.875, line: 1.45, weight: 400 }
    body: { size: 1, line: 1.55, weight: 400 }
    lead: { size: 1.125, line: 1.5, weight: 400 }
    h3: { size: 1.25, line: 1.3, weight: 600 }
    h2: { size: 1.5, line: 1.25, weight: 600 }
    h1: { size: 2, line: 1.15, weight: 650 }
    display: { size: "{{FILL: e.g. 3}}", line: 1.05, weight: 700 }
  measure: "65ch"          # body text never wider
  numbers: "tabular-nums"  # in tables, prices and counters
spacing:
  base: 4                  # px; every space is a step of this scale
  scale: [0, 4, 8, 12, 16, 24, 32, 48, 64, 96]
radii:
  # children are smaller than or equal to their parent and concentric with it
  sm: "{{FILL: px}}"
  md: "{{FILL: px}}"
  lg: "{{FILL: px}}"
  full: "9999px"
elevation:
  # at least two layers, tinted toward the background hue, never one grey blur under everything
  low: "{{FILL: e.g. 0 1px 2px rgb(16 24 40 / .06), 0 1px 3px rgb(16 24 40 / .08)}}"
  high: "{{FILL: e.g. 0 4px 8px rgb(16 24 40 / .06), 0 12px 24px rgb(16 24 40 / .10)}}"
motion:
  fast: "120ms"
  base: "200ms"
  slow: "320ms"
  easing: "cubic-bezier(0.2, 0, 0, 1)"
  # only transform and opacity; every animation has a reduced-motion version
layout:
  breakpoints: { sm: 640, md: 768, lg: 1024, xl: 1280 }
  content-max: "{{FILL: px, e.g. 1200}}"
  touch-target: 44          # px minimum on touch screens
---

# Design direction

## The idea
{{FILL: 3–5 sentences. The one visual idea this product is built around, taken from its subject (materials, places, the way its users already talk and work), not a generic "clean, modern" look. Name the one element that should be memorable and say that everything else stays quiet.}}

## Principles (each one decides arguments)
{{FILL: 4–6 principles, each a sentence that can say no to something, e.g. "Photos carry the colour; the chrome stays neutral." "One primary action per screen." "Dense lists on desktop, one decision per screen on phones."}}

## Colour
{{FILL: how the palette is used: where brand colour appears (and where it never does), how status colours are used, contrast targets (body text ≥ 4.5:1, large text and UI ≥ 3:1)}}

## Typography
{{FILL: why these typefaces, how hierarchy is built (size and weight, not colour), line length, how numbers are set}}

## Layout and spacing
{{FILL: the grid, page widths per breakpoint, how sections are separated (space before lines, lines before boxes), alignment rules (left-aligned text; centred only for empty states and single CTAs)}}

## Components
Every component exists once, in the shared UI package, with all its states on the `/design-system` page. Screens are built from `docs/patterns/`.
{{FILL: the house rules per family: buttons (sizes, one primary per view, loading keeps the label), inputs (label above, help below, error replaces help), cards (when to use a card at all), lists and tables, dialogs vs. sheets, toasts, empty and error states}}

## Motion
{{FILL: what moves and why. Motion answers an action (open, expand, confirm) or draws attention once. No entrance animations on every section.}}

## Voice in the interface
See `PRODUCT.md` → Voice and `docs/quality/COPY.md`.

## Never (anti-patterns for this product)
- The generic defaults: the SaaS-card kit (identical rounded cards with the same soft shadow), gradient washes as decoration, one accented word in a headline, all-caps eyebrow labels over every heading, `01 / 02 / 03` markers on content that is not a sequence, emoji as icons, a `→` on every link.
- Raw values in components. Colours, sizes, radii, shadows and fonts come from tokens.
- {{FILL: product-specific nevers from PRODUCT.md anti-references}}
