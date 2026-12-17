import { describe, expect, it } from 'vitest';
import checklist from '../../docs/setup/OWNER_LAUNCH.md?raw';
import status from '../../docs/STATUS.md?raw';
import supabaseGuide from '../../docs/setup/SUPABASE.md?raw';

// docs/setup/OWNER_LAUNCH.md is the single list of owner-only steps. These
// checks fail when a guide or SQL file it names is renamed, removed or added
// without being listed.

// Vite lists the files at test time (the Worker test runtime has no disk access).
declare global {
  interface ImportMeta {
    glob(pattern: string): Record<string, unknown>;
  }
}

const docFiles = new Set(Object.keys(import.meta.glob('../../docs/**/*.md')));
const migrationFiles = Object.keys(import.meta.glob('../../supabase/migrations/*.sql'));

// Resolve a relative link from docs/setup/ to a key like ../../docs/PRIVACY.md.
const fromSetup = (target: string): string => {
  const parts = ['..', '..', 'docs', 'setup'];
  for (const seg of target.split('/')) {
    if (seg === '..') parts.pop();
    else if (seg !== '.') parts.push(seg);
  }
  return parts.join('/');
};

describe('owner launch checklist', () => {
  it('links only to files that exist', () => {
    const targets = [...checklist.matchAll(/\]\(([^)\s]+)\)/g)]
      .map((m) => m[1]!)
      .filter((t) => !/^[a-z][a-z0-9+.-]*:/i.test(t) && !t.startsWith('#'))
      .map((t) => t.split('#')[0]!);
    expect(targets.length).toBeGreaterThan(5);
    for (const t of targets) expect(docFiles.has(fromSetup(t)), `missing link target ${t}`).toBe(true);
  });

  it('names every migration file, in sorted order', () => {
    const files = migrationFiles.map((f) => f.split('/').pop()!).sort();
    expect(files.length).toBeGreaterThan(0);
    let from = 0;
    for (const f of files) {
      const at = checklist.indexOf(f, from);
      expect(at, `${f} is not named in order`).toBeGreaterThanOrEqual(0);
      from = at + f.length;
    }
  });

  it('mentions the providers, the privacy setting and the Supabase variables', () => {
    for (const name of ['Viator', 'Ticketmaster', 'Skiddle', 'Geoapify', 'PRIVACY_POLICY_URL']) {
      expect(checklist).toContain(name);
    }
    const vars = new Set([...supabaseGuide.matchAll(/`(SUPABASE_(?:URL|PUBLISHABLE_KEY)\w*)`/g)].map((m) => m[1]!));
    expect(vars.size).toBeGreaterThanOrEqual(6);
    for (const v of vars) expect(checklist, `missing ${v}`).toContain(v);
  });

  it('holds nothing shaped like a key', () => {
    for (const doc of [checklist, status]) {
      expect(doc).not.toMatch(/sb_secret_/);
      expect(doc).not.toMatch(/sb_publishable_[A-Za-z0-9_-]+/);
      expect(doc).not.toMatch(/Bearer\s+[A-Za-z0-9._~+/=-]{8,}/);
    }
  });

  it('is linked from the status page', () => {
    expect(status).toMatch(/\]\((?:\.\/)?setup\/OWNER_LAUNCH\.md\)/);
  });
});
