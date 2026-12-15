// Release-browser captures of the event detail page layout.
// Usage: node detail_layout_release.mjs <build/web dir> <proof dir> [label]
// The build must use API_BASE_URL=https://127.0.0.1:8443 (see docs/WEB_STARTUP.md).
// For each state (healthy event, lookup unsupported, confirmed removal) and each
// phone size, it opens the page, saves a screenshot at the top and scrolled to
// the end, and prints where the Get tickets button, the commission note and the
// photo land. The photo is a 240x140 PNG fixture on a second origin: it stands
// for a small provider photo, not the real Skiddle file. Headless Chromium, not Safari.
import { join } from 'node:path';
import { mkdirSync } from 'node:fs';
import { startServers, loadPlaywright, launchOptions, APP_PORT, IMAGE_PORT, HOST_URL, testPng } from './fixture.mjs';

const [dir, proof, label = 'run'] = process.argv.slice(2);
if (!dir || !proof) { console.error('Usage: detail_layout_release.mjs <build/web> <proof dir> [label]'); process.exit(2); }
mkdirSync(proof, { recursive: true });
const { chromium } = await loadPlaywright();

const item = (id) => ({
  id, title: 'Manchester Pub Crawl', kind: 'event', category: 'Social', source: 'skiddle', hostName: 'Skiddle',
  bookingUrl: HOST_URL, address: 'Salt Dog Slims, Manchester', coordinates: { lat: 53.48, lng: -2.24 },
  price: { kind: 'range', from: 8, currency: 'GBP' }, startsAt: '2026-12-19T19:00:00Z',
  description: 'Test data. '.repeat(120), imageUrl: `https://127.0.0.1:${IMAGE_PORT}/real.png`, imageCredit: 'Skiddle',
});
const gone = { error: { code: 'not_found', message: 'Unknown activity' } };
const allStates = [
  { name: 'active', id: 'tm:ok', answer: () => null, tickets: true },
  { name: 'unsupported', id: 'skiddle:9002', answer: () => ({ status: 501, body: { error: { code: 'not_implemented', message: 'x' } } }), tickets: true },
  { name: 'removed', id: 'tm:gone', answer: () => ({ status: 404, body: gone }), tickets: false },
];
const allSizes = [{ n: 'short', w: 390, h: 560 }, { n: 'normal', w: 390, h: 844 }, { n: 'narrow', w: 375, h: 667 }];
const pick = (all, env) => (env ? all.filter((x) => env.split(',').includes(x.n || x.name)) : all);
const sizes = pick(allSizes, process.env.SIZES);
const states = pick(allStates, process.env.STATES);
const browser = await chromium.launch(launchOptions());
const out = [`# ${label}: photo fixture ${testPng().length} bytes, 240x140 px`];
let failed = false;
for (const st of states) {
  const servers = await startServers(dir, () => {}, { items: [item(st.id)], detail: (id) => (id === st.id ? st.answer() : null) });
  try {
    for (const sz of sizes) {
      const ctx = await browser.newContext({ viewport: { width: sz.w, height: sz.h }, deviceScaleFactor: 2, isMobile: true, ignoreHTTPSErrors: true });
      await ctx.addInitScript(() => { window.__opened = []; window.open = (u) => { window.__opened.push(String(u)); return null; }; });
      const page = await ctx.newPage();
      const html = () => page.evaluate(() => document.documentElement.outerHTML);
      const tap = async (t) => {
        const node = page.locator(`flt-semantics:has-text("${t}"), flt-semantics[aria-label*="${t}"]`).last();
        await node.waitFor({ state: 'attached', timeout: 60000 });
        await node.click({ force: true, timeout: 60000 });
      };
      await page.goto(`https://127.0.0.1:${APP_PORT}/`);
      await page.waitForSelector('flt-semantics-placeholder', { state: 'attached', timeout: 60000 });
      await page.evaluate(() => document.querySelector('flt-semantics-placeholder')?.click());
      await tap('Choose a city'); await tap('London');
      await page.waitForFunction(() => document.documentElement.outerHTML.includes('Manchester Pub Crawl'), null, { timeout: 60000, polling: 50 });
      await page.waitForTimeout(1000);
      await page.mouse.click(sz.w / 2, 430);
      await page.waitForFunction(() => /Get tickets|No longer listed/.test(document.documentElement.outerHTML), null, { timeout: 60000, polling: 25 }).catch(() => {});
      await page.waitForTimeout(2000);
      const rect = (sel) => page.evaluate((s) => {
        const e = [...document.querySelectorAll('flt-semantics')].filter((n) => (n.textContent + (n.getAttribute('aria-label') || '')).includes(s)).pop();
        if (!e) return null; const r = e.getBoundingClientRect(); return { top: Math.round(r.top), bottom: Math.round(r.bottom), left: Math.round(r.left), width: Math.round(r.width) };
      }, sel);
      const img = await page.evaluate(() => { const i = [...document.querySelectorAll('img')].find((x) => x.src.includes('real.png')); if (!i) return null; const r = i.getBoundingClientRect(); return { natural: `${i.naturalWidth}x${i.naturalHeight}`, drawn: `${Math.round(r.width)}x${Math.round(r.height)}` }; });
      const tag = `${st.name}-${sz.n}`;
      await page.screenshot({ path: join(proof, `${label}-${tag}-top.png`) });
      const btn = await rect('Get tickets');
      const hasTickets = (await html()).includes('Get tickets');
      const note = (await html()).match(/(Check availability on Skiddle|No longer listed)/)?.[1] ?? 'none';
      for (let i = 0; i < 12; i++) { await page.mouse.move(sz.w / 2, sz.h / 3); await page.mouse.wheel(0, 600); await page.waitForTimeout(120); }
      await page.waitForTimeout(500);
      await page.screenshot({ path: join(proof, `${label}-${tag}-end.png`) });
      const btnEnd = await rect('Get tickets');
      const ok = hasTickets === st.tickets && (!st.tickets || (btn && btn.bottom <= sz.h && btn.width >= sz.w - 40));
      if (!ok) failed = true;
      let dest = '';
      if (st.tickets && btn) { await tap('Get tickets'); await page.waitForTimeout(300); const o = await page.evaluate(() => window.__opened); dest = ` opens ${JSON.stringify(o)}`; if (o.length !== 1 || o[0] !== HOST_URL) failed = true; }
      out.push(`${ok ? 'PASS' : 'FAIL'} ${tag} viewport ${sz.w}x${sz.h}: tickets=${hasTickets} button=${JSON.stringify(btn)} afterScroll=${JSON.stringify(btnEnd)} note="${note}" photo=${JSON.stringify(img)}${dest}`);
      await ctx.close();
    }
  } finally { servers.close(); }
}
await browser.close();
console.log(out.join('\n'));
process.exit(failed ? 1 : 0);
