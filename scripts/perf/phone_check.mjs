// Phone-size screenshots of the real release web app. One command, from the repo:
//   node scripts/perf/phone_check.mjs [screen ...] [--out dir] [--prefix text] [--items file.json]
//        [--mode normal|empty|error|slow|offline] [--accounts] [--api-url https://...] [--privacy-url https://...]
//        [--feedback-email testers@example.com]
//
// Builds the release web app (again only when its sources changed), serves it
// with sample data from fixture.mjs, opens each screen in headless Chromium at
// 375x667 and 390x844 and saves a screenshot. Exits 1 on an error in the page,
// a missing app file, a screen that does not open, or a blank page.
//
// Screens: see `screens` below; none named means all. For any other place,
// give a name and the labels to tap, starting from Explore:
//   node scripts/perf/phone_check.mjs "tonight=Filters>Tonight>Show spots"
// A label that starts with show: scrolls to it and does not tap it.
// The word "scroll" instead of a label moves the page down by 400 px.
// --items replaces the sample activities with a JSON list in the API's shape.
// --mode makes the fixture answer the activity list that way for every screen
// (empty, error, slow, offline); without it each screen uses its own mode.
// --accounts builds with fake Supabase settings made at run time, so Profile
// shows the sign-in button. --api-url builds against a real https address and
// skips the fixture's data. Setup and limits: docs/WEB_STARTUP.md.
// Setup and limits: docs/WEB_STARTUP.md, "Phone-size check".
import { execFileSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { existsSync, mkdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { parseArgs } from 'node:util';
import { startServers, loadPlaywright, launchOptions, sampleItems, APP_PORT, IMAGE_PORT } from './fixture.mjs';

const sizes = [[375, 667], [390, 844]];
const { values: opt, positionals } = parseArgs({
  allowPositionals: true,
  options: {
    out: { type: 'string' }, prefix: { type: 'string', default: '' }, items: { type: 'string' }, 'privacy-url': { type: 'string' }, 'feedback-email': { type: 'string' },
    mode: { type: 'string' }, accounts: { type: 'boolean', default: false }, 'api-url': { type: 'string' },
  },
});
const modes = ['normal', 'empty', 'error', 'slow', 'offline'];
if (opt.mode && !modes.includes(opt.mode)) { console.error(`--mode must be one of ${modes.join(', ')}.`); process.exit(2); }
// A real API address: https only, no user info, no path (the app's own rule).
let apiUrl = null;
if (opt['api-url']) {
  try {
    const u = new URL(opt['api-url']);
    if (u.protocol !== 'https:' || u.username || u.password || u.search || u.hash || (u.pathname !== '/' && u.pathname !== '')) throw new Error('bad');
    apiUrl = u.origin;
  } catch { console.error('--api-url must be a plain https address such as https://api.example.com.'); process.exit(2); }
}
const liveApi = apiUrl !== null;
const items = opt.items ? JSON.parse(readFileSync(opt.items, 'utf8')) : sampleItems();
// With a real API the first activity is not known, so screens wait for Filters.
const first = liveApi ? undefined : items[0]?.title;

// Labels to tap from Explore, then a text that proves the screen is open.
// `mode` is how the fixture answers the list for that screen (default normal).
// `accounts` marks a screen that needs --accounts. In slow mode the page does
// not wait for the list: the picture shows the wait.
const readyText = { empty: 'No activities available right now', error: 'Nothing loaded yet', offline: 'Nothing loaded yet' };
const screens = {
  welcome: { fresh: true, taps: [], see: 'Get started' },
  location: { bare: true, taps: [], see: 'Use my location' },
  city: { bare: true, taps: ['Choose a city'], see: 'Choose your city' },
  // Location refused: answer the explanation with Choose a city, then close the picker.
  refused: { bare: true, taps: ['Choose a city', 'key:Escape'], see: 'In London' },
  explore: { taps: [], see: first ?? 'Filters' },
  filters: { taps: ['Filters'], see: 'Max distance' },
  detail: { taps: [first], see: 'Get tickets' },
  quiz: { taps: ['Mood Quiz'], see: 'Progress' },
  map: { taps: ['Map'], see: 'List' },
  saved: { taps: ['Saved'], see: 'Saved spots' },
  profile: { taps: ['Profile'], see: 'Your vibe defaults' },
  // Needs --feedback-email. "show:" scrolls the row into view without tapping it.
  'profile-feedback': { taps: ['Profile', 'show:Feedback'], see: 'Feedback', feedback: true },
  signin: { taps: ['Profile', 'Sign in or create account'], see: 'Enter your email. We will send you a 6-digit code.', accounts: true },
  delete: { taps: ['Profile', 'Delete my data'], see: 'Delete my data?' },
  'explore-empty': { mode: 'empty', taps: [], see: 'No activities available right now' },
  'explore-error': { mode: 'error', taps: [], see: 'Retry' },
  'explore-slow': { mode: 'slow', taps: [], see: 'Mood Quiz' },
  'saved-spots': { taps: [first && `Save ${first}`, 'Saved'], see: '1 saved' },
  'signin-code': { taps: ['Profile', 'Sign in or create account', 'type:you@example.com', 'Continue'], see: 'Enter your code', accounts: true },
  'signin-wrong': { taps: ['Profile', 'Sign in or create account', 'type:you@example.com', 'Continue', 'type:123456', 'Verify'], see: 'That code is wrong', accounts: true },
  'signin-busy': { taps: ['Profile', 'Sign in or create account', 'type:busy@example.com', 'Continue'], see: 'Too many tries', accounts: true },
  'signin-bad': { taps: ['Profile', 'Sign in or create account', 'type:bad@example.com', 'Continue'], see: 'does not look right', accounts: true },
  'signin-wait': { taps: ['Profile', 'Sign in or create account', 'type:slow@example.com', 'Continue'], see: 'Sending code', accounts: true },
  // Two steps: load normally and do `taps`, then switch the fixture to offline,
  // reload the page and do `then.taps`. The phone's stored copy is what shows.
  'explore-offline': { taps: [], then: { taps: [], see: 'Showing results' } },
  'saved-offline': { taps: [first && `Save ${first}`], then: { taps: ['Saved', first], see: 'Saved earlier' } },
  // First visit with no connection and nothing stored: the same page as explore-error.
  'explore-nocache': { mode: 'offline', taps: [], see: 'Retry' },
  'saved-empty': { taps: ['Saved'], see: 'No saved spots yet' },
  'no-results': { mode: 'empty', taps: ['Filters', 'Tonight', 'Show spots'], see: 'No spots match these filters' },
  'filters-empty': { mode: 'empty', taps: ['Filters'], see: 'Max distance' },
};
// Screens that need the fake sign-in settings are left out of a run that does
// not ask for them, so the old pictures stay the same.
const wanted = (positionals.length ? positionals : Object.keys(screens).filter((n) => (opt.accounts || !screens[n].accounts) && (opt['feedback-email'] || !screens[n].feedback))).map((arg) => {
  const [name, path] = arg.split(/=(.*)/s);
  const screen = path ? { taps: path.split('>').map((s) => s.trim()) } : screens[name];
  if (!screen || !/^[\w-]+$/.test(name)) {
    console.error(`Unknown screen "${arg}". Use ${Object.keys(screens).join(', ')} or "name=Label>Label".`);
    process.exit(2);
  }
  if (screen.accounts && !opt.accounts) {
    console.error(`Screen "${name}" needs --accounts (a build with fake Supabase settings).`);
    process.exit(2);
  }
  if (screen.feedback && !opt['feedback-email']) {
    console.error(`Screen "${name}" needs --feedback-email (a build with FEEDBACK_EMAIL set).`);
    process.exit(2);
  }
  return { name, ...screen };
});
if (liveApi && wanted.some((s) => s.mode || opt.mode)) console.log('Note: --api-url is set, so the fixture modes do not apply; screens show what that API answers.');

const root = resolve(fileURLToPath(import.meta.url), '../../..');
const work = join(root, 'build', 'phone-check'); // build/ is git-ignored
const web = join(work, 'web');
const out = opt.out ? resolve(opt.out) : join(work, 'shots');

function build() {
  const flags = ['--release', '--no-web-resources-cdn', '--no-wasm-dry-run', '--dart-define=ACTIVITY_SOURCE=api', `--dart-define=API_BASE_URL=${apiUrl ?? `https://127.0.0.1:${APP_PORT}`}`];
  if (opt.accounts) {
    // Fake settings that point at the fixture. Made here, never stored in a file
    // that is tracked. The same text every run, so the build can be reused.
    const fake = createHash('sha256').update('phone-check-fake-settings').digest('hex').slice(0, 40);
    flags.push(`--dart-define=SUPABASE_URL=https://127.0.0.1:${APP_PORT}`, `--dart-define=SUPABASE_PUBLISHABLE_KEY=fake-${fake}`);
  }
  if (opt['privacy-url']) flags.push(`--dart-define=PRIVACY_POLICY_URL=${opt['privacy-url']}`); // shows the Profile policy link
  if (opt['feedback-email']) flags.push(`--dart-define=FEEDBACK_EMAIL=${opt['feedback-email']}`); // shows the Profile Feedback row
  const files = execFileSync('git', ['ls-files', '-co', '--exclude-standard', '-z', 'lib', 'web', 'assets', 'pubspec.yaml', 'pubspec.lock', 'scripts/web'], { cwd: root, encoding: 'utf8' });
  const hash = createHash('sha256').update(flags.join(' '));
  for (const file of [...new Set(files.split('\0'))].sort()) {
    if (file && existsSync(join(root, file))) hash.update(`\0${file}\0`).update(readFileSync(join(root, file)));
  }
  const key = hash.digest('hex');
  const stamp = join(work, 'sources.sha256');
  if (existsSync(stamp) && readFileSync(stamp, 'utf8') === key) return console.log('Sources unchanged: using the last release build.');
  rmSync(stamp, { force: true });
  console.log('Building the release web app. This takes some minutes.');
  execFileSync('flutter', ['build', 'web', ...flags, '--output', web], { cwd: root, stdio: 'inherit' });
  // The same clean-up the web preview workflow does.
  execFileSync('node', ['scripts/web/prune_unused_fonts.mjs', web], { cwd: root, stdio: 'inherit' });
  writeFileSync(stamp, key);
}

// Share of the picture that is not its most common colour, between 0 and 1.
const paintedShare = (page, png) => page.evaluate(async (data) => {
  const bitmap = await createImageBitmap(await (await fetch(`data:image/png;base64,${data}`)).blob());
  const context = new OffscreenCanvas(bitmap.width, bitmap.height).getContext('2d');
  context.drawImage(bitmap, 0, 0);
  const pixels = new Uint32Array(context.getImageData(0, 0, bitmap.width, bitmap.height).data.buffer);
  const counts = new Map();
  for (const p of pixels) counts.set(p, (counts.get(p) ?? 0) + 1);
  return 1 - Math.max(...counts.values()) / pixels.length;
}, png.toString('base64'));

// Flutter draws on a canvas; its accessibility tree is what can be read and tapped.
const nodeFor = (label) => {
  const named = [...document.querySelectorAll('flt-semantics')].map((node) => [node, (node.getAttribute('aria-label') || node.textContent).trim()]);
  const shortest = (test) => named.filter(([, name]) => test(name)).sort((a, b) => a[1].length - b[1].length)[0]?.[0];
  return shortest((name) => name.split('\n').includes(label)) ?? shortest((name) => name.includes(label));
};
const waitFor = async (page, label) => {
  const node = await page.waitForFunction(nodeFor, label, { timeout: 30000, polling: 100 })
    .catch(() => { throw new Error(`"${label}" did not appear`); });
  return node.asElement();
};
// Clicks the middle of the node. Scrolls first when that point is off screen or
// something else lies over it.
const tap = async (page, label, { click = true } = {}) => {
  const node = await waitFor(page, label);
  for (let tries = 0; tries < 15; tries++) {
    const at = await node.evaluate((el) => {
      const r = el.getBoundingClientRect();
      const x = r.left + r.width / 2;
      const y = r.top + r.height / 2;
      // Something later in the page, with nothing inside it, over the same point.
      // A dialog's backdrop fills the whole screen and does not count.
      const covered = [...document.querySelectorAll('flt-semantics:not(:has(flt-semantics))')].some((other) => {
        const o = other.getBoundingClientRect();
        const backdrop = o.width >= innerWidth && o.height >= innerHeight;
        return !backdrop && !el.contains(other) && (el.compareDocumentPosition(other) & Node.DOCUMENT_POSITION_FOLLOWING)
          && x > o.left && x < o.right && y > o.top && y < o.bottom;
      });
      return { x, y, down: y > innerHeight / 2, ok: r.width > 0 && x > 0 && x < innerWidth && y > 0 && y < innerHeight && !covered };
    });
    if (at.ok) return click ? page.mouse.click(at.x, at.y) : undefined;
    await scroll(page, at.down ? 150 : -150);
  }
  throw new Error(`"${label}" could not be reached by scrolling`);
};
const scroll = async (page, by) => {
  const { width, height } = page.viewportSize();
  await page.mouse.move(width / 2, height / 2);
  await page.mouse.wheel(0, by);
  await page.waitForTimeout(300);
};

build();
mkdirSync(out, { recursive: true });
const { chromium } = await loadPlaywright();
const missing = [];
let mode = 'normal';
const servers = await startServers(web, (path, status) => { if (status === 404 && path !== '/missing.png') missing.push(path); }, { items, mode: () => mode, api: !liveApi });
const browser = await chromium.launch(launchOptions());
let failed = false;

for (const [width, height] of sizes) {
  for (const screen of wanted) {
    mode = opt.mode ?? screen.mode ?? 'normal';
    const context = await browser.newContext({ viewport: { width, height }, deviceScaleFactor: 2, isMobile: true, hasTouch: true, ignoreHTTPSErrors: true });
    // Nothing outside this machine is contacted.
    let noStreets = false; // MapLibre is one of the blocked addresses,
    let mapErrors = 0; // and without it the map raises one error with no text
    await context.route((url) => url.hostname !== '127.0.0.1', (route) => {
      if (route.request().url().endsWith('/maplibre-gl.mjs')) noStreets = true;
      return route.abort();
    });
    // Every screen but the welcome starts as a person who has already seen it.
    if (!screen.fresh) await context.addInitScript(() => { localStorage.setItem('onboarding.seen', 'true'); localStorage.setItem('flutter.onboarding.seen', 'true'); });
    const page = await context.newPage();
    const problems = [];
    // Expected and left out: the photo server's missing photo and lack of CORS
    // (as in smoke_release.mjs), and the outside addresses blocked above.
    // In error mode the browser also logs the fixture's 500 answer.
    const expected = (text) => text.includes(`:${IMAGE_PORT}/`) || text.includes('ERR_FAILED') || (mode === 'error' && text.includes('status of 500')) || (mode === 'offline' && text.includes('net::ERR_')) || (screen.accounts && /status of (400|429)/.test(text));
    page.on('pageerror', (error) => {
      if (noStreets && /^(Error)?$/.test(error.message) && mapErrors++ === 0) return;
      problems.push(`page error: ${error.message || error.stack}`);
    });
    page.on('console', (message) => { if (message.type() === 'error' && !expected(message.text() + message.location().url)) problems.push(`console error: ${message.text()}`); });
    const file = join(out, `${opt.prefix}${screen.name}-${width}x${height}.png`);
    try {
      await page.goto(`https://127.0.0.1:${APP_PORT}/`);
      await page.waitForSelector('flt-semantics-placeholder', { state: 'attached', timeout: 60000 });
      await page.evaluate(() => document.querySelector('flt-semantics-placeholder').click());
      if (!screen.fresh && !screen.bare) {
        await tap(page, 'Choose a city');
        await tap(page, 'London');
      }
      if (!screen.fresh && !screen.bare && !(mode === 'slow' && !liveApi)) await waitFor(page, liveApi ? 'Filters' : readyText[mode] ?? first ?? 'Filters');
      for (const label of screen.taps) { await page.waitForTimeout(500); await (label === 'scroll' ? scroll(page, 400) : label.startsWith('key:') ? page.keyboard.press(label.slice(4)) : label.startsWith('show:') ? tap(page, label.slice(5), { click: false }) : label.startsWith('type:') ? page.keyboard.type(label.slice(5)) : tap(page, label)); }
      if (screen.see && !screen.then) await waitFor(page, screen.see);
      if (screen.then) {
        await waitFor(page, screen.see ?? first ?? 'Filters');
        mode = 'offline'; // from here every list and detail request is dropped
        await page.reload();
        await page.waitForSelector('flt-semantics-placeholder', { state: 'attached', timeout: 60000 });
        await page.evaluate(() => document.querySelector('flt-semantics-placeholder').click());
        for (const label of screen.then.taps) { await page.waitForTimeout(500); await tap(page, label); }
        await waitFor(page, screen.then.see);
      }
    } catch (error) { problems.push(error.message.split('\n')[0]); }
    await page.waitForTimeout(1500); // let animations and photos finish
    const png = await page.screenshot({ path: file });
    if (await paintedShare(page, png) < 0.01) problems.push('blank page');
    if (missing.length) problems.push(`missing app files: ${missing.splice(0).join(', ')}`);
    if (problems.length) failed = true;
    console.log(`${problems.length ? 'FAIL' : 'PASS'}  ${file}${problems.map((p) => `\n      ${p}`).join('')}${noStreets ? '\n      note: the map has no streets here, its library and tiles are not loaded' : ''}`);
    await context.close();
  }
}
await browser.close();
servers.close();
console.log('Headless Chromium with sample data. This does not show how iPhone Safari draws or feels.');
process.exit(failed ? 1 : 0);
