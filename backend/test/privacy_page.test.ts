import { describe, expect, it } from 'vitest';
import policy from '../../docs/PRIVACY.md?raw';
import page from '../../site/privacy/index.html?raw';
import config from '../wrangler.privacy.toml?raw';

// The page is a script-free copy of docs/PRIVACY.md. When the policy changes,
// regenerate the page in the same pull request (see docs/setup/PRIVACY_PAGE.md).

const urlsIn = (text: string): string[] => (text.match(/https?:\/\/[^\s"'<>)`]+/g) ?? []).map((u) => u.replace(/[.,;:*]+$/, ''));
const decode = (s: string): string => s.replace(/&amp;/g, '&').replace(/&lt;/g, '<').replace(/&gt;/g, '>');
const text = decode(page.replace(/<[^>]*>/g, ''));

describe('public privacy page', () => {
  it('shows the policy effective date', () => {
    const date = /\*\*Effective date:\*\*\s*(\S+)/.exec(policy)?.[1];
    expect(date).toMatch(/^\d{4}-\d{2}-\d{2}$/);
    expect(text).toContain(`Effective date: ${date}`);
    const updated = /\*\*Last updated:\*\*\s*(\S+)/.exec(policy)?.[1];
    expect(text).toContain(`Last updated: ${updated}`);
  });

  it('has every top-level heading of the policy', () => {
    const headings = [...policy.matchAll(/^## (.+)$/gm)].map((m) => m[1]!);
    expect(headings.length).toBeGreaterThan(8);
    const pageHeadings = [...page.matchAll(/<h2>(.*?)<\/h2>/g)].map((m) => decode(m[1]!.replace(/<[^>]*>/g, '')));
    expect(pageHeadings).toEqual(headings);
    const title = /^# (.+)$/m.exec(policy)![1]!;
    expect(page).toContain(`<h1>${title}</h1>`);
  });

  it('has every table row of the policy', () => {
    const firstCells = policy
      .split('\n')
      .filter((l) => l.startsWith('|') && !l.startsWith('|---'))
      .map((l) => l.split('|')[1]!.trim().replace(/\*\*|`/g, ''));
    for (const cell of firstCells) expect(text).toContain(cell);
  });

  it('describes feedback email the same way as the policy', () => {
    const lines = [
      'The app sends nothing itself. It adds no device, location or account details.',
      'we see your email address and your message',
      'we delete them if you ask',
    ];
    for (const line of lines) {
      expect(policy.toLowerCase()).toContain(line.toLowerCase());
      expect(text.toLowerCase()).toContain(line.toLowerCase());
    }
  });

  it('has no script, tracker, outside file or form', () => {
    expect(page).not.toMatch(/<script/i);
    expect(page).not.toMatch(/\son[a-z]+\s*=/i);
    expect(page).not.toMatch(/<(link|img|iframe|object|embed|form|video|audio|source)\b/i);
    expect(page).not.toMatch(/\bsrc\s*=/i);
    expect(page).not.toMatch(/@import|url\(/i);
  });

  it('links only to addresses named in the policy', () => {
    const allowed = new Set(urlsIn(policy));
    const used = urlsIn(page);
    expect(used.length).toBeGreaterThan(0);
    for (const url of used) expect(allowed.has(url)).toBe(true);
  });
});

describe('privacy Worker config', () => {
  it('serves site/ only, with no public address filled in', () => {
    const live = config.split('\n').filter((l) => !l.trim().startsWith('#')).join('\n');
    expect(live).toMatch(/^name = "sidequest-privacy"$/m);
    expect(live).toMatch(/^workers_dev = false$/m);
    expect(live).toMatch(/^preview_urls = false$/m);
    expect(live).toMatch(/directory = "\.\.\/site"/);
    expect(live).not.toMatch(/^\s*routes?\s*=/m);
    expect(live).not.toMatch(/^\s*main\s*=/m);
    expect(live).not.toMatch(/\[\[?(kv_namespaces|services|vars|env)/);
  });
});
