#!/usr/bin/env node
// Checks a wireframe HTML file against the br4zz4:design contract.
// Controls inside the change must respond to a click; controls outside it must stay static.
// usage: node check.mjs <file.html> [--click <css selector>]... [--shots <dir>]
// Each --click adds a state: the screen after clicking that selector. Exit 1 on any finding.
import { execSync } from "node:child_process";
import { createRequire } from "node:module";
import { mkdirSync } from "node:fs";
import { resolve, join } from "node:path";
import { pathToFileURL } from "node:url";

const args = process.argv.slice(2);
const file = args.find((a, i) => !a.startsWith("--") && !args[i - 1]?.startsWith("--"));
if (!file) {
  console.error("usage: node check.mjs <file.html> [--click <selector>]... [--shots <dir>]");
  process.exit(2);
}
const values = (name) => args.flatMap((a, i) => (a === name ? [args[i + 1]] : []));
const clicks = values("--click");
const shots = values("--shots")[0];

const require = createRequire(import.meta.url);
let chromium;
try {
  ({ chromium } = require("playwright"));
} catch {
  try {
    ({ chromium } = require(join(execSync("npm root -g").toString().trim(), "playwright")));
  } catch {
    console.error("Playwright not found. Install it, or check every item of the list in SKILL.md by hand and say so.");
    process.exit(2);
  }
}

