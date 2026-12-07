import { SELF } from 'cloudflare:test';
import { describe, expect, it } from 'vitest';
import { validateAgainstContract } from './support/contract';

describe('GET /v1/health', () => {
  it('answers 200 with the version and an empty provider list', async () => {
    const response = await SELF.fetch('https://example.test/v1/health');

    expect(response.status).toBe(200);
    expect(response.headers.get('content-type')).toContain('application/json');
    expect(await response.json()).toEqual({ status: 'ok', version: '1.0.0-test', providers: [] });
  });

  it('matches the Health schema in openapi.yaml', async () => {
    const response = await SELF.fetch('https://example.test/v1/health');
    const body: unknown = await response.json();

    expect(validateAgainstContract('Health', body)).toEqual([]);
  });
});
