// Release-browser check of the event detail page's availability states.
// Usage: node availability_release.mjs <build/web dir> [proof dir]
// The build must use API_BASE_URL=https://127.0.0.1:8443 (see docs/WEB_STARTUP.md).
// Each scenario is a fresh page: Discover shows one event, the test taps it,
// and the detail lookup answers as the scenario says. It checks what a person
// would see: "No longer listed", the "Couldn't check" banner, and whether
// "Get tickets" is there and opens the right host link. Also prints tap-to-
// content time and the longest pause of the page's main thread.
import { join } from 'node:path';
import { mkdirSync } from 'node:fs';
import { startServers, loadPlaywright, launchOptions, APP_PORT, HOST_URL } from './fixture.mjs';

const [dir, proof = ''] = process.argv.slice(2);
if (!dir) { console.error('Usage: availability_release.mjs <build/web> [proof dir]'); process.exit(2); }
if (proof) mkdirSync(proof, { recursive: true });
const { chromium } = await loadPlaywright();

const event = (id, title) => ({
  id, title, kind: 'event', category: 'Social', source: id.startsWith('tm:') ? 'ticketmaster' : 'skiddle',
  hostName: id.startsWith('tm:') ? 'Ticketmaster' : 'Skiddle', bookingUrl: HOST_URL, address: 'Impossible, Manchester',
  coordinates: { lat: 53.48, lng: -2.24 }, price: { kind: 'range', from: 8, currency: 'GBP' },
  startsAt: '2026-12-19T19:00:00Z', description: 'Test data', imageUrl: null,
});
const gone = { error: { code: 'not_found', message: 'Unknown activity' } };
const scenarios = [
  { name: 'old-skiddle-404', id: 'skiddle:9001', answer: () => ({ status: 404, body: gone }), expect: { removed: false, banner: false, tickets: true } },
  { name: 'new-skiddle-501', id: 'skiddle:9002', answer: () => ({ status: 501, body: { error: { code: 'not_implemented', message: 'x' } } }), expect: { removed: false, banner: false, tickets: true } },
  { name: 'transient-503', id: 'tm:flaky', answer: () => ({ status: 503, body: { error: { code: 'internal', message: 'x' } } }), expect: { removed: false, banner: true, tickets: true }, retry: true },
  { name: 'unknown-provider-404', id: 'mystery:1', answer: () => ({ status: 404, body: gone }), expect: { removed: false, banner: false, tickets: true } },
  { name: 'confirmed-removed', id: 'tm:gone', answer: () => ({ status: 404, body: gone }), expect: { removed: true, banner: false, tickets: false } },
  { name: 'normal-booking', id: 'tm:ok', answer: () => null, expect: { removed: false, banner: false, tickets: true } },
];

const checks = [];
const timings = [];
let failed = false;
const check = (name, ok, extra = '') => { checks.push(`${ok ? 'PASS' : 'FAIL'}  ${name}${extra ? ' (' + extra + ')' : ''}`); if (!ok) failed = true; };
const browser = await chromium.launch(launchOptions());

for (const sc of scenarios) {
  let healthy = false;
  const title = `Fixture Event ${sc.name}`;
  const servers = await startServers(dir, () => {}, {
    items: [event(sc.id, title)],
    detail: (id) => (id === sc.id && !healthy ? sc.answer() : null),
  });
  try {
    const ctx = await browser.newContext({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 2, isMobile: true, ignoreHTTPSErrors: true });
    await ctx.addInitScript(() => {
      window.__opened = []; window.open = (u) => { window.__opened.push(String(u)); return null; };
      window.__longest = 0;
      try { new PerformanceObserver((l) => l.getEntries().forEach((e) => { window.__longest = Math.max(window.__longest, e.duration); })).observe({ entryTypes: ['longtask'] }); } catch { /* not supported */ }
    });
    const page = await ctx.newPage();
    const html = () => page.evaluate(() => document.documentElement.outerHTML);
    const has = async (text) => (await html()).includes(text);
    const tap = async (label) => {
      const node = page.locator(`flt-semantics:has-text("${label}"), flt-semantics[aria-label*="${label}"]`).last();
      await node.waitFor({ state: 'attached', timeout: 60000 });
      await node.click({ force: true, timeout: 60000 });
    };
    await page.goto(`https://127.0.0.1:${APP_PORT}/`);
    await page.waitForSelector('flt-semantics-placeholder', { state: 'attached', timeout: 60000 });
    await page.evaluate(() => document.querySelector('flt-semantics-placeholder')?.click());
    await tap('Choose a city'); await tap('London');
    await page.waitForFunction((t) => document.documentElement.outerHTML.includes(t), title, { timeout: 60000, polling: 50 });
    await page.waitForTimeout(1000);
    await page.evaluate(() => { window.__longest = 0; }); // count pauses from the tap on, not the cold start
    const t0 = Date.now();
    await page.mouse.click(195, 450); // the only card, on its photo, as the smoke test taps it
    await page.waitForFunction(() => document.documentElement.outerHTML.includes('Get tickets') || document.documentElement.outerHTML.includes('No longer listed'), null, { timeout: 60000, polling: 25 }).catch(() => {});
    const toContent = Date.now() - t0;
    await page.waitForTimeout(1500); // let the detail lookup finish
    const removed = await has('No longer listed');
    const banner = await has("Couldn't check for the latest details");
    const tickets = await has('Get tickets');
    check(`${sc.name}: "No longer listed" ${sc.expect.removed ? 'shown' : 'not shown'}`, removed === sc.expect.removed);
    check(`${sc.name}: check-failed banner ${sc.expect.banner ? 'shown' : 'not shown'}`, banner === sc.expect.banner);
    check(`${sc.name}: "Get tickets" ${sc.expect.tickets ? 'present' : 'absent'}`, tickets === sc.expect.tickets);
    if (proof) await page.screenshot({ path: join(proof, `detail-${sc.name}.png`) });
    if (sc.expect.tickets) {
      await tap('Get tickets'); await page.waitForTimeout(400);
      const opened = await page.evaluate(() => window.__opened);
      check(`${sc.name}: booking opens the host link`, opened.length === 1 && opened[0] === HOST_URL, JSON.stringify(opened));
    }
    if (sc.retry) {
      healthy = true;
      await tap('Try again'); await page.waitForTimeout(1500);
      check(`${sc.name}: Try again clears the banner and keeps booking`, !(await has("Couldn't check for the latest details")) && (await has('Get tickets')));
      if (proof) await page.screenshot({ path: join(proof, `detail-${sc.name}-after-retry.png`) });
    }
    const longest = await page.evaluate(() => Math.round(window.__longest));
    timings.push(`${sc.name}: tap to content ${toContent} ms, longest main-thread pause after the tap ${longest} ms`);
    await ctx.close();
  } finally { servers.close(); }
}
await browser.close();
console.log(checks.join('\n'));
console.log('\nTimings (headless Chromium on this machine, no throttling; not Safari):\n' + timings.join('\n'));
process.exit(failed ? 1 : 0);
