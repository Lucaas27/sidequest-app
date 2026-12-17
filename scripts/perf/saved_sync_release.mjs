// Release-browser check that saved-spot sync stays out of the way when signed out.
// Usage: node saved_sync_release.mjs <build/web dir> [proof dir]
// The build must use API_BASE_URL=https://127.0.0.1:8443 (see docs/WEB_STARTUP.md).
// The fixture answers GET /v1/me/saved with an empty list. The build has no
// Supabase settings, so nobody can sign in: the check opens the Saved tab at
// 390 px, saves a screenshot, and fails on a page error or when anything asks
// for /v1/me.
import { join } from 'node:path';
import { mkdirSync } from 'node:fs';
import { startServers, loadPlaywright, launchOptions, APP_PORT } from './fixture.mjs';

const [dir, proof = ''] = process.argv.slice(2);
if (!dir) { console.error('Usage: saved_sync_release.mjs <build/web> [proof dir]'); process.exit(2); }
if (proof) mkdirSync(proof, { recursive: true });
const { chromium } = await loadPlaywright();

const paths = [];
const servers = await startServers(dir, (p) => paths.push(p));
const browser = await chromium.launch(launchOptions());
const checks = [];
let failed = false;
const check = (name, ok, extra = '') => { checks.push(`${ok ? 'PASS' : 'FAIL'}  ${name}${extra ? ' (' + extra + ')' : ''}`); if (!ok) failed = true; };
try {
  const ctx = await browser.newContext({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 2, isMobile: true, ignoreHTTPSErrors: true });
  const page = await ctx.newPage();
  const errors = [];
  page.on('pageerror', (e) => errors.push(String(e)));
  const tap = async (label) => {
    const node = page.locator(`flt-semantics:has-text("${label}"), flt-semantics[aria-label*="${label}"]`).last();
    await node.waitFor({ state: 'attached', timeout: 60000 });
    await node.click({ force: true, timeout: 60000 });
  };
  await page.goto(`https://127.0.0.1:${APP_PORT}/`);
  await page.waitForSelector('flt-semantics-placeholder', { state: 'attached', timeout: 60000 });
  await page.evaluate(() => document.querySelector('flt-semantics-placeholder')?.click());
  await tap('Choose a city'); await tap('London');
  await page.waitForFunction(() => document.documentElement.outerHTML.includes('Sample Activity 0'), null, { timeout: 60000, polling: 50 });
  await tap('Saved');
  await page.waitForFunction(() => document.documentElement.outerHTML.includes('Saved spots'), null, { timeout: 60000, polling: 50 });
  await page.waitForTimeout(3000); // longer than the sync delay after a change
  if (proof) await page.screenshot({ path: join(proof, 'saved-tab-signed-out.png') });
  const me = paths.filter((p) => p.startsWith('/v1/me'));
  check('Saved tab opens', true);
  check('no request to /v1/me while signed out', me.length === 0, me.join(','));
  check('no page errors', errors.length === 0, errors.join(' | '));
} finally { await browser.close(); servers.close(); }
console.log(checks.join('\n'));
process.exit(failed ? 1 : 0);
