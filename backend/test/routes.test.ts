import { SELF } from 'cloudflare:test';
import { describe, expect, it } from 'vitest';
import { validateAgainstContract } from './support/contract';

describe('planned v1 routes', () => {
  it('returns app build configuration', async () => {
    const response = await SELF.fetch('https://example.test/v1/config');
    expect(response.status).toBe(200);
    const body: unknown = await response.json();
    expect(body).toEqual({ minBuild: 5, latestBuild: 8, message: 'Please update Sidequest', storeUrl: 'https://testflight.apple.com/' });
    expect(validateAgainstContract('AppConfig', body)).toEqual([]);
  });

  it('rejects builds below the minimum with the same update body on v1 routes', async () => {
    const config = await SELF.fetch('https://example.test/v1/config', { headers: { 'X-App-Build': '4' } });
    const health = await SELF.fetch('https://example.test/v1/health', { headers: { 'X-App-Build': '4' } });
    expect(config.status).toBe(426);
    expect(health.status).toBe(426);
    expect(await config.json()).toEqual(await health.json());
  });

  it('allows a build at the minimum and treats a missing build header as current', async () => {
    expect((await SELF.fetch('https://example.test/v1/health', { headers: { 'X-App-Build': '5' } })).status).toBe(200);
    expect((await SELF.fetch('https://example.test/v1/health')).status).toBe(200);
  });

  it('validates search and returns a retry hint when providers are not configured', async () => {
    const bad = await SELF.fetch('https://example.test/v1/activities?lat=999&lng=0');
    expect(bad.status).toBe(400);
    expect(validateAgainstContract('Error', await bad.json())).toEqual([]);
    const unavailable = await SELF.fetch('https://example.test/v1/activities?lat=51.5&lng=-0.12');
    expect(unavailable.status).toBe(503);
    expect(unavailable.headers.get('retry-after')).toBe('60');
    expect(validateAgainstContract('Error', await unavailable.json())).toEqual([]);
  });

  it('returns 404 for an unknown activity prefix', async () => {
    const response = await SELF.fetch('https://example.test/v1/activities/unknown:1');
    expect(response.status).toBe(404);
    expect(validateAgainstContract('Error', await response.json())).toEqual([]);
  });

  it.each([
    ['GET', '/v1/me/saved'],
    ['PUT', '/v1/me/saved/tm:G5vYZ9'],
    ['DELETE', '/v1/me/saved/tm:G5vYZ9'],
    ['GET', '/v1/me/preferences'],
    ['PUT', '/v1/me/preferences'],
    ['PUT', '/v1/me/devices/some-token'],
  ])('%s %s is guarded before it can answer (503 here: no project set)', async (method, path) => {
    const response = await SELF.fetch(`https://example.test${path}`, { method });

    // The sign-in guard runs first. Signed-in requests reaching 501 are tested in auth.test.ts.
    expect(response.status).toBe(503);
    const body: unknown = await response.json();
    expect(validateAgainstContract('Error', body)).toEqual([]);
    expect(body).toMatchObject({ error: { code: 'auth_not_configured' } });
  });

  it('answers 405 for a method the contract does not define on a planned route', async () => {
    const response = await SELF.fetch('https://example.test/v1/activities', { method: 'POST' });

    expect(response.status).toBe(405);
    expect(validateAgainstContract('Error', await response.json())).toEqual([]);
  });

  it('answers 404 for a route outside v1', async () => {
    const response = await SELF.fetch('https://example.test/v2/health');

    expect(response.status).toBe(404);
    expect(await response.json()).toMatchObject({ error: { code: 'not_found' } });
  });

  it('answers 405 for a non-GET health request', async () => {
    const response = await SELF.fetch('https://example.test/v1/health', { method: 'POST' });

    expect(response.status).toBe(405);
  });
});
