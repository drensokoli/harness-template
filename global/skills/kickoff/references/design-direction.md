# Design direction: how to get a look that is this product's, not the average

The model's default is the statistical centre of "modern web UI". Every choice below exists to pull away from it, on purpose, for this product.

## 1. Ground it in the subject
Before any colour: what is the product's world made of? Materials, places, objects, the way its users already talk and work. A barber booking app in Prishtina, a second-hand clothes market and a news comparison tool live in different worlds. The distinctive choices come from there, plus the references the owner named, translated into specific decisions ("Airbnb: photo-led cards with the price in the photo's corner", not "Airbnb-like").

How the product **behaves** is not one of the choices: every direction follows the `apple-design` skill for response, motion and simplicity (`docs/quality/UI.md` says where it stops). The directions differ in palette, type and layout. Following Apple's behaviour does not mean copying Apple's look.

## 2. Draft 2–3 directions that differ on purpose
For each:
- **Name** (two words that capture it).
- **Palette:** 4–6 named hex values with roles: background, surface, text, muted, brand, accent or status. Check text contrast (4.5:1) now, not later.
- **Type:** one or two families chosen for this product, with the reason. Not the template defaults (Inter, Roboto, system UI) unless argued. A scale (caption → display) and weights.
- **Layout concept:** one sentence plus ASCII wireframes of the two most important screens on a phone and a desktop. Say how alignment and density work.
- **Principles:** 3–5 sentences that can say no to something.
- **The one memorable thing:** the single element people will remember. Everything else stays quiet. Spend the boldness in one place.

## 3. Review each against the defaults
Go through `docs/quality/UI.md` §2 (generic tells) and this calibration list of what generated design clusters around. They are fine only when chosen for a reason:
1. a warm cream background with a high-contrast serif and a terracotta accent;
2. near-black with one acid-green or vermilion accent;
3. a broadsheet layout with hairline rules and zero radius;
4. the SaaS-card kit: identical rounded cards, one radius everywhere, the same soft grey shadow, gradient washes;
5. template chrome: all-caps eyebrows, middle-dot meta strings, "WORD — fragment" labels, `#0B0B0B` instead of black, a monospace face for small labels, `→` on every link.
If a direction would come out the same for any similar product, revise it and write down what changed and why.

## 4. Render boards with real content
One static HTML file per direction in `docs/design/directions/`. Two key screens at 390 px and 1440 px, light and dark if both are planned, with **real content**: actual product names, prices in €, Albanian and German text (long words), realistic photos or neutral placeholders with correct aspect ratios. A board with lorem ipsum tells nothing. Screenshot each (Playwright) and look at the images yourself before showing them: fix overflow, contrast and alignment first.

## 5. The owner chooses
Show the boards side by side with three lines each: the idea, what it is good at, its risk. They pick one or a mix. Then:
- `DESIGN.md`: tokens in three layers (primitive → semantic with light/dark → component where needed), every prose section, the Never list (generic tells + their anti-references).
- `PRODUCT.md` → references and anti-references, as decided.
- `docs/patterns/README.md`: the patterns the specs need, with the rules each follows in this direction.
If Impeccable is installed, `/impeccable critique` on the chosen board is a useful second opinion before writing `DESIGN.md`.
