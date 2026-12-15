// Release-browser evidence for the Discover photo layout.
// Usage: node discover_photos_release.mjs <build/web dir> <proof dir> <label>
// Env: WIDTHS (default 320,390), SCENARIOS (default sharp,lowres,failed).
// The build must use ACTIVITY_SOURCE=api and API_BASE_URL=https://127.0.0.1:8443.
// Run it on a build of main and a build of the branch with the same label
// prefix ("before" / "after"): the same fixture is served to both.
//
// Fixture photos are JPEGs drawn by Chromium at the size written in the URL
// (/p/<w>x<h>-<n>.jpg), so source size and bytes are real for the fixture, not
// real provider photos. Scenarios (first item is the first ranked result):
//   sharp  : first item has a sharp 1024x576 photo
//   lowres : first item's photo is 300x200 (too small); item 1 has a sharp one
//   failed : first item's 1024x576 photo answers 404; item 1 has a sharp one
// Headless Chromium on Linux, not Safari.
import { join } from 'node:path';
import { mkdirSync, writeFileSync } from 'node:fs';
import { startServers, loadPlaywright, launchOptions, APP_PORT, IMAGE_PORT } from './fixture.mjs';

const [dir, proof, label = 'run'] = process.argv.slice(2);
if (!dir || !proof) { console.error('Usage: discover_photos_release.mjs <build/web> <proof dir> <label>'); process.exit(2); }
mkdirSync(proof, { recursive: true });
const { chromium } = await loadPlaywright();
const browser = await chromium.launch(launchOptions());

// JPEGs of a given size, made once by Chromium's canvas.
const jpegs = new Map();
const maker = await (await browser.newContext()).newPage();
async function jpeg(w, h) {
  const k = `${w}x${h}`;
  if (!jpegs.has(k)) {
    const b64 = await maker.evaluate(([w, h]) => {
      const c = document.createElement('canvas'); c.width = w; c.height = h;
      const g = c.getContext('2d'); const gr = g.createLinearGradient(0, 0, w, h);
      gr.addColorStop(0, '#e8742a'); gr.addColorStop(1, '#2a6fe8'); g.fillStyle = gr; g.fillRect(0, 0, w, h);
      let s = 12345; const r = () => (s = (s * 1103515245 + 12345) & 0x7fffffff) / 0x7fffffff;
      for (let i = 0; i < (w * h) / 60; i++) { g.fillStyle = `rgba(${r() * 255 | 0},${r() * 255 | 0},${r() * 255 | 0},0.5)`; g.fillRect(r() * w, r() * h, 6, 6); }
      return c.toDataURL('image/jpeg', 0.7).split(',')[1];
    }, [w, h]);
    jpegs.set(k, Buffer.from(b64, 'base64'));
  }
  return jpegs.get(k);
}
const sizes = ['1024x576', '305x203', '300x200'];
for (const s of sizes) await jpeg(...s.split('x').map(Number));

const IMG = `https://127.0.0.1:${IMAGE_PORT}`;
const url = (size, n) => `${IMG}/p/${size}-${n}.jpg`;
const titles = ['Blue Note Late Jazz Night', 'Sunrise Hike on the Heath', 'An extremely long event title that keeps going and going so it has to be cut off on a narrow phone',
  'Street Food Market', 'Open Mic Comedy', 'Canal Kayak Taster', 'Pottery Evening', 'Rooftop Cinema', 'Salsa for Beginners', 'Park Yoga', 'Vinyl Fair', 'Night Market'];
