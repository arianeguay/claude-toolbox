---
name: site-audit
description: Audit a live website from its URL - performance (Lighthouse mobile and desktop, Core Web Vitals, page weight), HTTP (redirects, 404, caching, compression, security headers), SEO per page and per locale (titles, descriptions, canonical, hreflang, Open Graph, JSON-LD, robots.txt, sitemap), Google indexing (Search Console, read-only), accessibility beyond the score (keyboard, contrast in every state, reduced motion, semantics, reflow), UI consistency (type scale, spacing, alignment, components across pages and widths), and a 5-second content check at phone width. Reports Good / Bad / Ugly / What's next with the measured evidence, traces findings to source files when the repo is at hand, and proposes the few issues worth filing. Use when the user says "audit this site", "audit my website", "/site-audit <url>", "audite le site", "check my site's SEO", "why is my Lighthouse score low", "is my site fast". Do NOT use to check one UI change in a browser (that's `browser-test`) or to audit a diff (that's `mr-ship`).
user-invocable: true
metadata:
  toolbox-tested-with: "claude-opus-5-5"
  toolbox-tested-on: "pending"
---

# Site Audit

Audit a live site from its URL and report what the measurements show. **Discover pages → Lighthouse → HTTP → SEO per locale → Search Console → accessibility → UI consistency → content → report → issues to file.**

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

## Step 4b: What Google indexed (Search Console, read-only)

Steps 3 and 4 measure what the site serves; only Search Console says what Google did with it. In a real audit every SEO check passed while a French page was unknown to Google, the sitemap had been read once in six months, and the "crawled, not indexed" list was only font files.

Ask once whether the user has a Search Console property for the site. Yes → open it in a browser where they are already signed in (`https://search.google.com/search-console`); never sign in for them, and never use a password. No property or no access → Step 4b goes under Not checked.

**Read only.** Requesting indexing, submitting or removing a sitemap, validating a fix and changing settings are submissions on the user's account: list them as What's next, and do them only on the user's explicit yes, at the time.

Read, in this order:

- **Property:** a domain property, or a URL-prefix property matching the canonical host from Step 3. A prefix property on the wrong host (`www`, `http`) reports on pages nobody serves.
- **Pages report (Indexing → Pages):** the indexed count against the sitemap's `<loc>` count and the Step 1 page list. Open each "not indexed" reason and read its examples. Assets (fonts, favicons, images), the `http://` and `www` variants Step 3 redirects, old hashed files answering 404, pages kept out on purpose (a `noindex` on a thank-you, login or internal search page) and parameter URLs whose canonical names the clean page are expected: count them, report nothing. A page meant to be indexed (in the sitemap, or in the Step 1 page list with no deliberate `noindex`) under any reason is a finding.
- **URL Inspection:** every Step 1 page missing from the indexed examples, each locale variant included. "URL is unknown to Google" with "No referring sitemap detected" points to a sitemap gap; "Alternate page with proper canonical" on a locale variant points to a canonical that names the other locale. Type the URL into the inspect bar at the top: a deep link to the inspection page answers Google's 404.
- **Sitemaps:** the last read date and the discovered count. A last read weeks or months old, or a discovered count under the sitemap's `<loc>` count, is a finding.
- **Performance, last 3 months:** clicks, impressions, average position, top queries, and pages per locale when the table allows it. Report the numbers; a 0 is a fact, not a finding.
- **Core Web Vitals:** field data per form factor, or "not enough data". Field data beats the Step 2 lab run when they disagree.

Each finding names the report, the reason or state as Search Console words it, and the URL: `(Search Console, URL Inspection, /fr/about: "URL is unknown to Google", no referring sitemap)`.

## Step 5: Accessibility beyond the score

**A Lighthouse accessibility 100 is the floor, not the proof.** Lighthouse runs a subset of axe-core, and automated rules catch roughly a third of real issues. In a real audit every page scored 100 on mobile and desktop while keyboard, focus, contrast in hover and dark states, reduced motion and reflow had never been looked at. Never report the score as "accessible".

Run this pass in a browser, with `browser-test`'s tool (any tool that can press keys, evaluate a script, resize the viewport and emulate media), on the home page and one page per template from Step 1. `scripts/a11y-probe.js` is a function to evaluate in the page (`evaluate_script` and `browser_evaluate` take it as is; a tool that takes an expression gets `(<file contents>)()`). It reads the current state only, so re-run it after every state change below and keep each output with the state it measured.

Each finding cites the WCAG 2.2 criterion, the page and the element: `(WCAG 2.5.3, /, a[href="/en"] shows "EN", named "Switch to English")`.

### 5a. Keyboard only

Load the page, then press Tab and read `document.activeElement` after each press, at least through the header and the first screen (`tabStops` in the probe says how many there are).