// Runs inside the page.
function audit() {
  const out = [];
  const name = (el) => {
    const cls = typeof el.className === "string" ? el.className.trim().split(/\s+/).slice(0, 2).join(".") : "";
    const text = (el.textContent || "").trim().replace(/\s+/g, " ").slice(0, 30);
    return `<${el.tagName.toLowerCase()}${cls ? "." + cls : ""}> "${text}"`;
  };
  const probe = document.createElement("canvas").getContext("2d", { willReadFrequently: true });
  const rgba = (color) => {
    probe.clearRect(0, 0, 1, 1);
    probe.fillStyle = "#000";
    probe.fillStyle = color;
    probe.fillRect(0, 0, 1, 1);
    return probe.getImageData(0, 0, 1, 1).data;
  };
  const describe = (color) => {
    const [r, g, b, a] = rgba(color);
    const max = Math.max(r, g, b), min = Math.min(r, g, b), spread = max - min;
    let hue = 0;
    if (spread) {
      hue = max === r ? ((g - b) / spread) % 6 : max === g ? (b - r) / spread + 2 : (r - g) / spread + 4;
      hue = (hue * 60 + 360) % 360;
    }
    return { a: a / 255, grey: spread <= 12, hue, light: (0.2126 * r + 0.7152 * g + 0.0722 * b) / 255, key: `${r},${g},${b}` };
  };
  const luminance = (c) => c.key.split(",").map((v) => (v / 255 <= 0.03928 ? v / 255 / 12.92 : ((v / 255 + 0.055) / 1.055) ** 2.4))
    .reduce((sum, v, i) => sum + v * [0.2126, 0.7152, 0.0722][i], 0);
  const contrast = (a, b) => (Math.max(luminance(a), luminance(b)) + 0.05) / (Math.min(luminance(a), luminance(b)) + 0.05);
  const skip = (el) => el.closest('[data-check="ignore"], script, style, svg *');
  const visible = (el) => {
    const r = el.getBoundingClientRect(), s = getComputedStyle(el);
    return r.width > 1 && r.height > 1 && s.visibility !== "hidden" && s.display !== "none" && s.opacity !== "0";
  };
  const behind = (el) => {
    for (let p = el.parentElement; p; p = p.parentElement) {
      const c = describe(getComputedStyle(p).backgroundColor);
      if (c.a > 0.5) return c;
    }
    return describe("#fff");
  };
  const scrolls = (el) => {
    for (let p = el.parentElement; p && p !== document.body; p = p.parentElement) {
      if (/(auto|scroll|hidden)/.test(getComputedStyle(p).overflowX)) return true;
    }
    return false;
  };

  const page = describe(getComputedStyle(document.body).backgroundColor);
  if (page.a < 0.5 || page.light < 0.75) out.push("page background must be a light grey (no dark mode, no near-black)");
  if (document.documentElement.scrollWidth > innerWidth) out.push(`horizontal scroll: ${document.documentElement.scrollWidth - innerWidth}px wider than the screen`);
  if (!document.querySelector("[data-change], .wf-change")) out.push("no wf-change (or data-change) block on this screen: mark what the change adds or alters");

  const hues = [];
  for (const el of document.querySelectorAll("body *")) {
    if (skip(el) || !visible(el)) continue;
    const s = getComputedStyle(el), r = el.getBoundingClientRect();
    const changed = el.closest("[data-change], .wf-change");
    const ownText = [...el.childNodes].filter((n) => n.nodeType === 3).map((n) => n.textContent).join("").trim();
    const paints = [];
    const bg = describe(s.backgroundColor);
    if (bg.a > 0.5) paints.push(["background", bg]);
    const border = parseFloat(s.borderTopWidth) > 0 ? describe(s.borderTopColor) : null;
    if (border && border.a > 0.5) paints.push(["border", border]);
    if (ownText) paints.push(["text", describe(s.color)]);

    if (ownText && !el.matches(":disabled, [aria-disabled=true]") && contrast(describe(s.webkitTextFillColor), bg.a > 0.5 ? bg : behind(el)) < 4.5) {
      out.push(`unreadable text, contrast below 4.5 with its background: ${name(el)}`);
    }

    for (const [what, c] of paints) {
      const white = c.light > 0.97, black = c.light < 0.08;
      if (changed) {
        if (c.grey && !(what === "text" && white)) out.push(`grey or white ${what} inside the changed block: ${name(el)}`);
        if (!c.grey) hues.push([c.hue, el, what]);
      } else if (!c.grey) out.push(`colour outside the changed block (${what}): ${name(el)}`);
      if (what === "background" && black && r.width * r.height > 20000) out.push(`near-black area reads as dark mode: ${name(el)}`);
    }

    const boxed = bg.a > 0.5 || (border && border.a > 0.5 && parseFloat(s.borderLeftWidth) > 0);
    if (boxed && bg.a > 0.5 && r.width > 120 && r.height > 60 && el !== document.body && bg.key === behind(el).key) {
      out.push(`layer has the same tone as what holds it: ${name(el)}`);
    }

    if (ownText && /^[⌄⌃▾▴▽△▼▲⌕≡☰×✕✖⇅↕›‹✓✔⋯⋮]+$/.test(ownText)) out.push(`text character used as icon, draw it as a centred SVG: ${name(el)}`);

    if (el.matches("button, a[href], [role=button], input, select")) {
      const outlined = parseFloat(s.borderTopWidth) > 0 && border.a > 0.5 && border.key !== behind(el).key;
      const filled = bg.a > 0.5 && bg.key !== behind(el).key;
      const underlined = s.textDecorationLine.includes("underline");
      if (!outlined && !filled && !underlined && !el.matches("input[type=radio], input[type=checkbox]") && !el.closest("nav, [role=tablist], header"))
        out.push(`control does not look like one, give it a fill, a border or an underline: ${name(el)}`);
      if ((r.right > innerWidth + 1 || r.left < -1) && !scrolls(el)) out.push(`control cut off at the screen edge: ${name(el)}`);
      const content = [...el.childNodes].filter((n) => (n.nodeType === 3 && n.textContent.trim()) || (n.nodeType === 1 && visible(n)));
      if (content.length && !el.matches("input, select")) {
        const range = document.createRange();
        range.setStartBefore(content[0]);
        range.setEndAfter(content[content.length - 1]);
        const c = range.getBoundingClientRect();
        const off = Math.abs(c.top + c.height / 2 - (r.top + r.height / 2));
        if (c.height && off > 3) out.push(`content not centred vertically (${Math.round(off)}px off): ${name(el)}`);
      }
    }
  }
  if (hues.length) {
    const base = hues[0][0];
    for (const [hue, el, what] of hues) {
      if (Math.min(Math.abs(hue - base), 360 - Math.abs(hue - base)) > 25) out.push(`second highlight hue (${what}): ${name(el)}`);
    }
  }
  return [...new Set(out)];
}

