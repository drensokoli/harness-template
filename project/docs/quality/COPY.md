# Copy rules

Words in an interface exist to make it easier to understand and use. They are design, not decoration. Voice and formality per language are in `PRODUCT.md`.

- **Name things by what the user does**, not how the system is built: "Notifications", not "Webhook config".
- **Buttons say exactly what happens:** "Save changes", "Book 14:30", "Send code". Never "Submit", "OK" or "Continue" when something more specific fits.
- **One name per action through the whole flow:** the "Publish" button produces a "Published" toast and a "Published" badge.
- **Sentence case** for everything except proper names. No ALL CAPS labels.
- **Active voice and plain verbs.** Second person ("your bookings"). No filler ("Please note that", "Simply", "Just").
- **Errors** say what happened and how to fix it, in the interface's voice. Never apologise, never blame, never show a raw code: "That code has expired. Send a new one." not "Error 410".
- **Empty states** invite the next step: "No bookings yet. Find a barber near you." plus the button.
- **Numbers:** numerals for counts ("3 bookings"), a non-breaking space between a number and its unit (`5 km`, `20 €`), the same number of decimals within one context, formatted for the user's language (sq/de `1.250,00`, en `1,250.00`).
- **Dates and times:** in the product's time zone and the user's language; 24-hour clock unless `PRODUCT.md` says otherwise; relative times ("2 hours ago") only for recent events, with the exact time on hover or long-press.
- **Length:** a label is 1–3 words, a hint one sentence, an error one or two. If it needs a paragraph, the design is wrong.
- **Every language is first-class:** write the default language naturally (not translated from English), and check the longest language in the screenshots. No string literals in UI code.
- **Legal and money texts** say exactly what is charged, when and by whom, with no hedging.
