---
name: buy-domain
description: Check availability and prices of domains and buy one through Vercel, only after the owner's yes to the exact domain and price. Use for the launch step "domain", or when the owner asks to find, check or buy a domain.
---

# Buy the domain

**Never buy without the owner's yes to that exact domain and that exact price.**

```bash
vercel domains check <domain>
vercel domains price <domain> [<domain2> …]      # first year and renewal
```
Compare the **renewal** price, not only the first year: cheap first-year endings (.store, .shop, .online, .xyz) often renew at several times the price. `.com` is the safe default; for Kosovo `.com`, `.app`, `.co`, `.shop` are fine (no open `.xk` registry). Tell the owner both prices.

Ask in one line: "Buy `<domain>` for `<price>` now and `<renewal>` per year after? It is registered through your Vercel account."

After the yes:
```bash
vercel domains buy <domain>           # confirm the price it shows matches what the owner approved
vercel domains inspect <domain>
```
If it asks for registrant contact details, they are filled once by the owner in Vercel → Domains: `harness launch wait domain --note "…"`.

Owner already has a domain elsewhere: note the registrar in `ops/project.json` (`"registrar": "…"`); the nameserver change in the DNS step happens there. Using `<slug>.vercel.app` for now: `harness launch skip domain --note "vercel.app until a domain is bought"`.

## Done when
`vercel domains inspect <domain>` shows it in the team, `ops/project.json` → `domain` is set. `harness launch done domain --note "<domain>, <price>"`.
