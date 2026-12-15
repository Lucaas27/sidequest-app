// Removes the Lucide weight fonts (Lucide100 to Lucide600) from a built web app.
//
// Why: lucide_icons_flutter lists seven fonts. The app only uses the plain
// "Lucide" font (import 'package:lucide_icons_flutter/lucide_icons.dart').
// The browser build downloads every font in FontManifest.json before the first
// screen, so the six weight fonts (about 1.3 MB sent) slow down the first load.
//
// Usage:
//   node scripts/web/prune_unused_fonts.mjs build/web          remove them
//   node scripts/web/prune_unused_fonts.mjs --check build/web  fail if any remain
//
// It stops, and changes nothing, if main.dart.js mentions one of the weight
// families, because then an icon could need it.
import { readFileSync, writeFileSync, rmSync, existsSync } from 'node:fs';
import { join } from 'node:path';

const args = process.argv.slice(2);
const check = args[0] === '--check';
const dir = args.find((a) => !a.startsWith('--'));
if (!dir) {
  console.error('Usage: prune_unused_fonts.mjs [--check] <build/web>');
  process.exit(2);
}

const unused = /^packages\/lucide_icons_flutter\/Lucide[0-9]{3}$/;
const manifestPath = join(dir, 'assets', 'FontManifest.json');
const manifest = JSON.parse(readFileSync(manifestPath, 'utf8'));
const doomed = manifest.filter((f) => unused.test(f.family));

if (check) {
  if (doomed.length > 0) {
    console.error(`FAIL: ${doomed.length} unused Lucide weight fonts are still in the build: ${doomed.map((f) => f.family).join(', ')}`);
    process.exit(1);
  }
  console.log('OK: no unused Lucide weight fonts in the build.');
  process.exit(0);
}

const js = readFileSync(join(dir, 'main.dart.js'), 'utf8');
const used = doomed.filter((f) => js.includes(f.family.split('/').pop()));
if (used.length > 0) {
  console.error(`Not pruning: main.dart.js mentions ${used.map((f) => f.family).join(', ')}`);
  process.exit(1);
}

let removed = 0;
for (const family of doomed) {
  for (const font of family.fonts) {
    const file = join(dir, 'assets', decodeURIComponent(font.asset));
    if (existsSync(file)) { rmSync(file); removed++; }
  }
}
writeFileSync(manifestPath, JSON.stringify(manifest.filter((f) => !unused.test(f.family))));
console.log(`Removed ${doomed.length} unused font families (${removed} files).`);
