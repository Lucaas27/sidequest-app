// Shared by the scripts in this folder: loads Playwright, makes
// a throwaway https certificate, and serves a built web app plus fixed sample
// data, so nothing depends on files outside the checkout.
import { createServer } from 'node:https';
import { execFileSync } from 'node:child_process';
import { readFileSync, existsSync, statSync, createReadStream, mkdtempSync } from 'node:fs';
import { createRequire } from 'node:module';
import { tmpdir } from 'node:os';
import { join, extname, normalize, resolve } from 'node:path';
import { brotliCompressSync, deflateSync, constants } from 'node:zlib';

export const APP_PORT = Number(process.env.FIXTURE_APP_PORT ?? 8443); // the build must use API_BASE_URL=https://127.0.0.1:<this port>
export const IMAGE_PORT = Number(process.env.FIXTURE_IMAGE_PORT ?? 8444); // a second origin for photos, with no CORS header
export const HOST_URL = 'https://events.example.test/london-jazz'; // never contacted

// Playwright: PLAYWRIGHT_MODULE (path to the playwright package folder), else a
// normal `npm install playwright` found from the current folder or this script,
// else the global npm folder. Chromium: PLAYWRIGHT_BROWSERS_PATH, or
// CHROMIUM_PATH for one exact browser file. The software factory's image keeps
// its browsers in /opt/pw-browsers, but its agents don't get the variable.
export async function loadPlaywright() {
  if (!process.env.PLAYWRIGHT_BROWSERS_PATH && existsSync('/opt/pw-browsers')) process.env.PLAYWRIGHT_BROWSERS_PATH = '/opt/pw-browsers';
  const roots = [process.env.PLAYWRIGHT_MODULE, process.cwd() + '/', import.meta.url.replace('file://', '')].filter(Boolean);
  try {
    const g = execFileSync('npm', ['root', '-g'], { encoding: 'utf8' }).trim();
    roots.push(g + '/');
  } catch { /* no npm */ }
  for (const root of roots) {
    try {
      const req = createRequire(root.endsWith('/') ? root : resolve(root) + '/');
      const id = process.env.PLAYWRIGHT_MODULE && root === process.env.PLAYWRIGHT_MODULE ? resolve(root) : 'playwright';
      return req(id);
    } catch { /* try the next place */ }
  }
  throw new Error('Playwright not found. Run `npm install --no-save playwright` in a scratch folder and set PLAYWRIGHT_MODULE to <folder>/node_modules/playwright, then `npx playwright install chromium`.');
}

export function launchOptions() {
  const o = { args: ['--ignore-certificate-errors', '--enable-unsafe-swiftshader'] };
  if (process.env.CHROMIUM_PATH) o.executablePath = process.env.CHROMIUM_PATH;
  return o;
}

// TLS_KEY and TLS_CERT may point at your own files. Otherwise openssl makes a
// self-signed pair in a new temporary folder.
export function tlsPair() {
  if (process.env.TLS_KEY && process.env.TLS_CERT) {
    return { key: readFileSync(process.env.TLS_KEY), cert: readFileSync(process.env.TLS_CERT) };
  }
  const d = mkdtempSync(join(tmpdir(), 'sidequest-tls-'));
  execFileSync('openssl', ['req', '-x509', '-newkey', 'rsa:2048', '-nodes', '-days', '2', '-subj', '/CN=127.0.0.1',
    '-addext', 'subjectAltName=IP:127.0.0.1', '-keyout', join(d, 'k.pem'), '-out', join(d, 'c.pem')], { stdio: 'ignore' });
  return { key: readFileSync(join(d, 'k.pem')), cert: readFileSync(join(d, 'c.pem')) };
}

