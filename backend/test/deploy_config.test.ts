import { describe, expect, it } from 'vitest';
import wrangler from '../wrangler.toml?raw';
import workflow from '../../.github/workflows/deploy-backend.yml?raw';
import { PLACEHOLDERS, PROVIDER_SECRETS, render, validate } from '../scripts/deploy-config';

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

  it('lists all four providers', () => {
    expect(PROVIDER_SECRETS).toHaveLength(4);
  });
});