// Marks each visible control with data-probe and says whether it sits inside the change.
function controls() {
  const found = [];
  document.querySelectorAll("button, a[href], [role=button], [role=tab], summary, select, input[type=radio], input[type=checkbox]").forEach((el, i) => {
    const r = el.getBoundingClientRect();
    if (el.closest('[data-check="ignore"]') || el.disabled || r.width < 2 || r.height < 2) return;
    // Clicking what is already selected changes nothing, and that is right.
    if (el.matches('[aria-pressed="true"], [aria-selected="true"], [aria-current], input[type=radio]:checked, select')) return;
    el.setAttribute("data-probe", i);
    const text = (el.textContent || el.getAttribute("aria-label") || el.value || "").trim().replace(/\s+/g, " ").slice(0, 30);
    found.push({ probe: i, changed: !!el.closest("[data-change], .wf-change"), name: `<${el.tagName.toLowerCase()}> "${text}"` });
  });
  return found;
}

// True when clicking the control changes what is on the screen.
async function responds(page, probe) {
  const state = () => page.evaluate(() => {
    const fields = [...document.querySelectorAll("input, select, textarea, details")].map((f) => `${f.checked}|${f.value}|${f.open}`);
    return [location.href, scrollX, scrollY, document.body.innerHTML.replace(/ data-probe="\d+"/g, ""), ...fields].join("\n");
  });
  const before = await state();
  await page.locator(`[data-probe="${probe}"]`).dispatchEvent("click");
  await page.waitForTimeout(50);
  return before !== (await state());
}

const url = pathToFileURL(resolve(file)).href;
const browser = await chromium.launch();
let total = 0;
if (shots) mkdirSync(shots, { recursive: true });
for (const width of [1280, 390]) {
  for (const [i, click] of [null, ...clicks].entries()) {
    // Dark scheme on purpose: a wireframe stays light whatever the system says.
    const context = await browser.newContext({ viewport: { width, height: width < 600 ? 780 : 800 }, colorScheme: "dark" });
    const page = await context.newPage();
    await page.goto(url);
    const label = `${width}px${click ? ` after ${click}` : ""}`;
    let findings;
    if (click && !(await page.locator(click).count())) findings = [`selector not found: ${click}`];
    else {
      if (click) await page.locator(click).first().dispatchEvent("click");
      findings = await page.evaluate(audit);
      if (shots) await page.screenshot({ path: join(shots, `${width}-${i}.png`) });
      for (const control of await page.evaluate(controls)) {
        // Each control is tried on a fresh copy of the screen.
        await page.goto(url);
        if (click) await page.locator(click).first().dispatchEvent("click");
        await page.evaluate(controls);
        if (!(await page.locator(`[data-probe="${control.probe}"]`).count())) continue;
        const moved = await responds(page, control.probe);
        if (control.changed && !moved) findings.push(`control inside the change does nothing, make it navigable: ${control.name}`);
        if (!control.changed && moved) findings.push(`control outside the change is navigable, keep it static: ${control.name}`);
      }
    }
    for (const f of findings.slice(0, 40)) console.log(`${label}: ${f}`);
    if (findings.length > 40) console.log(`${label}: ${findings.length - 40} more`);
    total += findings.length;
    await context.close();
  }
}
await browser.close();
console.log(total ? `${total} findings` : "ok");
process.exit(total ? 1 : 0);
