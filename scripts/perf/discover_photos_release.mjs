// Release-browser evidence for the Discover photo layout.
// Usage: node discover_photos_release.mjs <build/web dir> <proof dir> <label>
// Env: WIDTHS (default 320,390), SCENARIOS (default sharp,lowres,failed,missing),
// RUNS (cold-load repeats, default 5; 0 skips timing), GATE (1 or 0).
// Checks: every run asserts feed order, no repeats, paging, save, open, back and
// the Outdoors filter (exact titles in order). The photo expectations (one large
// featured photo only when the first result has a sharp photo) apply to the
// branch. With a label starting "before" (main, which has no featured photo) the
// checks are printed as WARN and do not fail the run, unless GATE=1.
// Timing: each cold load uses a fresh browser context, cache off, 4x slower CPU,
// 9 Mbps and 170 ms delay, and measures from navigation to the first result title
// and to the first fixture photo drawn. Compare main and branch on the same machine.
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
//   missing: first item has no photo at all; item 1 has a sharp one (not featured)
// Headless Chromium on Linux, not Safari.
import { join } from 'node:path';
import { execFileSync } from 'node:child_process';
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
  const first = { sharp: ['1024x576'], lowres: ['300x200'], failed: ['1024x576'], missing: [null] }[scenario][0];
  const photo = (i) => {
    if (i === 4 || (i === 0 && !first)) return {};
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


function imageHandler(scenario) {
  return (name, res) => {
    const m = name.match(/^\/p\/(\d+x\d+)-(\d+)\.jpg$/);
    if (!m) return false;
    if (scenario === 'failed' && name === `/p/1024x576-0.jpg`) { res.statusCode = 404; res.end('gone'); return true; }
    const body = jpegs.get(m[1]);
    if (!body) { res.statusCode = 404; res.end('x'); return true; }
    res.setHeader('content-type', 'image/jpeg'); res.end(body); return true;
  };
}

const widths = (process.env.WIDTHS ?? '320,390').split(',').map(Number);
const scenarios = (process.env.SCENARIOS ?? 'sharp,lowres,failed,missing').split(',');
const runs = Number(process.env.RUNS ?? 5);
const gated = process.env.GATE ? process.env.GATE === '1' : !label.startsWith('before');
const lines = [];
const say = (s) => { lines.push(s); console.log(s); };
// Name what was tested. BUILD_HEAD overrides the git head of the folder you run from
// (use it when the build came from another checkout, e.g. main).
const head = process.env.BUILD_HEAD ?? (() => { try { return execFileSync('git', ['rev-parse', '--short', 'HEAD'], { encoding: 'utf8' }).trim(); } catch { return 'unknown'; } })();
say(`# ${label}: build head ${head}; browser Chromium ${browser.version()} (headless, Linux). Real iPhone Safari was NOT tested.`);
let failed = false;
// A check that fails turns the run red only when gated (the branch). On the
// baseline it prints WARN so a flaky main build cannot hide a branch result.
const check = (tag, name, ok, detail = '') => {
  say(`${ok ? 'ok  ' : gated ? 'FAIL' : 'WARN'} ${tag} ${name}${detail ? ': ' + detail : ''}`);
  if (!ok && gated) failed = true;
};
const same = (a, b) => JSON.stringify(a) === JSON.stringify(b);
const short = (a) => a.map((t) => t.slice(0, 22));
const median = (a) => { const b = [...a].sort((x, y) => x - y); return b[Math.floor(b.length / 2)]; };

for (const scenario of scenarios) {
  const pages = build(scenario);
  const servers = await startServers(dir, () => {}, {
    pages,
    items: pages.flat(),
    image: imageHandler(scenario),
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
      const step = async (name, fn) => { try { return await fn(); } catch (e) { check(tag, name, false, String(e.message).split('\n')[0]); return null; } };
      const imgs = () => page.evaluate((IMG) => [...document.querySelectorAll('img')].filter((i) => i.src.startsWith(IMG)).map((i) => {
        const r = i.getBoundingClientRect();
        return { src: new URL(i.src).pathname, natural: `${i.naturalWidth}x${i.naturalHeight}`, render: `${Math.round(r.width)}x${Math.round(r.height)}`, top: Math.round(r.top), left: Math.round(r.left) };
      }), IMG);
      const saveLabels = () => html().then((s) => [...s.matchAll(/aria-label="(?:Save ([^"]+)|Remove ([^"]+) from saved)"/g)].map((m) => m[1] ?? m[2]).filter((t) => t !== 'activity'));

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
      say(`first-view cards in order: ${JSON.stringify(short(order))}`);
      const fixtureOrder = pages.flat().map((x) => x.title);
      check(tag, 'first view shows the first results in fixture order', order.length >= 2 && same(order, fixtureOrder.slice(0, order.length)));
      const bigFirst = firstImgs.filter((i) => Number(i.render.split('x')[0]) >= 250);
      if (scenario === 'sharp') {
        check(tag, 'one large featured photo, 1024x576 source, at the top', bigFirst.length === 1 && bigFirst[0].natural === '1024x576' && bigFirst[0].src.endsWith('-0.jpg'), JSON.stringify(bigFirst));
      } else {
        check(tag, 'no large photo (low-res, 404 or missing first photo)', bigFirst.length === 0, JSON.stringify(bigFirst));
        if (scenario === 'failed') check(tag, 'the failing photo was requested and answered 404', firstReqs.some((r) => r.path === '/p/1024x576-0.jpg' && r.status === 404));
      }
      check(tag, 'no card photo is stretched past its source size', firstImgs.every((i) => { const [nw] = i.natural.split('x').map(Number); return nw === 0 || Number(i.render.split('x')[0]) <= Math.max(nw, 120); }));

      // Scroll through the list, collect titles in order, check for repeats
      const seen = [];
      let dup = false;
      let still = 0;
      for (let k = 0; k < 40 && still < 4; k++) {
        const now = await saveLabels();
        if (new Set(now).size !== now.length) dup = true;
        const n0 = seen.length;
        for (const t of now) if (!seen.includes(t)) seen.push(t);
        still = seen.length === n0 ? still + 1 : 0;
        await page.mouse.move(w / 2, h / 2); await page.mouse.wheel(0, 400); await page.waitForTimeout(350);
        if (k === 2) await page.screenshot({ path: join(proof, `${tag}-2-scrolled.png`) });
      }
      await page.waitForTimeout(1500);
      for (const t of await saveLabels()) if (!seen.includes(t)) seen.push(t);
      const inOrder = seen.every((t, idx) => idx === 0 || fixtureOrder.indexOf(t) > fixtureOrder.indexOf(seen[idx - 1]));
      say(`scrolled: cards seen=${seen.length} (fixture has ${fixtureOrder.length}) repeats=${dup} same-order-as-fixture=${inOrder} paging-loaded=${seen.some((t) => t.startsWith('Later Event'))}`);
      say(`after scrolling: photo requests=${reqs.length} bytes=${reqs.reduce((a, r) => a + r.bytes, 0)}`);
      check(tag, 'scrolling: no repeated card, same order as the fixture', !dup && inOrder);
      check(tag, 'scrolling: every fixture event reached, later page loaded', same(seen, fixtureOrder), `seen ${seen.length} of ${fixtureOrder.length}`);
      await page.mouse.wheel(0, -20000); await page.waitForTimeout(800);

      // Save
      await step('save', async () => {
        await tap('Save Blue Note'); await page.waitForTimeout(400);
        const ok = (await html()).includes('Remove Blue Note');
        say(`save: first card shows saved state=${ok}`); check(tag, 'save: first card shows its saved state', ok);
        await page.screenshot({ path: join(proof, `${tag}-3-saved.png`) });
      });
      // Open
      await step('open', async () => {
        // Tap the left side of the first card, level with its save button, whatever
        // card type it is (featured photo, thumbnail or placeholder).
        const box = await node('Remove Blue Note').boundingBox();
        await page.mouse.click(30, box.y + box.height / 2); await page.waitForTimeout(2000);
        const ok = (await html()).includes('Get tickets');
        const h = await html();
        say(`open: detail page shows Get tickets=${ok}`); check(tag, 'open: detail page of the first card', ok && h.includes('Blue Note Late Jazz Night'));
        await page.screenshot({ path: join(proof, `${tag}-4-detail.png`) });
        await tap('Back').catch(() => {});
        await page.waitForFunction(() => document.documentElement.outerHTML.includes('Sunrise Hike'), null, { timeout: 8000, polling: 100 }).catch(() => {});
        await page.waitForTimeout(800);
        const after = await saveLabels();
        say(`back: feed visible again=${after.some((t) => t.startsWith('Sunrise Hike'))}`);
        check(tag, 'back: same cards in the same order, no repeats, still saved', after.length >= 2 && same(after, fixtureOrder.slice(0, after.length)) && (await html()).includes('Remove Blue Note'));
      });
      // Filter
      await step('filter', async () => {
        const before = reqs.length;
        await tap('Outdoors'); await page.waitForTimeout(2500);
        const expected = pages.flat().filter((x) => x.category === 'Outdoors').map((x) => x.title);
        const seenF = []; let dupF = false;
        for (let k = 0; k < 10; k++) {
          const now = await saveLabels();
          if (k === 0) say(`filter Outdoors first view: ${JSON.stringify(short(now))}`);
          if (new Set(now).size !== now.length) dupF = true;
          for (const t of now) if (!seenF.includes(t)) seenF.push(t);
          await page.mouse.move(w / 2, h / 2); await page.mouse.wheel(0, 500); await page.waitForTimeout(250);
        }
        const big = (await imgs()).filter((i) => Number(i.render.split('x')[0]) >= 250);
        say(`filter Outdoors: large-photos-on-screen=${big.length} new-photo-requests=${reqs.length - before}`);
        check(tag, 'filter Outdoors: exactly the Outdoors titles, in fixture order, no repeats', !dupF && same(seenF, expected), `got ${JSON.stringify(short(seenF))}`);
        check(tag, 'filter Outdoors: no featured photo', big.length === 0);
        await page.mouse.wheel(0, -20000); await page.waitForTimeout(500);
        await page.screenshot({ path: join(proof, `${tag}-5-filtered.png`) });
      });
      await ctx.close();
    }
  } finally { servers.close(); }
}

// Cold load timing: fresh context each run, cache off, throttled like measure_startup.mjs.
async function coldLoad(pages, scenario, w) {
  const h = w <= 320 ? 640 : 844;
  const ctx = await browser.newContext({ viewport: { width: w, height: h }, deviceScaleFactor: 2, isMobile: true, ignoreHTTPSErrors: true });
  const page = await ctx.newPage();
  const cdp = await ctx.newCDPSession(page);
  await cdp.send('Network.enable');
  await cdp.send('Network.setCacheDisabled', { cacheDisabled: true });
  await cdp.send('Network.emulateNetworkConditions', { offline: false, latency: 170, downloadThroughput: 9e6 / 8, uploadThroughput: 9e6 / 8 });
  await cdp.send('Emulation.setCPUThrottlingRate', { rate: 4 });
  const t0 = Date.now();
  await page.goto(`https://127.0.0.1:${APP_PORT}/`);
  await page.waitForSelector('flt-semantics-placeholder', { state: 'attached', timeout: 120000 });
  await page.evaluate(() => document.querySelector('flt-semantics-placeholder')?.click());
  const tap = async (t) => { const n = page.locator(`flt-semantics:has-text("${t}"), flt-semantics[aria-label*="${t}"]`).last(); await n.waitFor({ state: 'attached', timeout: 120000 }); await n.click({ force: true, timeout: 120000 }); };
  await tap('Choose a city'); await tap('London');
  await page.waitForFunction(() => document.documentElement.outerHTML.includes('Blue Note'), null, { timeout: 120000, polling: 50 });
  const result = Date.now() - t0;
  let photo = null;
  try {
    await page.waitForFunction((IMG) => [...document.querySelectorAll('img')].some((i) => i.src.startsWith(IMG) && i.complete && i.naturalWidth > 0), IMG, { timeout: 8000, polling: 50 });
    photo = Date.now() - t0;
  } catch { /* no photo drawn in this scenario */ }
  await ctx.close();
  return { result, photo };
}
if (runs > 0) {
  say(`## cold-load timing (${runs} runs each, cache off, CPU 4x slower, 9 Mbps, 170 ms delay, ms from navigation; includes picking London)`);
  for (const scenario of scenarios) {
    const pages = build(scenario);
    const servers = await startServers(dir, () => {}, { pages, items: pages.flat(), image: imageHandler(scenario) });
    try {
      for (const w of widths) {
        const rs = [];
        for (let k = 0; k < runs; k++) rs.push(await coldLoad(pages, scenario, w));
        const r = rs.map((x) => x.result), p = rs.map((x) => x.photo).filter((x) => x != null);
        say(`timing ${label}-${scenario}-${w}: first result median=${median(r)} min=${Math.min(...r)} max=${Math.max(...r)} | first photo drawn ${p.length ? `median=${median(p)} (${p.length}/${runs} runs)` : 'none'}`);
      }
    } finally { servers.close(); }
  }
}
await browser.close();
writeFileSync(join(proof, `${label}-discover-photos.txt`), lines.join('\n') + '\n');
process.exit(failed ? 1 : 0);