const categories = ['Music', 'Outdoors', 'Music', 'Food and drink', 'Music', 'Outdoors', 'Craft', 'Music', 'Music', 'Outdoors', 'Craft', 'Food and drink'];
function item(i, title, cat, photo) {
  return {
    id: `a${i}`, title, kind: 'event', category: cat, source: 'ticketmaster', hostName: 'Ticketmaster',
    bookingUrl: 'https://example.com/e' + i, address: 'London', coordinates: { lat: 51.51 + i / 1000, lng: -0.12 },
    price: { kind: 'range', from: 10 + i, currency: 'GBP' }, startsAt: `2026-12-${String(20 + (i % 9)).padStart(2, '0')}T19:00:00Z`,
    description: 'Test data', ...photo,
  };
}
// photo(i) -> fields for item i. Item 3 has a thumbnail that 404s, item 4 has no photo.
function build(scenario) {
  const first = { sharp: ['1024x576'], lowres: ['300x200'], failed: ['1024x576'] }[scenario][0];
  const photo = (i) => {
    if (i === 4) return {};
    const large = url('1024x576', i);
    const out = { imageUrl: i === 0 ? url(first, 0) : large, thumbnailUrl: i === 3 ? `${IMG}/missing-${i}.jpg` : url('305x203', i) };
    const sharp = i === 0 ? first === '1024x576' : i === 1 || i === 5;
    if (sharp) out.featuredImage = { url: i === 0 ? url(first, 0) : large, width: 1024, height: 576 };
    else if (i === 0) out.featuredImage = { url: url(first, 0), width: 300, height: 200 };
    return out;
  };
  const page1 = titles.map((t, i) => item(i, t, categories[i], photo(i)));
  const page2 = Array.from({ length: 6 }, (_, k) => item(12 + k, `Later Event ${k + 1}`, categories[k], photo(12 + k)));
  return [page1, page2];
}

const widths = (process.env.WIDTHS ?? '320,390').split(',').map(Number);
const scenarios = (process.env.SCENARIOS ?? 'sharp,lowres,failed').split(',');
const lines = [];
const say = (s) => { lines.push(s); console.log(s); };
let failed = false;

