import { describe, expect, it } from 'vitest';
import wrangler from '../wrangler.toml?raw';
import workflow from '../../.github/workflows/deploy-backend.yml?raw';
import { PLACEHOLDERS, PROVIDER_SECRETS, render, renderPublishableKey, renderSupabase, supabasePublishableKey, supabaseUrl, validate } from '../scripts/deploy-config';

const ID_A = 'a'.repeat(32);
const ID_B = 'b'.repeat(32);
const base = { CLOUDFLARE_API_TOKEN: 'x', CLOUDFLARE_ACCOUNT_ID: 'y' };

describe('deploy config', () => {
  it('reports every missing setting without echoing values', () => {
    const problems = validate('staging', {});
    expect(problems).toHaveLength(3);
    expect(problems.join(' ')).toContain('KV_NAMESPACE_ID_STAGING');
  });

  it('only needs the id of the environment being deployed', () => {
    expect(validate('staging', { ...base, KV_NAMESPACE_ID_STAGING: ID_A })).toEqual([]);
    expect(validate('production', { ...base, KV_NAMESPACE_ID_STAGING: ID_A })).toHaveLength(1);
  });

  it('rejects an id that is not a namespace id', () => {
    expect(validate('production', { ...base, KV_NAMESPACE_ID_PRODUCTION: 'nope' })[0]).toContain('hex');
  });

  it('keeps staging and production separate', () => {
    expect(wrangler).toContain(PLACEHOLDERS.staging);
    expect(wrangler).toContain(PLACEHOLDERS.production);
    const staging = render(wrangler, 'staging', ID_A);
    expect(staging).toContain(ID_A);
    expect(staging).not.toContain(`"${PLACEHOLDERS.staging}"`);
    expect(staging).toContain(`"${PLACEHOLDERS.production}"`);
    const prod = render(wrangler, 'production', ID_B);
    expect(prod).toContain(ID_B);
    expect(prod).not.toContain(ID_A);
  });

  it('commits no real ids and no D1 binding', () => {
    expect(wrangler).not.toMatch(/[0-9a-f]{32}/);
    expect(wrangler).not.toContain('d1_databases');
  });

  // GitHub cannot read the whole workflow if an unquoted one-line value holds ": " or " #", and then no deploy runs.
  it('has no one-line command that YAML would misread', () => {
    const misread = workflow.split('\n').filter((line) => /^\s*(- )?run: (?![|>'"]).*(: | #)/.test(line));
    expect(misread).toEqual([]);
  });

  it('is wired into the workflow, which says when it skips', () => {
    expect(workflow).toContain('deploy-config.ts');
    expect(workflow).toContain('Deploy skipped');
    expect(workflow).toContain('wrangler.generated.toml');
  });

  it('keeps the rate limit blocks in the generated config', () => {
    for (const target of ['staging', 'production'] as const) {
      const out = render(wrangler, target, ID_A);
      expect(out.match(/name = "RATE_LIMIT_PUBLIC"/g)).toHaveLength(3);
      expect(out.match(/name = "RATE_LIMIT_ACCOUNT"/g)).toHaveLength(3);
      expect(out).toContain('simple = { limit = 30, period = 60 }');
      expect(out).toContain(`[[env.${target}.ratelimits]]`);
      expect(out).toContain('simple = { limit = 60, period = 60 }');
    }
    expect(wrangler).toContain('\n[[ratelimits]]');
  });

  it('lists all four providers', () => {
    expect(PROVIDER_SECRETS).toHaveLength(4);
  });
});

describe('Supabase address in the deploy config', () => {
  it('keeps the committed value empty', () => {
    expect(wrangler).not.toMatch(/SUPABASE_URL = "[^"]/);
    expect(wrangler).toContain('SUPABASE_URL = ""');
  });

  it('fills only the environment being deployed', () => {
    const out = renderSupabase(wrangler, 'staging', 'https://abc.supabase.co');
    const staging = out.slice(out.indexOf('[env.staging]'), out.indexOf('[env.production.triggers]'));
    expect(staging).toContain('SUPABASE_URL = "https://abc.supabase.co"');
    expect(out.slice(out.indexOf('[env.production]'))).toContain('SUPABASE_URL = ""');
  });

  it('warns without echoing a bad value, and leaves the address empty', () => {
    expect(supabaseUrl('production', {}).warning).toContain('SUPABASE_URL_PRODUCTION is not set');
    const bad = supabaseUrl('staging', { SUPABASE_URL_STAGING: 'http://secret-ish.example/path' });
    expect(bad.url).toBeNull();
    expect(bad.warning).not.toContain('secret-ish');
    expect(renderSupabase(wrangler, 'staging', null)).toBe(wrangler);
  });

  it('accepts a plain https address and drops a trailing slash', () => {
    expect(supabaseUrl('staging', { SUPABASE_URL_STAGING: 'https://abc.supabase.co/' }).url).toBe('https://abc.supabase.co');
  });

  it('fills only the publishable key of the environment being deployed, and refuses secret keys', () => {
    const out = renderPublishableKey(wrangler, 'staging', 'sb_publishable_abc');
    expect(out.slice(out.indexOf('[env.staging]'), out.indexOf('[env.production.triggers]'))).toContain('SUPABASE_PUBLISHABLE_KEY = "sb_publishable_abc"');
    expect(out.slice(out.indexOf('[env.production]'))).toContain('SUPABASE_PUBLISHABLE_KEY = ""');
    expect(wrangler).not.toMatch(/SUPABASE_PUBLISHABLE_KEY = "[^"]/);
    const bad = supabasePublishableKey('staging', { SUPABASE_PUBLISHABLE_KEY_STAGING: 'sb_secret_xyz' });
    expect(bad.key).toBeNull();
    expect(bad.warning).not.toContain('xyz');
    expect(supabasePublishableKey('production', {}).key).toBeNull();
    expect(supabasePublishableKey('staging', { SUPABASE_PUBLISHABLE_KEY_STAGING: 'sb_publishable_abc' }).key).toBe('sb_publishable_abc');
    expect(workflow).toContain('vars.SUPABASE_PUBLISHABLE_KEY_STAGING');
    expect(workflow).toContain('vars.SUPABASE_PUBLISHABLE_KEY_PRODUCTION');
  });

  it('passes the repository variables from the workflow', () => {
    expect(workflow).toContain('vars.SUPABASE_URL_STAGING');
    expect(workflow).toContain('vars.SUPABASE_URL_PRODUCTION');
  });
});
