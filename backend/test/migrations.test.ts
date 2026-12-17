import { describe, expect, it } from 'vitest';

// Vite reads the files at test time; its types are not loaded in this project.
declare global {
  interface ImportMeta {
    glob(pattern: string, options: { query: string; import: string; eager: true }): Record<string, unknown>;
  }
}

const files = import.meta.glob('../../supabase/migrations/*.sql', { query: '?raw', import: 'default', eager: true }) as Record<string, string>;
const names = Object.keys(files);

const strip = (sql: string) => sql.replace(/--.*$/gm, '').replace(/\/\*[\s\S]*?\*\//g, '');
const sources = names.map((n) => [n, strip(files[n] ?? '')] as const);
const all = sources.map(([, s]) => s).join('\n');
const compact = (s: string) => s.replace(/\s+/g, ' ').toLowerCase();

describe('supabase migrations', () => {
  it('finds migration files named with a number and sorted', () => {
    expect(names.length).toBeGreaterThan(0);
    for (const n of names) expect(n).toMatch(/\/\d{14}_[a-z0-9_]+\.sql$/);
    expect(names).toEqual([...names].sort());
  });

  it('turns on and forces row level security for every public table', () => {
    const sql = compact(all);
    const tables = [...sql.matchAll(/create table (?:if not exists )?public\.(\w+)/g)].map((m) => m[1]);
    expect(tables.length).toBeGreaterThan(0);
    for (const t of tables) {
      expect(sql, t).toContain(`alter table public.${t} enable row level security`);
      expect(sql, t).toContain(`alter table public.${t} force row level security`);
    }
  });

  it('gives every public table a policy, and every policy checks auth.uid()', () => {
    const sql = compact(all);
    const tables = [...sql.matchAll(/create table (?:if not exists )?public\.(\w+)/g)].map((m) => m[1]);
    const policies = sql.split('create policy ').slice(1).map((p) => p.split(';')[0] ?? '');
    for (const t of tables) expect(policies.some((p) => p.includes(` on public.${t} `)), t).toBe(true);
    for (const p of policies) {
      expect(p, p).toContain('auth.uid()');
      expect(p, p).toContain('to authenticated');
    }
  });

  it('grants nothing to anon', () => {
    for (const [, s] of sources) {
      for (const stmt of compact(s).split(';')) {
        if (/^\s*grant /.test(stmt)) expect(stmt).not.toMatch(/\banon\b/);
      }
    }
  });

  it('has no security definer and no service role', () => {
    const sql = compact(all);
    expect(sql).not.toContain('security definer');
    expect(sql).not.toContain('service_role');
    expect(sql).not.toContain('service-role');
    expect(compact(Object.values(files).join('\n'))).not.toContain('service_role');
  });

  it('only replaces a stored row with a newer change', () => {
    const sql = compact(all);
    expect(sql).toContain('where excluded.changed_at > s.changed_at');
    expect(sql).toContain('where excluded.changed_at > p.changed_at');
  });
});
