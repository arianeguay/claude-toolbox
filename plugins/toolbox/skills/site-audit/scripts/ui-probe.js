() => {
  // Evaluated in the page by the browser tool. Measures the rendered type scale,
  // spacing, alignment and component styles at the current viewport; run it at
  // each width and on each page, then compare the outputs.
  const cap = (a, n = 10) => a.slice(0, n);
  const vw = document.documentElement.clientWidth;
  const px = (v) => Math.round(parseFloat(v) * 10) / 10;
  const sel = (el) => {
    if (el.id) return `${el.tagName.toLowerCase()}#${el.id}`;
    const cls = [...el.classList].slice(0, 2).join(".");
    return el.tagName.toLowerCase() + (cls ? `.${cls}` : "");
  };
  const text = (el) => (el.innerText ?? "").replace(/\s+/g, " ").trim();
  const shown = (el) => {
    const r = el.getBoundingClientRect();
    const cs = getComputedStyle(el);
    return r.width > 0 && r.height > 0 && cs.visibility !== "hidden" && cs.display !== "none" && Number(cs.opacity) > 0;
  };
  const tally = (values) => {
    const m = new Map();
    for (const [v, el] of values) m.set(v, [...(m.get(v) ?? []), el]);
    return [...m].sort((a, b) => b[1].length - a[1].length);
  };
  // Rendered lines: distinct tops of the text's line boxes.
  const lines = (el) => {
    const range = document.createRange();
    range.selectNodeContents(el);
    const tops = [...range.getClientRects()].filter((r) => r.width > 0).map((r) => Math.round(r.top / 4));
    return new Set(tops).size || 1;
  };
  const all = [...document.body.querySelectorAll("*")].filter(shown);
  const textEls = all.filter((el) => [...el.childNodes].some((n) => n.nodeType === 3 && n.textContent.trim()));

  // Type scale
  const sizes = tally(textEls.map((el) => [px(getComputedStyle(el).fontSize), el]));
  const weights = tally(textEls.map((el) => [getComputedStyle(el).fontWeight, el]));
  const paragraphs = textEls.filter((el) => el.tagName === "P" && text(el).length > 80);
  const bodyLineHeight = [];
  const longLines = [];
  for (const p of paragraphs) {
    const cs = getComputedStyle(p);
    const size = parseFloat(cs.fontSize);
    const lh = cs.lineHeight === "normal" ? size * 1.2 : parseFloat(cs.lineHeight);
    const ratio = Math.round((lh / size) * 100) / 100;
    if (ratio < 1.4 || ratio > 1.7) bodyLineHeight.push(`${sel(p)} ${ratio} (${px(lh)}/${size}px)`);
    const n = lines(p);
    const perLine = Math.round(text(p).length / n);
    if (n > 1 && perLine > 75) longLines.push(`${sel(p)} ~${perLine} chars/line`);
  }

  // Spacing
  const spacing = [];
  for (const el of all) {
    const cs = getComputedStyle(el);
    for (const prop of ["marginTop", "marginBottom", "paddingTop", "paddingBottom", "paddingLeft", "paddingRight", "rowGap", "columnGap"]) {
      const v = px(cs[prop]);
      if (v > 0) spacing.push([v, `${sel(el)} ${prop}`]);
    }
  }
  const spacingScale = tally(spacing);
  const onGrid = (unit) => spacing.filter(([v]) => v % unit === 0).length / Math.max(spacing.length, 1);
  const unit = onGrid(8) >= 0.8 ? 8 : onGrid(4) >= 0.8 ? 4 : null;

  // Siblings of the same kind (cards, sections, list items) should share spacing.
  const siblingGroups = [];
  for (const parent of new Set(all.map((el) => el.parentElement))) {
    if (!parent) continue;
    const kids = [...parent.children].filter((k) => shown(k) && getComputedStyle(k).display !== "inline");
    const kinds = tally(kids.map((k) => [`${k.tagName}.${[...k.classList].sort().join(".")}`, k]));
    for (const [kind, els] of kinds) {
      if (els.length < 3 || els.length < kids.length * 0.8) continue;
      const sig = (k) => {
        const cs = getComputedStyle(k);
        return `pad ${px(cs.paddingTop)}/${px(cs.paddingRight)}/${px(cs.paddingBottom)}/${px(cs.paddingLeft)} radius ${cs.borderRadius} h-font ${cs.fontSize}`;
      };
      const sigs = tally(els.map((k) => [sig(k), k]));
      const rects = els.map((k) => k.getBoundingClientRect());
      const vgaps = rects.slice(1).map((r, i) => px(r.top - rects[i].bottom)).filter((g) => g >= 0);
      const hgaps = rects.slice(1).filter((r, i) => Math.abs(r.top - rects[i].top) < 2).map((r) => px(r.left - rects[rects.indexOf(r) - 1].right)).filter((g) => g >= 0);
      const uneven = (g) => g.length > 1 && Math.max(...g) - Math.min(...g) > 2;
      if (sigs.length > 1 || uneven(vgaps) || uneven(hgaps))
        siblingGroups.push(`${sel(parent)} > ${kind.toLowerCase()} x${els.length}: ${sigs.length} styles${uneven(vgaps) ? `, vertical gaps ${[...new Set(vgaps)].join("/")}` : ""}${uneven(hgaps) ? `, horizontal gaps ${[...new Set(hgaps)].join("/")}` : ""}`);
    }
  }

  // Alignment: content blocks whose left edge or width nearly match another (1 to 8 px off).
  const blocks = all.filter((el) => {
    const r = el.getBoundingClientRect();
    return r.width > vw * 0.4 && getComputedStyle(el).display !== "inline" && textEls.some((t) => el.contains(t));
  });
  const contentLeft = (el) => {
    const cs = getComputedStyle(el);
    return Math.round(el.getBoundingClientRect().left + parseFloat(cs.paddingLeft) + parseFloat(cs.borderLeftWidth));
  };
  const lefts = tally(blocks.map((el) => [contentLeft(el), el]));
  const nearMiss = [];
  for (const [l, els] of lefts)
    for (const [m, ref] of lefts)
      if (l !== m && Math.abs(l - m) <= 8 && els.length <= 2 && ref.length >= 3) nearMiss.push(`${sel(els[0])} left ${l}px, ${ref.length} blocks at ${m}px`);
  const containers = tally(
    [...document.querySelectorAll("main > *, main > * > *, body > header > *, body > footer > *")]
      .filter(shown)
      .filter((el) => getComputedStyle(el).maxWidth !== "none")
      .map((el) => [`${getComputedStyle(el).maxWidth} at left ${Math.round(el.getBoundingClientRect().left)}`, el]),
  );
  // Text cut off by an overflow: hidden box (1 px visually-hidden helpers excluded).
  const clipped = all
    .filter((el) => el.clientWidth > 1 && /hidden|clip/.test(getComputedStyle(el).overflowX + getComputedStyle(el).overflowY))
    .flatMap((el) => {
      const box = el.getBoundingClientRect();
      const cut = textEls.find((t) => {
        const r = t.getBoundingClientRect();
        return el.contains(t) && t !== el && (r.right > box.right + 1 || r.bottom > box.bottom + 1 || r.left < box.left - 1);
      });
      return cut ? [`${sel(el)} cuts ${sel(cut)} "${text(cut).slice(0, 30)}"`] : [];
    });
  const ellipsis = textEls.filter((el) => getComputedStyle(el).textOverflow === "ellipsis" && el.scrollWidth > el.clientWidth).map(sel);

  // Components: every distinct look of a button-like control.
  const buttons = all.filter((el) => el.matches("button, [role=button], input[type=submit], a[class*=btn], a[class*=button], a[class*=cta]"));
  const buttonLooks = tally(
    buttons.map((el) => {
      const cs = getComputedStyle(el);
      return [`radius ${cs.borderRadius} pad ${px(cs.paddingTop)}/${px(cs.paddingLeft)} font ${px(cs.fontSize)}/${cs.fontWeight} bg ${cs.backgroundColor} color ${cs.color} h ${px(el.getBoundingClientRect().height)}`, el];
    }),
  );
  const inputs = tally(
    all.filter((el) => el.matches("input:not([type=hidden]):not([type=submit]):not([type=checkbox]):not([type=radio]), select, textarea")).map((el) => {
      const cs = getComputedStyle(el);
      return [`radius ${cs.borderRadius} border ${cs.borderTopWidth} ${cs.borderTopColor} h ${px(el.getBoundingClientRect().height)} font ${px(cs.fontSize)}`, el];
    }),
  );

  // Responsive breakage
  const oneWordLines = textEls
    .filter((el) => /^H[1-6]$|^BUTTON$|^A$/.test(el.tagName))
    .filter((el) => {
      const words = text(el).split(" ").length;
      return words > 1 && lines(el) >= words;
    })
    .map((el) => `${sel(el)} "${text(el).slice(0, 40)}"`);
  const cropped = [...document.images]
    .filter((i) => shown(i) && i.naturalWidth && /cover/.test(getComputedStyle(i).objectFit))
    .map((i) => {
      const r = i.getBoundingClientRect();
      const kept = Math.min((r.width / r.height) / (i.naturalWidth / i.naturalHeight), (r.height / r.width) / (i.naturalHeight / i.naturalWidth));
      return [i, Math.round(kept * 100)];
    })
    .filter(([, kept]) => kept < 70)
    .map(([i, kept]) => `${i.src.split("/").pop()} shows ${kept}% of the image (object-fit: cover, position ${getComputedStyle(i).objectPosition})`);

  const list = (t, n) => cap(t.map(([v, els]) => `${v} x${els.length}`), n);
  return {
    url: location.href,
    viewport: `${innerWidth}x${innerHeight}`,
    type: {
      fontSizes: list(sizes, 20),
      fontSizeOneOffs: cap(sizes.filter(([, e]) => e.length === 1).map(([v, [el]]) => `${v}px ${sel(el)} "${text(el).slice(0, 30)}"`)),
      under12px: cap(textEls.filter((el) => parseFloat(getComputedStyle(el).fontSize) < 12).map((el) => `${sel(el)} ${px(getComputedStyle(el).fontSize)}px`)),
      fontWeights: list(weights),
      bodyLineHeight: cap(bodyLineHeight),
      longLines: cap(longLines),
    },
    spacing: {
      baseUnit: unit ? `${unit}px (${Math.round(onGrid(unit) * 100)}% of values)` : `none (${Math.round(onGrid(4) * 100)}% on 4px, ${Math.round(onGrid(8) * 100)}% on 8px)`,
      scale: list(spacingScale, 20),
      offGrid: unit ? cap(spacingScale.filter(([v, e]) => v % unit !== 0 && v <= 96 && e.length <= 2).map(([v, e]) => `${v}px ${e.join(", ")}`)) : [],
      siblingGroups: cap(siblingGroups),
    },
    layout: {
      containers: list(containers),
      leftEdgeNearMiss: cap([...new Set(nearMiss)]),
      horizontalScroll: document.documentElement.scrollWidth > vw ? `${document.documentElement.scrollWidth}px in ${vw}px` : "none",
      clipped: cap(clipped),
      ellipsis: cap(ellipsis),
    },
    components: { buttons: list(buttonLooks), inputs: list(inputs) },
    responsive: { oneWordPerLine: cap(oneWordLines), cropped: cap(cropped) },
  };
}
