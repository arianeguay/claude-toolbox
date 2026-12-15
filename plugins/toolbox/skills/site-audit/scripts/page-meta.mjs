#!/usr/bin/env node
// Usage: node page-meta.mjs <url>...
// Prints the SEO head of each page, then values shared across pages (a title
// identical on / and /en is the bug a single-page check never sees).
const attr = (tag, name) => {
  const m = tag.match(new RegExp(`\\s${name}\\s*=\\s*(?:"([^"]*)"|'([^']*)'|([^\\s>]+))`, "i"));
  return m ? (m[1] ?? m[2] ?? m[3]) : undefined;
};
const metas = (html) => [...html.matchAll(/<meta\b[^>]*>/gi)].map((m) => m[0]);
const meta = (html, key) => {
  const tag = metas(html).find((t) => attr(t, "name") === key || attr(t, "property") === key);
  return tag ? attr(tag, "content") : undefined;
};

const pages = [];
for (const url of process.argv.slice(2)) {
  const res = await fetch(url, { headers: { "user-agent": "Mozilla/5.0 (site-audit)" } });
  const html = await res.text();
  const links = [...html.matchAll(/<link\b[^>]*>/gi)].map((m) => m[0]);
  const p = {
    url,
    status: res.status,
    lang: attr(html.match(/<html\b[^>]*>/i)?.[0] ?? "", "lang"),
    title: html.match(/<title[^>]*>([^<]*)<\/title>/i)?.[1]?.trim(),
    description: meta(html, "description"),
    canonical: attr(links.find((l) => /rel=["']?canonical/i.test(l)) ?? "", "href"),
    hreflang: links.filter((l) => /hreflang=/i.test(l)).map((l) => `${attr(l, "hreflang")}=${attr(l, "href")}`),
    h1: (html.match(/<h1\b/gi) ?? []).length,
    robots: meta(html, "robots"),
    "og:title": meta(html, "og:title"),
    "og:description": meta(html, "og:description"),
    "og:locale": meta(html, "og:locale"),
    "og:url": meta(html, "og:url"),
    "og:image": meta(html, "og:image"),
    "twitter:card": meta(html, "twitter:card"),
    "twitter:image": meta(html, "twitter:image"),
    jsonld: [...html.matchAll(/<script[^>]+application\/ld\+json[^>]*>([\s\S]*?)<\/script>/gi)].map((m) => {
      let data;
      try { data = JSON.parse(m[1]); } catch { return "INVALID JSON"; }
      const nodes = [data].flat().flatMap((d) => [d, ...[d?.["@graph"] ?? []].flat()]);
      const types = nodes.flatMap((n) => n?.["@type"] ?? []);
      return types.length ? types.join(",") : "untyped";
    }),
    imgNoAlt: [...html.matchAll(/<img\b[^>]*>/gi)].filter((m) => attr(m[0], "alt") === undefined).length,
  };
  pages.push(p);
  console.log(`\n=== ${url} [${p.status}]`);
  for (const [k, v] of Object.entries(p)) {
    if (k === "url" || k === "status") continue;
    const shown = Array.isArray(v) ? (v.length > 6 ? `${v.length}: ${v.slice(0, 6).join(" | ")} ...` : v.join(" | ")) : v;
    console.log(`${k.padEnd(16)} ${shown === undefined || shown === "" ? "MISSING" : shown}`);
  }
  const ogLang = p["og:locale"]?.slice(0, 2).toLowerCase();
  if (p.lang && ogLang && p.lang.slice(0, 2).toLowerCase() !== ogLang) console.log(`MISMATCH: html lang=${p.lang} but og:locale=${p["og:locale"]}`);
  if (p.hreflang.length && !p.hreflang.some((h) => h.startsWith("x-default="))) console.log("MISSING: hreflang x-default");
  if (p.h1 !== 1) console.log(`H1 COUNT: ${p.h1}`);
}

if (pages.length > 1) {
  console.log("\n=== shared across pages (want unique per page and per language)");
  for (const key of ["title", "description", "og:title", "og:description", "og:url", "og:image", "canonical"]) {
    const seen = new Map();
    for (const p of pages) if (p[key]) seen.set(p[key], [...(seen.get(p[key]) ?? []), p.url]);
    for (const [value, urls] of seen) if (urls.length > 1) console.log(`DUPLICATE ${key}: "${value}" on ${urls.join(", ")}`);
  }
}
