#!/usr/bin/env node
// Usage: node lh-summary.mjs <report.json>...
// Accepts a Lighthouse CLI JSON report or a PageSpeed Insights API response.
import { readFileSync } from "node:fs";

const LIMITS = { lcp: 2500, tbt: 200, cls: 0.1, inp: 200, bytes: 1.5 * 1024 * 1024 };
const kb = (b) => `${Math.round(b / 1024)} KiB`;
const flag = (v, max) => (v > max ? "  <-- over threshold" : "");

for (const file of process.argv.slice(2)) {
  const raw = JSON.parse(readFileSync(file, "utf8"));
  const r = raw.lighthouseResult ?? raw;
  const a = r.audits;
  console.log(`\n=== ${r.finalDisplayedUrl} | ${r.configSettings.formFactor} | lighthouse ${r.lighthouseVersion} | ${file}`);
  if (r.runtimeError) console.log(`RUNTIME ERROR: ${r.runtimeError.code} ${r.runtimeError.message}`);
  for (const w of r.runWarnings ?? []) console.log(`run warning: ${w}`);

  console.log("scores: " + Object.entries(r.categories).map(([k, c]) => `${k}=${c.score === null ? "n/a" : Math.round(c.score * 100)}`).join(" "));

  const lcp = a["largest-contentful-paint"]?.numericValue;
  const tbt = a["total-blocking-time"]?.numericValue;
  const cls = a["cumulative-layout-shift"]?.numericValue;
  const bytes = a["total-byte-weight"]?.numericValue;
  console.log(`LCP ${Math.round(lcp)} ms${flag(lcp, LIMITS.lcp)}`);
  console.log(`TBT ${Math.round(tbt)} ms (lab stand-in for INP)${flag(tbt, LIMITS.tbt)}`);
  console.log(`CLS ${cls?.toFixed(3)}${flag(cls, LIMITS.cls)}`);
  console.log(`page weight ${kb(bytes)}${flag(bytes, LIMITS.bytes)}`);

  const field = raw.loadingExperience?.metrics;
  if (field) {
    const inp = field.INTERACTION_TO_NEXT_PAINT?.percentile;
    console.log(`field (CrUX p75): ` + Object.entries(field).map(([k, m]) => `${k}=${m.percentile} ${m.category}`).join(" "));
    if (inp !== undefined) console.log(`INP ${inp} ms (field)${flag(inp, LIMITS.inp)}`);
  } else {
    console.log("field data: none (lab run, or not enough traffic for CrUX)");
  }

  const lcpItems = a["lcp-breakdown-insight"]?.details?.items ?? [];
  const node = lcpItems.find((i) => i.type === "node");
  const phases = lcpItems.find((i) => i.type === "table")?.items ?? [];
  if (node) console.log(`LCP element: ${node.selector} ${node.snippet} "${node.nodeLabel ?? ""}"`);
  if (phases.length) console.log("LCP phases: " + phases.map((p) => `${p.label} ${Math.round(p.duration)} ms`).join(", "));

  const resources = a["total-byte-weight"]?.details?.items ?? [];
  console.log("largest resources:");
  for (const i of resources.slice(0, 5)) console.log(`  ${kb(i.totalBytes)}  ${i.url}`);

  const cache = a["cache-insight"]?.details?.items ?? [];
  if (cache.length) console.log("short cache TTLs:");
  for (const i of cache.slice(0, 5)) console.log(`  ttl ${Math.round(i.cacheLifetimeMs / 1000)} s  ${kb(i.totalBytes)}  ${i.url}`);

  const errors = a["errors-in-console"]?.details?.items ?? [];
  for (const e of errors) console.log(`console error: ${e.description} (${e.sourceLocation?.url ?? ""})`);

  const robots = a["robots-txt"];
  if (robots?.scoreDisplayMode === "notApplicable") console.log("robots.txt: not applicable (Lighthouse got no robots.txt; check its status with curl)");
  for (const i of robots?.details?.items ?? []) console.log(`robots.txt error line ${i.index}: ${i.line} (${i.message})`);

  const ids = new Set(Object.values(r.categories).flatMap((c) => c.auditRefs.map((x) => x.id)));
  console.log("failing audits:");
  for (const id of ids) {
    const x = a[id];
    if (!x || x.score === null || x.score >= 0.9) continue;
    if (["notApplicable", "manual", "informative"].includes(x.scoreDisplayMode)) continue;
    const items = (x.details?.items ?? []).slice(0, 3).map((i) => i.node?.snippet ?? i.url ?? i.source?.url ?? i.label ?? "").filter(Boolean);
    console.log(`  ${id} score=${x.score} ${x.displayValue ?? ""}${items.length ? " | " + items.join(" ; ") : ""}`);
  }
}
