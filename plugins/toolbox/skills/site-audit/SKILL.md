---
name: site-audit
description: Audit a live website from its URL - performance (Lighthouse mobile and desktop, Core Web Vitals, page weight), HTTP (redirects, 404, caching, compression, security headers), SEO per page and per locale (titles, descriptions, canonical, hreflang, Open Graph, JSON-LD, robots.txt, sitemap), accessibility beyond the score, and a 5-second content check at phone width. Reports Good / Bad / Ugly / What's next with the measured evidence, traces findings to source files when the repo is at hand, and proposes the few issues worth filing. Use when the user says "audit this site", "audit my website", "/site-audit <url>", "audite le site", "check my site's SEO", "why is my Lighthouse score low", "is my site fast". Do NOT use to check one UI change in a browser (that's `browser-test`) or to audit a diff (that's `mr-ship`).
user-invocable: true
metadata:
  toolbox-tested-with: "claude-opus-5-5"
  toolbox-tested-on: "2026-12-14"
---

# Site Audit

Audit a live site from its URL and report what the measurements show. **Discover pages → Lighthouse → HTTP → SEO per locale → accessibility → content → report → issues to file.**

Every finding carries its evidence: a measured value, the URL, the header. No finding from feel.

## When to Use

- `/site-audit https://example.com`, "audit this site", "audite le site", "why is my Lighthouse score low"
- Before or after a launch, a redesign, a framework or hosting change

**Don't use** for one visual check on a page (`browser-test`) or for reviewing a diff (`mr-ship`). No URL given → ask for it once; never guess a domain or a localhost port.

## Measurement rules

- **Never `2>/dev/null` on a measurement.** A swallowed error reads as a clean result. The scripts use `curl -sS` so errors stay visible.
- **Print one record before trusting a count.** A wrong regex or a redirect gives a believable zero: `urls: 0` from a sitemap that answered 302 is not "no sitemap".
- **Run Lighthouse sequentially, never in parallel.** Parallel runs share the CPU and every score drops.
- **Compare locales, never one page alone.** A title left in the default language on `/en` passes every single-page check; only `page-meta.mjs` across `/` and `/en` shows it.
- **Lighthouse does not see headers it does not score.** `no-store` on every HTML page, `www` answering 200 instead of redirecting, and a 4-hour cache on hashed assets all passed Lighthouse in a real audit and showed up only in `curl`.

Scripts live next to this file; set `SKILL_DIR` to this skill's folder.

## Step 1: Discover pages

```bash
curl -sSL https://example.com/sitemap.xml | grep -oE '<loc>[^<]+' | head -20
curl -sSL https://example.com/ | grep -oE "href=[\"']?/[^\"' >#?]*" | sort -u | head -30
```

Pick the home page plus 2 to 4 representative pages (one per template: a list, a detail, a contact or about page), **and every locale variant of each** (`/` and `/en`, `/fr/` and `/en-US/`). Name the list before measuring. More than about 8 pages → audit the templates, not every URL.

## Step 2: Lighthouse, mobile and desktop

**With a key** (`PAGESPEED_API_KEY` set, optional): PageSpeed Insights also returns field data (CrUX INP) when the site has enough traffic.

```bash
for s in mobile desktop; do
  curl -sS "https://www.googleapis.com/pagespeedonline/v5/runPagespeed?url=https://example.com/&strategy=$s&category=performance&category=accessibility&category=best-practices&category=seo&key=$PAGESPEED_API_KEY" -o "psi-$s.json"
done
```

**Without a key**, the API answers 429 almost every time: go straight to the Lighthouse CLI, pinned, one run at a time.

```bash
npx -y lighthouse@13.6.0 https://example.com/ --output=json --output-path=lh-mobile.json --chrome-flags="--headless=new" --quiet
npx -y lighthouse@13.6.0 https://example.com/ --preset=desktop --output=json --output-path=lh-desktop.json --chrome-flags="--headless=new" --quiet
node "$SKILL_DIR/scripts/lh-summary.mjs" lh-mobile.json lh-desktop.json
```

Run the home page on both form factors; other pages mobile only unless they differ in layout. Lighthouse needs a local Chrome; with none, say so and use the API with a key, or skip this step and name it as missing in the report.

`lh-summary.mjs` prints scores, LCP, TBT, CLS, page weight, the LCP element and its phases, the five largest resources, short cache TTLs, console errors, robots.txt errors, and every failing audit with its first offending items. Lines over a threshold end in `<-- over threshold`.

| Metric | Good | Note |
|---|---|---|
| LCP | ≤ 2.5 s | Read the phases: a long "resource load delay" means the LCP image is discovered late |
| INP | ≤ 200 ms | Field data only; a lab run has TBT (≤ 200 ms) as its stand-in |
| CLS | ≤ 0.1 | |
| Page weight | ≤ about 1.5 MB | Name the biggest resource, not the total |

**Check CSS background images by hand.** A `background-image: url(...)` bypasses the framework's image optimization (no resize, no modern format, no lazy loading). In a real audit they were 3.7 MB of a 4.5 MB page. Find them in the largest-resources list: an image there that no `<img>` references is a background image.

## Step 3: HTTP checks

```bash
bash "$SKILL_DIR/scripts/http-checks.sh" https://example.com
```

It prints raw evidence, no verdicts. Read it against:

