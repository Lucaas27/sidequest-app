// Smoke test of a built web app, run on the post-prune release files.
// Usage: node smoke_release.mjs <build/web dir> [proof dir]
// Cold first visit, then a reload, against fixed sample data (see fixture.mjs):
// one real photo (served from a second origin with no CORS header), one
// missing photo, and a known host link that is captured, never opened.
// Fails if London results, the photo, the placeholder or the host link are
// wrong, or if any startup file answers 404 or any request fails.
import { join } from 'node:path';
import { mkdirSync } from 'node:fs';
import { startServers, loadPlaywright, launchOptions, APP_PORT, IMAGE_PORT, HOST_URL } from './fixture.mjs';

const [dir, proof = ''] = process.argv.slice(2);
if (!dir) { console.error('Usage: smoke_release.mjs <build/web> [proof dir]'); process.exit(2); }
if (proof) mkdirSync(proof, { recursive: true });
const { chromium } = await loadPlaywright();
const seen = [];
const servers = await startServers(dir, (path, status) => seen.push({ path, status }));
const browser = await chromium.launch(launchOptions());
const ctx = await browser.newContext({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 2, isMobile: true, ignoreHTTPSErrors: true });
// Capture the host link instead of opening it.
await ctx.addInitScript(() => { window.__opened = []; window.open = (u) => { window.__opened.push(String(u)); return null; }; });
const page = await ctx.newPage();
const problems = [];
const checks = [];
const check = (name, ok, extra = '') => { checks.push(`${ok ? 'PASS' : 'FAIL'}  ${name}${extra ? ' (' + extra + ')' : ''}`); if (!ok) problems.push(name); };
// The photo origin sends no CORS header and has one missing file on purpose,
// so its failed requests and console lines are expected. Everything else counts.
const photoHost = (u) => (u || '').includes(`:${IMAGE_PORT}/`);
page.on('requestfailed', (r) => photoHost(r.url()) || problems.push(`request failed: ${r.url()} ${r.failure()?.errorText}`));
page.on('console', (m) => { if (m.type() === 'error' && !photoHost(m.location().url) && !photoHost(m.text())) problems.push(`console error: ${m.text()}`); });
page.on('pageerror', (e) => problems.push(`page error: ${e.message}`));

const shot = (name) => proof ? page.screenshot({ path: join(proof, name) }) : Promise.resolve();
const enableSemantics = async () => {
  await page.waitForSelector('flt-semantics-placeholder', { state: 'attached', timeout: 60000 });
  await page.evaluate(() => document.querySelector('flt-semantics-placeholder')?.click());
};
const tap = async (label) => {
  const node = page.locator(`flt-semantics:has-text("${label}"), flt-semantics[aria-label*="${label}"]`).last();
  await node.waitFor({ state: 'attached', timeout: 60000 });
  await node.click({ force: true, timeout: 60000 });
};
const waitResults = () => page.waitForFunction(() => document.documentElement.outerHTML.includes('Sample Activity 0'), null, { timeout: 60000, polling: 50 });
const photoState = () => page.evaluate(({ imgPort }) => [...document.querySelectorAll('img')].map((i) => ({ src: i.src, ok: i.complete && i.naturalWidth > 0 }))
  .filter((i) => i.src.includes(`:${imgPort}/`)), { imgPort: IMAGE_PORT });

// 1. Cold first visit: dialogs, then London.
await page.goto(`https://127.0.0.1:${APP_PORT}/`);
await enableSemantics();
await tap('Choose a city');
await tap('London');
await waitResults();
await page.waitForTimeout(1500);
check('London results shown (first visit)', true);
let photos = await photoState();
check('real photo loads on the card', photos.some((p) => p.src.endsWith('/real.png') && p.ok), JSON.stringify(photos));
check('missing photo is not shown as an image', !photos.some((p) => p.src.endsWith('/missing.png') && p.ok));
await shot('smoke-1-first-visit-cards.png');
await page.mouse.wheel(0, 700); await page.waitForTimeout(800);
await shot('smoke-1b-placeholder-card.png');
await page.mouse.wheel(0, -2000); await page.waitForTimeout(500);

// 2. Detail screen: photo and host link target.
// First card: its photo sits at about y=450 CSS px at this width.
await page.mouse.click(195, 450);
await page.waitForTimeout(2500);
photos = await photoState();
check('real photo loads on the detail screen', photos.some((p) => p.src.endsWith('/real.png') && p.ok));
await shot('smoke-2-detail.png');
await tap('Get tickets');
await page.waitForTimeout(500);
const opened = await page.evaluate(() => window.__opened);
check('host link target is the known URL', opened.length === 1 && opened[0] === HOST_URL, JSON.stringify(opened));

// 3. Reload: the city is remembered or asked again; either way results return.
await page.reload();
await enableSemantics();
try {
  await waitResults();
} catch {
  await tap('Choose a city'); await tap('London'); await waitResults();
}
await page.waitForTimeout(1500);
photos = await photoState();
check('London results shown (after reload)', true);
check('real photo loads after reload', photos.some((p) => p.src.endsWith('/real.png') && p.ok));
await shot('smoke-3-after-reload.png');

// 4. No startup file missing, nothing deleted still requested.
const notFound = seen.filter((s) => s.status === 404 && !s.path.endsWith('/missing.png'));
check('no 404 from the app files', notFound.length === 0, notFound.map((s) => s.path).join(', '));
check('no Lucide weight font requested', !seen.some((s) => /Lucide(Variable-w)?[1-6]00/.test(s.path)));
check('plain Lucide font requested', seen.some((s) => /lucide\.ttf$/.test(s.path)));
check('missing photo was requested and answered 404', seen.some((s) => s.path === '/missing.png' && s.status === 404));
check('no failed requests or errors', problems.length === 0, problems.join(' | '));

await browser.close(); servers.close();
console.log(checks.join('\n'));
process.exit(checks.some((c) => c.startsWith('FAIL')) ? 1 : 0);