- **Order** follows the reading order (2.4.3). `tabOrderJumps` lists focus moving up the page; `positiveTabindex` lists the usual cause.
- **Reachable:** every control you can click is reached by Tab, and nothing hidden is (`hiddenFocusable`, 2.1.1, 2.4.3).
- **Focus visible** on every stop (2.4.7): run the probe while each stop is focused; `focused.outline` is `none` with `boxShadow` `none` → no ring. The ring's contrast against the background is at least 3:1 (1.4.11).
- **Skip link** (2.4.1): the first Tab shows it (`skipLink`), Enter moves focus to the main content, and the next Tab continues from there.
- **Menus, dialogs, chat panels** (`toggles`, `dialogs`): each opens with Enter or Space, moves focus inside, keeps it there while open (a dialog traps it, 2.4.3), closes on Escape, and gives focus back to the control that opened it. No keyboard trap anywhere else (2.1.2).

### 5b. Contrast in every state

`contrastFails` checks text against its solid background: 4.5:1 for text, 3:1 for large text (1.4.3). Run it in each state the page has, not only the first render:

- hovered and focused buttons and links (hover with the tool, then probe);
- dark or colored sections further down the page (scroll, then probe);
- every theme: emulate `prefers-color-scheme: dark` and use any theme toggle;
- open menus and dialogs.

`textOverImage` lists text over an image or gradient, which no script judges: screenshot it and check by eye. UI component borders and focus rings need 3:1 (1.4.11).

### 5c. Reduced motion

Emulate `prefers-reduced-motion: reduce` (Playwright `page.emulateMedia({ reducedMotion: "reduce" })`, Chrome DevTools Rendering panel or `Emulation.setEmulatedMedia`) and reload. `motion.reducedMotion` must read `true`, or the emulation did not apply.

- `runningAnimations` drops to 0 or near it, and autoplaying carousels or videos stop (2.2.2, 2.3.3). `reducedMotionRules: 0` with readable sheets means the CSS never asks.
- `hiddenText` lists text at opacity near 0. Compare with the normal run: text that stays hidden under reduced motion sits behind a fade-in that never runs, which is a Bad finding (content lost), not an Ugly one. Scroll the page once first so scroll-triggered reveals get their chance.

No emulation in the tool → report 5c as not checked.

### 5d. Semantics from the accessibility tree

- **Landmarks** (1.3.1): one `main`, a `nav` for the menu, a banner and a contentinfo.
- **Headings** (1.3.1, 2.4.6): one `h1`, no `headingSkips`, and the outline in `headings` reads as the page's structure.
- **Accessible names** (4.1.2, 2.5.3): `nameIssues` lists controls with no name, and **label-in-name** failures where the visible text is not inside the name (a link showing "EN" named "Switch to English": a voice user saying "click EN" gets nothing).
- **Live regions** (4.1.3): content that streams or changes without a page load (a chat answer, a form result, a toast, a counter) sits in a `liveRegions` entry, or a screen reader announces nothing. Trigger it and check the region's text changed.
- **Images** (1.1.1): `imgNoAlt` and `imgBadAlt` (a filename or "image"), then read the alts: meaningful for content, `alt=""` for decoration.
- **Language** (3.1.1, 3.1.2): `lang` matches the page; a passage or a language-switcher link in another language carries its own `lang` (`langFragments`).

### 5e. Reflow and targets

- **320 px** (1.4.10): set the viewport to 320 px wide and probe: `horizontalScroll` is `none` and `overflowing` is empty. Screenshot it and look for clipped or overlapping text.
- **200% zoom** (1.4.4): a 1280 px viewport at 200% is a 640 px layout; set the viewport to 640 px, probe, and check the same things.
- **Targets** (2.5.8): `smallTargets` lists controls under 24x24 px that fail the spacing exception. Probe at 320 px too: menus crowd at phone width.

### 5f. Full axe-core run (optional)

Covers the rules Lighthouse skips. Inject a pinned build and run it in the same page:

```js
await new Promise((ok, ko) => document.head.appendChild(Object.assign(document.createElement("script"), { src: "https://cdn.jsdelivr.net/npm/axe-core@4.10.2/axe.min.js", onload: ok, onerror: () => ko(new Error("axe blocked")) })));
(await axe.run(document, { resultTypes: ["violations"] })).violations.map((v) => `${v.id} ${v.impact} x${v.nodes.length} ${v.nodes[0].target.join(" ")}`);
```

A CSP that blocks the script → say so under Not checked. Each violation is a finding with its axe rule id and WCAG tags.

No browser available → report all of Step 5 under Not checked, with what was skipped; the Lighthouse score alone is not a pass.

## Step 6: UI consistency

Measured drift, not taste: values the site uses once, spacing off its own grid, the same component drawn three ways. Palette and typeface choices stay out; for a design critique use a dedicated design skill if one is installed.

On every page from Step 1, at **375, 768 and 1280 px**, evaluate `scripts/ui-probe.js` in the browser (same tool and calling convention as `a11y-probe.js`) and keep each output with its page and width. Then compare them: a value is a finding when one page or one width disagrees with the rest.