for (const scenario of scenarios) {
  const pages = build(scenario);
  const servers = await startServers(dir, () => {}, {
    pages,
    items: pages.flat(),
    image: (name, res) => {
      const m = name.match(/^\/p\/(\d+x\d+)-(\d+)\.jpg$/);
      if (!m) return false;
      if (scenario === 'failed' && name === `/p/1024x576-0.jpg`) { res.statusCode = 404; res.end('gone'); return true; }
      const [w, h] = m[1].split('x').map(Number);
      const body = jpegs.get(m[1]);
      if (!body) { res.statusCode = 404; res.end('x'); return true; }
      res.setHeader('content-type', 'image/jpeg'); res.end(body); return true;
    },
  });
  try {
    for (const w of widths) {
      const h = w <= 320 ? 640 : 844;
      const ctx = await browser.newContext({ viewport: { width: w, height: h }, deviceScaleFactor: 2, isMobile: true, ignoreHTTPSErrors: true });
      const page = await ctx.newPage();
      const reqs = []; // photo requests: path, status, bytes
      page.on('response', async (r) => {
        if (!r.url().startsWith(IMG)) return;
        let bytes = 0; try { bytes = (await r.body()).length; } catch { /* aborted */ }
        reqs.push({ path: new URL(r.url()).pathname, status: r.status(), bytes });
      });
      const html = () => page.evaluate(() => document.documentElement.outerHTML);
      const node = (t) => page.locator(`flt-semantics:has-text("${t}"), flt-semantics[aria-label*="${t}"]`).last();
      const tap = async (t) => { const n = node(t); await n.waitFor({ state: 'attached', timeout: 30000 }); await n.click({ force: true, timeout: 30000 }); };
      const tag = `${label}-${scenario}-${w}`;
      const step = async (name, fn) => { try { return await fn(); } catch (e) { failed = true; say(`FAIL ${tag} ${name}: ${String(e.message).split('\n')[0]}`); return null; } };
      const imgs = () => page.evaluate((IMG) => [...document.querySelectorAll('img')].filter((i) => i.src.startsWith(IMG)).map((i) => {
        const r = i.getBoundingClientRect();
        return { src: new URL(i.src).pathname, natural: `${i.naturalWidth}x${i.naturalHeight}`, render: `${Math.round(r.width)}x${Math.round(r.height)}`, top: Math.round(r.top), left: Math.round(r.left) };
      }), IMG);
      const saveLabels = () => html().then((s) => [...s.matchAll(/aria-label="Save ([^"]+)"/g)].map((m) => m[1]));

      await page.goto(`https://127.0.0.1:${APP_PORT}/`);
      await page.waitForSelector('flt-semantics-placeholder', { state: 'attached', timeout: 60000 });
      await page.evaluate(() => document.querySelector('flt-semantics-placeholder')?.click());
      await tap('Choose a city'); await tap('London');
      await page.waitForFunction(() => document.documentElement.outerHTML.includes('Blue Note'), null, { timeout: 60000, polling: 50 });
      await page.waitForTimeout(3000);

      // First view
      const firstReqs = reqs.slice();
      const firstImgs = await imgs();
      const total = firstReqs.reduce((a, r) => a + r.bytes, 0);
      say(`## ${tag} viewport ${w}x${h} @2x`);
      say(`first-view photo requests=${firstReqs.length} bytes=${total} failed=${firstReqs.filter((r) => r.status >= 400).length}`);
      for (const r of firstReqs) say(`  request ${r.path} status=${r.status} bytes=${r.bytes}`);
      for (const i of firstImgs) say(`  img ${i.src} source=${i.natural} rendered=${i.render} top=${i.top}`);
      await page.screenshot({ path: join(proof, `${tag}-1-first-view.png`) });
      const order = await saveLabels();
      say(`first-view cards in order: ${JSON.stringify(order.map((t) => t.slice(0, 22)))}`);

      // Scroll through the list, collect titles in order, check for repeats
      const seen = [];
      let dup = false;
      for (let k = 0; k < 14; k++) {
        const now = await saveLabels();
        if (new Set(now).size !== now.length) dup = true;
        for (const t of now) if (!seen.includes(t)) seen.push(t);
        await page.mouse.move(w / 2, h / 2); await page.mouse.wheel(0, 500); await page.waitForTimeout(250);
        if (k === 2) await page.screenshot({ path: join(proof, `${tag}-2-scrolled.png`) });
      }
      await page.waitForTimeout(1500);
      for (const t of await saveLabels()) if (!seen.includes(t)) seen.push(t);
      const fixtureOrder = pages.flat().map((x) => x.title);
      const inOrder = seen.every((t, idx) => idx === 0 || fixtureOrder.indexOf(t) > fixtureOrder.indexOf(seen[idx - 1]));
      say(`scrolled: cards seen=${seen.length} (fixture has ${fixtureOrder.length}) repeats=${dup} same-order-as-fixture=${inOrder} paging-loaded=${seen.some((t) => t.startsWith('Later Event'))}`);
      say(`after scrolling: photo requests=${reqs.length} bytes=${reqs.reduce((a, r) => a + r.bytes, 0)}`);
      if (dup || !inOrder) failed = true;
      await page.mouse.wheel(0, -20000); await page.waitForTimeout(800);

      // Save
      await step('save', async () => {
        await tap('Save Blue Note'); await page.waitForTimeout(400);
        const ok = (await html()).includes('Remove Blue Note');
        say(`save: first card shows saved state=${ok}`); if (!ok) failed = true;
        await page.screenshot({ path: join(proof, `${tag}-3-saved.png`) });
      });
      // Open
      await step('open', async () => {
        // Tap the middle of the first card's photo, whichever card type it is.
        const first = (await imgs()).filter((i) => i.top > 0).sort((a, b) => a.top - b.top)[0];
        const [rw, rh] = first.render.split('x').map(Number);
        await page.mouse.click(first.left + rw / 2, first.top + rh / 2); await page.waitForTimeout(2000);
        const ok = (await html()).includes('Get tickets');
        say(`open: detail page shows Get tickets=${ok}`); if (!ok) failed = true;
        await page.screenshot({ path: join(proof, `${tag}-4-detail.png`) });
        await tap('Back').catch(() => {}); await page.waitForTimeout(1200);
        say(`back: feed visible again=${(await html()).includes('Sunrise Hike')}`);
      });
      // Filter
      await step('filter', async () => {
        const before = reqs.length;
        await tap('Outdoors'); await page.waitForTimeout(2500);
        const labels = await saveLabels();
        const big = (await imgs()).filter((i) => i.render.split('x')[0] >= 250);
        say(`filter Outdoors: cards=${JSON.stringify(labels.map((t) => t.slice(0, 22)))} large-photos-on-screen=${big.length} new-photo-requests=${reqs.length - before}`);
        if (big.length) failed = true;
        await page.screenshot({ path: join(proof, `${tag}-5-filtered.png`) });
      });
      await ctx.close();
    }
  } finally { servers.close(); }
}
await browser.close();
writeFileSync(join(proof, `${label}-discover-photos.txt`), lines.join('\n') + '\n');
process.exit(failed ? 1 : 0);