- **Redirects:** `http://`, `http://www.`, `https://www.` each answer **one 301** to the single canonical host. A 200 on two hosts is duplicate content; a chain of two hops is wasted latency.
- **404:** a missing path answers 404, not 200 and not a redirect to `/`.
- **HTML cache:** `no-store` or `private` on every page blocks the CDN and the back/forward cache. Want `public, max-age=0, must-revalidate` or a short `s-maxage`.
- **Static assets:** hashed files get `max-age=31536000, immutable`. Anything under a day on a hashed asset is a finding.
- **Compression:** `content-encoding: br` or `gzip` on HTML, JS, CSS.
- **Security headers:** HSTS (with `max-age` ≥ 1 year), a CSP without `'unsafe-eval'`, `x-content-type-options: nosniff`, `frame-ancestors` or `x-frame-options`, `referrer-policy`, `permissions-policy`.
- **robots.txt:** 200 `text/plain`, a `Sitemap:` line, nothing disallowing pages you want indexed.
- **Sitemap:** every URL present, and `lastmod` real. One distinct value across every URL means build time, which tells crawlers nothing.

## Step 4: SEO per page and per locale

```bash
node "$SKILL_DIR/scripts/page-meta.mjs" https://example.com/ https://example.com/en https://example.com/about https://example.com/en/about
```

Pass every page from Step 1, locales together. Check:

- **Unique per page and per language:** title, description, `og:title`, `og:description`, `og:url`. The `DUPLICATE` lines at the end are the findings; a duplicate across `/` and `/en` usually means the second locale falls back to the first.
- **Language consistency:** `<html lang>` matches the page's language, `og:locale` matches `lang` (`MISMATCH` line), and the title and description are actually in that language. Read them; no script judges language.
- **Canonical** present, absolute, pointing to itself (not to the other locale).
- **hreflang:** every locale listed on every variant, plus `x-default`.
- **One `<h1>`** per page.
- **Open Graph and Twitter:** `og:image` and `twitter:card` present; `og:image` page-specific where the page has its own subject.
- **JSON-LD:** present and parseable (`INVALID JSON` is a finding), with a type that fits (`Person`, `Organization`, `Article`, `Product`).

## Step 5: Accessibility beyond the score

A 100 accessibility score covers what axe can detect. Check the rest on the home page, with `browser-test`'s tool when a browser is available:

- **Label in name:** a button or link whose visible text is not inside its accessible name (`aria-label="Menu"` on a button reading "Open navigation").
- **Focus:** tab through the page; every interactive element shows a visible focus ring, the order follows the layout, and a "skip to content" link exists on long navs.
- **Contrast:** text over images or gradients, which axe skips.
- **Alt text:** `imgNoAlt` from `page-meta.mjs`, then read the alts present: a filename or "image" is not alt text.
- **`lang`** on `<html>` and on inline passages in another language.
- **Reduced motion:** with `prefers-reduced-motion: reduce` emulated, autoplaying animation stops.

No browser available → report this step as not checked, with what was skipped.

## Step 6: Content in 5 seconds at 375 px

Open the home page at 375 px wide (browser, or Lighthouse's `final-screenshot` audit as a fallback) and look at the first screen only. In 5 seconds, can a stranger tell:

1. **Who** this is (a person, a company, a product)
2. **What** they do or offer
3. **For whom**
4. **What to do next** (the call to action, visible without scrolling)

Each "no" is a finding, quoted with what the screen says instead.

## Step 7: Trace to the source

When the site's repo is in the working directory, trace each Bad and Ugly finding to the file that causes it: the metadata function that falls back to the default locale, the header config, the CSS rule with the background image. Search with the evidence itself (the duplicated title string, the header value, the image filename). A finding traced to `file:line` is a fix someone can start; one that is not says "source not located".

## Step 8: Report

Use this format exactly. One finding per line, each with its evidence. Bad and Ugly ordered by impact; What's next by gain for effort.

```markdown
## Site audit: https://example.com (YYYY-MM-DD, Lighthouse 13.6.0, N pages)

**Scores** mobile perf/a11y/bp/seo: 85/100/100/92; desktop: 98/100/100/92

### Good
- <works, with evidence> (LCP 1.1 s mobile on /)

### Bad
- <broken today, concrete case, evidence> (`/en` title is "Accueil", same as `/`; `src/app/[locale]/layout.tsx:12`)

### Ugly
- <works, but breaks on a plausible trigger: name the trigger> (HSTS absent: a first visit over http is open to downgrade)

### What's next
- <better practice or simplification, its gain, its source> (serve hero as AVIF via the image component: about 1 MB less on mobile, web.dev/articles/serve-images-avif)

### Not checked
- <step skipped and why> (Step 5 focus order: no browser in this session)
```

## Step 9: Issues worth filing

End with the 1 to 5 findings worth an issue: Bad first, then Ugly with a real trigger. One line each: proposed title, the finding it fixes, rough effort. **File nothing.** Wait for the user's approval, then hand the approved list to `toolbox:issues-candidate`, which dedups against the tracker and files with full metadata.

## Hard rules

- Never guess a URL; ask for it.
- Never run two Lighthouse runs at once.
- Never `2>/dev/null` on a measurement; print one record before trusting a count.
- Every finding carries its evidence. No evidence, no finding.
- Compare every locale variant; a single-page check misses the worst SEO bugs.
- File nothing before the user approves.
