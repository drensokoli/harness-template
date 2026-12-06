---
name: provision-phone
description: Phone number verification by code with Prelude. Use for the launch step "phone", or when codes are not sent, or the owner asks whether to verify phone numbers.
---

# Phone codes (Prelude)

Prelude sends the code over the cheapest working channel and checks it.

**Ask first whether it is needed:** it costs money per code and stops people right before they act. Require it only where fake accounts would cost more (cash on delivery, bookings that block a slot). If not needed: `harness launch skip phone --note "no phone verification"` and switch the feature off.

## The owner's part
At app.prelude.so: account, a small balance, **unblock the countries served** (Kosovo +383 is blocked by default; if the dashboard can't, email Prelude support with `region_blocked_by_customer`), create an API key, put it into `~/.config/harness/credentials.env` as `PRELUDE_API_KEY=…`.

## Your part
```bash
.harness/bin/harness creds check PRELUDE_API_KEY
.harness/bin/harness env set PRELUDE_API_KEY --from-credentials --env production --sensitive
```
Redeploy. Then the owner verifies their own number once on the live site (that is the only real test, and it costs one code).

## When a code doesn't arrive
The app logs Prelude's answer, never the number or the code: `region_blocked_by_customer` (country still blocked), insufficient balance, 401 (wrong key, or set without a redeploy).

Cost to say once: check prelude.so for the current per-code rate to the served countries before quoting.

## Done when
The key is set and the owner verified one number. `harness launch done phone`.