// A solid orange 240x140 PNG, made here so the fixture is the same everywhere.
export function testPng() {
  const w = 240, h = 140;
  const raw = Buffer.alloc((w * 3 + 1) * h);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const o = y * (w * 3 + 1) + 1 + x * 3;
    raw[o] = 255; raw[o + 1] = 140; raw[o + 2] = 0;
  }
  const crcTable = Array.from({ length: 256 }, (_, n) => { let c = n; for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1; return c >>> 0; });
  const crc = (b) => { let c = 0xffffffff; for (const v of b) c = crcTable[(c ^ v) & 255] ^ (c >>> 8); return (c ^ 0xffffffff) >>> 0; };
  const chunk = (type, data) => {
    const len = Buffer.alloc(4); len.writeUInt32BE(data.length);
    const body = Buffer.concat([Buffer.from(type), data]);
    const sum = Buffer.alloc(4); sum.writeUInt32BE(crc(body));
    return Buffer.concat([len, body, sum]);
  };
  const ihdr = Buffer.alloc(13); ihdr.writeUInt32BE(w, 0); ihdr.writeUInt32BE(h, 4); ihdr[8] = 8; ihdr[9] = 2;
  return Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', ihdr), chunk('IDAT', deflateSync(raw)), chunk('IEND', Buffer.alloc(0))]);
}

// Twelve London items. 0 has a real photo, 1 a photo URL that is missing (404),
// the rest have none. Item 0 books at HOST_URL.
export function sampleItems() {
  return Array.from({ length: 12 }, (_, i) => ({
    id: `a${i}`, title: `Sample Activity ${i}`, kind: 'event', category: 'Music', source: 'skiddle',
    hostName: 'Skiddle', bookingUrl: i === 0 ? HOST_URL : 'https://example.com/e' + i, address: 'London',
    coordinates: { lat: 51.51 + i / 1000, lng: -0.12 }, price: { kind: 'range', from: 10, currency: 'GBP' },
    startsAt: '2026-12-20T19:00:00Z', description: 'Test data',
    imageUrl: i === 0 ? `https://127.0.0.1:${IMAGE_PORT}/real.png` : i === 1 ? `https://127.0.0.1:${IMAGE_PORT}/missing.png` : null,
  }));
}

const types = { '.js': 'text/javascript', '.html': 'text/html', '.json': 'application/json', '.wasm': 'application/wasm', '.png': 'image/png', '.jpg': 'image/jpeg', '.ttf': 'font/ttf', '.otf': 'font/otf' };