- **Type scale** (`type`): `fontSizes` and `fontWeights` are every rendered value with its count. `fontSizeOneOffs` (used by one element) are off-scale candidates; `under12px`, `bodyLineHeight` outside 1.4 to 1.7 and `longLines` over about 75 characters per line are findings as measured.
- **Spacing** (`spacing`): `baseUnit` says whether the site has a 4 or 8 px grid (80% of values on it). With one, `offGrid` lists the rare values off it. `siblingGroups` lists repeated siblings of the same kind (cards, sections, list items) whose padding, radius or gaps between them differ.
- **Alignment and layout** (`layout`): `leftEdgeNearMiss` lists blocks whose text starts 1 to 8 px from a line most blocks share (confirm on a screenshot: an intentional indent is not a finding); `containers` lists max-widths, which should match across pages; `horizontalScroll`, `clipped` (text cut by `overflow: hidden`) and `ellipsis` are findings as measured.
- **Components** (`components`): every distinct look of a button and an input, with counts. Compare across pages: the same role with a different radius, padding, font size or height is a finding; a deliberate variant (primary, secondary) shows the same variant on every page.
- **Responsive** (`responsive`): `oneWordPerLine` lists headings, buttons and links wrapping into a word per line; `cropped` lists `object-fit: cover` images showing under 70% of the picture, to check by eye for a cut subject. Compare widths: a finding present at 768 but not at 375 or 1280 is a breakpoint gap.

When the repo has design tokens (CSS custom properties, a Tailwind config, a tokens file), compare the measured values to them instead of to the site's own majority. Each finding names the page, width, selector, measured value and expected value: `(/about @768, section.cards > article: vertical gaps 24/32/24, expected 24 like / and /work)`.

No browser available → report Step 6 under Not checked.

## Step 7: Content in 5 seconds at 375 px

Open the home page at 375 px wide (browser, or Lighthouse's `final-screenshot` audit as a fallback) and look at the first screen only. In 5 seconds, can a stranger tell:

1. **Who** this is (a person, a company, a product)
2. **What** they do or offer
3. **For whom**
4. **What to do next** (the call to action, visible without scrolling)

Each "no" is a finding, quoted with what the screen says instead.

## Step 8: Trace to the source

When the site's repo is in the working directory, trace each Bad and Ugly finding to the file that causes it: the metadata function that falls back to the default locale, the header config, the CSS rule with the background image, the stylesheet or token that sets an off-scale size or spacing (search the measured value: `14px`, `0.875rem`). Search with the evidence itself (the duplicated title string, the header value, the image filename). A finding traced to `file:line` is a fix someone can start; one that is not says "source not located".

## Step 9: Report

Use this format exactly. One finding per line, each with its evidence. Bad and Ugly ordered by impact; What's next by gain for effort.

```markdown
## Site audit: https://example.com (YYYY-MM-DD, Lighthouse 13.6.0, N pages)

**Scores** mobile perf/a11y/bp/seo: 85/100/100/92; desktop: 98/100/100/92

### Good
- <works, with evidence> (LCP 1.1 s mobile on /)

### Bad
- <broken today, concrete case, evidence> (`/en` title is "Accueil", same as `/`; `src/app/[locale]/layout.tsx:12`)
- <accessibility finding: WCAG criterion, page, element> (WCAG 2.4.7, /, `button.menu-toggle`: no focus ring, outline none)
- <UI finding: page, width, selector, measured vs expected> (/contact @375, `a.button`: radius 4px, 14px font; every other page 8px, 16px)

### Ugly
- <works, but breaks on a plausible trigger: name the trigger> (HSTS absent: a first visit over http is open to downgrade)

### What's next
- <better practice or simplification, its gain, its source> (serve hero as AVIF via the image component: about 1 MB less on mobile, web.dev/articles/serve-images-avif)

### Not checked
- <step skipped and why> (Step 5c reduced motion: the browser tool cannot emulate media; Step 4b: no Search Console property)
```

## Step 10: Issues worth filing

End with the 1 to 5 findings worth an issue: Bad first, then Ugly with a real trigger. One line each: proposed title, the finding it fixes, rough effort. **File nothing.** Wait for the user's approval, then hand the approved list to `toolbox:issues-candidate`, which dedups against the tracker and files with full metadata.

## Hard rules

- Never guess a URL; ask for it.
- Never run two Lighthouse runs at once.
- Never `2>/dev/null` on a measurement; print one record before trusting a count.
- Every finding carries its evidence. No evidence, no finding. An accessibility finding also names its WCAG criterion, page and element.
- A Lighthouse accessibility 100 is never reported as "accessible": without Step 5 in a browser, accessibility goes under Not checked.
- Compare every locale variant; a single-page check misses the worst SEO bugs.
- File nothing before the user approves.
- Search Console is read-only: request no indexing, submit no sitemap and change no setting without the user's yes at that moment.
