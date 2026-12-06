---
name: setup-seo
description: Make the product easy to find and professional in search results and link previews: metadata, structured data, sitemap, robots, share images, Search Console and Bing. Use for the launch step "seo", or when the owner asks about Google, link previews or why a page is not indexed.
---

# Search and link previews

## In the code (check, fix as a /change if much is missing)
- Every public page has a unique `<title>` and description, a canonical URL, `hreflang` alternates for each language, and Open Graph and Twitter tags with a real share image (1200×630) per important page type.
- `robots.txt` allows the public site and points to `sitemap.xml`; the sitemap lists public pages in every language and is rendered on request (never needs the database at build time).
- Structured data (JSON-LD) where it fits: Organization and WebSite on the home page; Product, Offer, LocalBusiness, Event or Article on their pages.
- The home page says in words what the product is (the name as text and one plain sentence). Search engines, app stores and partners read it without a browser.
- These pages answer a plain script with 200 (firewall bypass). Check them the way Google does: `curl -s https://<domain>/ | grep -i '<title>'`.

## Search Console and Bing (the owner's account, your DNS record)
1. The owner adds a **Domain property** for `<domain>` at search.google.com/search-console and tells you the TXT value it shows.
2. You add the TXT record on Cloudflare (`harness api cloudflare POST /zones/<zone id>/dns_records`, DNS only), and the owner presses Verify.
3. The owner submits `https://<domain>/sitemap.xml` (or you do, if they grant you access through the API).
4. Bing Webmaster Tools can import from Search Console in one click (the owner's step).

## Check
A shared link in WhatsApp or Slack shows title, description and image. Run the Rich Results Test on one page of each structured type (the owner can, or `curl` its API). Lighthouse SEO ≥ 95 on the main pages.

## Done when
The property is verified, the sitemap submitted, and previews work. `harness launch done seo`.
