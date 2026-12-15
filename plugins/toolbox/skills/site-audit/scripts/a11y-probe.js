() => {
  // Evaluated in the page by the browser tool. Returns what the accessibility
  // tree and computed styles show in the CURRENT state: re-run it after each
  // hover, focus, theme switch, zoom or viewport change.
  const cap = (a, n = 10) => a.slice(0, n);
  const vw = document.documentElement.clientWidth;
  const sel = (el) => {
    let s = el.tagName.toLowerCase();
    if (el.id) return `${s}#${el.id}`;
    const href = el.getAttribute("href");
    if (href) s += `[href="${href}"]`;
    const cls = [...el.classList].slice(0, 2).join(".");
    return cls ? `${s}.${cls}` : s;
  };
  const text = (el) => (el.innerText ?? el.textContent ?? "").replace(/\s+/g, " ").trim();
  const shown = (el) => {
    const r = el.getBoundingClientRect();
    const cs = getComputedStyle(el);
    return r.width > 0 && r.height > 0 && cs.visibility !== "hidden" && cs.display !== "none";
  };

  // Any CSS color syntax (oklch, color-mix...) to RGBA, through a canvas pixel.
  const ctx = Object.assign(document.createElement("canvas"), { width: 1, height: 1 }).getContext("2d", { willReadFrequently: true });
  const rgba = (c) => {
    ctx.clearRect(0, 0, 1, 1);
    ctx.fillStyle = c;
    ctx.fillRect(0, 0, 1, 1);
    const [r, g, b, a] = ctx.getImageData(0, 0, 1, 1).data;
    return [r, g, b, a / 255];
  };
  const blend = (top, under) => top.slice(0, 3).map((v, i) => v * top[3] + under[i] * (1 - top[3])).concat(1);
  const lum = ([r, g, b]) => {
    const f = (v) => ((v /= 255) <= 0.03928 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4);
    return 0.2126 * f(r) + 0.7152 * f(g) + 0.0722 * f(b);
  };
  const ratio = (a, b) => {
    const [x, y] = [lum(a), lum(b)].sort((p, q) => q - p);
    return Math.round(((x + 0.05) / (y + 0.05)) * 100) / 100;
  };
  // Effective background behind el; null when an image or gradient is in the way.
  const background = (el) => {
    const layers = [];
    for (let n = el; n; n = n.parentElement) {
      const cs = getComputedStyle(n);
      if (cs.backgroundImage !== "none") return null;
      const c = rgba(cs.backgroundColor);
      if (c[3] > 0) layers.push(c);
      if (c[3] === 1) break;
    }
    return layers.reduceRight((under, top) => blend(top, under), [255, 255, 255, 1]);
  };

  // Accessible name, simplified: labelledby, aria-label, label, alt, text, title.
  const nameOf = (el) => {
    const by = el.getAttribute("aria-labelledby");
    if (by) return { name: by.split(/\s+/).map((id) => text(document.getElementById(id) ?? document.createElement("i"))).join(" ").trim(), aria: true };
    const label = el.getAttribute("aria-label");
    if (label) return { name: label.trim(), aria: true };
    if (el.labels?.length) return { name: text(el.labels[0]), aria: false };
    const alts = [...el.querySelectorAll("img[alt],[aria-label],svg title")]
      .map((i) => i.getAttribute("alt") ?? i.getAttribute("aria-label") ?? i.textContent)
      .join(" ");
    const own = el.matches("input[type=image]") ? el.alt : el.matches("input[type=submit],input[type=reset],input[type=button]") ? el.value || { submit: "Submit", reset: "Reset" }[el.type] || "" : "";
    return { name: (own || text(el) || alts || el.getAttribute("title") || el.getAttribute("placeholder") || "").trim(), aria: false };
  };

  const FOCUSABLE = 'a[href],button,input:not([type=hidden]),select,textarea,summary,iframe,[tabindex],[contenteditable="true"]';
  const focusables = [...document.querySelectorAll(FOCUSABLE)]
    .filter((el) => !el.disabled && el.tabIndex >= 0)
    .sort((a, b) => (a.tabIndex || Infinity) - (b.tabIndex || Infinity));
  const interactive = focusables.filter(shown);

  const nameIssues = [];
  for (const el of interactive) {
    const { name, aria } = nameOf(el);
    const visible = text(el);
    if (!name) nameIssues.push({ el: sel(el), issue: "no accessible name" });
    else if (aria && /\p{L}/u.test(visible) && !name.toLowerCase().includes(visible.toLowerCase()))
      nameIssues.push({ el: sel(el), issue: `label-in-name: shows "${visible}", named "${name}"` });
  }

  const skip = focusables[0];
  const skipTarget = skip?.getAttribute("href")?.startsWith("#") && document.getElementById(decodeURIComponent(skip.getAttribute("href").slice(1)));

  const jumps = [];
  for (let i = 1; i < interactive.length; i++) {
    const [a, b] = [interactive[i - 1], interactive[i]].map((e) => e.getBoundingClientRect());
    if (b.top < a.top - 100 && getComputedStyle(interactive[i]).position !== "fixed") jumps.push(`${sel(interactive[i - 1])} -> ${sel(interactive[i])} (up ${Math.round(a.top - b.top)} px)`);
  }

  // WCAG 2.5.8: an undersized target passes when a 24 px circle on its centre
  // touches no other target (the spacing exception) or when it sits inline in text.
  const rects = interactive.map((el) => el.getBoundingClientRect());
  const small = (r) => r.width < 24 || r.height < 24;
  const gap = (x, y, r) => Math.hypot(Math.max(r.left - x, 0, x - r.right), Math.max(r.top - y, 0, y - r.bottom));
  const smallTargets = interactive
    .filter((el, i) => {
      const r = rects[i];
      if (!small(r)) return false;
      if (getComputedStyle(el).display === "inline" && text(el.parentElement).length > text(el).length + 10) return false;
      const [x, y] = [r.left + r.width / 2, r.top + r.height / 2];
      return rects.some((o, j) => j !== i && (small(o) ? Math.hypot(o.left + o.width / 2 - x, o.top + o.height / 2 - y) < 24 : gap(x, y, o) < 12));
    })
    .map((el) => {
      const r = el.getBoundingClientRect();
      return `${sel(el)} ${Math.round(r.width)}x${Math.round(r.height)}`;
    });

  const textEls = [...document.body.querySelectorAll("*")].filter(
    (el) => shown(el) && [...el.childNodes].some((n) => n.nodeType === 3 && n.textContent.trim()),
  );
  const contrast = [];
  const overImage = [];
  const hiddenText = [];
  for (const el of textEls) {
    let opacity = 1;
    for (let n = el; n; n = n.parentElement) opacity *= Number(getComputedStyle(n).opacity);
    if (opacity < 0.1) {
      hiddenText.push(`${sel(el)} "${text(el).slice(0, 40)}"`);
      continue;
    }
    const cs = getComputedStyle(el);
    const bg = background(el);
    if (!bg) {
      overImage.push(`${sel(el)} "${text(el).slice(0, 40)}"`);
      continue;
    }
    const size = parseFloat(cs.fontSize);
    const large = size >= 24 || (size >= 18.66 && Number(cs.fontWeight) >= 700);
    const r = ratio(blend(rgba(cs.color), bg), bg);
    if (r < (large ? 3 : 4.5)) contrast.push(`${sel(el)} "${text(el).slice(0, 40)}" ${r}:1 (needs ${large ? 3 : 4.5})`);
  }

  const active = document.activeElement;
  let focus = null;
  if (active && active !== document.body) {
    const cs = getComputedStyle(active);
    const bg = background(active) ?? [255, 255, 255, 1];
    const ring = cs.outlineStyle !== "none" && parseFloat(cs.outlineWidth) > 0 ? cs.outlineColor : null;
    focus = {
      el: sel(active),
      outline: ring ? `${cs.outlineWidth} ${cs.outlineStyle} ${cs.outlineColor}, ${ratio(blend(rgba(ring), bg), bg)}:1 vs background` : "none",
      boxShadow: cs.boxShadow,
    };
  }

  let rmRules = 0;
  let unreadableSheets = 0;
  for (const sheet of document.styleSheets) {
    try {
      const walk = (rules) => {
        for (const r of rules) {
          if (r.conditionText?.includes("prefers-reduced-motion")) rmRules++;
          if (r.cssRules) walk(r.cssRules);
        }
      };
      walk(sheet.cssRules);
    } catch {
      unreadableSheets++;
    }
  }

  const overflow = [...document.body.querySelectorAll("*")].filter(
    (el) => shown(el) && el.getBoundingClientRect().right > vw + 1 && ![...el.children].some((c) => c.getBoundingClientRect().right > vw + 1),
  );

  const headings = [...document.querySelectorAll("h1,h2,h3,h4,h5,h6,[role=heading]")].filter(shown).map((h) => ({
    level: Number(h.getAttribute("aria-level") ?? (/^H[1-6]$/.test(h.tagName) ? h.tagName[1] : 2)),
    text: text(h).slice(0, 50),
  }));
  const skips = headings.filter((h, i) => i > 0 && h.level > headings[i - 1].level + 1).map((h) => `h${h.level} "${h.text}"`);
  const count = (q) => document.querySelectorAll(q).length;
  // header/footer are banner/contentinfo unless nested in a sectioning element.
  const topLevel = (tag, role) =>
    [...document.querySelectorAll(`${tag}:not([role])`)].filter((el) => !el.parentElement.closest("article,aside,main,nav,section")).length + count(`[role=${role}]`);

  return {
    url: location.href,
    viewport: `${innerWidth}x${innerHeight}`,
    lang: document.documentElement.lang || "MISSING",
    langFragments: cap([...document.body.querySelectorAll("[lang]")].map((el) => `${sel(el)} lang=${el.lang} "${text(el).slice(0, 30)}"`)),
    landmarks: {
      main: count("main,[role=main]"),
      nav: count("nav,[role=navigation]"),
      banner: topLevel("header", "banner"),
      contentinfo: topLevel("footer", "contentinfo"),
    },
    headings: cap(headings.map((h) => `h${h.level} ${h.text}`), 20),
    headingSkips: skips,
    h1: headings.filter((h) => h.level === 1).length,
    nameIssues: cap(nameIssues),
    imgNoAlt: cap([...document.images].filter((i) => !i.hasAttribute("alt")).map((i) => i.src.split("/").pop())),
    imgBadAlt: cap([...document.images].filter((i) => /\.(jpe?g|png|webp|avif|gif|svg)$|^(image|img|photo|picture)$/i.test(i.alt.trim())).map((i) => `${i.src.split("/").pop()} alt="${i.alt}"`)),
    liveRegions: cap([...document.querySelectorAll("[aria-live],[role=status],[role=alert],[role=log]")].map((el) => `${sel(el)} ${el.getAttribute("aria-live") ?? el.getAttribute("role")}`)),
    toggles: cap(interactive.filter((el) => el.hasAttribute("aria-expanded") || el.hasAttribute("aria-haspopup")).map((el) => `${sel(el)} "${nameOf(el).name}"`)),
    dialogs: count("dialog,[role=dialog],[aria-modal=true]"),
    tabStops: interactive.length,
    positiveTabindex: cap(interactive.filter((el) => el.tabIndex > 0).map(sel)),
    hiddenFocusable: cap(focusables.filter((el) => el.closest("[aria-hidden=true],[inert]")).map(sel)),
    tabOrderJumps: cap(jumps),
    skipLink: skip ? `${sel(skip)} "${text(skip)}" target ${skipTarget ? "found" : "MISSING"}` : "none",
    focused: focus,
    smallTargets: cap(smallTargets),
    contrastFails: cap(contrast),
    textOverImage: cap(overImage, 5),
    hiddenText: cap(hiddenText),
    motion: {
      reducedMotion: matchMedia("(prefers-reduced-motion: reduce)").matches,
      runningAnimations: document.getAnimations().filter((a) => a.playState === "running").length,
      reducedMotionRules: rmRules,
      unreadableSheets,
    },
    horizontalScroll: document.documentElement.scrollWidth > vw ? `${document.documentElement.scrollWidth}px wide in ${vw}px` : "none",
    overflowing: cap(overflow.map((el) => `${sel(el)} right=${Math.round(el.getBoundingClientRect().right)}`), 5),
  };
}
