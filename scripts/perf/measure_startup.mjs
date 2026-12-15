// Measures the time from page load to the first Discover result in a built
// web app, under phone-like CPU and network limits.
// Usage: node measure_startup.mjs <build/web dir> [runs] [label]
// Needs Playwright and Chromium (PLAYWRIGHT_BROWSERS_PATH). The build must use
// ACTIVITY_SOURCE=api and API_BASE_URL=https://127.0.0.1:8443 .
// A local https server serves the build and answers /v1/* with fixed sample
// data after a 150 ms pause (the measured staging response time).
import { createServer } from 'node:https';
import { readFileSync, existsSync, statSync, createReadStream } from 'node:fs';
import { createRequire } from 'node:module';
import { join, extname, normalize } from 'node:path';
import { brotliCompressSync, constants } from 'node:zlib';

const packed = new Map(); // Cloudflare sends brotli, so the server does too.
const require = createRequire('/usr/local/lib/node_modules/');
const { chromium } = require('playwright');

const [dir, runsArg = '3', label = 'run'] = process.argv.slice(2);
const PORT = 8443;
const types = { '.js': 'text/javascript', '.html': 'text/html', '.json': 'application/json', '.wasm': 'application/wasm', '.png': 'image/png', '.jpg': 'image/jpeg', '.ttf': 'font/ttf', '.otf': 'font/otf' };
const items = Array.from({ length: 12 }, (_, i) => ({
  id: `a${i}`, title: `Sample Activity ${i}`, kind: 'event', category: 'Music', source: 'skiddle',
  hostName: 'Skiddle', bookingUrl: 'https://example.com/e' + i, address: 'London',
  coordinates: { lat: 51.51 + i / 1000, lng: -0.12 }, price: { kind: 'range', from: 10, currency: 'GBP' },
  startsAt: '2026-12-20T19:00:00Z', description: 'Test data', imageUrl: null,
}));
const server = createServer({ key: readFileSync('/tmp/k.pem'), cert: readFileSync('/tmp/c.pem') }, (req, res) => {
  const u = new URL(req.url, 'https://x');
  if (u.pathname.startsWith('/v1/')) {
    setTimeout(() => {
      res.setHeader('content-type', 'application/json');
      if (u.pathname === '/v1/activities') res.end(JSON.stringify({ items, cursor: null, sources: {} }));
      else if (u.pathname === '/v1/places/reverse') res.end(JSON.stringify({ city: 'London' }));
      else res.end('{}');
    }, 150);
    return;
  }
  let p = join(dir, normalize(decodeURIComponent(u.pathname)));
  if (!existsSync(p) || statSync(p).isDirectory()) p = join(dir, 'index.html');
  res.setHeader('content-type', types[extname(p)] ?? 'application/octet-stream');
  if (/\.(js|json|wasm|ttf|otf|html)$/.test(p) || p.endsWith('NOTICES')) {
    if (!packed.has(p)) packed.set(p, brotliCompressSync(readFileSync(p), { params: { [constants.BROTLI_PARAM_QUALITY]: 5 } }));
    res.setHeader('content-encoding', 'br');
    res.end(packed.get(p));
    return;
  }
  createReadStream(p).pipe(res);
});
await new Promise((r) => server.listen(PORT, '127.0.0.1', r));

const browser = await chromium.launch({ args: ['--ignore-certificate-errors', '--enable-unsafe-swiftshader'] });
const results = [];
for (let i = 0; i < Number(runsArg); i++) {
  const ctx = await browser.newContext({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 2, isMobile: true, ignoreHTTPSErrors: true });
  const page = await ctx.newPage();
  const cdp = await ctx.newCDPSession(page);
  await cdp.send('Network.enable');
  await cdp.send('Network.setCacheDisabled', { cacheDisabled: true });
  await cdp.send('Network.emulateNetworkConditions', { offline: false, latency: 170, downloadThroughput: 9e6 / 8, uploadThroughput: 9e6 / 8 });
  await cdp.send('Emulation.setCPUThrottlingRate', { rate: 4 });
  const files = {}; let apiAt = null, t0;
  cdp.on('Network.responseReceived', (e) => { files[e.requestId] = { url: e.response.url }; });
  cdp.on('Network.loadingFinished', (e) => { if (files[e.requestId]) files[e.requestId].bytes = e.encodedDataLength; });
  page.on('response', (r) => { if (r.url().includes('/v1/activities') && apiAt === null) apiAt = Date.now() - t0; });
  t0 = Date.now();
  await page.goto(`https://127.0.0.1:${PORT}/`, { waitUntil: 'commit' });
  await page.waitForSelector('flt-semantics-placeholder', { state: 'attached', timeout: 120000 });
  await page.evaluate(() => document.querySelector('flt-semantics-placeholder')?.click());
  // First visit: a rationale dialog, then the city list. Pick London (a fixed UK search).
  const tap = async (label) => {
    const node = page.locator(`flt-semantics:has-text("${label}")`).last();
    await node.waitFor({ state: 'attached', timeout: 120000 });
    await node.click({ force: true, timeout: 120000 });
  };
  await page.getByText('Choose a city', { exact: true }).first().waitFor({ state: 'attached', timeout: 120000 });
  const dialogMs = Date.now() - t0;
  await tap('Choose a city');
  await tap('London');
  try {
    await page.waitForFunction(() => document.documentElement.outerHTML.includes('Sample Activity 0'), null, { timeout: 60000, polling: 50 });
  } catch (e) {
    await page.screenshot({ path: '/tmp/fail.png' });
    console.error(await page.evaluate(() => [...document.querySelectorAll('flt-semantics')].map((n) => n.getAttribute('aria-label') || n.textContent).filter(Boolean).slice(0, 20).join(' | ')));
    throw e;
  }
  const ms = Date.now() - t0;
  if (process.env.SHOT && i === 0) { await new Promise((r) => setTimeout(r, 1500)); await page.screenshot({ path: process.env.SHOT }); }
  await new Promise((r) => setTimeout(r, 500));
  const all = Object.values(files).filter((f) => f.bytes);
  const total = all.reduce((s, f) => s + f.bytes, 0);
  const fonts = all.filter((f) => /\.(ttf|otf)$/.test(f.url));
  results.push({ ms, dialogMs, apiAt, totalBytes: total, fontBytes: fonts.reduce((s, f) => s + f.bytes, 0), fonts: fonts.length, requests: all.length,
    big: all.sort((a, b) => b.bytes - a.bytes).slice(0, 6).map((f) => `${f.url.replace(/^https:\/\/127.0.0.1:\d+/, '')} ${f.bytes}`) });
  await ctx.close();
}
await browser.close(); server.close();
const med = (k) => results.map((r) => r[k]).sort((a, b) => a - b)[Math.floor(results.length / 2)];
console.log(JSON.stringify({ label, runs: results, median_ms: med('ms'), median_bytes: med('totalBytes') }, null, 1));
