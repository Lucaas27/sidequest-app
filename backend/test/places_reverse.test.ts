import { SELF } from 'cloudflare:test';
import { describe, expect, it } from 'vitest';
import { validateAgainstContract } from './support/contract';

describe('GET /v1/places/reverse', () => {
  it('rejects a missing or out-of-range coordinate with 400', async () => {
    const response = await SELF.fetch('https://example.test/v1/places/reverse?lat=95&lng=-0.12');

    expect(response.status).toBe(400);
    expect(validateAgainstContract('Error', await response.json())).toEqual([]);
  });

  it('answers 500 with an error body when the key is not configured', async () => {
    const response = await SELF.fetch('https://example.test/v1/places/reverse?lat=51.5&lng=-0.12');

    expect(response.status).toBe(500);
    expect(validateAgainstContract('Error', await response.json())).toEqual([]);
  });

  it('rejects other methods with 405', async () => {
    const response = await SELF.fetch('https://example.test/v1/places/reverse?lat=51.5&lng=-0.12', { method: 'POST' });

    expect(response.status).toBe(405);
  });
});