// Serves `dir` (brotli, as Cloudflare does) and /v1/* with sample data after a
// 150 ms pause (the staging response time). `log` receives every request path
// and status, so a test can see 404s.
// `options.mode()` (read on every request) picks how the list answers: 'normal',
// 'empty' (no items), 'error' (HTTP 500), 'slow' (20 s) or 'offline' (the
// connection is dropped with no answer, for list and detail requests only). Sign-in calls under
// /auth/v1/ get a fixed answer here, so a build with fake Supabase settings
// pointing at this server never contacts the outside. `options.api === false`
// serves only the app (the build talks to a real address instead).
// `options.items` replaces the sample list. `options.detail(id)` may return
// {status, body} to answer one detail request itself. `options.pages` serves
// paged lists. `options.image(path, res)` may answer a photo request and
// return true.
export async function startServers(dir, log = () => {}, options = {}) {
  const tls = tlsPair();
  const packed = new Map();
  const items = options.items ?? sampleItems();
  const png = testPng();
  const app = createServer(tls, (req, res) => {
    const u = new URL(req.url, 'https://x');
    if (u.pathname.startsWith('/auth/v1/') && options.api !== false) {
      // Fake sign-in service: the code is never checked, nothing is stored.
      res.setHeader('content-type', 'application/json');
      res.setHeader('access-control-allow-origin', '*');
      res.setHeader('access-control-allow-headers', '*');
      if (req.method === 'OPTIONS') { res.statusCode = 204; res.end(); return; }
      if (u.pathname.endsWith('/otp')) {
        // The email picks the answer, so a picture can show each state:
        // "slow@" waits 20 s, "busy@" is too many tries, "bad@" is not valid.
        const chunks = [];
        req.on('data', (c) => chunks.push(c));
        req.on('end', () => {
          const email = String((() => { try { return JSON.parse(Buffer.concat(chunks).toString()).email; } catch { return ''; } })());
          const reply = () => {
            if (email.startsWith('busy@')) { res.statusCode = 429; res.end('{"error":"over_email_send_rate_limit","error_description":"fixture"}'); }
            else if (email.startsWith('bad@')) { res.statusCode = 400; res.end('{"error":"validation_failed","error_description":"fixture"}'); }
            else res.end('{}');
            log(u.pathname, res.statusCode);
          };
          if (email.startsWith('slow@')) setTimeout(reply, 20000); else reply();
        });
        return;
      } else { res.statusCode = 400; res.end('{"error":"fixture","error_description":"sign-in is a fixture"}'); }
      log(u.pathname, res.statusCode);
      return;
    }
    if (u.pathname.startsWith('/v1/') && options.api !== false) {
      const mode = options.mode?.() ?? 'normal';
      const isList = u.pathname === '/v1/activities';
      if (mode === 'offline' && (isList || u.pathname.startsWith('/v1/activities/'))) {
        // No answer at all, as with no signal. Other /v1 calls keep answering.
        log(u.pathname, 'dropped');
        req.socket.destroy();
        return;
      }
      setTimeout(() => {
        res.setHeader('content-type', 'application/json');
        if (isList && mode === 'error') {
          res.statusCode = 500;
          res.end('{"error":{"code":"internal","message":"fixture failure"}}');
          log(u.pathname, 500);
          return;
        }
        if (isList && mode === 'empty') res.end(JSON.stringify({ items: [], cursor: null, sources: {} }));
        else if (u.pathname === '/v1/activities' && options.pages) {
          // options.pages: a list of item lists. The cursor is the next page number.
          // A `category` query keeps only items of that category, as the Worker does.
          const n = Number(u.searchParams.get('cursor') ?? 0);
          const cat = u.searchParams.get('category');
          const page = (options.pages[n] ?? []).filter((x) => !cat || x.category === cat);
          res.end(JSON.stringify({ items: page, cursor: n + 1 < options.pages.length ? String(n + 1) : null, sources: {} }));
        } else if (u.pathname === '/v1/activities') res.end(JSON.stringify({ items, cursor: null, sources: {} }));
        else if (u.pathname === '/v1/me/saved') res.end('{"items":[]}'); // saved-spot sync, always empty
        else if (u.pathname.startsWith('/v1/me')) { res.statusCode = 401; res.end('{"error":{"code":"unauthorized","message":"fixture"}}'); } // nobody is signed in
        else if (u.pathname.startsWith('/v1/activities/')) {
          const id = decodeURIComponent(u.pathname.split('/')[3]);
          const custom = options.detail?.(id);
          const item = items.find((x) => x.id === id);
          if (custom) { res.statusCode = custom.status; res.end(JSON.stringify(custom.body ?? {})); }
          else if (item) res.end(JSON.stringify(item)); else { res.statusCode = 404; res.end('{"error":{"code":"not_found","message":"no"}}'); }
        } else if (u.pathname === '/v1/places/reverse') res.end(JSON.stringify({ city: 'London' }));
        else res.end('{}');
        log(u.pathname, res.statusCode);
      }, isList && mode === 'slow' ? 20000 : 150);
      return;
    }
    let p = join(dir, normalize(decodeURIComponent(u.pathname)));
    let status = 200;
    if (!existsSync(p) || statSync(p).isDirectory()) {
      // Only page routes fall back to index.html; a missing file stays a 404.
      if (extname(u.pathname) !== '' && u.pathname !== '/') { status = 404; res.statusCode = 404; res.end('not found'); log(u.pathname, status); return; }
      p = join(dir, 'index.html');
    }
    log(u.pathname, status);
    res.setHeader('content-type', types[extname(p)] ?? 'application/octet-stream');
    if (/\.(js|json|wasm|ttf|otf|html)$/.test(p) || p.endsWith('NOTICES')) {
      if (!packed.has(p)) packed.set(p, brotliCompressSync(readFileSync(p), { params: { [constants.BROTLI_PARAM_QUALITY]: 5 } }));
      res.setHeader('content-encoding', 'br');
      res.end(packed.get(p));
      return;
    }
    createReadStream(p).pipe(res);
  });
  // Photos come from another origin and send no CORS header, like the Skiddle host.
  const images = createServer(tls, (req, res) => {
    const name = new URL(req.url, 'https://x').pathname;
    if (options.image?.(name, res)) log(name, res.statusCode);
    else if (name === '/real.png') { res.setHeader('content-type', 'image/png'); res.end(png); log(name, 200); }
    else { res.statusCode = 404; res.end('not found'); log(name, 404); }
  });
  await Promise.all([new Promise((r) => app.listen(APP_PORT, '127.0.0.1', r)), new Promise((r) => images.listen(IMAGE_PORT, '127.0.0.1', r))]);
  return { close: () => { app.close(); images.close(); } };
}
